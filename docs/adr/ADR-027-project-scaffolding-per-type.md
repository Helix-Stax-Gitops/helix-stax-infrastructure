---
template: adr
category: engineering
task_type: adr
clickup_list: "07 Product & Strategy"
auto_tags: ["adr", "architecture", "decision", "gitlab", "repo-structure", "scaffolding", "templates"]
classification: internal
compliance_frameworks: ["ISO 27001", "SOC 2", "NIST 800-171"]
review_cycle: per-use
author: "Wakeem Williams"
version: 1.0
---

# ADR-027: Per-Repo Project Scaffolding by Project Type

## TLDR

Adopt seven canonical per-repo scaffolds — one per project type — that live in `platform/templates/` as GitLab project templates. Every new repo clones from the scaffold matching its type; every existing repo retrofits toward it on a light-diff basis (add missing dirs and baseline files, do not restructure what already works). Scaffolds are opinionated — each type picks ONE directory layout, ONE license, ONE CI template include, ONE build tool, so two repos of the same type look identical at a glance.

**Status**: Accepted

**Decision date**: 2026-04-19

**Related**: ADR-026 (GitLab group hierarchy), ADR-021 (GitLab CI + ArgoCD), ADR-015 (Devtron → GitLab), ADR-018 (standalone ArgoCD)

---

## Context

ADR-026 locked the GitLab **group tree** (where repos live) and the mandatory **baseline files** every repo ships with (README, LICENSE, CODEOWNERS, SECURITY.md, `.gitlab-ci.yml`, `.gitignore`). What it did NOT specify is the **internal shape** of each repo: where source code goes, where Helm charts go, where in-repo docs go, where n8n workflow exports go, where CI overrides go.

The Wave D import dropped nine repos into the tree, each with a different legacy shape:
- `platform/infrastructure/main` has `ansible/`, `helm/`, `opentofu/`, `k8s/`, `scripts/`, `docs/`, `backup/` at root — deep, mature, already good.
- `platform/tooling/devtron-mcp-server` has `src/`, `dist/`, `package.json`, `tsconfig.json`, `README.md` — TypeScript-flat, no `tests/`, no `docs/`, no `charts/`.
- `platform/tooling/helix-n8n` is just a Dockerfile + a `k8s/` dir. No `charts/`, no `automations/` for workflow exports, no `docs/`.
- `helix-stax/website/helixstax-com` is a clean Astro layout (`src/pages/`, `src/components/`, `src/content/`, `public/`, `astro.config.mjs`).
- `helix-stax/gtm-materials/brandkit` is a pile of binary assets with no README taxonomy.

Wakeem's direct quote surfaced the problem: *"for example we have n8n — we should have additional folders for that: helm charts, automations, different projects inside of n8n. And we should do that for all the apps so they all look exactly the same."*

A second wave of ~8 more repos is coming. Without a canonical scaffold, each arrives in its own shape and the second-pass cleanup compounds. Worse, once ArgoCD ApplicationSets start pattern-matching on paths (`charts/*/values-{env}.yaml`, `manifests/overlays/{env}/`), shape drift between repos breaks deploys.

Three constraints shape the design:

1. **One operator today.** Scaffolds must not create busywork. A repo that only ever ships a single binary doesn't need eleven top-level dirs.
2. **GitOps + CI enforcement.** ADR-021 and ADR-026 mandate that ArgoCD and group-level CI templates pattern-match on paths. The scaffold IS the contract between a leaf repo and the platform's automation.
3. **Seven project types, not one-size-fits-all.** A Cloudflare Worker (edge, Wrangler-deployed) has nothing in common with an agent ecosystem repo (markdown + YAML + no runtime). Forcing both into one shape produces empty `charts/` dirs on one side and missing `workers/` dirs on the other.

---

## Options Considered

