---
template: adr
category: engineering
task_type: adr
clickup_list: "07 Product & Strategy"
auto_tags: ["adr", "architecture", "decision", "infrastructure", "hetzner", "cluster", "capacity"]
classification: internal
compliance_frameworks: ["ISO 27001", "SOC 2", "NIST CSF"]
review_cycle: per-use
author: "Wakeem Williams"
version: 1.0
---

# ADR-020: Decommission the edge node (helix-stax-test, cpx11) from the K3s cluster

## TLDR

Permanently remove the edge node (helix-stax-test, 2 vCPU / 2GB RAM, Hetzner cpx11) from the K3s cluster because its 2GB RAM is insufficient to run any platform workload and it contributes only DaemonSet overhead, saving Hetzner compute costs with zero functional impact on the cluster.

**Status**: Accepted

**Decision date**: 2026-03-27

**Supersedes**: N/A

**Superseded by**: N/A

---

## Context

The Helix Stax K3s cluster originally had four nodes:

| Name | Role | Specs | IP |
|------|------|-------|----|
| heart (helix-stax-cp) | Control plane | cpx31 — 4 vCPU, 8GB RAM | 178.156.233.12 |
| edge (helix-stax-test) | Worker | cpx11 — 2 vCPU, 2GB RAM | 178.156.172.47 |
| vault (helix-stax-vps) | Worker | cpx31 — 4 vCPU, 8GB RAM | 5.78.145.30 |
| forge (helix-stax-ai) | Worker | Dedicated i7-7700 — 64GB RAM, 2x480GB SSD RAID 1 | 138.201.131.157 |

Edge was provisioned as a test node during the initial cluster build. After operating it through the Phase 1-2 infrastructure work, the following observations were made:

**Observation 1 — 2GB RAM cannot host any workload.** Every platform service has a minimum viable memory request above 256MB. CNPG requires at least 512MB per instance. Valkey with RDB persistence requires 384MB. A single Prometheus pod requires ~256MB at idle. A node with 2GB total RAM after OS and K3s agent overhead (~400MB) has approximately 1.6GB available for workloads. No full platform service fits within that budget without memory pressure. The node is effectively unable to schedule any workload the platform needs.

**Observation 2 — Edge ran only DaemonSet pods.** During the entire operational period, the only pods running on edge were DaemonSet pods (fluent-bit, CrowdSec agent, metrics-server). These are system overhead, not workloads. No application or platform service was ever scheduled on edge.

**Observation 3 — Cost without return.** The cpx11 instance costs approximately €3.79/month (Hetzner Cloud EU pricing). For a bootstrapped firm operating infrastructure at cost, retaining a node that provides no workload capacity is an unacceptable overhead.

**Observation 4 — Cluster rebuild opportunity.** The cluster rebuild on 2026-03-27 deleted all workload namespaces. With a clean cluster and no workloads running, decommissioning edge is a zero-impact operation. There is nothing to drain or migrate — edge's only pods were DaemonSets that will simply not be recreated on the remaining three nodes.

The decommission was executed during the 2026-03-27 session: node was drained, deleted from K3s, and `k3s-agent` was uninstalled on the host. The Hetzner VPS was destroyed via `tofu apply` after the ADR was approved.

---

## Options Considered

| Option | Description | Pros | Cons | Compliance Impact |
|--------|-------------|------|------|-------------------|
| **Option A**: Keep edge as-is | Retain the cpx11 node in the cluster | No migration work; preserves a fourth node for future use | Cannot schedule any real workload; incurs €3.79/month for zero functional return; DaemonSet overhead adds noise to cluster metrics | Neutral: no compliance benefit; adds a poorly-utilized node to the compliance asset inventory |
| **Option B**: Upgrade edge to a larger instance | Replace cpx11 with cpx31 (4 vCPU, 8GB) or cpx41 (8 vCPU, 16GB) | Usable node capacity; maintains four-node cluster redundancy | Cost increase; three existing nodes (heart 8GB, vault 8GB, forge 64GB) already exceed current workload requirements; no workload needs a fourth node at this stage | Neutral: additional capacity would satisfy future SOC 2 availability requirements but is premature |
| **Option C**: Decommission edge | Drain, delete from K3s, uninstall k3s-agent, destroy Hetzner VPS | Eliminates cost; simplifies cluster to three nodes; no workloads affected; reduces monitoring noise | Three-node cluster has less redundancy than four-node; forge is in Germany (different datacenter from heart/vault in US/Hillsboro) — losing any remaining node has higher relative impact | Positive: simplified cluster reduces attack surface (fewer nodes to harden, patch, and audit per CIS Benchmarks); reduces compliance audit scope |

---

## Decision

We will permanently decommission the edge node by draining it, removing it from the K3s cluster, uninstalling the K3s agent, and destroying the Hetzner cpx11 VPS. The cluster will operate as a three-node configuration: heart (control plane), forge (primary workload), and vault (secondary workload).

---

## Rationale

