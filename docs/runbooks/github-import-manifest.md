# GitHub → GitLab Import Manifest

**Date**: 2026-04-21
**Target GitLab**: `https://platform.helixstax.net`
**Method**: `Projects::CreateService` via `gitlab-rails runner` (API validator has subgroup namespace bug in 18.11 — Rails path works)
**Pull-mirror**: NO (clean one-time import per user direction — GitHub cruft stays out of GitLab)

## Imported (9 projects)

| # | GitHub source | GitLab path | Branches | Latest SHA | Role |
|---|---------------|-------------|----------|------------|------|
| 1 | `Helix-Stax-Gitops/helix-stax-infrastructure` | `platform/infrastructure/main` | 1 | `d8a3080c` | **Canonical current infra** |
| 2 | `KeemWilliams/brandkit` | `helix-stax/gtm-materials/brandkit` | 1 | `0b09db71` | Brand assets — note: GitHub Pages deploy at `keemwilliams.github.io/brandkit` broken post-migration; rehost via CF Pages |
| 3 | `KeemWilliams/devtron-mcp-server` | `platform/tooling/devtron-mcp-server` | 1 | `e1b7b1ee` | MCP server for Devtron CI/CD — **leaked PAT in old `.git/config`, user must rotate on GitHub** |
| 4 | `KeemWilliams/helix-n8n` | `platform/tooling/helix-n8n` | 1 | `e09870fd` | n8n Dockerfile + k8s manifests |
| 5 | `KeemWilliams/helixstax.com` | `helix-stax/website/helixstax-com` | 7 | `6d886fb9` | Astro website (multi-branch — feature/preview branches retained) |
| 6 | `KeemWilliams/helix-platform` | `archive/helix-platform-v3-arch` | 1 | `b255591d` | Old architecture reference (Talos-era, superseded) |
| 7 | `KeemWilliams/helix-stax-infra` | `archive/helix-stax-infra-v1` | 1 | `00dc0ed6` | Prior infra iteration (Authentik-era, superseded) |
| 8 | `KeemWilliams/infrastructure-ansible` | `archive/infrastructure-ansible` | 5 | `4f9141c4` | Standalone Ansible repo (folded into `platform/infrastructure/main`) |
| 9 | `KeemWilliams/zoho-mail-to-google-workspace-migration` | `archive/zoho-mail-migration` | 1 | `36d906d6` | One-shot migration playbook, done |

## Skipped (6)

| GitHub | Reason |
|--------|--------|
| `Helix-Stax-Gitops/ctga-framework` | Empty placeholder (0 KB, README only) — real CTGA content lives in vault |
| `Helix-Stax/.github` | Org profile (GitHub-UI-cosmetic) |
| `KeemWilliams/Welcome` | Personal intro, not Helix Stax business |
| `KeemWilliams/keemwilliams` | GitHub profile README (personal) |
| `KeemWilliams/n8n-mcp` | Upstream fork |
| `KeemWilliams/n8n-workflow-builder` | Upstream fork |

## Repos NOT visible to this PAT (need broader grant or local push)

Per Remy's local survey, these exist locally but weren't enumerable via `GITHUB_PAT_PERSONAL` (fine-grained, limited scope):
- `agents` / `stax-agents` → future `agents/ecosystem/`
- `secrets-vault` → future `platform/tooling/secrets-vault`
- `n8n-mcp-remote` → future `platform/tooling/n8n-mcp-remote`
- `helix-business` → future `helix-stax/`
- Local-only dirs (no GitHub origin): `clients/dac-city/...`, `clients/hampton-roads/...`, `clients/zena/...`, `experiments/helix-chat` — these need `git init` + direct push, not import

**Follow-up**: expand `GITHUB_PAT_PERSONAL` scope OR do `git push` from local clones.

## Method notes — why not the GitHub Importer API

GitLab CE 18.11 has a validator bug: `POST /api/v4/import/github` rejects all group namespace paths with `"Namespace is not valid"` (422). Tested with both string path (`archive`) and numeric `target_namespace_id` — both fail. User personal namespace works, groups don't.

Direct call to `Projects::CreateService` via `gitlab-rails runner` with `import_url` set to the GitHub URL (with embedded PAT) works correctly — namespace validation passes, import runs on Sidekiq. Used this path.

## Cleanup actions taken

- GitLab admin PAT `wave-d-import-2026-04-21` scheduled for revocation (1-day expiry, will auto-expire)
- `/tmp/wave-d/gitlab-pat.txt` shredded
- Test project `Wakeem/zoho-test` cleaned up (created during namespace diagnosis)
- Test project `archive/zoho-test-rails` cleaned up