| Option | Description | Pros | Cons | Compliance Impact |
|--------|-------------|------|------|-------------------|
| **Option A**: One universal scaffold for all repo types | Single "mega-scaffold" with every possible directory (`src/`, `charts/`, `manifests/`, `workers/`, `automations/`, `docs/`, `tests/`, `ci/`, `deploy/`). Types delete what they don't need. | Dead-simple onboarding ("copy the scaffold"); cross-repo consistency at the extreme | Empty directories everywhere; false signal that every repo has Helm charts / Workers / automations; violates "each repo should obviously say what it is" | Minor — does not weaken controls |
| **Option B**: Seven per-type scaffolds living in `platform/templates/` | One scaffold per project type (app-service, worker, infra, website, client-deliverable, mcp-server, agent-config, content-repo). GitLab project-template dropdown shows the seven. | Each scaffold is shaped to its type; no empty dirs; picks one convention per type (kebab-case, `tests/` at root, `charts/` per service); two repos of the same type look identical | Eight scaffolds to maintain; drift between them possible if shared conventions aren't factored out | Improves A.14.2.1 (secure development) by making the SAST/dep-scan include path the default in every new repo |
| **Option C**: No scaffolds, just a style guide | Write a `docs/conventions/repo-shape.md` describing the expected shape. Each new repo set up manually against the guide. | Zero maintenance; maximum flexibility | Guide-as-law always drifts from reality; onboarding a collaborator requires reading a long doc; CI templates can't assume path shape | Weak — enforcement depends on reviewer diligence |
| **Option D**: Adopt an off-the-shelf scaffold (cookiecutter-foo, projen, nx generators) | Use a third-party scaffold generator aligned with one ecosystem (JS monorepo, Python, etc.). | Battle-tested conventions; active upstream | None of the generic tools know about Helix Stax conventions (Cloudflare Origin CA, Zitadel OIDC, ADR-026 license mapping, platform/tooling/gitlab-ci-templates include path). Every scaffold would need heavy post-hooks to align. | Neutral |

---

## Decision

Adopt **Option B**: seven per-type scaffolds, one per project type identified in ADR-026's group tree. Each scaffold lives in `platform/templates/` as a GitLab **project template** (not a plain repo — project templates appear in the "Create new project > From template" dropdown and bake in the baseline files on first `git init`).

### The seven scaffolds

| Scaffold | For Group(s) | One-line shape |
|----------|--------------|----------------|
| `app-service-starter` | `platform/tooling/*`, `products/*`, in-cluster services | Runs in K3s. Has `src/`, `tests/`, `charts/{name}/`, `docs/`, `Dockerfile`. Deploys via ArgoCD. |
| `cloudflare-worker-starter` | `platform/tooling/*` (edge services) | Wrangler-managed. Has `src/`, `tests/`, `wrangler.jsonc`, NO `charts/` (CF edge, not K3s). |
| `infrastructure-starter` | `platform/infrastructure/*` | OpenTofu + Ansible + Helm values. Has `opentofu/`, `ansible/`, `helm/`, `k8s/`, `scripts/`, `docs/runbooks/`. |
| `website-starter` | `helix-stax/website/`, `clients/{name}/website/` | Astro. Has `src/pages/`, `src/components/`, `src/content/`, `public/`, `astro.config.mjs`. Deploys to CF Pages. |
| `client-deliverable-starter` | `clients/{name}/{app-name}/` | Next.js web app, includes client-specific branding stub, contracts dir pointer, client ops stub. |
| `mcp-server-starter` | `platform/tooling/*` MCP servers | TypeScript flat. Has `src/`, `tests/`, `package.json`, Dockerfile optional. Apache-2.0 license (may open-source). |
| `agent-config-starter` | `agents/ecosystem/*`, `agents/automations/*` | Markdown + YAML + workflow JSON. Has `agents/`, `skills/`, `n8n-workflows/`, `docs/`. No build step. |
| `content-repo-starter` | `helix-stax/gtm-materials/*`, `helix-stax/ctga-framework/*` | Mostly markdown + media. Has `content/`, `assets/`, `docs/`. README is the navigation index. |

(Eight scaffolds total — the "content-repo" shape is listed separately because its defaults are different enough from `agent-config-starter` to justify its own template. The user requested "the apps all look exactly the same" for deployable things; content repos are not deployables and the looser shape is intentional.)

### Cross-scaffold mandatory conventions

These apply to **every** scaffold, regardless of type:

