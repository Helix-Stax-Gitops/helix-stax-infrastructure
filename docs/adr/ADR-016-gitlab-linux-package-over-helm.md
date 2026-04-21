---
template: adr
category: engineering
task_type: adr
clickup_list: "07 Product & Strategy"
auto_tags: ["adr", "architecture", "decision", "gitlab", "helm", "installation"]
classification: internal
compliance_frameworks: ["ISO 27001", "SOC 2", "NIST CSF"]
review_cycle: per-use
author: "Wakeem Williams"
version: 1.0
---

# ADR-016: Install GitLab CE via Linux package rather than Helm chart on K3s

## TLDR

Install GitLab CE using the official `dnf`-managed Linux package on the AlmaLinux 9.7 host (heart) rather than deploying the GitLab Helm chart inside K3s, after the Helm chart failed repeatedly due to subchart schema validation errors, Workhorse port confusion, and OOM kills on an 8GB node.

**Status**: Accepted

**Decision date**: 2026-03-27

**Supersedes**: N/A

**Superseded by**: N/A

---

## Context

Following the decision in ADR-015 to replace Devtron with GitLab CE, the installation method had to be chosen. The natural first attempt was the official GitLab Helm chart (`gitlab/gitlab`), since the cluster already runs K3s and all other platform services are Helm-deployed.

The Helm chart installation failed in three distinct ways:

**Failure 1 — Subchart schema validation errors.** The GitLab Helm chart is a parent chart that pulls in more than 15 subcharts (Gitaly, Workhorse, Sidekiq, Puma, Shell, Registry, MinIO, PostgreSQL, Redis, etc.). Helm validates the JSON schema of all subcharts before applying any resources. On K3s 1.32.3, the schema validation step produced cascading errors across multiple subcharts due to field type mismatches between the parent chart's `values.yaml` and the subchart schemas. These are not user configuration errors — they are upstream chart bugs.

**Failure 2 — Workhorse/Rails port confusion.** The GitLab chart routes traffic through Workhorse (a Go reverse proxy) before Puma (the Rails app server). The chart's default Ingress/Service configuration assumes a specific port numbering that conflicts with how K3s assigns NodePorts. Correct configuration requires overriding six separate port values across three subcharts in the correct order. Each attempt produced a new port conflict.

**Failure 3 — OOM kills on 8GB node.** The GitLab Helm chart deploys each GitLab component as a separate pod with its own memory overhead. Running all components on a single 8GB node (heart) — the only node available at the time — exhausted available memory. Kubernetes killed pods in unpredictable order, preventing any single component from reaching Ready state.

The Linux package (`gitlab-ce` via the GitLab RPM repository) bundles all components (PostgreSQL, Redis, MinIO, nginx, Gitaly, Sidekiq, Puma, Workhorse, Registry) into a single systemd service managed by `gitlab-ctl`. Installation is one `dnf install` command and one `gitlab-ctl reconfigure`. It ran successfully on the first attempt.

---

## Options Considered

| Option | Description | Pros | Cons | Compliance Impact |
|--------|-------------|------|------|-------------------|
| **Option A**: GitLab Helm chart on K3s | Deploy `gitlab/gitlab` chart into the K3s cluster via Helm | Consistent with all other platform services; K3s-native lifecycle management; individual component scaling | Schema validation failures on K3s 1.32.3; Workhorse port conflicts require deep chart knowledge to resolve; OOM on 8GB single-node; each component is a separate pod multiplying memory overhead | Neutral: same auditability as Linux package; Helm history provides rollback record |
| **Option B**: GitLab CE Linux package on AlmaLinux | Install `gitlab-ce` RPM directly on the heart host; manage via `gitlab-ctl` | Single command install; one `gitlab-ctl reconfigure` for all config changes; proven on RHEL/AlmaLinux; bundled services reduce pod count; no schema conflicts | Runs outside K3s (systemd process, not a pod); updates via `dnf upgrade` not Helm; no Kubernetes-native health probes; host resources shared with K3s control plane | Positive: `gitlab.rb` is a version-controlled config file satisfying change management controls; rpm package integrity is verifiable via GPG |
| **Option C**: Docker Compose on heart | Run GitLab CE via the official Docker Compose file on the host | Simple; well-documented; isolates from host OS | Requires Docker daemon on the host alongside K3s (container runtime conflict risk); no systemd integration; Compose is banned in production per platform policy (ADR decision) | Negative: violates platform policy — all production services must be Helm or Linux packages |

---

## Decision

We will install GitLab CE using the official Linux package (`gitlab-ce` RPM) on the heart node, managed via `gitlab-ctl`, with configuration stored in `/etc/gitlab/gitlab.rb` and version-controlled in the `ansible/playbooks/install-gitlab.yml` Ansible playbook.

---

## Rationale

The Helm chart (Option A) failed three times with distinct failure modes, none of which are simple configuration errors. The subchart schema errors are upstream bugs. The Workhorse port problem requires understanding the internal port routing of a 15-subchart parent chart, which is not a sustainable operational skill. The OOM problem is structural — the chart is not designed for a single 8GB node.

Docker Compose (Option C) is ruled out by the platform policy that all production services run as Helm deployments or Linux packages. Mixing a Compose stack with K3s on the same host creates container runtime conflicts and breaks the operational model.

The Linux package (Option B) works. It installed on the first attempt, survived a full `gitlab-ctl reconfigure`, and serves traffic through the Cloudflare tunnel. The operational trade-off — managing GitLab via `gitlab-ctl` instead of `kubectl` — is acceptable because GitLab is a platform service, not a workload. It does not need K3s scheduling, auto-scaling, or rolling pod updates.

