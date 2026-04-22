# stripe-mcp

Self-hosted Stripe MCP server on Cloudflare Workers. Exposes Stripe API
capabilities as MCP tools over HTTP (JSON-RPC 2.0), protected by CF Access
and a bearer token.

## Architecture

```
MCP Client (Claude Desktop / other)
    │  POST /mcp
    │  Authorization: Bearer <MCP_AUTH_TOKEN>
    ▼
Cloudflare Access (email policy)
    ▼
CF Worker: stripe-mcp.helixstax.workers.dev
    │  reads STRIPE_SECRET_KEY from CF Secrets Store
    ▼
Stripe API (test or live mode)
```

The worker implements MCP JSON-RPC 2.0 transport manually (same pattern as
`secrets-vault`) rather than using `StreamableHTTPServerTransport`, because
the MCP SDK's built-in HTTP transports use Node.js streams that are unreliable
in CF Workers even with `nodejs_compat`. The `stripe` npm package provides
the API client; tool schemas and dispatch logic are defined in `src/index.ts`.

## Available Tools

| Tool | Description |
|------|-------------|
| `stripe_list_customers` | List customers, optionally filtered by email |
| `stripe_retrieve_customer` | Retrieve a customer by ID |
| `stripe_list_payment_intents` | List PaymentIntents, optionally by customer |
| `stripe_retrieve_payment_intent` | Retrieve a PaymentIntent by ID |
| `stripe_list_products` | List products (active filter available) |
| `stripe_list_prices` | List prices, optionally by product |
| `stripe_retrieve_balance` | Retrieve current account balance |
| `stripe_list_refunds` | List recent refunds |

Start with test mode (`sk_test_...`). Expand to live mode only after
end-to-end validation with real test data.

## Alternative: Stripe Hosted MCP

Stripe operates a managed remote MCP at `https://mcp.stripe.com/`.

**Use the hosted version if:**
- You want zero server maintenance
- You are comfortable with Stripe seeing all request metadata
- OAuth-based auth (Stripe user account) is acceptable

**Use this self-hosted version if:**
- You want to restrict which tools are exposed
- You need to keep request traffic off Stripe's observability
- You already have CF Access protecting your other MCP workers

Claude Desktop config for the **hosted** alternative:
```json
{
  "mcpServers": {
    "stripe-hosted": {
      "command": "npx",
      "args": ["-y", "@stripe/mcp", "--tools=all", "--api-key=sk_test_YOUR_KEY"]
    }
  }
}
```

## Prerequisites

### 1. CF Secrets Store

Create the following secrets in store `76b8b700e1a544659920dc3a843f9626`:

Dashboard: Workers & Pages → Secrets Store → `76b8b700...` → Add Secret

| Secret Name | Value | Notes |
|-------------|-------|-------|
| `STRIPE_SECRET_KEY` | `sk_test_...` | Start with test mode |
| `MCP_AUTH_TOKEN` | existing value | Already in vault — reuse |

**wrangler deploy will fail if `STRIPE_SECRET_KEY` does not exist in the
vault.** This is intentional — it prevents deploying a broken worker.

### 2. CF Access Application

Create a CF Access application for `stripe-mcp.helixstax.workers.dev`:

- Policy: Allow email == `admin@helixstax.com`
- Session duration: 8 hours
- Require WARP posture (matches other workers)

Via CF Dashboard: Zero Trust → Access → Applications → Add an Application →
Self-hosted → Domain: `stripe-mcp.helixstax.workers.dev`

Or via API (requires `CLOUDFLARE_TOKEN_ADMIN`):
```bash
curl -X POST \
  "https://api.cloudflare.com/client/v4/accounts/${CLOUDFLARE_ACCOUNT_ID}/access/apps" \
  -H "Authorization: Bearer ${CLOUDFLARE_TOKEN_ADMIN}" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "stripe-mcp",
    "domain": "stripe-mcp.helixstax.workers.dev",
    "type": "self_hosted",
    "session_duration": "8h",
    "policies": [{
      "name": "admin-only",
      "decision": "allow",
      "include": [{"email": {"email": "admin@helixstax.com"}}]
    }]
  }'
```

## Deploy

```bash
# 1. Ensure secrets are in vault (see Prerequisites above)

# 2. Install dependencies
cd shared/cloudflare-workers/stripe-mcp
npm install

# 3. Type-check (optional but recommended)
npm run type-check

# 4. Deploy (CLOUDFLARE_API_TOKEN must be set in environment)
npx wrangler deploy
```

## Local Development

```bash
# Create local secrets file (never commit this — it is in .gitignore)
cat > .dev.vars << 'EOF'
STRIPE_SECRET_KEY=sk_test_YOUR_TEST_KEY_HERE
MCP_AUTH_TOKEN=your_mcp_auth_token_here
EOF

# Start local dev server
npm run dev
# Worker available at http://localhost:8787
```

## MCP Client Configuration

### Claude Desktop (self-hosted worker)

```json
{
  "mcpServers": {
    "stripe": {
      "url": "https://stripe-mcp.helixstax.workers.dev/mcp",
      "transport": "http",
      "headers": {
        "Authorization": "Bearer YOUR_MCP_AUTH_TOKEN"
      }
    }
  }
}
```

Fetch `MCP_AUTH_TOKEN` from the secrets vault:
```bash
curl -H "Authorization: Bearer $(cat ~/.mcp-token)" \
  https://secrets-vault.helixstax.workers.dev/secret/MCP_AUTH_TOKEN
```

### Claude Desktop (using mcp-remote for SSE-only clients)

```json
{
  "mcpServers": {
    "stripe": {
      "command": "npx",
      "args": [
        "mcp-remote",
        "https://stripe-mcp.helixstax.workers.dev/mcp",
        "--header",
        "Authorization:Bearer YOUR_MCP_AUTH_TOKEN"
      ]
    }
  }
}
```

## Switching from Test to Live Mode

1. Create `STRIPE_SECRET_KEY` in vault with the `sk_live_...` value
   (overwrite the `sk_test_...` value)
2. Run `npx wrangler deploy` to redeploy with the new binding
3. Validate with a real balance retrieval: `stripe_retrieve_balance`

Do NOT change `STRIPE_API_VERSION` in `src/index.ts` unless you have reviewed
the Stripe changelog for breaking changes.

## Security Notes

- `STRIPE_SECRET_KEY` is never logged, included in error responses, or
  reflected in any response body.
- `observability: enabled: false` in `wrangler.jsonc` prevents request
  bodies from appearing in CF log drains.
- Auth is validated via constant-time comparison BEFORE the Stripe key
  is resolved. Unauthenticated requests never touch the key.
- Stripe errors are safe to return to the caller (they never contain
  the secret key value).
- The `stripe` package version is pinned in `package.json`. Pin
  `STRIPE_API_VERSION` in `src/index.ts` when upgrading.