| Concern | Rule |
|---------|------|
| **Filenames, directory names** | `kebab-case`. Never `CamelCase`, `snake_case`, or space-separated. GitLab lowercases group slugs; matching at the repo level keeps URLs predictable. |
| **Test location** | `tests/` at repo root. Never `test/` (singular), never nested under `src/` (Jest/Vitest/pytest all support root `tests/` out of the box). |
| **Doc location** | `docs/` at repo root. In-repo docs only — things specific to this repo. Platform-wide docs live in `platform/infrastructure/main/docs/`. |
| **Environment config** | `.env.example` with every variable documented and empty values. Real `.env` is `.gitignore`d. No exceptions. |
| **Secrets** | Never in repo. Readme documents the OpenBao path or Cloudflare Secrets Store key name that the app pulls from at runtime. |
| **Multi-app monorepo** | Each app lives at `apps/{name}/` with the full sub-shape of its scaffold. `charts/` and `ci/` at root apply globally. |
| **In-repo ADRs** | If a decision is scoped to one repo only, `docs/adr/NNN-{slug}.md` inside the repo. Cross-repo decisions always live in `platform/infrastructure/main/docs/adr/`. |
| **CHANGELOG.md** | Required for anything shippable (products, client deliverables, MCP servers, apps). Optional for experiments, archive, content repos. |
| **`.gitlab-ci.yml`** | Thin — `include:` only. The group-level CI template (in `platform/tooling/gitlab-ci-templates`) owns all stages. Leaf `.gitlab-ci.yml` adds stage-specific overrides (environment name, deploy target), never raw pipeline logic. |
| **Per-scaffold `.gitignore`** | Language + tool-appropriate. Always includes `.env`, `node_modules/`, `dist/`, `.venv/`, `__pycache__/`, `.tofu.lock`, `.terraform/`. |
| **Charts naming** | If a repo has a Helm chart, it lives at `charts/{repo-name}/` (chart dir matches repo name). If multi-chart, `charts/{service-name}/` per chart. Never `helm/`, never `chart/` (singular). This matches ADR-021's ArgoCD ApplicationSet glob. |

### License mapping (from ADR-026, restated here for scaffold defaults)

| Scaffold | Default LICENSE |
|----------|----------------|
| `app-service-starter` | Proprietary (internal service or product) |
| `cloudflare-worker-starter` | Proprietary |
| `infrastructure-starter` | Proprietary (reveals internal topology) |
| `website-starter` | Proprietary (contains brand assets) |
| `client-deliverable-starter` | Proprietary (work-for-hire — client IP) |
| `mcp-server-starter` | Apache-2.0 (MCP servers may open-source per ADR-026) |
| `agent-config-starter` | Proprietary (contains strategy, prompts) |
| `content-repo-starter` | Proprietary (brand IP) |

Scaffold creator can override per-repo if needed. `mcp-server-starter` defaults to Apache-2.0 because that class of artifact has the highest probability of open-sourcing.

### Group-level CI template contract

ADR-026 specified `platform/tooling/gitlab-ci-templates` as the single source of CI logic. This ADR locks what that template must provide:

| Stage | What it does | Applies to |
|-------|--------------|-----------|
| `lint` | Language-aware lint (eslint, ruff, prettier, yamllint, ansible-lint) | All repos with source code |
| `test` | Run `tests/` directory with language-appropriate runner | All repos with `tests/` |
| `sast` | GitLab Secure SAST (semgrep-backed) | All repos |
| `dep-scan` | Gemnasium / Trivy FS scan | All repos with a lockfile |
| `secret-scan` | Gitleaks / GitLab secret detection | All repos |
| `container-scan` | Trivy image scan | Repos with a `Dockerfile` |
| `build` | Build artifact (container image, bundle, static site) | Repos that declare `build: enabled` in their `.gitlab-ci.yml` include |
| `publish` | Push artifact to Harbor (images) / CF Pages (sites) / GitLab Package Registry (libs) | Repos with a signed tag |
| `deploy` | Trigger ArgoCD sync by bumping image tag in the target manifest | Repos that declare `deploy: enabled` |

Each scaffold's `.gitlab-ci.yml` includes only the stages it needs by setting `build: enabled`, `deploy: enabled`, etc. as variables. No stage is ever opt-out at the leaf level — the group template decides which stages are mandatory.

---

## Rationale

Option B wins because the project types are **genuinely different** and pretending they aren't (Option A) produces empty directories that actively mislead readers. A reader landing on `platform/tooling/secrets-vault/` and finding an empty `charts/` directory will waste time trying to figure out which Helm chart deploys the Worker — when the answer is "none, it's Wrangler." Empty folders are worse than missing ones.