Keeping edge (Option A) has no benefit. A node that cannot schedule any workload and exists only to run DaemonSet overhead is not an asset — it is a liability. It must be patched (CrowdSec, OS updates, kernel reboots), monitored (metrics-server DaemonSet), secured (SSH hardening, CIS compliance), and paid for. None of these costs produce workload capacity.

Upgrading edge (Option B) is premature. The three remaining nodes provide 80GB of combined RAM (8GB heart + 8GB vault + 64GB forge). The full platform stack — CNPG, Valkey, Zitadel, monitoring, Loki, CrowdSec K8s, Ollama, MinIO, Harbor, Velero, n8n, Rocket.Chat — has a combined memory requirement under 20GB. The cluster has more than 4x the memory it needs for the current platform scope. Adding a fourth node solves a capacity problem that does not exist.

Decommissioning (Option C) is the correct decision. The timing — during the cluster rebuild with no workloads running — makes the operational cost zero. The financial saving is small (~€45/year) but meaningful for a bootstrapped firm. The security benefit is real: one fewer node in the cluster means one fewer attack surface to harden and maintain.

The three-node cluster retains sufficient redundancy for the current operational model. forge has 64GB RAM and can absorb all workload migrations if heart or vault require maintenance.

---

## Consequences

### Positive

- €3.79/month (approximately €45/year) saved on Hetzner compute costs.
- Three-node cluster has a smaller attack surface: fewer nodes to patch, harden to CIS Level 1, audit for SELinux compliance, and maintain CrowdSec agent on.
- Cluster monitoring metrics are cleaner: no low-utilization node skewing averages or generating false alerts for DaemonSet pods.
- Compliance audit scope reduced: three nodes in the asset inventory instead of four.
- Operational simplicity: all remaining nodes have 8GB+ RAM; capacity planning is straightforward.

### Negative

- Three-node cluster has less redundancy than four-node. Losing any single remaining node has higher relative impact: heart (control plane loss), vault or forge (workload disruption).
- forge is located in Germany; heart and vault are in the US. This geographic split provides DR diversity but means any single-datacenter failure takes out two nodes (if heart + vault are both in the US-East region).
- No ability to use edge as a staging or test node for destructive testing (e.g., testing node drain procedures, testing CrowdSec aggressive blocking rules without affecting production nodes).

### Follow-on Work Required

| Action | Owner | Target Date | ClickUp Task |
|--------|-------|-------------|-------------|
| Verify edge VPS is destroyed in Hetzner Cloud console | Wakeem Williams | 2026-03-27 | Completed during session |
| Update OpenTofu state: remove edge node resource from `opentofu/` | Wakeem Williams | Phase 3 | Platform Rebuild epic |
| Update cluster documentation (CLAUDE.md, MEMORY.md) to reflect 3-node topology | Wakeem Williams | 2026-03-27 | Completed |
| Review node affinity rules in all pending Helm values to remove any edge-specific scheduling | Wakeem Williams | Phase 3 | Platform Rebuild epic |
| Evaluate second Robot/dedicated server acquisition as vault replacement when needed | Wakeem Williams | Phase 7+ | Strategic backlog |

---

## Affected Components

| Component | Impact |
|-----------|--------|
| K3s cluster topology | 4-node → 3-node; heart (CP), forge (primary workload), vault (secondary workload) |
| OpenTofu state | Edge node resource must be removed from `opentofu/main.tf` and state synced |
| Hetzner billing | cpx11 instance destroyed; monthly cost reduced by €3.79 |
| DaemonSets | fluent-bit, CrowdSec agent, metrics-server now run on 3 nodes instead of 4 |
| Node affinity rules | Any `nodeSelector` or `affinity` referencing edge node labels must be removed |
| Monitoring | Node count metrics, cluster capacity dashboards, and alert thresholds updated to reflect 3 nodes |

---

## Compliance Mapping

| Framework | Control ID | Requirement | How This ADR Satisfies It |
|-----------|-----------|-------------|---------------------------|
| ISO 27001 | A.8.1.1 | Inventory of assets | Asset inventory updated: edge removed; three-node cluster documented as current state |
| ISO 27001 | A.12.1.3 | Capacity management | Decommission decision documented with capacity analysis confirming remaining three nodes exceed current requirements |
| ISO 27001 | A.11.2.7 | Secure disposal or re-use of equipment | Hetzner VPS destroyed via API — no data retention on the provider's infrastructure; no physical media disposal required |
| SOC 2 | A1.1 | Availability — capacity management | Capacity analysis confirms three remaining nodes provide 4x the memory required for the full platform stack |
| SOC 2 | CC6.1 | Logical access controls | Decommissioning removes a node that required its own SSH key, CrowdSec config, and SELinux policy from the access control surface |
| NIST CSF | ID.AM-1 | Physical devices and systems inventory | Cluster asset inventory updated to reflect current three-node topology |
| NIST CSF | PR.IP-12 | Vulnerabilities are identified and remediated | Removing edge eliminates a node that required ongoing OS patching and kernel updates |
| CIS Controls v8 | 4.8 | Uninstall or disable unnecessary services | Decommissioning the node eliminates all services running on it rather than individually disabling each one |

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
