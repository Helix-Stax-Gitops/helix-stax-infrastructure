---
template: adr
category: engineering
task_type: adr
clickup_list: "07 Product & Strategy"
auto_tags: ["adr", "architecture", "decision", "gitlab", "repo-structure", "rbac", "multi-tenant"]
classification: internal
compliance_frameworks: ["ISO 27001", "SOC 2", "NIST 800-171", "HIPAA"]
review_cycle: per-use
author: "Wakeem Williams"
version: 1.0
---

# ADR-026: GitLab CE Group Hierarchy and Repo Standards

## TLDR

Adopt a five-top-level-group tree on self-hosted GitLab CE — `platform/`, `agents/`, `business/`, `clients/`, `products/` — with an `experiments/` incubator and `archive/` graveyard alongside. Per-client subgroups give hard visibility + RBAC isolation; HIPAA clients stay in their own subgroup today and are only split to a separate instance when a BAA explicitly requires physical isolation. Every repo gets a mandatory baseline (README, LICENSE, CODEOWNERS, .gitignore, `.gitlab-ci.yml` include, SECURITY.md). Lock the tree before Wave D GitHub import so repos land correctly on import, not after.

**Status**: Accepted (pending user confirmation of three open questions)

**Decision date**: 2026-04-19

**Related**: ADR-015 (Devtron → GitLab CE), ADR-021 (GitLab CI + ArgoCD), ADR-018 (standalone ArgoCD), ADR-022 (Cloudflare Tunnel)

---

## Context

Helix Stax is completing Wave D of the platform rebuild: GitHub repo import into self-hosted GitLab CE at `platform.helixstax.net`. Before the import runs, the GitLab group/subgroup hierarchy, naming conventions, and repo-level standards need to be locked so that repositories land in the correct location on first import rather than being flat-dumped under a single top-level group and re-shuffled later. Re-shuffling repositories in GitLab is possible but destructive to CI history, webhooks, container registry paths, package registry paths, and cross-repo issue links.

The organization has several characteristics that shape the design:

