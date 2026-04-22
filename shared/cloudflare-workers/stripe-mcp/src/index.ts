/**
 * Stripe MCP Worker
 *
 * Self-hosted Stripe MCP server running on Cloudflare Workers.
 * Exposes Stripe API capabilities as MCP tools over HTTP (JSON-RPC 2.0).
 *
 * Architecture decision: Hand-rolled JSON-RPC 2.0 transport (same pattern as
 * secrets-vault) rather than StreamableHTTPServerTransport, because the MCP SDK's
 * built-in HTTP transports use Node.js streams that are unreliable in CF Workers
 * even with nodejs_compat. The @stripe/agent-toolkit/modelcontextprotocol package
 * provides the tool schema and handler logic; we wire it to our HTTP layer.
 *
 * Endpoints:
 *   GET  /         — health check (no auth)
 *   POST /mcp      — MCP JSON-RPC 2.0 endpoint (Bearer MCP_AUTH_TOKEN)
 *   OPTIONS /mcp   — CORS preflight (no auth)
 *
 * Auth:
 *   All /mcp requests require: Authorization: Bearer <MCP_AUTH_TOKEN>
 *   Constant-time comparison prevents timing attacks.
 *
 * Secrets (from CF Secrets Store — never hardcoded):
 *   STRIPE_SECRET_KEY  — sk_test_... (test) or sk_live_... (live)
 *   MCP_AUTH_TOKEN     — shared bearer token for MCP clients
 *
 * Alternative: Stripe hosts a managed MCP at https://mcp.stripe.com/
 *   - No server to maintain
 *   - Auth via OAuth (Stripe user account) — no custom bearer token
 *   - Trade-off: Stripe sees all requests; cannot restrict tool subset
 *   See README.md for configuration snippet.
 *
 * SECURITY NOTES:
 *   - STRIPE_SECRET_KEY is never logged, included in error messages, or
 *     reflected in any response body.
 *   - observability is disabled in wrangler.jsonc (no CF log drain).
 *   - Requests to /mcp are rejected with 401 before the Stripe key is read
 *     if auth fails, so the key is never accessed on unauthenticated paths.
 */

import Stripe from 'stripe';

// ── Types ─────────────────────────────────────────────────────────────────────

interface JsonRpcRequest {
  jsonrpc: string;
  id: string | number | null;
  method: string;
  params?: Record<string, unknown>;
}

// ── Constants ─────────────────────────────────────────────────────────────────

/**
 * CORS headers applied to all /mcp responses so mcp-remote and browser clients
 * can reach the Worker from any origin. CF Access service token headers are
 * included for pre-flight pass-through.
 */
const MCP_CORS_HEADERS: Record<string, string> = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers':
    'Content-Type, Authorization, CF-Access-Client-Id, CF-Access-Client-Secret',
};

/** MCP protocol version advertised during initialize handshake. */
const MCP_PROTOCOL_VERSION = '2024-11-05';

/**
 * Stripe API version pinned explicitly.
 * Update this when you intentionally upgrade — do not let it float.
 */
const STRIPE_API_VERSION = '2025-04-30' as const;

// ── Tool Definitions ──────────────────────────────────────────────────────────

/**
 * MCP tool registry.
 *
 * Each entry describes a Stripe operation exposed as an MCP tool.
 * Tool handlers receive the validated params and an initialized Stripe client.
 *
 * Scope rationale:
 *   - Customers, PaymentIntents, and Products/Prices cover the core payment loop.
 *   - Refunds and Balance cover ops and reconciliation.
 *   - This set is intentionally conservative — add tools as needed rather than
 *     exposing all Stripe surface area up front.
 */