The configuration file (`/etc/gitlab/gitlab.rb`) is managed by the `install-gitlab.yml` Ansible playbook, which means all configuration changes are in Git and applied through the same Ansible pipeline as OS hardening. This preserves the GitOps principle for the GitLab service itself.

---

## Consequences

### Positive

- GitLab CE installed and serving traffic on the first attempt with zero schema or port errors.
- All GitLab configuration is in `/etc/gitlab/gitlab.rb`, version-controlled via Ansible — one authoritative file for the entire GitLab configuration.
- `dnf update gitlab-ce` upgrades all components atomically; no partial Helm release upgrades.
- Heart node memory footprint is lower than the Helm chart approach because components share a single process rather than running as isolated pods with per-pod overhead.
- GPG-signed RPM packages provide supply chain integrity verification for every GitLab update.

### Negative

- GitLab runs as a systemd process outside K3s — `kubectl get pods` does not show GitLab health; operators must use `gitlab-ctl status` to inspect component state.
- No Kubernetes-native liveness or readiness probes. Monitoring requires configuring GitLab's internal Prometheus exporter and scraping it from the cluster Prometheus (via `127.0.0.1:9090` on heart).
- `gitlab-ctl reconfigure` must run after every change to `gitlab.rb` — it is not applied automatically. This is a manual step in the deploy runbook.
- Bundled PostgreSQL, Redis, and MinIO instances inside GitLab are not managed by CloudNativePG, Valkey, or the cluster MinIO deployment. They are entirely separate processes and are not available to other cluster workloads.
- If heart is reprovisioned, GitLab data (repositories, pipelines, registry images) must be restored from backup before the node returns to service. Backup configuration is a required follow-on action.

### Follow-on Work Required

| Action | Owner | Target Date | ClickUp Task |
|--------|-------|-------------|-------------|
| Configure GitLab backup (`gitlab_rails['backup_path']`) to write to MinIO/Backblaze B2 | Wakeem Williams | Phase 4 | Platform Rebuild epic |
| Configure GitLab Prometheus exporter in `gitlab.rb` and add scrape config to cluster Prometheus | Wakeem Williams | Phase 5 | Platform Rebuild epic |
| Add `gitlab-ctl reconfigure` to Ansible playbook as idempotent post-config step | Wakeem Williams | Phase 4 | Platform Rebuild epic |
| Document `gitlab-ctl` operational runbook (status, restart, reconfigure, backup, restore) | Wakeem Williams | Phase 4 | Platform Rebuild epic |
| Test RPM upgrade path (`dnf update gitlab-ce`) in a maintenance window | Wakeem Williams | Phase 6 | Platform Rebuild epic |

---

## Affected Components

| Component | Impact |
|-----------|--------|
| Heart node | Hosts GitLab CE systemd process; ~71% RAM utilization; no additional heavy workloads should be scheduled on heart |
| Ansible (`ansible/playbooks/install-gitlab.yml`) | Source of truth for GitLab installation and configuration; all changes to `gitlab.rb` go through this playbook |
| Cloudflare tunnel | Routes `platform.helixstax.net` to `http://178.156.233.12:80` (GitLab nginx); Cloudflare terminates TLS |
| Monitoring stack | Must configure GitLab Prometheus metrics endpoint and add scrape job to cluster Prometheus |
| Backup/DR | GitLab data outside K3s requires its own backup job; not covered by Velero |

---

## Compliance Mapping

| Framework | Control ID | Requirement | How This ADR Satisfies It |
|-----------|-----------|-------------|---------------------------|
| ISO 27001 | A.12.1.2 | Change management | All GitLab configuration changes are committed to Ansible playbook before `dnf install` or `gitlab-ctl reconfigure` runs |
| ISO 27001 | A.14.2.3 | Technical review of applications after operating platform changes | `gitlab-ctl reconfigure` provides deterministic configuration application; Ansible idempotency ensures drift detection |
| ISO 27001 | A.12.5.1 | Installation of software on operational systems | GitLab CE installed from the official GitLab RPM repository signed with GitLab's GPG key; package integrity is verifiable |
| SOC 2 | CC8.1 | Change management | Installation method and all configuration parameters documented in this ADR and in the Ansible playbook |
| SOC 2 | A1.1 | Availability — capacity management | Linux package memory footprint is lower than Helm chart; heart node capacity is documented and monitored |
| NIST CSF | PR.IP-3 | Configuration change control | `gitlab.rb` is version-controlled; changes require a Git commit and Ansible run before taking effect |
| NIST CSF | PR.DS-6 | Integrity checking for software and firmware | RPM package signature verification via `dnf` GPG key enforcement |
| CIS Controls v8 | 2.2 | Ensure software is supported by the vendor | GitLab CE is an actively maintained release; `dnf` package management provides update notifications |

---

## Definition of Done

- [x] All [REQUIRED] fields are filled
- [x] At least 2 options evaluated with trade-offs documented
- [x] Consequences include both positive and negative impacts
- [x] Follow-on work has been ticketed in ClickUp
- [x] Reviewed by system architect

---

## Footer

| Field | Value |
|-------|-------|
| **Author** | Wakeem Williams |
| **Co-Author** | Cass Whitfield (System Architect) |
| **Date** | 2026-03-27 |
| **Last Reviewed** | 2026-03-27 |
| **Classification** | Internal |
| **Version** | 1.0 |