Option A's "one mega-scaffold, delete what you don't need" flow breaks down in practice: contributors never delete the empty dirs, and within three months every repo has a dead `automations/` or `charts/` dir that was never used. Option A is theoretically elegant and practically messy.

Option C (style guide only) is what we have now. It produces the current divergence. The style guide exists — `helix-stax-infrastructure/CLAUDE.md` has nine scattered rules about where things go — but it's never complete, and enforcing it on MR review is exactly the kind of manual gate GitOps is supposed to eliminate.

Option D (off-the-shelf scaffolds) was tempting for the `app-service-starter` (projen is solid), but would drag every Helix-Stax-specific convention (Origin CA cert paths, Zitadel OIDC clients, Cloudflare Tunnel ingress patterns, platform-scoped CI template includes) into a bespoke projen project that looks a lot like Option B but with an extra layer of indirection. Write the scaffolds directly — they are small (tens of files, not hundreds) and rarely change.

The per-type approach lets each scaffold be **opinionated**: TypeScript MCP servers use Bun (not pnpm, not npm); Astro is the chosen static-site generator (not Next.js, not Hugo); Next.js is the chosen client-deliverable framework (not Astro, not Remix). Two MCP servers written a year apart look identical. Two client Next.js apps look identical. This is the property the user asked for.

The content of the scaffolds is not invented — it reflects existing tools' defaults (Astro scaffolds already use `src/pages/`; Wrangler already uses `wrangler.jsonc`; Helm already uses `charts/{name}/`). The value this ADR adds is:

1. Picking ONE of each (not "Astro OR Next.js — depends on vibes"),
2. Factoring out the cross-cutting conventions (`tests/`, `docs/`, `.env.example`) once, and
3. Wiring the CI template include at the scaffold layer so every new repo is scanning/linting/testing on day one.

---

## Consequences

### Positive

- Two repos of the same project type are visually identical — onboarding a new repo (or a new collaborator) becomes pattern-match instead of archaeology.
- Group-level CI templates can assume path shape (`charts/*/values-{env}.yaml`, `tests/`, `Dockerfile` at root) and fail fast when a repo deviates.
- ArgoCD ApplicationSets can glob over `platform/*/charts/**/values.yaml` and `clients/*/*/charts/**/values.yaml` confidently, because the shape is enforced.
- New project creation is a dropdown, not a conversation. `platform/templates/app-service-starter` in GitLab's "Create from template" wizard produces a conforming repo on first push.
- Retrofits are bounded — each existing repo has a known target shape, so the diff is small ("add `tests/`, `docs/`, `charts/{name}/`") rather than a rewrite.
- Licensing is baked in — a scaffold ships with the correct LICENSE file. No more "this Worker accidentally has an MIT license" incidents.

### Negative