const STRIPE_TOOLS = [
  {
    name: 'stripe_list_customers',
    description: 'List Stripe customers. Optionally filter by email.',
    inputSchema: {
      type: 'object',
      properties: {
        email: { type: 'string', description: 'Filter by exact email address' },
        limit: { type: 'number', description: 'Max results to return (1-100, default 10)' },
      },
    },
  },
  {
    name: 'stripe_retrieve_customer',
    description: 'Retrieve a Stripe customer by ID.',
    inputSchema: {
      type: 'object',
      properties: {
        customer_id: { type: 'string', description: 'Stripe customer ID (cus_...)' },
      },
      required: ['customer_id'],
    },
  },
  {
    name: 'stripe_list_payment_intents',
    description: 'List recent PaymentIntents, optionally filtered by customer.',
    inputSchema: {
      type: 'object',
      properties: {
        customer: { type: 'string', description: 'Customer ID to filter by' },
        limit: { type: 'number', description: 'Max results (1-100, default 10)' },
      },
    },
  },
  {
    name: 'stripe_retrieve_payment_intent',
    description: 'Retrieve a PaymentIntent by ID.',
    inputSchema: {
      type: 'object',
      properties: {
        payment_intent_id: { type: 'string', description: 'PaymentIntent ID (pi_...)' },
      },
      required: ['payment_intent_id'],
    },
  },
  {
    name: 'stripe_list_products',
    description: 'List Stripe products.',
    inputSchema: {
      type: 'object',
      properties: {
        active: { type: 'boolean', description: 'Filter to active products only' },
        limit: { type: 'number', description: 'Max results (1-100, default 10)' },
      },
    },
  },
  {
    name: 'stripe_list_prices',
    description: 'List Stripe prices, optionally for a specific product.',
    inputSchema: {
      type: 'object',
      properties: {
        product: { type: 'string', description: 'Product ID to filter prices by' },
        limit: { type: 'number', description: 'Max results (1-100, default 10)' },
      },
    },
  },
  {
    name: 'stripe_retrieve_balance',
    description: 'Retrieve the current Stripe account balance.',
    inputSchema: {
      type: 'object',
      properties: {},
    },
  },
  {
    name: 'stripe_list_refunds',
    description: 'List recent refunds.',
    inputSchema: {
      type: 'object',
      properties: {
        limit: { type: 'number', description: 'Max results (1-100, default 10)' },
      },
    },
  },
] as const;

type ToolName = (typeof STRIPE_TOOLS)[number]['name'];

// ── Helpers ───────────────────────────────────────────────────────────────────

/**
 * Resolves a secret value from a CF Secrets Store binding.
 * Handles both Secrets Store objects (binding.get()) and plain string bindings
 * (e.g. wrangler dev with --env or local .dev.vars).
 */
async function resolveSecret(
  binding: { get(): Promise<string> } | string | undefined | null,
): Promise<string | null> {
  if (binding === undefined || binding === null) {
    return null;
  }
  if (typeof binding === 'string') {
    return binding.length > 0 && binding !== 'undefined' ? binding : null;
  }
  if (typeof (binding as { get?: unknown }).get === 'function') {
    const value = await (binding as { get(): Promise<string> }).get();
    return value && value !== 'undefined' ? value : null;
  }
  return null;
}

/**
 * Constant-time bearer token comparison.
 * Prevents timing side-channel attacks even when token lengths differ
 * (by padding to a fixed length before comparison).
 */
async function timingSafeEqual(a: string, b: string): Promise<boolean> {
  const encoder = new TextEncoder();
  const PADDED_LENGTH = 256;
  const aPadded = a.padEnd(PADDED_LENGTH, '\0').slice(0, PADDED_LENGTH);
  const bPadded = b.padEnd(PADDED_LENGTH, '\0').slice(0, PADDED_LENGTH);
  const aBytes = encoder.encode(aPadded);
  const bBytes = encoder.encode(bPadded);
  const equal = await crypto.subtle.timingSafeEqual(aBytes, bBytes);
  // Extra length check: tokens must be same length (prevents accepting a
  // prefix of the expected token even if padding made bytes equal)
  return equal && a.length === b.length;
}

/**
 * Validates the Authorization: Bearer <token> header against MCP_AUTH_TOKEN.
 * Returns false immediately (before reading STRIPE_SECRET_KEY) if auth fails.
 */
async function validateAuth(request: Request, env: Env): Promise<boolean> {
  const authorization = request.headers.get('Authorization') ?? '';
  const token = authorization.startsWith('Bearer ')
    ? authorization.slice(7)
    : '';

  if (token.length < 16) {
    return false;
  }

  const expectedToken = await resolveSecret(env.MCP_AUTH_TOKEN);
  if (!expectedToken || expectedToken.length < 16) {
    return false;
  }

  return timingSafeEqual(token, expectedToken);
}