- **Solo operator today, 1-2 collaborators tomorrow.** The hierarchy must work for one-person ops (don't over-engineer) but scale cleanly when the first collaborator joins (RBAC must be legible).
- **Mixed workload types.** Internal infrastructure (K3s, OpenTofu, Ansible, Helm), shared tooling (Cloudflare Workers, MCP servers, n8n workflows), agent configs, business/legal/GTM materials, client delivery repos, and future shippable products all live alongside each other.
- **ClickUp workspace already uses a two-space model.** `01 Platform` for internal work and `02 Delivery` for per-client folders. The GitLab hierarchy should mirror this mental model so operators don't have to context-switch between two different taxonomies.
- **HIPAA is on the roadmap.** The first HIPAA-scoped engagement could arrive within a quarter. Hard isolation between clients is a known requirement and the tree must anticipate it without forcing a migration when the client arrives.
- **ADR-021 mandates GitOps.** Every deploy is traceable to a Git commit; ArgoCD is the only path to the cluster. This means the repo tree is not just code storage — it is the source-of-truth layout that ArgoCD ApplicationSets and GitLab CI/CD templates will pattern-match against. Bad structure here creates bad deploys forever.

---

## Options Considered

| Option | Description | Pros | Cons | Compliance Impact |
|--------|-------------|------|------|-------------------|
| **Option A**: Five top-level groups + incubator + archive | `platform/`, `agents/`, `business/`, `clients/`, `products/` as top-level; `experiments/` as incubator; `archive/` as graveyard. Per-client subgroup under `clients/`. | Mirrors ClickUp Platform/Delivery split; clear graduation path (experiments → products or clients); subgroup-level RBAC hides other clients; GitLab group templates work across the whole `clients/` tree | Seven top-level groups feels wide; subgroups may be mistaken for projects by newcomers | Subgroup isolation satisfies NIST 800-171 3.1.3 (information flow control) and HIPAA minimum-necessary principle for all but shared-tenant risk |
| **Option B**: Flat per-client top-level groups | No `clients/` parent. Each client becomes its own top-level group: `client-zena/`, `client-dac-city/`. | Cleanest possible RBAC — client group is isolated by default; no inherited permissions from a `clients/` parent | Hundreds of top-level groups at scale; harder to apply shared CI templates across all clients; search UX degrades; internal "is this a client or our own stuff" becomes ambiguous | Same isolation as Option A in practice — both rely on group-level invitations |
| **Option C**: Two top-level groups only (internal vs delivery) | Mirror ClickUp exactly: `internal/` and `delivery/` with everything nested below. | Absolute minimum cognitive overhead; maps 1:1 to ClickUp spaces | Too deep — `internal/platform/infrastructure/helm/zitadel` is 5 levels. GitLab container registry and package paths get unwieldy. CODEOWNERS inheritance becomes hard to reason about. | Same isolation as A; worse operability |
| **Option D**: Separate GitLab instance per HIPAA client from day one | Run a second GitLab CE instance specifically for HIPAA-scoped client work, isolated at the OS and network layer. | Strongest possible isolation; BAA-friendly by construction | Doubles operational load (patches, backups, upgrades, OIDC clients); no HIPAA client yet to justify the cost; creates the wrong default — pushes toward "instance-per-client" which doesn't scale | Exceeds HIPAA baseline for non-PHI clients; correct solution only once a real BAA forces it |

---

## Decision

Adopt **Option A** with these specifics:

### Top-level group tree

**Structural principle**: No single `helix-stax/` wrapper group at the root. The whole GitLab instance IS Helix Stax — wrapping everything under a `helix-stax/` parent would be redundant and produce awkward paths like `helix-stax/helix-stax-infrastructure`. Instead, each of the following is its own top-level group, peers of one another:

```
(GitLab instance — platform.helixstax.net)

helix-stax/                     (THE COMPANY — CTGA, GTM, legal, website, internal apps, outreach)
├── website/                    (helixstax.com code — private repo, deploys to CF Pages)
├── ctga-framework/             (capability library, scoring methodology)
├── gtm-materials/              (brand, marketing, sales collateral)
├── legal-policies/             (templates, policies — NOT actual signed contracts)
├── internal-apps/              (any app Helix Stax uses for itself — timesheets, etc.)
└── outreach/                   (Helix Stax's own lead-gen pipelines — NOT paying clients)
    └── hampton-roads/          (CTGA / consulting lead-gen — VA businesses with weak web presence,
                                targeted for tech audit + service pitches)

platform/                       (shared infra that touches every project)
├── infrastructure/             (OpenTofu, Ansible, Helm values, cluster manifests)
├── tooling/                    (shared libs, Cloudflare Workers, MCP servers, gitlab-ci-templates)
├── templates/                  (new-project scaffolding: client, product, experiment starters)
├── compliance/                 (UCM evidence artifacts — SOC2/HIPAA/CMMC/NIST)
└── runbooks/                   (ops docs that are repo-shaped, not wiki-shaped)

agents/                         (agent ecosystem — first-class product line, standalone)
├── ecosystem/                  (agent configs, skills, prompts)
├── automations/                (n8n workflows, automation scripts)
└── sales-scripts/              (Dak City, client cold outreach copy)

clients/                        (PAYING client engagements only — NOT Helix Stax's own lead-gen)
                                (ZERO membership on this parent group — isolation guarantee)
├── zena/                       (UK — Zena Sheldon, lost-pet app; UK GDPR applies)
│   ├── lost-pet-app/
│   ├── website/                (client website, if engagement includes one)
│   ├── contracts/              (signed PDFs — Wakeem only)
│   └── ops/                    (client-specific runbooks, comms templates)
├── dac-city/                   (AZ — solar campaign client; cold-call scripts belong here)
│   ├── solar-campaign/
│   ├── contracts/
│   └── ops/
└── {next-client}/
    └── ...

# DISTINCTION: clients/ vs helix-stax/outreach/
# - clients/ = signed-contract, revenue-generating engagements. One client per subgroup.
# - helix-stax/outreach/ = Helix Stax's own marketing/lead-gen work, targeting markets
#   (Hampton Roads, Dac City) to find FUTURE clients. No external user has access.

products/                       (productized, multi-tenant offerings)
├── radar/
└── blockchain-ehr/

public/                         (open-source releases — world-readable by definition)
└── (empty initially — populated when Helix Stax opens a tool)

experiments/                    (research, spikes, throwaway work — pre-graduation)
└── ...

archive/                        (retired repos — read-only, CI disabled, 7-year retention)
└── ...
```

**Nine top-level groups.** GitLab handles 10-15 cleanly. More than that and the instance-list navigation becomes noise; fewer and categories start overloading.

### Client websites — pattern (common consulting deliverable)

When a client engagement includes a website (Zena's lost-pet app, a marketing site, a portal):

- **Lives inside** `clients/{client-slug}/website/` (or `clients/{client-slug}/{app-name}/` if the website IS the product — e.g., Zena's lost-pet app is a Next.js web app, so it's just `clients/zena/lost-pet-app/`)
- **Deploys to** client-owned domain via per-client CF Pages project or custom deploy target
- **Visibility**: private; client invited as Reporter or Developer on the specific repo
- **CI/CD**: uses group-level template from `platform/tooling/gitlab-ci-templates` with client-specific overrides (domain, deploy target)
- **Distinct from** `helix-stax/website/` (our own helixstax.com) — different ownership, different CI pipeline, different deploy target

This pattern scales: a client with multiple deliverables (website + API + mobile app) gets three subgroup children, all inheriting the same Reporter/Developer access rules.

### Per-client isolation model

- Each client gets `clients/{client-slug}/` as a **subgroup**, not a flat top-level group.
- Top-level `clients/` group has **no members except Wakeem** (Owner). No inherited client-team access leaks between subgroups.
- Each `clients/{client-slug}/` subgroup is **Private visibility**. Client-side users are invited directly to their subgroup with `Developer` or `Reporter` role depending on whether they commit or just review.
- For HIPAA clients: stay in the same instance inside their own subgroup. Only split to a separate GitLab instance when (a) a signed BAA explicitly requires physical isolation, or (b) the client demands SOC 2 Type II evidence that can't be produced for a shared instance. Document this explicitly so the next HIPAA client doesn't auto-trigger a costly migration.
- Graduation path: `experiments/{thing}` → either `clients/{client}/{thing}` (if client-owned) or `products/{thing}` (if Helix Stax owned and multi-tenant).

### Per-repo baseline (mandatory for every new repo)

Every repo — no matter which group — ships with:

| File | Purpose | Enforcement |
|------|---------|-------------|
| `README.md` | Overview, quickstart, links to ClickUp list, ops contact | Push rule: fail MR if missing |
| `LICENSE` | `MIT` for shareable libs, `Proprietary` for client work and products, `Apache-2.0` for MCP servers/tools we might open-source | Repo-create wizard selects |
| `CODEOWNERS` | At minimum `* @wakeem` — required-reviewer at group level | Branch protection rule enforces |
| `.gitignore` | Language + project type defaults | Repo template |
| `SECURITY.md` | Links to platform security policy in `business/legal/`; vulnerability disclosure email | Repo template |
| `.gitlab-ci.yml` | `include:` the group-level CI template; no raw pipeline definitions in leaf repos | Group CI/CD config enforces |
| `CHANGELOG.md` | Optional for experiments; required for products and client deliverables | PR review checklist |

**CI template enforcement**: Use GitLab **Group-level CI/CD configuration** (`ci_config_path` set at `platform/` group level pointing to a `platform/tooling/gitlab-ci-templates` repo). Leaf `.gitlab-ci.yml` files only contain `include:` directives + stage-specific overrides. This centralizes SAST, dependency scanning, and image signing across all 50+ repos without per-repo drift.

### Branching strategy

- **Trunk-based for platform + tooling**: short-lived feature branches off `main`, squash-merge back. No long-lived `develop` branch.
- **GitFlow for products with cut releases**: `main` = stable, `develop` = active, `release/*` for cut releases. Only `products/*` uses this.
- **Per-client varies**: default to trunk-based. If a client's engineering team requires GitFlow, their subgroup overrides the default.
- **Environments via ArgoCD + GitLab environments**: deploy targets are modeled as GitLab environments (`dev`, `staging`, `prod`) and ArgoCD applications, not as separate long-lived branches. This is ADR-021's already-accepted model — just reaffirming it here.
- **Branch protection defaults** (inherited from group level):
  - `main`: Maintainers push directly (break-glass only); Developers merge via MR with 1 approval; force-push disabled; delete-on-merge enabled.
  - `release/*`: Maintainers only.
  - All other branches: Developers can push and rebase freely.
- **Tag-based releases**: semver tags (`v1.2.3`) trigger the release CI job. Tags are immutable and require Maintainer role to create.

### Access patterns (RBAC)

| Actor | `helix-stax/` | `platform/` | `agents/` | `clients/<theirs>` | `clients/<others>` | `products/` | `public/` | `experiments/` |
|-------|---------------|-------------|-----------|--------------------|--------------------|-------------|-----------|----------------|
| Wakeem | Owner | Owner | Owner | Owner | Owner | Owner | Owner | Owner |
| Helix Stax engineer | Maintainer | Maintainer | Maintainer | Maintainer | No access | Maintainer | Maintainer | Developer |
| Helix Stax business contributor | Developer | Reporter | No access | No access | No access | Reporter | Reporter | No access |
| Contractor (engagement-scoped) | No access | No access | No access | Developer on assigned client only | No access | No access | No access | No access |
| Client user (code reviewer) | No access | No access | No access | Reporter on their subgroup only | No access | No access | No access | No access |
| Client user (dev contributor) | No access | No access | No access | Developer on their subgroup only | No access | No access | No access | No access |
| External contributor to open-source | No access | No access | No access | No access | No access | No access | Developer (via MR) | No access |
| CI service token | `Project Access Token` (Maintainer, scoped to one project) | same | same | same | — | same | same | same |

- **No shared service accounts.** Every CI integration uses project-scoped or group-scoped access tokens, never personal PATs.
- **Group-level service tokens** (`platform/` group) only for the rare pipeline that genuinely needs cross-project reach — e.g., the manifest-update job that writes to `platform/infrastructure/` from a build pipeline in any group.

### Naming conventions

- **Kebab-case everywhere**: `lost-pet-app`, not `LostPetApp` or `lost_pet_app`. GitLab lowercases group slugs on creation; matching this avoids surprise on URL paths.
- **No type prefixes on repo names.** The group hierarchy already tells you the type — a repo in `platform/infrastructure/` is infrastructure, a repo in `products/` is a product. Prefixes like `svc-`, `lib-`, `app-` are redundant noise.
- **Client repos use nested naming, not compounded**: `clients/zena/lost-pet-app`, not `clients/zena-lost-pet-app`. The subgroup provides the namespace.
- **Exception — shared libraries published as packages**: these use the compound name (`helix-stax-ui`, `helix-stax-cli`) because their published name is their user-visible identity. These live in `platform/tooling/`.

### Integration with other systems

| GitLab Group | Maps To |
|--------------|---------|
| `helix-stax/` | ClickUp `01 Platform` → folders `01 Business Operations`, `07 Product & Strategy` (website + CTGA + GTM + legal) |
| `platform/` | ClickUp `01 Platform` → folders `02 Platform Engineering`, `06 Process Library` |
| `agents/` | ClickUp `01 Platform` → folder `07 Product & Strategy` (for agent ecosystem work) |
| `clients/{name}/` | ClickUp `02 Delivery` → folder `{Client Name}` |
| `products/` | ClickUp `01 Platform` → folder `07 Product & Strategy` (product roadmap sublist) |
| `public/` | No ClickUp mapping — open-source work, tracked via GitHub-style issues on the repo itself |
| `experiments/` | ClickUp `01 Platform` → folder `07 Product & Strategy` (research sublist) |
| `archive/` | No ClickUp mapping — archived ClickUp tasks link to archived repos via task custom field |

**Cloudflare Access mapping**: Each `clients/{slug}/` subgroup corresponds to a Cloudflare Access application at `{slug}.helixstax.net/*` with identity provider set to Zitadel, filtering on a Zitadel group membership (`client-{slug}`). This is the same access gating pattern documented in ADR-022 for Cloudflare Tunnel routes.

**Internal naming alignment**: GitLab slugs use the same naming as Helix Stax internal conventions — `stax-*` for agent-related repos (matches CLAUDE.md), `helix-stax-*` for public-facing libraries, plain names for internal infra (matches existing `helix-stax-infrastructure` repo).

### Archive policy

- Move to `archive/{original-group-path}-{repo-name}` when a repo has had no commits for 12 months AND is not referenced by any ArgoCD Application or active CI pipeline.
- On archive: disable CI/CD, disable container registry cleanup policies (freeze images), set repo to read-only via GitLab's archive flag, add `ARCHIVED-{date}` prefix to README.
- Keep archived repos indefinitely. Storage is cheap; legal-hold and audit-evidence scenarios are common enough that deletion is almost never the right answer.
- Never archive a client repo while the client relationship is active — archive only after engagement-end + 7-year retention window for HIPAA/SOC 2 evidence (per current compliance posture).

---

## Rationale

Option A wins because it is the only option that satisfies three simultaneous requirements: **mirrors ClickUp** (so operators work in one mental model), **provides hard client isolation** (so the first HIPAA engagement doesn't force a migration), and **keeps the tree shallow enough** that GitLab's CI template inheritance, container registry paths, and container image pull URLs remain legible.

Option B's flat-per-client layout looked attractive for RBAC cleanliness but collapses under the reality that we will regularly need to apply shared CI/CD templates, shared container scanning policies, and shared image signing across all client work. Having a parent `clients/` group makes that a single configuration change; hundreds of top-level groups would require N-fold replication.

Option C's two-group model is cleaner but too deep — five levels of nesting for `internal/platform/infrastructure/helm/zitadel` produces ugly container registry paths (`registry.helixstax.net/internal/platform/infrastructure/helm/zitadel:v1`) and makes CODEOWNERS inheritance hard to reason about.

Option D (separate instance for HIPAA) is the right answer **eventually**, but building it today sets the wrong default. We don't have a HIPAA client yet; when one arrives, a separate GitLab CE instance on forge or a dedicated VPS is a known and well-understood migration. Paying that operational cost now — before the revenue exists to justify it — burns runway on a future hypothetical.

The mandatory per-repo baseline and group-level CI templates are the highest-leverage decisions in this ADR. They turn "did this repo do dependency scanning?" from a question into an invariant. A repo that doesn't `include:` the group template fails its first pipeline run; SAST, container scanning, and secret detection are applied uniformly across 50 repos without per-repo maintenance.

---

## Consequences

### Positive

- Wave D GitHub import can proceed with a pre-built target tree. Repos land correctly on first import; no post-import reshuffling.
- Client isolation is enforced at the GitLab subgroup level (invitation-only, no inheritance from `clients/` parent) — satisfies the minimum-necessary principle baseline without requiring separate instances per client.
- `platform/tooling/gitlab-ci-templates` becomes a single source of truth for SAST, dependency scanning, and image signing. A security policy update propagates across every repo on next pipeline run.
- Graduation path (`experiments/` → `products/` or `clients/`) is explicit, so operators have a clear place to dump a spike without polluting production repos.
- The `archive/` group gives a non-destructive retirement path — old CI history, old container images, and old issue threads remain queryable for audits.
- ClickUp ↔ GitLab mapping is 1:1 at the group level, so operators don't context-switch between two taxonomies.

### Negative

- Seven top-level groups (`platform`, `agents`, `business`, `clients`, `products`, `experiments`, `archive`) is on the wide side. New collaborators will need a one-page "where does this go?" cheat sheet.
- Group-level CI template enforcement means every pipeline run depends on `platform/tooling/gitlab-ci-templates` being available. A bad commit to the templates repo can break every pipeline in the organization until reverted. Mitigation: branch-protection on the templates repo requires two approvals and a green CI run before merge.
- Container image paths become verbose: `registry.helixstax.net/clients/zena/lost-pet-app/api:v1.2.3`. Manageable but worth acknowledging.
- Moving a repo from one group to another (e.g., `experiments/` → `products/`) breaks its container registry path. Solve by disallowing in-place graduation — always create a fresh repo under the target group and do a final push of the history.
- Top-level `clients/` group still technically exists — if Wakeem accidentally grants a user access at that level, they see every client subgroup. Mitigation: CI rule that alerts if anyone other than Wakeem holds a membership record on the `clients/` parent.

### Follow-on Work Required

| Action | Owner | Target Date | ClickUp Task |
|--------|-------|-------------|-------------|
| Create the seven top-level groups in GitLab CE | Wakeem | Before Wave D import | Platform Rebuild — Wave D |
| Create `platform/tooling/gitlab-ci-templates` repo with SAST, dependency scan, container scan templates | Wakeem | Before Wave D import | Platform Rebuild — Wave D |
| Set group-level CI config path on `platform/` group | Wakeem | Before Wave D import | Platform Rebuild — Wave D |
| Define repo template project (`platform/tooling/repo-template`) with baseline files | Wakeem | Before Wave D import | Platform Rebuild — Wave D |
| Map existing GitHub repos to target GitLab paths in an import manifest | preparer (Remy) | Before Wave D import | Platform Rebuild — Wave D |
| Configure Zitadel group `client-{slug}` claim for each existing client subgroup | Wakeem | Wave D+1 | Platform Rebuild — Wave D |
| Configure Cloudflare Access application bindings per client subgroup | Wakeem | Wave D+1 | CF Phase 5 |
| Write `docs/onboarding/repo-placement.md` cheat sheet | scribe (Quinn) | Post-Wave D | Process Library |
| Write runbook: "Archiving a repo" | scribe | Post-Wave D | Process Library |
| Write runbook: "Onboarding a new client into GitLab + Zitadel + Cloudflare Access" | scribe | First real new-client event | Process Library |

---

## Affected Components

| Component | Impact |
|-----------|--------|
| GitLab CE | All groups created per this ADR before import; group-level CI config activated |
| Wave D GitHub import | Import manifest maps each GitHub repo to its target GitLab path |
| ArgoCD | ApplicationSets pattern-match on `platform/infrastructure/` and `clients/*/` — tree shape must not change after ArgoCD picks it up |
| Zitadel | New groups `client-{slug}`, `helix-engineer`, `helix-business`, `contractor-{scope}` for RBAC mapping |
| Cloudflare Access | Per-client application bindings reference the corresponding Zitadel group and GitLab subgroup |
| Container registry | Image paths reflect the group tree — downstream pull commands embed the full path |
| ClickUp | Custom field `gitlab_group` added to ClickUp tasks so a task links to its canonical GitLab location |
| CODEOWNERS | Group-level CODEOWNERS in `platform/` applies as default to all subgroups unless overridden |

---

## Compliance Mapping

| Framework | Control ID | Requirement | How This ADR Satisfies It |
|-----------|-----------|-------------|---------------------------|
| ISO 27001 | A.9.2.1 | User registration and de-registration | Per-subgroup invitation model; contractor access is engagement-scoped and revoked on engagement-end |
| ISO 27001 | A.9.4.1 | Information access restriction | `clients/*` subgroups are Private visibility; client users see only their own subgroup |
| ISO 27001 | A.14.2.1 | Secure development policy | Group-level CI templates enforce SAST and dependency scanning on every MR across every repo |
| SOC 2 | CC6.1 | Logical access controls | Zitadel OIDC + GitLab subgroup membership enforces centralized identity with scoped access |
| SOC 2 | CC6.3 | Role-based access | Per-role matrix documented above; access is granted per-subgroup, not per-instance |
| NIST 800-171 | 3.1.3 | Information flow control | Top-level `clients/` group holds no members; per-client subgroups are isolated by default |
| NIST 800-171 | 3.1.5 | Least privilege | Default deny at subgroup level; access granted per engagement scope only |
| HIPAA | 164.308(a)(3)(ii)(B) | Workforce clearance | Per-client subgroup access requires explicit invitation; inherited access from parent is blocked |
| HIPAA | 164.312(a)(1) | Access control | Zitadel + GitLab OIDC enforces unique user identification for every access event |
| CIS Controls v8 | 5.2 | Use unique passwords / MFA | Zitadel enforces MFA on GitLab login; no local GitLab accounts |
| CIS Controls v8 | 6.1 | Establish access granting process | Documented RBAC matrix above provides the granting process |

---

## Open Questions — RESOLVED 2026-04-21

All three of the original open questions have been answered by the user:

1. **Group count**: **RESOLVED — nine top-level groups, `helix-stax/` is its own peer** (not a root wrapper). The GitLab instance IS Helix Stax; wrapping everything under a `helix-stax/` parent produces redundant paths (`helix-stax/helix-stax-infrastructure`). Top-level groups: `helix-stax/`, `platform/`, `agents/`, `clients/`, `products/`, `public/`, `experiments/`, `archive/`, and `business/` merges into `helix-stax/` rather than being its own top-level (CTGA + GTM + legal + website all sit under `helix-stax/` because they ARE the company's own business content).
2. **HIPAA isolation trigger**: **RESOLVED — locked as default**. Stay in the shared instance until BAA explicitly requires physical isolation OR the client demands dedicated SOC 2 Type II evidence that a shared instance cannot produce. Neither condition is softer; the bar is deliberately high because a second GitLab instance is real operational cost (backup targets, certs, updates, runbook duplication).
3. **Top-level `agents/` group**: **RESOLVED — standalone top-level**. Agent ecosystem is designed for eventual client-facing deployment; treating it as a first-class product line from day one avoids a future migration. Internal-only today does not change the architectural intent.

## Client Websites — ADDITIONAL DECISION

A client engagement that includes a website puts the site repo inside `clients/{client-slug}/{app-or-site-name}/`. The same pattern covers single-deliverable engagements (Zena's lost-pet-app is a Next.js web app → `clients/zena/lost-pet-app/`) and multi-deliverable engagements (a client who commissions a website + API + admin panel gets `clients/{name}/website/`, `clients/{name}/api/`, `clients/{name}/admin/`). Distinct from `helix-stax/website/` (our own helixstax.com). See Top-level group tree section above.

---

## Definition of Done

- [x] All [REQUIRED] fields are filled
- [x] At least 2 options evaluated with trade-offs documented
- [x] Consequences include both positive and negative impacts
- [x] Follow-on work has been ticketed in ClickUp (pending Wave D task creation)
- [x] Reviewed by system architect
- [x] Open questions resolved with user (2026-04-21)
- [ ] Top-level groups created in GitLab before Wave D import begins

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