- Eight scaffolds to maintain. When Astro 6 ships and its starter shape changes, `website-starter` needs a matching update, and Wakeem has to remember to do it. Mitigated by: scaffolds rarely change (Astro's layout has been stable since v3; Wrangler's hasn't changed since v2), and the group-level CI template absorbs most platform-wide changes without touching the scaffolds.
- Scaffolds are opinionated — contributors who strongly prefer pnpm over Bun, Hugo over Astro, etc. have to use the scaffold's pick or get explicit exception. This is the point (uniformity) but it will generate pushback on a given day.
- Client-deliverable scaffolds bake in Next.js as the default. If a client demands a Remix or SvelteKit app, that engagement does not use the scaffold and owns its own shape. Document this explicitly in the scaffold README so it's not misread as "Helix Stax only does Next.js."
- A scaffold update does NOT back-propagate to existing repos. Running `update-all-repos-to-latest-scaffold` is explicitly NOT a goal — it would produce huge drive-by MRs across the fleet. Instead, retrofits happen when a repo is touched for other reasons, or on a scheduled quarterly pass.

### Follow-on Work Required

| Action | Owner | Target |
|--------|-------|--------|
| Create `platform/templates/` group in GitLab (already exists per ADR-026) | Wakeem | Immediate |
| Author each scaffold as a GitLab project-template — eight total | Wakeem (or devops agent) | Next sprint |
| Factor group-level CI templates into `platform/tooling/gitlab-ci-templates` per the stage matrix above | Wakeem (or devops) | Next sprint |
| Retrofit `platform/tooling/helix-n8n` first (highest-drift repo, user-flagged) | devops-coder | Immediate |
| Retrofit `platform/tooling/devtron-mcp-server` to `mcp-server-starter` shape | backend-coder | Same sprint |
| Retrofit remaining Wave D imports per matrix below | mixed | Ongoing, opportunistic |
| Document scaffold usage in `docs/runbooks/new-repo-playbook.md` | scribe | Post scaffold authoring |

---

## Retrofit Matrix (Wave D imports)

Shape assessed against target scaffold. Priority: **HIGH** = must fix before ArgoCD wires up; **MEDIUM** = fix during next touch; **LOW** = nice to have.

| GitLab Path | Target Scaffold | Current shape | Diff needed | Priority |
|-------------|-----------------|---------------|-------------|----------|
| `platform/infrastructure/main` | `infrastructure-starter` | `ansible/`, `helm/`, `opentofu/`, `k8s/`, `scripts/`, `docs/`, `backup/` — already good | Add `.gitlab-ci.yml` include path + `tests/` for `molecule` Ansible tests (stub ok) | **LOW** — shape is already canonical; this becomes the scaffold |
| `platform/tooling/devtron-mcp-server` | `mcp-server-starter` | `src/`, `dist/`, `package.json`, `tsconfig.json`, `bun.lock`, `README.md` | Add `tests/`, `docs/`, `.env.example`, `Dockerfile`, `SECURITY.md`, `CODEOWNERS`, `CHANGELOG.md`, `.gitlab-ci.yml` include | **HIGH** — exposed via Claude Code; needs dep-scan and SAST ASAP |
| `platform/tooling/helix-n8n` | `app-service-starter` | `Dockerfile`, `k8s/` only | Add `charts/helix-n8n/`, `automations/` (for workflow JSON exports), `docs/`, `tests/` (container smoke), migrate `k8s/` contents into `charts/helix-n8n/` | **HIGH** — user-flagged as primary example of the problem |
| `helix-stax/website/helixstax-com` | `website-starter` | `src/pages/`, `src/components/`, `src/content/`, `src/layouts/`, `src/lib/`, `src/styles/`, `public/`, `astro.config.mjs`, `tsconfig.json` | Clean Astro shape. Add `tests/` (Playwright smoke), `docs/`, `CODEOWNERS`, `SECURITY.md`, thin `.gitlab-ci.yml` include | **MEDIUM** — shape is good; missing baseline files only |
| `helix-stax/gtm-materials/brandkit` | `content-repo-starter` | Flat asset dump, no README taxonomy | Add `content/`, `assets/logos/`, `assets/imagery/`, `docs/`, READMEs describing what's where and how to request changes | **MEDIUM** — visual pain more than operational risk |
| `archive/helix-platform-v3-arch` | (archive — frozen) | Legacy layout | No retrofit. Archive policy per ADR-026: read-only, CI disabled. | **N/A** |
| `archive/helix-stax-infra-v1` | (archive — frozen) | Legacy | No retrofit. | **N/A** |
| `archive/infrastructure-ansible` | (archive — frozen) | Standalone Ansible | No retrofit. | **N/A** |
| `archive/zoho-mail-migration` | (archive — frozen) | One-shot playbook | No retrofit. | **N/A** |

### Retrofits for not-yet-imported local repos (from ADR-026 manifest "NOT visible to PAT")

| Future GitLab Path | Target Scaffold | Retrofit notes |
|--------------------|-----------------|----------------|
| `agents/ecosystem` | `agent-config-starter` | Current shape (`agents/`, `skills/`, `n8n-workflows/`, `ecosystem.yaml`, `platforms/`) already matches scaffold target. Add baseline files. |
| `platform/tooling/secrets-vault` | `cloudflare-worker-starter` | Has `src/`, `wrangler.jsonc`, `package.json`, `bun.lock` — good. Add `tests/`, `docs/`, `.env.example`, `CODEOWNERS`, `SECURITY.md`. Remove ad-hoc `migrate_security_tasks.py` / `update_clickup_tasks.py` (move to `scripts/` or archive). |
| `platform/tooling/n8n-mcp-remote` | `mcp-server-starter` | Shape unknown until clone; assume flat TypeScript, same retrofit as `devtron-mcp-server`. |
| `clients/zena/lost-pet-app` | `client-deliverable-starter` | Current `clients/zena-pet-app/` has `contracts/`, `research/`, `README.md` only — no code yet. When code lands, use scaffold as starting shape. |
| `clients/dac-city/solar-campaign` | `client-deliverable-starter` | Complex multi-app (scraper, sheets, chat-ui) — treat as monorepo: each app at `apps/{name}/` inside the client repo. |

---

## Compliance Mapping

| Framework | Control | How This ADR Satisfies It |
|-----------|---------|---------------------------|
| ISO 27001 | A.14.2.1 (Secure development policy) | Every scaffold's `.gitlab-ci.yml` baseline includes SAST + dep-scan + secret-scan from day one — no opt-in, no drift |
| ISO 27001 | A.14.2.8 (Security testing) | Scaffolds mandate `tests/` directory; group CI template runs it on every MR |
| SOC 2 | CC7.1 (System monitoring) | Uniform CI stages mean Grafana dashboards can aggregate pipeline metrics across all repos without per-repo normalization |
| SOC 2 | CC8.1 (Change management) | `.gitlab-ci.yml` include enforces the CI pipeline as code, reviewable in MRs, auditable in Git history |
| NIST 800-171 | 3.13.2 (Engineering principles for security) | Baked-in secret-scan, dep-scan, container-scan are engineering principles encoded in the scaffold, not optional checklist items |

---

## Affected Components

| Component | Impact |
|-----------|--------|
| GitLab CE | `platform/templates/` populated with 8 project templates; appears in project creation wizard |
| GitLab CI | `platform/tooling/gitlab-ci-templates` gains the stage matrix defined above |
| ArgoCD | ApplicationSet globs can safely assume `charts/*/values-{env}.yaml` shape in `platform/` and `clients/` |
| Harbor | Image tag format consistent across repos: `{full-gitlab-path}:{semver-tag}` |
| Existing Wave D repos | Retrofitted per matrix above |
| New-repo workflow | `gitlab-cli` / web UI creation uses `From Template`; scaffold baseline files applied automatically |

---

## Definition of Done

- [x] All [REQUIRED] fields are filled
- [x] At least 2 options evaluated with trade-offs documented
- [x] Consequences include both positive and negative impacts
- [x] Follow-on work has been ticketed (pending ClickUp task creation)
- [x] Reviewed by system architect
- [ ] Scaffolds authored in `platform/templates/` — tracked as follow-on
- [ ] Group CI template authored in `platform/tooling/gitlab-ci-templates` — tracked as follow-on
- [ ] `helix-n8n` retrofit completed (user's primary example) — tracked as follow-on

---

## Open Questions (User Decision Needed)

1. **MCP server build tool**: Bun is used today (`devtron-mcp-server` has `bun.lock`). Lock this as the MCP-server standard, or leave it pnpm/Bun-optional?  **Recommendation**: lock Bun. Faster installs, already in use, matches Helix Stax n8n-as-code conventions.
2. **Client-deliverable framework**: Next.js or Astro as the default for `client-deliverable-starter`? Zena's lost-pet app will likely be Next.js (app-like). But client marketing sites are usually better served by Astro. **Recommendation**: two sub-flavors — `client-deliverable-app` (Next.js, for app-like deliverables) and `client-deliverable-site` (Astro, for marketing/content sites). Adds one scaffold but eliminates guesswork.
3. **`.gitlab-ci.yml` include path on creation**: Hard-code the include to `project: "platform/tooling/gitlab-ci-templates"`, `ref: main`, or always pin to a tag (`ref: v1`)? Tags pin the pipeline and survive upstream template changes; `main` gives automatic propagation. **Recommendation**: `ref: main` for `platform/` group, `ref: v{N}` (pinned) for `clients/` group. Clients should never get unexpected pipeline changes.

---

## Footer

| Field | Value |
|-------|-------|
| **Author** | Wakeem Williams |
| **Co-Author** | Cass Whitfield (System Architect) |
| **Date** | 2026-04-19 |
| **Last Reviewed** | 2026-04-19 |
| **Classification** | Internal |
| **Version** | 1.0 |