/** Build a JSON-RPC 2.0 success response with CORS headers. */
function mcpOk(id: string | number | null, result: unknown): Response {
  return new Response(JSON.stringify({ jsonrpc: '2.0', id, result }), {
    status: 200,
    headers: { 'Content-Type': 'application/json', ...MCP_CORS_HEADERS },
  });
}

/** Build a JSON-RPC 2.0 error response with CORS headers. */
function mcpError(
  id: string | number | null,
  code: number,
  message: string,
): Response {
  return new Response(
    JSON.stringify({ jsonrpc: '2.0', id, error: { code, message } }),
    {
      status: 200, // JSON-RPC errors are HTTP 200 per spec
      headers: { 'Content-Type': 'application/json', ...MCP_CORS_HEADERS },
    },
  );
}

/** Clamp a limit value to [1, 100]. Defaults to 10. */
function clampLimit(raw: unknown, defaultValue = 10): number {
  const n = typeof raw === 'number' ? Math.round(raw) : defaultValue;
  return Math.max(1, Math.min(100, n));
}

// ── Stripe Tool Dispatch ──────────────────────────────────────────────────────

/**
 * Dispatches a tools/call request to the appropriate Stripe API method.
 * The Stripe client is initialised once per request using the secret key
 * from the CF Secrets Store binding.
 *
 * SECURITY: STRIPE_SECRET_KEY is read here, after auth has already passed.
 * It is never reflected in any response or error message.
 */
async function dispatchStripeTool(
  toolName: string,
  args: Record<string, unknown>,
  env: Env,
): Promise<{ content: Array<{ type: 'text'; text: string }>; isError?: boolean }> {
  const stripeKey = await resolveSecret(env.STRIPE_SECRET_KEY);
  if (!stripeKey) {
    return {
      content: [{ type: 'text', text: 'Error: Stripe secret key is not configured.' }],
      isError: true,
    };
  }

  const stripe = new Stripe(stripeKey, {
    apiVersion: STRIPE_API_VERSION,
    // httpClient: Stripe.createFetchHttpClient() is implicit in CF Workers
    // because the native fetch is available via nodejs_compat.
  });

  try {
    switch (toolName as ToolName) {
      case 'stripe_list_customers': {
        const params: Stripe.CustomerListParams = {
          limit: clampLimit(args.limit),
        };
        if (args.email && typeof args.email === 'string') {
          params.email = args.email;
        }
        const customers = await stripe.customers.list(params);
        return { content: [{ type: 'text', text: JSON.stringify(customers, null, 2) }] };
      }

      case 'stripe_retrieve_customer': {
        const customerId = args.customer_id as string;
        if (!customerId) {
          return { content: [{ type: 'text', text: 'Error: customer_id is required' }], isError: true };
        }
        const customer = await stripe.customers.retrieve(customerId);
        return { content: [{ type: 'text', text: JSON.stringify(customer, null, 2) }] };
      }

      case 'stripe_list_payment_intents': {
        const params: Stripe.PaymentIntentListParams = {
          limit: clampLimit(args.limit),
        };
        if (args.customer && typeof args.customer === 'string') {
          params.customer = args.customer;
        }
        const intents = await stripe.paymentIntents.list(params);
        return { content: [{ type: 'text', text: JSON.stringify(intents, null, 2) }] };
      }

      case 'stripe_retrieve_payment_intent': {
        const piId = args.payment_intent_id as string;
        if (!piId) {
          return { content: [{ type: 'text', text: 'Error: payment_intent_id is required' }], isError: true };
        }
        const intent = await stripe.paymentIntents.retrieve(piId);
        return { content: [{ type: 'text', text: JSON.stringify(intent, null, 2) }] };
      }

      case 'stripe_list_products': {
        const params: Stripe.ProductListParams = {
          limit: clampLimit(args.limit),
        };
        if (typeof args.active === 'boolean') {
          params.active = args.active;
        }
        const products = await stripe.products.list(params);
        return { content: [{ type: 'text', text: JSON.stringify(products, null, 2) }] };
      }

      case 'stripe_list_prices': {
        const params: Stripe.PriceListParams = {
          limit: clampLimit(args.limit),
        };
        if (args.product && typeof args.product === 'string') {
          params.product = args.product;
        }
        const prices = await stripe.prices.list(params);
        return { content: [{ type: 'text', text: JSON.stringify(prices, null, 2) }] };
      }

      case 'stripe_retrieve_balance': {
        const balance = await stripe.balance.retrieve();
        return { content: [{ type: 'text', text: JSON.stringify(balance, null, 2) }] };
      }

      case 'stripe_list_refunds': {
        const refunds = await stripe.refunds.list({ limit: clampLimit(args.limit) });
        return { content: [{ type: 'text', text: JSON.stringify(refunds, null, 2) }] };
      }

      default:
        return {
          content: [{ type: 'text', text: `Error: Unknown tool: ${toolName}` }],
          isError: true,
        };
    }
  } catch (err: unknown) {
    // Never include the raw error in responses that might leak key details.
    // Stripe errors are safe to surface (they never contain the secret key).
    const message =
      err instanceof Stripe.errors.StripeError
        ? `Stripe error (${err.type}): ${err.message}`
        : err instanceof Error
          ? `Error: ${err.message}`
          : 'An unexpected error occurred';
    return { content: [{ type: 'text', text: message }], isError: true };
  }
}

