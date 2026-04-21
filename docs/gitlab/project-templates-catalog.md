---
template: architecture-reference
category: engineering
task_type: reference
clickup_list: "07 Product & Strategy"
auto_tags: ["gitlab", "templates", "scaffolding", "adr-027"]
classification: internal
author: "Wakeem Williams, Cass Whitfield"
version: 1.0
---

# GitLab Project Templates Catalog

Companion document to [ADR-027](../adr/ADR-027-project-scaffolding-per-type.md). One section per scaffold. Each scaffold is a GitLab project template under `platform/templates/`. New repos of the matching type start from the template; existing repos retrofit toward the listed shape on a light-diff basis.

**How to read this doc**: each scaffold section gives (1) what type of repo it's for, (2) the exact file tree, (3) the baseline files with one-line purpose, (4) the `.gitlab-ci.yml` include contract, (5) notes on when NOT to use this scaffold.

**Cross-scaffold rules** (applied everywhere, stated once):

- **Naming**: `kebab-case` for all files and directories. No `CamelCase`, no `snake_case`, no spaces.
- **Tests**: `tests/` at repo root. Never `test/`, never under `src/`.
- **Docs**: `docs/` at repo root. Platform-wide docs belong in `platform/infrastructure/main/docs/`.
- **Env config**: `.env.example` with every variable documented. Real `.env` is `.gitignore`d.
- **Secrets**: Never in repo. README documents the OpenBao path or Cloudflare Secrets Store key.
- **Charts**: `charts/{repo-name}/` if the repo has exactly one Helm chart; `charts/{service-name}/` per chart in multi-chart repos. Never `helm/` (that's reserved for `infrastructure-starter`), never `chart/` (singular).
- **ADRs**: In-repo decisions at `docs/adr/NNN-{slug}.md`. Cross-repo decisions at `platform/infrastructure/main/docs/adr/`.
- **Monorepos**: Each app at `apps/{name}/` with the full sub-shape of its scaffold. `charts/` and `ci/` at root apply globally.
- **Baseline files in every scaffold**: `README.md`, `LICENSE`, `CODEOWNERS`, `.gitignore`, `.gitattributes`, `SECURITY.md`, `.gitlab-ci.yml`. Shippable types also include `CHANGELOG.md`.
- **Placeholder syntax**: `{{PROJECT_NAME}}`, `{{PROJECT_SLUG}}`, `{{GITLAB_GROUP}}`, `{{CLICKUP_LIST}}` — GitLab project-template variables expand on instantiation.

---

## 1. `app-service-starter`

**For**: Deployable apps that run in K3s. `platform/tooling/*` services, `products/*`, `helix-stax/internal-apps/*`.

**Examples**: `platform/tooling/helix-n8n`, `products/radar`, `products/blockchain-ehr`, a future internal timesheet app.

**Not for**: Cloudflare Workers (use `cloudflare-worker-starter`), static sites (use `website-starter`), pure infrastructure (use `infrastructure-starter`).

### File tree

```
{{PROJECT_SLUG}}/
├── src/                           # Application source code
├── tests/                         # Unit + integration tests
│   ├── unit/
│   └── integration/
├── charts/                        # Helm chart(s) — ArgoCD pattern-matches this path
│   └── {{PROJECT_SLUG}}/          # One chart, named after the service
│       ├── Chart.yaml
│       ├── values.yaml            # Default values (dev-like)
│       ├── values-production.yaml # Production overrides
│       ├── templates/
│       └── .helmignore
├── manifests/                     # Raw K8s YAML — ONLY if Helm is not appropriate (optional, prefer charts/)
├── automations/                   # n8n workflow exports, cron scripts, one-shot maintenance scripts
├── ci/                            # CI-specific configs (security scan overrides, custom jobs)
├── deploy/                        # Release tooling — version bump scripts, deploy helpers
├── docs/                          # In-repo docs
│   ├── architecture.md
│   ├── api.md                     # If the service exposes an API
│   └── adr/                       # Repo-scoped ADRs
├── .gitlab-ci.yml                 # Thin — includes group template
├── .gitignore
├── .gitattributes
├── .env.example                   # Every runtime env var documented, empty values
├── CHANGELOG.md
├── CODEOWNERS                     # `* @wakeem` at minimum
├── Dockerfile                     # Container image definition
├── LICENSE                        # Default: Proprietary
├── README.md                      # Standard template (see baseline README below)
├── SECURITY.md                    # Links to platform security policy
└── package.json | pyproject.toml | go.mod  # Language-specific manifest
```

### `.gitlab-ci.yml` include

```yaml
include:
  - project: platform/tooling/gitlab-ci-templates
    ref: main
    file:
      - /app-service.yml

variables:
  BUILD_ENABLED: "true"
  DEPLOY_ENABLED: "true"
  ARGOCD_APP: "{{PROJECT_SLUG}}"
  HARBOR_PATH: "registry.helixstax.net/{{GITLAB_GROUP}}/{{PROJECT_SLUG}}"
```

### Notes

- `manifests/` is optional and should be removed if all deploys go through `charts/`. Prefer Helm.
- `automations/` is where n8n workflow JSON exports live — not where the n8n **app** is built. (The `helix-n8n` repo deploys n8n itself; its `automations/` holds the workflows n8n runs in this cluster.)
- `deploy/` should hold scripts, never secrets. Secrets come from OpenBao at deploy time.

---

## 2. `cloudflare-worker-starter`

**For**: Cloudflare Workers — edge services deployed via Wrangler. No K3s footprint.

**Examples**: `platform/tooling/secrets-vault`, `platform/tooling/n8n-mcp-remote`, future edge proxy Workers.

**Not for**: Anything that runs in K3s.

### File tree

```
{{PROJECT_SLUG}}/
├── src/
│   ├── index.ts                   # Worker entrypoint (fetch handler)
│   └── lib/                       # Helpers, types
├── tests/
│   ├── unit/
│   └── integration/               # Miniflare-based integration tests
├── scripts/                       # One-off scripts (e.g., secret migration) — NOT deploy scripts
├── docs/
│   ├── architecture.md
│   └── adr/
├── .dev.vars.example              # Wrangler dev env vars, empty values. Real .dev.vars is gitignored.
├── .env.example                   # Non-Wrangler env (e.g., test harness, local tooling)
├── .gitlab-ci.yml
├── .gitignore                     # Includes .wrangler/, node_modules/, .dev.vars, dist/
├── .gitattributes
├── CHANGELOG.md
├── CODEOWNERS
├── LICENSE                        # Default: Proprietary
├── README.md
├── SECURITY.md
├── bun.lock                       # Bun is the package manager standard for Workers
├── package.json
├── tsconfig.json
├── worker-configuration.d.ts      # Generated by `wrangler types`
└── wrangler.jsonc                 # Worker config — bindings, routes, compatibility date
```

### `.gitlab-ci.yml` include

```yaml
include:
  - project: platform/tooling/gitlab-ci-templates
    ref: main
    file:
      - /cloudflare-worker.yml

variables:
  BUILD_ENABLED: "true"
  DEPLOY_ENABLED: "true"
  WRANGLER_ENV: "production"       # Override per environment in MR pipelines
```

### Notes

- No `Dockerfile`. No `charts/`. No `manifests/`. Workers do not run in K3s.
- `scripts/` is for bookkeeping scripts only — deploys go through `wrangler deploy` in CI, never through a shell script.
- Secrets bound to the Worker are pulled from Cloudflare Secrets Store at deploy time, never committed. `wrangler.jsonc` references their names only.

---

## 3. `infrastructure-starter`

**For**: Infrastructure-as-code repos. OpenTofu modules, Ansible roles/playbooks, cluster-wide Helm values, raw K8s manifests, runbooks.

**Examples**: `platform/infrastructure/main` (the canonical one — THIS repo), future split-off modules.

**Not for**: Individual app services (those go in `app-service-starter` and reference shared infra).

### File tree

```
{{PROJECT_SLUG}}/
├── opentofu/                      # Provisioning — Hetzner, Cloudflare DNS, firewall
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── providers.tf
│   ├── modules/
│   └── terraform.tfvars.example   # Real tfvars gitignored
├── ansible/                       # OS-level config + hardening
│   ├── playbooks/
│   ├── roles/
│   ├── inventory/
│   │   ├── hosts.yml
│   │   └── group_vars/
│   ├── ansible.cfg
│   └── requirements.yml
├── helm/                          # Helm values for cluster-wide services (PER SERVICE, not per chart)
│   ├── {service-1}/
│   │   ├── values.yaml
│   │   └── ingressroute.yaml      # If the service has a custom ingress
│   └── {service-2}/
├── k8s/                           # Raw K8s manifests for things without a chart (RBAC, CRDs, NetworkPolicies)
├── scripts/                       # Operational scripts (backup, rotation, diagnostics)
├── tests/                         # Ansible molecule tests, OpenTofu plan checks
│   ├── molecule/                  # Per-role molecule scenarios
│   └── tofu/
├── docs/
│   ├── runbooks/                  # Ops playbooks for this infra
│   ├── adr/                       # Infra-wide ADRs (per ADR-026 — this is the canonical ADR location)
│   ├── architecture/
│   └── tutorials/
├── backup/                        # Backup configs / manifests (Velero schedules, etc.)
├── .gitlab-ci.yml
├── .gitignore                     # Includes .terraform/, *.tfstate, *.tfstate.backup, .tofu.lock
├── .gitattributes
├── CHANGELOG.md
├── CLAUDE.md                      # Per-repo AI agent guidance (ONLY in this scaffold)
├── CODEOWNERS
├── LICENSE                        # Default: Proprietary
├── README.md
└── SECURITY.md
```

### `.gitlab-ci.yml` include

```yaml
include:
  - project: platform/tooling/gitlab-ci-templates
    ref: main
    file:
      - /infrastructure.yml        # Runs tofu fmt/validate, ansible-lint, yamllint, molecule

variables:
  TOFU_DIR: "opentofu"
  ANSIBLE_DIR: "ansible"
```

### Notes

- This scaffold's shape matches the existing `platform/infrastructure/main` directly — the retrofit is just adding baseline files.
- Only ONE repo of this type should exist per environment-cluster-scope. Resist splitting opentofu/ansible/helm into separate repos — the DAG between them is tight enough that cross-repo coordination costs more than monorepo CI time.
- `CLAUDE.md` is unique to this scaffold (infrastructure repos often have AI agents doing ops work).

---

## 4. `website-starter`

**For**: Marketing and content websites. Astro-based. Deploys to Cloudflare Pages.

**Examples**: `helix-stax/website/helixstax-com`, `clients/{name}/website/` (client marketing sites).

**Not for**: Application-like deliverables with lots of client-side state — use `client-deliverable-app` (Next.js variant) instead.

### File tree

```
{{PROJECT_SLUG}}/
├── src/
│   ├── pages/                     # Astro file-based routing
│   ├── components/                # Astro + Tailwind components
│   ├── layouts/                   # Page layouts
│   ├── content/                   # Content collections (blog posts, case studies, etc.)
│   ├── lib/                       # Utility functions
│   └── styles/                    # Global CSS / Tailwind overrides
├── public/                        # Static assets served as-is (favicon, robots.txt)
├── tests/
│   └── smoke/                     # Playwright smoke tests for key pages
├── scripts/                       # Content generation, sitemap helpers
├── docs/
│   └── adr/
├── .env.example                   # ASTRO_PUBLIC_* vars documented
├── .gitlab-ci.yml
├── .gitignore                     # Includes .astro/, dist/, node_modules/
├── .gitattributes
├── astro.config.mjs
├── tailwind.config.mjs
├── tsconfig.json
├── package.json
├── bun.lock
├── CHANGELOG.md
├── CODEOWNERS
├── LICENSE                        # Default: Proprietary
├── README.md
└── SECURITY.md
```

### `.gitlab-ci.yml` include

```yaml
include:
  - project: platform/tooling/gitlab-ci-templates
    ref: main
    file:
      - /static-site.yml

variables:
  BUILD_ENABLED: "true"
  DEPLOY_ENABLED: "true"
  CF_PAGES_PROJECT: "{{PROJECT_SLUG}}"
```

### Notes

- Astro is the chosen SSG. Reason: already in use for `helixstax.com`, excellent content-collection support, zero-JS by default.
- Deploy target is Cloudflare Pages. `.gitlab-ci.yml` uses the Wrangler CLI (`wrangler pages deploy`) — no separate CF account needed, reuses the platform Worker credentials.
- No `Dockerfile`. No `charts/`. No `manifests/`. Static sites don't run in K3s.

---

## 5. `client-deliverable-app` (Next.js variant)

**For**: Client-facing web applications — interactive apps, portals, dashboards. Delivered to the client under a signed engagement.

**Examples**: `clients/zena/lost-pet-app`, future `clients/dac-city/solar-campaign/apps/chat-ui`.

**Not for**: Client marketing websites (use `website-starter`), or anything we retain ownership of (that's a `product/`, use `app-service-starter`).

### File tree

```
{{PROJECT_SLUG}}/
├── src/
│   ├── app/                       # Next.js app router (or pages/ for pages router — pick one)
│   ├── components/
│   ├── lib/
│   ├── hooks/
│   └── styles/
├── public/
├── tests/
│   ├── unit/                      # Vitest + React Testing Library
│   └── e2e/                       # Playwright
├── charts/                        # Helm chart for self-hosted deploys (optional if CF Pages / Vercel)
│   └── {{PROJECT_SLUG}}/
├── branding/                      # Client-specific branding — logo, colors, tokens
│   ├── logo.svg
│   ├── brand-tokens.json
│   └── README.md                  # Client brand guidelines reference
├── docs/
│   ├── architecture.md
│   ├── client-handoff.md          # How the client takes over this repo at engagement end
│   └── adr/
├── ops/                           # Client-specific runbooks and comms templates (see ADR-026)
├── .env.example
├── .gitlab-ci.yml
├── .gitignore                     # Includes .next/, node_modules/, .env.local
├── .gitattributes
├── next.config.mjs
├── tailwind.config.ts
├── tsconfig.json
├── package.json
├── bun.lock
├── Dockerfile                     # For self-hosted deploys
├── CHANGELOG.md
├── CODEOWNERS                     # `* @wakeem` + client engineering lead if applicable
├── LICENSE                        # Proprietary — work-for-hire, client IP
├── README.md
└── SECURITY.md
```

### `.gitlab-ci.yml` include

```yaml
include:
  - project: platform/tooling/gitlab-ci-templates
    ref: v1                        # PINNED tag for client repos — never unexpected pipeline changes
    file:
      - /client-deliverable.yml

variables:
  BUILD_ENABLED: "true"
  DEPLOY_ENABLED: "true"
  DEPLOY_TARGET: "cf-pages"        # or "k3s" for self-hosted
```

### Notes

- `branding/` is where client logo, colors, and design tokens live. Kept separate from `src/` so a future design refresh is a single-dir change.
- `ops/` holds client-specific ops docs — NOT a symlink to `clients/{name}/ops/`. This repo is self-contained; the client can clone and have everything they need.
- CI template is pinned (`ref: v1`) — ADR-027 mandates this for `clients/` group.
- Signed PDFs of contracts DO NOT live here. They live in `clients/{client-slug}/contracts/` per ADR-026.

---

## 6. `client-deliverable-site` (Astro variant)

**For**: Client marketing websites and content-heavy sites delivered under a signed engagement.

Same shape as `website-starter` with two additions:
- `branding/` directory (same as `client-deliverable-app`)
- `ops/` directory for client-specific runbooks
- `LICENSE` defaults to Proprietary (work-for-hire)
- `.gitlab-ci.yml` pins `ref: v1`

Otherwise identical to `website-starter`. Left as a separate scaffold so the GitLab template picker shows it explicitly for client work.

---

## 7. `mcp-server-starter`

**For**: Model Context Protocol servers. TypeScript + Bun.

**Examples**: `platform/tooling/devtron-mcp-server`, `platform/tooling/n8n-mcp-remote`, future MCP servers (ClickUp, GitLab, Hetzner, etc.).

**Not for**: Cloudflare Workers (even if they serve MCP — use `cloudflare-worker-starter` and add MCP in `src/`), non-TypeScript MCP servers.

### File tree

```
{{PROJECT_SLUG}}/
├── src/
│   ├── index.ts                   # MCP server entry (StdioServerTransport or SSE)
│   ├── tools/                     # Tool handlers — one file per tool group
│   ├── resources/                 # Resource handlers if applicable
│   ├── prompts/                   # Prompt templates if applicable
│   └── lib/
├── tests/
│   ├── unit/                      # Vitest
│   └── integration/               # Spawn the server, send MCP requests, assert responses
├── docs/
│   ├── tools.md                   # Tool reference — one section per tool
│   ├── setup.md                   # Installation + claude_desktop_config.json snippet
│   └── adr/
├── .env.example                   # MCP server runtime env (API tokens, endpoints)
├── .gitlab-ci.yml
├── .gitignore                     # Includes dist/, node_modules/, .env
├── .gitattributes
├── tsconfig.json
├── package.json                   # `bin` entry points to dist/index.js
├── bun.lock
├── Dockerfile                     # Optional — if MCP is run as a remote/containerized server
├── CHANGELOG.md
├── CODEOWNERS
├── LICENSE                        # Default: Apache-2.0 (may open-source per ADR-026)
├── README.md
└── SECURITY.md
```

### `.gitlab-ci.yml` include

```yaml
include:
  - project: platform/tooling/gitlab-ci-templates
    ref: main
    file:
      - /mcp-server.yml

variables:
  BUILD_ENABLED: "true"
  PUBLISH_NPM: "false"             # Flip to true when we decide to publish to npm
```

### Notes

- Bun is the package manager (per ADR-027 recommendation). Not pnpm, not yarn.
- License defaults to Apache-2.0 because MCP servers have the highest probability of being open-sourced (the MCP ecosystem is public). Override to Proprietary if the server exposes internal business logic.
- Tools are split by functional group (`src/tools/apps.ts`, `src/tools/pipelines.ts`) — each file exports a typed list of tool definitions.
- The `bin` field in `package.json` makes it runnable via `bunx` or `npx`.

---

## 8. `agent-config-starter`

**For**: Agent ecosystem repos — agent configs, skill definitions, prompts, n8n workflow JSON.

**Examples**: `agents/ecosystem`, `agents/automations`, future `agents/sales-scripts`.

**Not for**: Deployable agent runtimes (those are apps and use `app-service-starter`).

### File tree

```
{{PROJECT_SLUG}}/
├── agents/                        # Agent definitions (one dir per agent)
│   └── {{agent-name}}/
│       ├── agent.md               # Persona, mission, instructions
│       ├── metadata.json          # Model, tools, level (L1/L2/L3)
│       └── interfaces/            # Upstream / downstream message contracts
├── skills/                        # Shared and exclusive skills (per ADR-ECO-003)
│   ├── shared/                    # Used by 2+ agents
│   └── exclusive/                 # Single-agent skills
├── n8n-workflows/                 # Workflow JSON exports (one per workflow)
├── mcps/                          # MCP server definitions (if MCPs are ecosystem citizens)
├── platforms/                     # Per-platform config (claude/, gemini/, etc.)
├── scripts/                       # Sync scripts — Sync-Agents, Sync-Skills, Validate-Ecosystem
├── tests/                         # Schema validators, interface-contract checks
├── docs/
│   ├── architecture.md
│   ├── agent-roster.md
│   └── adr/
├── ecosystem.yaml                 # Root manifest — counts of agents, skills, MCPs; versioning
├── .gitlab-ci.yml
├── .gitignore
├── .gitattributes
├── CODEOWNERS
├── LICENSE                        # Default: Proprietary (prompts and strategy)
├── README.md
└── SECURITY.md
```

### `.gitlab-ci.yml` include

```yaml
include:
  - project: platform/tooling/gitlab-ci-templates
    ref: main
    file:
      - /agent-ecosystem.yml       # Validates YAML schemas, checks interface contracts, lints markdown

variables:
  BUILD_ENABLED: "false"           # No build artifact — these are configs
  DEPLOY_ENABLED: "false"          # Sync happens via Sync-Agents.ps1 locally
```

### Notes

- No `Dockerfile`. No `src/`. This is configuration data, not application code.
- `scripts/` holds the PowerShell/Bash scripts that sync the ecosystem to runtime locations (e.g., `~/.claude/agents/`, `~/.gemini/agents/`). They run on workstations, not in CI.
- `CHANGELOG.md` is OPTIONAL here. Agent ecosystems are append-heavy; a changelog of every persona tweak is noise.

---

## 9. `content-repo-starter`

**For**: Brand assets, methodology docs, legal templates. Mostly Markdown + media.

**Examples**: `helix-stax/gtm-materials/brandkit`, `helix-stax/ctga-framework/*`, `helix-stax/legal-policies`.

**Not for**: Anything with source code that builds.

### File tree

```
{{PROJECT_SLUG}}/
├── content/                       # Markdown source of truth
│   ├── README.md                  # Content index
│   └── {topic}/
├── assets/                        # Binary media
│   ├── logos/
│   ├── imagery/
│   ├── templates/                 # InDesign, Figma exports, Word templates
│   └── fonts/
├── docs/
│   ├── usage-guide.md             # How to use the content in this repo
│   └── adr/
├── .gitlab-ci.yml                 # Thin — markdown lint + link check only
├── .gitignore
├── .gitattributes                 # LFS rules for large binary assets
├── CODEOWNERS
├── LICENSE                        # Default: Proprietary (brand IP)
├── README.md                      # Navigation index — critical for content repos
└── SECURITY.md                    # Even content repos need this (asset tampering, etc.)
```

### `.gitlab-ci.yml` include

```yaml
include:
  - project: platform/tooling/gitlab-ci-templates
    ref: main
    file:
      - /content-repo.yml          # markdownlint + lychee link check + yamllint

variables:
  BUILD_ENABLED: "false"
  DEPLOY_ENABLED: "false"
```

### Notes

- Large binary assets (logos > 1 MB, videos) go through Git LFS. `.gitattributes` enforces this.
- The README IS the navigation — unlike code repos where README is a quickstart, content-repo readers expect the README to be a table of contents.
- No `src/`, no `tests/`, no `Dockerfile`.

---

## Baseline File Templates

Every scaffold ships with these. Content is identical across scaffolds except for the noted variations.

### README.md

```markdown
# {{PROJECT_NAME}}

{{ONE_LINE_PURPOSE}}

## Quickstart

{{LANGUAGE_SPECIFIC_QUICKSTART}}

## Docs

- [Architecture](docs/architecture.md)
- [ADRs](docs/adr/)
- [Runbooks](docs/runbooks/) *(if applicable)*

## Operations

- **Deploy**: {{DEPLOY_TARGET}} via ArgoCD / CF Pages / Wrangler
- **Secrets**: OpenBao path `secret/{{GITLAB_GROUP}}/{{PROJECT_SLUG}}` or Cloudflare Secrets Store
- **Monitoring**: Grafana dashboard `{{PROJECT_SLUG}}-overview`
- **Logs**: Loki, label `app={{PROJECT_SLUG}}`
- **Runbook**: `platform/infrastructure/main/docs/runbooks/{{PROJECT_SLUG}}.md`

## ClickUp

Work on this repo is tracked in ClickUp list: **{{CLICKUP_LIST}}**.

## License

See [LICENSE](LICENSE). {{LICENSE_NOTE}}
```

### LICENSE

- Scaffold picks the file content based on the default for that type (see ADR-027 license mapping table).
- Creator can override on instantiation.

### CODEOWNERS

```
# Default owner for all files
* @wakeem

# Add per-scope overrides below as team grows
# /src/ @backend-team
# /charts/ @platform-team
```

### SECURITY.md

```markdown
# Security Policy

## Reporting Vulnerabilities

Email: security@helixstax.com

Do not open public MRs, issues, or Rocket.Chat messages for vulnerabilities.

## Scope

This repo follows the Helix Stax security policy: `platform/infrastructure/main/docs/policies/security-policy.md`.

## Disclosure

We acknowledge reports within 3 business days. Remediation SLAs depend on CVSS:

- Critical (9.0+): 7 days
- High (7.0-8.9): 30 days
- Medium (4.0-6.9): 90 days
- Low (<4.0): Best effort

See the [full disclosure policy](https://platform.helixstax.net/platform/infrastructure/main/-/blob/main/docs/policies/vulnerability-disclosure.md).
```

### `.gitignore`

Each scaffold ships with a language-appropriate `.gitignore` derived from `github/gitignore` templates, plus cross-scaffold additions:

```
# Always
.env
.env.*
!.env.example
.DS_Store
Thumbs.db
*.log

# IDE
.vscode/settings.json
.idea/
*.swp
```

### `.gitattributes`

```
# Normalize line endings
* text=auto eol=lf

# Binary files — language-specific scaffolds add more
*.png binary
*.jpg binary
*.pdf binary
```

### CHANGELOG.md

Follows [Keep a Changelog](https://keepachangelog.com/) v1.1.0.

```markdown
# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
### Changed
### Deprecated
### Removed
### Fixed
### Security

## [0.1.0] - {{DATE}}

### Added
- Initial scaffold from `platform/templates/{{SCAFFOLD_NAME}}`.
```

---

## Group-Level CI Template Contract

Everything below lives in `platform/tooling/gitlab-ci-templates`. Each scaffold's `.gitlab-ci.yml` includes ONE file from this repo (`app-service.yml`, `cloudflare-worker.yml`, `infrastructure.yml`, `static-site.yml`, `client-deliverable.yml`, `mcp-server.yml`, `agent-ecosystem.yml`, `content-repo.yml`).

### Shared stages (all includes compose these)

| Stage | Job | Applies to | Tool |
|-------|-----|-----------|------|
| `.lint` | `lint` | All with source code | eslint (JS/TS), ruff (Python), yamllint, markdownlint, ansible-lint |
| `.test` | `test` | All with `tests/` | vitest / pytest / go test / molecule |
| `.security:sast` | `sast` | All | GitLab SAST (semgrep) |
| `.security:secrets` | `secret_detection` | All | GitLab Secret Detection (gitleaks) |
| `.security:dep-scan` | `dependency_scanning` | All with lockfile | Gemnasium + Trivy FS |
| `.security:container-scan` | `container_scanning` | Repos with `Dockerfile` | Trivy image |
| `.build` | `build` | If `BUILD_ENABLED: "true"` | Language-specific; for containers, Kaniko to Harbor |
| `.publish` | `publish` | On tags only | Push to Harbor / CF Pages / GitLab Package Registry |
| `.deploy` | `deploy` | If `DEPLOY_ENABLED: "true"` | ArgoCD image-updater (bump tag in manifest) OR Wrangler deploy OR CF Pages deploy |

### Variables leaf repos can set

```yaml
# In leaf .gitlab-ci.yml
variables:
  BUILD_ENABLED: "true"            # Turn on the build stage
  DEPLOY_ENABLED: "true"           # Turn on the deploy stage
  PUBLISH_NPM: "false"             # For MCP servers that might publish
  ARGOCD_APP: "helix-n8n"          # ArgoCD application name for deploy
  HARBOR_PATH: "registry.helixstax.net/platform/tooling/helix-n8n"
  CF_PAGES_PROJECT: "helixstax-com"
  WRANGLER_ENV: "production"
  DEPLOY_TARGET: "k3s"             # or "cf-pages", "cf-workers", "vercel"
```

### What leaf repos CANNOT do

- Define their own `stages:` list (use what the include provides)
- Override the `image` on shared jobs (force the platform-approved base images)
- Skip security stages (`.security:*` stages have `allow_failure: false` at the group level; leaf cannot override)

---

## Retrofit Playbook

When retrofitting an existing repo:

1. Identify its target scaffold from the catalog above.
2. Read the file tree for that scaffold. List dirs/files the repo is missing.
3. Add missing dirs as empty (with `.gitkeep` if the dir must exist but be empty), missing baseline files from the templates above.
4. Replace the existing `.gitlab-ci.yml` with the scaffold's thin include version. Migrate any custom stages into the group-level template if they're generally useful; drop them if they're redundant with group-level stages.
5. Open an MR titled `retrofit: align {repo} with {scaffold}`. Keep the MR focused — baseline files + missing dirs + CI rewire. Do NOT move existing code around in the same MR.
6. Merge. Verify the first pipeline passes all mandatory stages (SAST, secret-scan, dep-scan).

**Do NOT** in a retrofit MR:
- Rename existing files
- Restructure `src/` internals
- Rewrite the CI pipeline from scratch
- Change the license unless explicitly approved

Small diffs merge. Big refactors rot in review.

---

## Footer

| Field | Value |
|-------|-------|
| **Authors** | Wakeem Williams, Cass Whitfield |
| **Companion to** | [ADR-027](../adr/ADR-027-project-scaffolding-per-type.md) |
| **Last Reviewed** | 2026-04-19 |
| **Classification** | Internal |
| **Version** | 1.0 |