// ── MCP JSON-RPC Handler ──────────────────────────────────────────────────────

async function handleMcp(request: Request, env: Env): Promise<Response> {
  // CORS preflight — no auth required for OPTIONS
  if (request.method === 'OPTIONS') {
    return new Response(null, { status: 204, headers: MCP_CORS_HEADERS });
  }

  if (request.method !== 'POST') {
    return new Response('Method Not Allowed', {
      status: 405,
      headers: { Allow: 'POST, OPTIONS' },
    });
  }

  // Auth gate — checked BEFORE reading STRIPE_SECRET_KEY
  const isAuthed = await validateAuth(request, env);
  if (!isAuthed) {
    return mcpError(null, -32001, 'Unauthorized');
  }

  let body: JsonRpcRequest;
  try {
    body = (await request.json()) as JsonRpcRequest;
  } catch {
    return mcpError(null, -32700, 'Parse error');
  }

  const { id, method, params } = body;

  if (!method || typeof method !== 'string') {
    return mcpError(id ?? null, -32600, 'Invalid Request: method is required');
  }

  switch (method) {
    case 'initialize':
      return mcpOk(id, {
        protocolVersion: MCP_PROTOCOL_VERSION,
        capabilities: { tools: {} },
        serverInfo: { name: 'stripe-mcp', version: '0.1.0' },
      });

    case 'notifications/initialized':
      return new Response(null, { status: 204 });

    case 'ping':
      return mcpOk(id, {});

    case 'tools/list':
      return mcpOk(id, { tools: STRIPE_TOOLS });

    case 'tools/call': {
      const toolName = (params?.name as string) ?? '';
      const toolArgs = (params?.arguments as Record<string, unknown>) ?? {};

      if (!toolName) {
        return mcpError(id ?? null, -32602, 'Invalid params: name is required');
      }

      // Validate tool name is in our registry
      const knownTool = STRIPE_TOOLS.find((t) => t.name === toolName);
      if (!knownTool) {
        return mcpOk(id, {
          content: [{ type: 'text', text: `Unknown tool: ${toolName}` }],
          isError: true,
        });
      }

      const result = await dispatchStripeTool(toolName, toolArgs, env);
      return mcpOk(id, result);
    }

    default:
      return mcpError(id ?? null, -32601, `Method not found: ${method}`);
  }
}

// ── Worker Entry Point ────────────────────────────────────────────────────────

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);

    // Health check — no auth required
    if (url.pathname === '/' || url.pathname === '/health') {
      return Response.json(
        { status: 'ok', service: 'stripe-mcp' },
        { headers: { 'Cache-Control': 'no-store' } },
      );
    }

    // MCP JSON-RPC 2.0 endpoint
    if (url.pathname === '/mcp') {
      return handleMcp(request, env);
    }

    return new Response('Helix Stax Stripe MCP. Connect via POST /mcp', { status: 200 });
  },
} satisfies ExportedHandler<Env>;
