---
title: Blockchain EHR Compliance Platform Architecture
author: Wakeem Williams
co_author: Cass Whitfield
date: 2026-03-26
status: Draft
version: "1.0"
compliance_frameworks:
  - HIPAA (45 CFR Parts 160, 162, 164)
  - SOC 2 Type II
  - ISO 27001:2022
  - NIST CSF 2.0
  - 21st Century Cures Act (Interoperability)
references:
  - docs/architecture/defense-in-depth-architecture.md
  - docs/architecture/infrastructure-buildout-master-plan.md
  - docs/architecture/secrets-lifecycle-architecture.md
  - docs/architecture/compliance-scanning-architecture.md
---

# Blockchain EHR Compliance Platform Architecture

## 1. Executive Summary

Helix Stax is building a managed blockchain compliance layer that sits on top of existing hospital Electronic Health Record (EHR) systems. The platform provides immutable audit trails, patient-controlled access via smart contracts, automatic HIPAA compliance evidence generation, and encrypted interoperability between healthcare providers.

### Why Blockchain for EHR Compliance

HIPAA audit requirements demand immutable, tamper-evident logs of every record access. Traditional database audit logs can be altered by database administrators. A permissioned blockchain (Hyperledger Fabric) provides:

- **Immutability**: Once an access event is recorded, it cannot be modified or deleted
- **Distributed trust**: No single party controls the audit trail
- **Smart contracts**: Codify consent policies as executable logic rather than paper agreements
- **Verifiable compliance**: Auditors can independently verify the chain without trusting any single party

### How It Integrates with Helix Stax Infrastructure

The platform deploys on the existing K3s cluster, leveraging:
- **Kong** as the API gateway for all client and hospital connections
- **Zitadel** for identity federation with hospital Active Directory/LDAP
- **CloudNativePG** for off-chain relational data (patient metadata, configuration)
- **MinIO** for encrypted off-chain EHR document storage
- **Grafana/Prometheus/Loki** for monitoring, compliance dashboards, and alerting
- **n8n** for workflow automation (onboarding, compliance reporting, anomaly response)
- **ArgoCD** for GitOps deployment of all platform components
- **GitLab CE** for CI/CD pipeline, chaincode versioning, and container builds
- **Sealed Secrets** for Kubernetes secret management
- **Cloudflare** for edge security, WAF, and Zero Trust access

### CTGA Alignment

This product maps directly to the CTGA framework:
- **Controls** (C): Blockchain audit trail + smart contract access policies
- **Technology** (T): Hyperledger Fabric on K3s, FHIR interoperability
- **Growth** (G): Per-client scaling, multi-hospital networks
- **Adoption** (A): Onboarding automation, compliance dashboard for executives

A hospital client's CTGA score directly reflects their adoption maturity on this platform.

---

## 2. Component Architecture

### 2.1 System Context (C4 Level 1)

```mermaid
C4Context
    title System Context: Helix Stax EHR Compliance Platform

    Person(patient, "Patient", "Views/controls access to their health records")
    Person(provider, "Healthcare Provider", "Doctor, nurse, or specialist requesting record access")
    Person(admin, "Hospital IT Admin", "Manages organization settings and user provisioning")
    Person(auditor, "Compliance Auditor", "Reviews HIPAA audit trails and compliance evidence")
    Person(helixAdmin, "Helix Stax Admin", "Platform operator managing all tenants")

    System(platform, "EHR Compliance Platform", "Blockchain-based audit trail, consent management, and compliance evidence generation")

    System_Ext(ehr, "Hospital EHR System", "Epic, Cerner, MEDITECH, Allscripts")
    System_Ext(ad, "Hospital Active Directory", "LDAP/SAML identity source")
    System_Ext(cloudflare, "Cloudflare", "Edge security, WAF, Zero Trust")

    Rel(patient, platform, "Manages consent, views audit trail", "HTTPS/REST")
    Rel(provider, platform, "Requests access, retrieves records", "HTTPS/REST")
    Rel(admin, platform, "Configures org, manages users", "HTTPS/REST")
    Rel(auditor, platform, "Generates compliance reports", "HTTPS/REST")
    Rel(helixAdmin, platform, "Manages tenants, monitors health", "HTTPS/REST")
    Rel(platform, ehr, "Reads/writes via FHIR R4", "HTTPS/HL7 FHIR")
    Rel(platform, ad, "Federates identity", "LDAP/SAML 2.0")
    Rel(cloudflare, platform, "Routes and protects traffic", "Cloudflare Tunnel")
```

### 2.2 Container Diagram (C4 Level 2)

```mermaid
C4Container
    title Container Diagram: EHR Compliance Platform

    Container_Boundary(k8s, "K3s Cluster") {

        Container_Boundary(blockchain, "Blockchain Layer") {
            Container(peer1, "Fabric Peer 1", "Hyperledger Fabric 2.5", "Endorses and commits transactions")
            Container(peer2, "Fabric Peer 2", "Hyperledger Fabric 2.5", "Endorses and commits transactions")
            Container(orderer, "Fabric Orderer", "Raft consensus", "Orders transactions into blocks")
            Container(ca, "Fabric CA", "Hyperledger Fabric CA", "Issues MSP certificates")
            Container(chaincode, "Consent Chaincode", "Go", "Smart contracts for consent and audit")
        }

        Container_Boundary(api, "API Layer") {
            Container(kong, "Kong Gateway", "Kong 3.x", "Rate limiting, auth, routing")
            Container(coreApi, "Core API", "Go", "Business logic, FHIR adapter, blockchain client")
            Container(fhirAdapter, "FHIR Adapter", "Go", "HL7 FHIR R4 translation layer")
        }

        Container_Boundary(data, "Data Layer") {
            Container(pg, "PostgreSQL", "CloudNativePG", "Off-chain metadata, config, client data")
            Container(minio, "MinIO", "Object Storage", "Encrypted EHR document storage")
        }

        Container_Boundary(identity, "Identity Layer") {
            Container(zitadel, "Zitadel", "OIDC/SAML", "Identity federation, RBAC, MFA")
        }

        Container_Boundary(ops, "Operations Layer") {
            Container(grafana, "Grafana", "Dashboards", "Compliance dashboards, monitoring")
            Container(prometheus, "Prometheus", "Metrics", "Blockchain and system metrics")
            Container(loki, "Loki", "Logs", "Blockchain and application logs")
            Container(n8n, "n8n", "Workflows", "Automation: onboarding, reports, alerts")
        }
    }
```

### 2.3 Component Responsibilities

| Component | Responsibility | Namespace | Owner |
|-----------|---------------|-----------|-------|
| **Fabric Peers** | Endorse transactions, maintain world state, execute chaincode | `ehr-blockchain` | Platform |
| **Fabric Orderer** | Order transactions, produce blocks via Raft consensus | `ehr-blockchain` | Platform |
| **Fabric CA** | Issue/revoke MSP certificates for orgs and users | `ehr-blockchain` | Platform |
| **Consent Chaincode** | Smart contract logic: consent, access grants, audit entries | `ehr-blockchain` | Platform |
| **Core API** | REST endpoints, business logic, blockchain SDK client | `ehr-{client}` | Per-client |
| **FHIR Adapter** | Translate between hospital HL7/FHIR and internal format | `ehr-{client}` | Per-client |
| **Kong Gateway** | API routing, JWT validation, rate limiting, client isolation | `kong` (shared) | Platform |
| **PostgreSQL** | Off-chain relational data (patient metadata, config, audit indexes) | `ehr-{client}` | Per-client |
| **MinIO** | Encrypted EHR document blobs with on-chain hash verification | `storage` (shared) | Platform |
| **Zitadel** | OIDC tokens, hospital AD/LDAP federation, RBAC, MFA | `identity` (shared) | Platform |
| **Grafana** | Compliance dashboards, SLO monitoring, audit trail viewer | `monitoring` (shared) | Platform |
| **Prometheus** | Scrape blockchain metrics, system metrics, custom exporters | `monitoring` (shared) | Platform |
| **Loki** | Aggregate blockchain logs, API logs, audit logs | `monitoring` (shared) | Platform |
| **n8n** | Workflow automation: onboarding, reports, cert rotation | `automation` (shared) | Platform |
| **ArgoCD** | GitOps deployment of all per-client and platform resources | `devtron` (existing) | Platform |

---

## 3. Blockchain Layer

### 3.1 Technology Selection: Hyperledger Fabric 2.5

**Decision**: Hyperledger Fabric over alternatives.

| Option | Pros | Cons | Verdict |
|--------|------|------|---------|
| **Hyperledger Fabric** | Permissioned, private channels, Go chaincode, HIPAA-suitable, no cryptocurrency, mature healthcare adoption | Complex to operate, heavyweight | **Selected** |
| Hyperledger Besu | Ethereum-compatible, Solidity contracts | Public chain heritage, gas costs, less healthcare adoption | Rejected |
| Corda | Healthcare-specific features, privacy | R3 licensing concerns, smaller community | Rejected |
| Private Ethereum (Quorum) | Large developer pool | Gas mechanism unnecessary, less mature permissioned model | Rejected |
| PostgreSQL audit table | Simplest to operate | Not immutable (admin can ALTER), not distributed, weaker compliance story | Rejected for audit trail (used for off-chain data) |

**Rationale**: Fabric is the only option that provides true immutability with permissioned access, private data channels per hospital, Go-native chaincode (aligns with platform language), and has established healthcare adoption patterns (Pfizer, Change Healthcare, Ciox Health). No cryptocurrency overhead.

### 3.2 Network Topology

```
Helix Stax Network
|
+-- Orderer Organization (Helix Stax)
|   +-- orderer0.helixstax.net (Raft leader)
|   +-- orderer1.helixstax.net (Raft follower)
|   +-- orderer2.helixstax.net (Raft follower)
|
+-- Platform Organization (Helix Stax)
|   +-- peer0.platform.helixstax.net
|   +-- peer1.platform.helixstax.net
|
+-- Hospital Org: {ClientName}
|   +-- peer0.{client}.helixstax.net
|   +-- (optional) peer1.{client}.helixstax.net
|
+-- Channel: consent-{client}
|   Members: Platform Org + {Client} Org
|   Chaincode: consent-cc, audit-cc
|
+-- Channel: interop-network
    Members: All participating orgs
    Chaincode: interop-cc (cross-provider queries)
```

### 3.3 Node Deployment on K3s

**Minimum viable deployment** (MVP, single client):

| Component | Replicas | CPU Request | Memory Request | Storage |
|-----------|----------|-------------|----------------|---------|
| Orderer (Raft) | 3 | 250m each | 512Mi each | 10Gi PVC each |
| Platform Peer | 2 | 500m each | 1Gi each | 20Gi PVC each |
| Client Peer | 1 | 500m | 1Gi | 20Gi PVC |
| Fabric CA | 1 | 100m | 256Mi | 5Gi PVC |
| CouchDB (state) | 3 (1 per peer) | 250m each | 512Mi each | 10Gi PVC each |
| **Total** | 10 pods | 3.35 vCPU | 6.5Gi | 115Gi |

**Per additional client**: +1 peer (500m CPU, 1Gi RAM, 20Gi PVC) + 1 CouchDB (250m, 512Mi, 10Gi).

**Scaling estimates**:

| Clients | Peers | Orderers | Total CPU | Total RAM | Total Storage |
|---------|-------|----------|-----------|-----------|---------------|
| 1 (MVP) | 3 | 3 | 3.35 vCPU | 6.5Gi | 115Gi |
| 5 | 7 | 3 | 6.35 vCPU | 10.5Gi | 235Gi |
| 10 | 12 | 5 | 10.1 vCPU | 16.5Gi | 385Gi |
| 25 | 27 | 5 | 20.1 vCPU | 31.5Gi | 835Gi |

**Node placement**: Blockchain workloads target nodes with label `workload=blockchain`. Initially on the `forge` node (64GB RAM, dedicated hardware). Scale by adding Hetzner dedicated servers.

### 3.4 Smart Contract (Chaincode) Design

All chaincode written in **Go** (Fabric's native language, best performance, strong typing).

#### 3.4.1 Consent Chaincode (`consent-cc`)

Manages patient consent grants and revocations.

```go
// ConsentGrant represents a patient's consent for a provider to access specific record types
type ConsentGrant struct {
    ID              string    `json:"id"`              // UUID
    PatientID       string    `json:"patientId"`       // Zitadel subject ID
    ProviderID      string    `json:"providerId"`      // Zitadel subject ID
    OrganizationID  string    `json:"organizationId"`  // Hospital org ID
    RecordTypes     []string  `json:"recordTypes"`     // FHIR resource types: ["Patient", "Observation", "MedicationRequest"]
    Purpose         string    `json:"purpose"`         // "treatment", "payment", "operations", "research"
    GrantedAt       int64     `json:"grantedAt"`       // Unix timestamp
    ExpiresAt       int64     `json:"expiresAt"`       // Unix timestamp (0 = no expiry)
    Status          string    `json:"status"`          // "active", "revoked", "expired"
    RevokedAt       int64     `json:"revokedAt"`       // Unix timestamp (0 = not revoked)
    RevokedBy       string    `json:"revokedBy"`       // Who revoked (patient or admin)
    ConsentDocument string    `json:"consentDocument"` // MinIO object key to signed consent PDF
    TxID            string    `json:"txId"`            // Fabric transaction ID
}
```

**Functions**:

| Function | Parameters | Returns | Access Control |
|----------|-----------|---------|----------------|
| `GrantConsent` | patientId, providerId, orgId, recordTypes[], purpose, expiresAt, consentDocKey | ConsentGrant | Patient only (verified via MSP) |
| `RevokeConsent` | consentId, reason | ConsentGrant (updated) | Patient or org admin |
| `GetConsent` | consentId | ConsentGrant | Patient, provider (if granted), org admin, auditor |
| `ListConsentsByPatient` | patientId, status? | []ConsentGrant | Patient, org admin |
| `ListConsentsByProvider` | providerId, status? | []ConsentGrant | Provider, org admin |
| `CheckAccess` | patientId, providerId, recordType, purpose | bool + ConsentGrant | Any authenticated caller |
| `ExpireConsents` | (batch) | count | Platform service (cron) |

**Access control**: Enforced via Fabric MSP (Membership Service Provider). Each function validates the caller's MSP identity against the allowed roles. Patients can only grant/revoke their own consents. Providers can only read consents where they are the grantee.

#### 3.4.2 Audit Chaincode (`audit-cc`)

Records every access event immutably.

```go
// AuditEntry records a single access event
type AuditEntry struct {
    ID              string   `json:"id"`              // UUID
    PatientID       string   `json:"patientId"`
    AccessorID      string   `json:"accessorId"`      // Who accessed
    AccessorRole    string   `json:"accessorRole"`    // "doctor", "nurse", "admin", "system"
    OrganizationID  string   `json:"organizationId"`
    Action          string   `json:"action"`          // "read", "write", "export", "print"
    ResourceType    string   `json:"resourceType"`    // FHIR resource type
    ResourceID      string   `json:"resourceId"`      // Specific resource ID
    ConsentID       string   `json:"consentId"`       // Consent that authorized this access (empty if emergency)
    Purpose         string   `json:"purpose"`
    Timestamp       int64    `json:"timestamp"`
    IPAddress       string   `json:"ipAddress"`       // Hashed for privacy
    UserAgent       string   `json:"userAgent"`       // Truncated
    Outcome         string   `json:"outcome"`         // "success", "denied", "emergency_override"
    EmergencyReason string   `json:"emergencyReason"` // Required if outcome is emergency_override
    DataHash        string   `json:"dataHash"`        // SHA-256 of the data that was accessed
    TxID            string   `json:"txId"`
}
```

**Functions**:

| Function | Parameters | Returns | Access Control |
|----------|-----------|---------|----------------|
| `RecordAccess` | (all AuditEntry fields except ID, TxID) | AuditEntry | Core API service identity only |
| `GetAuditEntry` | entryId | AuditEntry | Patient (own records), org admin, auditor |
| `QueryAuditTrail` | patientId, startTime, endTime, action?, accessor? | []AuditEntry | Patient (own), org admin, auditor |
| `QueryByAccessor` | accessorId, startTime, endTime | []AuditEntry | Accessor (own), org admin, auditor |
| `GetEmergencyOverrides` | orgId, startTime, endTime | []AuditEntry | Org admin, auditor |
| `CountAccessByType` | orgId, startTime, endTime | map[string]int | Org admin, auditor, platform admin |

**Emergency access (Break-the-Glass)**: Healthcare requires emergency override. When a provider invokes emergency access:
1. Access is GRANTED immediately (patient safety overrides consent)
2. `RecordAccess` is called with `outcome: "emergency_override"` and `emergencyReason` (required)
3. n8n triggers an alert workflow: notification to patient, org admin, and compliance team
4. Emergency overrides appear in a dedicated Grafana panel for review

#### 3.4.3 Access Token Chaincode (`token-cc`)

Issues time-limited, scoped access tokens recorded on-chain.

```go
// AccessToken is a time-limited, scope-restricted access credential
type AccessToken struct {
    ID             string   `json:"id"`
    ConsentID      string   `json:"consentId"`      // Parent consent
    ProviderID     string   `json:"providerId"`
    PatientID      string   `json:"patientId"`
    Scope          []string `json:"scope"`           // Subset of consent recordTypes
    IssuedAt       int64    `json:"issuedAt"`
    ExpiresAt      int64    `json:"expiresAt"`       // Max 24 hours
    SingleUse      bool     `json:"singleUse"`       // If true, consumed on first use
    Consumed       bool     `json:"consumed"`
    ConsumedAt     int64    `json:"consumedAt"`
    IPRestriction  string   `json:"ipRestriction"`   // Optional: restrict to IP range
    TxID           string   `json:"txId"`
}
```

**Functions**:

| Function | Parameters | Returns | Access Control |
|----------|-----------|---------|----------------|
| `IssueToken` | consentId, scope[], expiresAt, singleUse, ipRestriction? | AccessToken | Core API (after consent verification) |
| `ValidateToken` | tokenId, providerId, resourceType, ipAddress | bool + AccessToken | Core API |
| `ConsumeToken` | tokenId | AccessToken (updated) | Core API |
| `RevokeToken` | tokenId | AccessToken (updated) | Patient, org admin |
| `ListActiveTokens` | patientId or providerId | []AccessToken | Patient, provider (own), org admin |

**Token lifecycle**: Consent -> Token issued -> Token validated per request -> Token consumed (if single-use) or expires -> Audit entry recorded.

### 3.5 Deployment via ArgoCD

Each Fabric component is a Helm chart deployed by ArgoCD:

```
gitops-repo/
  blockchain/
    base/
      orderers/           # 3 orderer StatefulSets
      fabric-ca/          # CA Deployment
      configtx.yaml       # Channel configuration
    platform-org/
      peers/              # 2 platform peer StatefulSets
      couchdb/            # CouchDB StatefulSets
    clients/
      {client-name}/
        peers/            # Client peer StatefulSet(s)
        couchdb/          # Client CouchDB
        channel-config/   # Client-specific channel
    chaincode/
      consent-cc/
        metadata.json
        connection.json
      audit-cc/
        metadata.json
        connection.json
      token-cc/
        metadata.json
        connection.json
```

ArgoCD Applications:

| Application | Path | Sync Policy | Namespace |
|-------------|------|-------------|-----------|
| `fabric-orderers` | `blockchain/base/orderers` | Auto (prune: false) | `ehr-blockchain` |
| `fabric-ca` | `blockchain/base/fabric-ca` | Auto | `ehr-blockchain` |
| `fabric-platform-peers` | `blockchain/platform-org` | Auto | `ehr-blockchain` |
| `fabric-client-{name}` | `blockchain/clients/{name}` | Manual (approval required) | `ehr-{client}` |
| `chaincode-consent` | `blockchain/chaincode/consent-cc` | Manual (approval required) | `ehr-blockchain` |
| `chaincode-audit` | `blockchain/chaincode/audit-cc` | Manual (approval required) | `ehr-blockchain` |
| `chaincode-token` | `blockchain/chaincode/token-cc` | Manual (approval required) | `ehr-blockchain` |

**Chaincode sync is manual** because smart contract upgrades require careful sequencing (install on all peers, then approve, then commit). ArgoCD triggers the pipeline; GitLab handles the sequencing.

---

## 4. Data Storage Layer

### 4.1 Storage Architecture

```
Hospital EHR (Epic/Cerner)
    |
    | HL7 FHIR R4 (HTTPS)
    v
FHIR Adapter (Go)
    |
    +-- Structured metadata --> PostgreSQL (CloudNativePG)
    |       patient_id, resource_type, resource_id,
    |       fhir_version, created_at, updated_at,
    |       minio_object_key, content_hash (SHA-256)
    |
    +-- Encrypted document blob --> MinIO
    |       Bucket: ehr-{client}-documents
    |       Key: {patient_id}/{resource_type}/{resource_id}/{version}.enc
    |       Encryption: AES-256-GCM, per-patient key
    |       Metadata: content_hash, fhir_resource_type, encryption_key_id
    |
    +-- Content hash --> Blockchain (audit-cc)
            On-chain: SHA-256 hash of the encrypted blob
            Proves: document has not been tampered with since recording
```

### 4.2 Encryption Architecture

**Decision**: MinIO SSE-C (Server-Side Encryption with Customer-Provided Keys) with per-patient key management.

| Layer | Encryption | Key Source |
|-------|-----------|-----------|
| **In transit** | TLS 1.3 (Cloudflare edge to Traefik, Traefik to pods via mTLS) | Cert-manager |
| **At rest (MinIO)** | AES-256-GCM via SSE-C | Per-patient key from Sealed Secrets |
| **At rest (PostgreSQL)** | LUKS FDE on underlying volume | Host-level key |
| **At rest (Blockchain)** | LUKS FDE on underlying volume | Host-level key |
| **Backup (Velero)** | AES-256 encryption + MinIO SSE-S3 | Backup encryption key |

### 4.3 Key Management

```
Sealed Secrets (K8s)
    |
    +-- Master encryption key (sealed, per namespace)
    |
    +-- Per-client key encryption key (KEK)
    |       ehr-{client}-kek
    |       Rotated: annually or on compromise
    |
    +-- Per-patient data encryption key (DEK)
            Wrapped with client KEK
            Stored: PostgreSQL (encrypted_dek column)
            Rotated: annually, on patient request, or on compromise
```

**Key hierarchy**:
1. **Sealed Secrets controller** holds the master key (sealed in git, decrypted in-cluster only)
2. **Client KEK** (Key Encryption Key): One per hospital client, stored as SealedSecret
3. **Patient DEK** (Data Encryption Key): One per patient, wrapped (encrypted) with the client KEK, stored in PostgreSQL
4. **MinIO SSE-C**: Each PUT/GET passes the unwrapped patient DEK; MinIO encrypts/decrypts transparently

**Key rotation workflow** (n8n automated):
1. Generate new DEK
2. Re-encrypt all patient documents with new DEK (background job)
3. Update wrapped DEK in PostgreSQL
4. Record rotation event in audit chain
5. Old DEK retained for 90 days (decrypt-only), then destroyed

### 4.4 FHIR Adapter Design

The FHIR Adapter is a Go service that translates between hospital HL7 FHIR R4 endpoints and the internal storage model.

**Supported FHIR resources** (MVP):

| Resource | Operations | Notes |
|----------|-----------|-------|
| Patient | Read, Search | Demographics, identifiers |
| Encounter | Read, Search | Visit records |
| Observation | Read, Search | Lab results, vitals |
| MedicationRequest | Read, Search | Prescriptions |
| DiagnosticReport | Read, Search | Imaging, pathology |
| DocumentReference | Read, Search, Create | Clinical documents |
| Consent | Read, Create, Update | Maps to blockchain consent |
| AuditEvent | Read, Search | Maps to blockchain audit trail |

**Adapter flow**:

```mermaid
sequenceDiagram
    participant EHR as Hospital EHR
    participant FHIR as FHIR Adapter
    participant API as Core API
    participant PG as PostgreSQL
    participant MINIO as MinIO
    participant BC as Blockchain

    Note over EHR,FHIR: Initial data sync (pull)
    FHIR->>EHR: GET /fhir/r4/Patient?_lastUpdated=gt{timestamp}
    EHR-->>FHIR: Bundle of updated patients
    FHIR->>FHIR: Validate FHIR conformance
    FHIR->>API: POST /internal/sync (batch)
    API->>PG: INSERT/UPDATE metadata
    API->>MINIO: PUT encrypted document
    API->>BC: RecordAccess(action: "write", outcome: "success")
    API-->>FHIR: Sync result

    Note over EHR,FHIR: Real-time event (push via subscription)
    EHR->>FHIR: POST /fhir/r4/$process-message (event notification)
    FHIR->>API: POST /internal/event
    API->>API: Process event (same flow)
```

**Hospital connectivity options**:

| Method | Use Case | Security |
|--------|----------|----------|
| **FHIR REST API** (preferred) | Epic MyChart, Cerner Millennium | OAuth 2.0 (SMART on FHIR) |
| **FHIR Subscriptions** | Real-time event notifications | Webhook + HMAC signature |
| **HL7v2 over MLLP** | Legacy systems | VPN + TLS wrapper |
| **Bulk FHIR** ($export) | Initial data migration, batch sync | Backend service auth |

### 4.5 Off-Chain Data Model (PostgreSQL)

**Database**: One CNPG cluster per client (`ehr-{client}-db`), following established pattern of separate clusters per app for security isolation.

```sql
-- Schema: ehr

CREATE TABLE patients (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    external_id     TEXT NOT NULL,           -- Hospital MRN
    fhir_id         TEXT NOT NULL,           -- FHIR Patient resource ID
    organization_id UUID NOT NULL REFERENCES organizations(id),
    encrypted_dek   BYTEA NOT NULL,          -- Patient DEK wrapped with client KEK
    dek_key_id      TEXT NOT NULL,           -- Reference to which KEK version wrapped this
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE(organization_id, external_id)
);

CREATE TABLE organizations (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name            TEXT NOT NULL,
    slug            TEXT NOT NULL UNIQUE,    -- Used in namespace: ehr-{slug}
    ehr_type        TEXT NOT NULL,           -- "epic", "cerner", "meditech", "allscripts", "other"
    fhir_base_url   TEXT,                    -- Hospital FHIR endpoint
    status          TEXT NOT NULL DEFAULT 'onboarding', -- "onboarding", "active", "suspended", "offboarded"
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE documents (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id      UUID NOT NULL REFERENCES patients(id),
    resource_type   TEXT NOT NULL,           -- FHIR resource type
    resource_id     TEXT NOT NULL,           -- FHIR resource ID
    fhir_version    TEXT NOT NULL DEFAULT 'R4',
    minio_bucket    TEXT NOT NULL,
    minio_key       TEXT NOT NULL,
    content_hash    TEXT NOT NULL,           -- SHA-256 of encrypted blob
    plaintext_hash  TEXT NOT NULL,           -- SHA-256 of plaintext (for integrity verification)
    blockchain_tx   TEXT,                    -- Fabric transaction ID recording this hash
    size_bytes      BIGINT NOT NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE(patient_id, resource_type, resource_id)
);

CREATE TABLE sync_state (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    organization_id UUID NOT NULL REFERENCES organizations(id),
    resource_type   TEXT NOT NULL,
    last_sync_at    TIMESTAMPTZ NOT NULL,
    last_fhir_id    TEXT,
    status          TEXT NOT NULL DEFAULT 'idle', -- "idle", "running", "error"
    error_message   TEXT,
    UNIQUE(organization_id, resource_type)
);

-- Indexes
CREATE INDEX idx_patients_org ON patients(organization_id);
CREATE INDEX idx_documents_patient ON documents(patient_id);
CREATE INDEX idx_documents_hash ON documents(content_hash);
CREATE INDEX idx_sync_state_org ON sync_state(organization_id);
```

---

## 5. API Layer (Kong)

### 5.1 API Design

Base URL: `https://api.helixstax.com/ehr/v1`

All requests require a Zitadel-issued JWT in the `Authorization: Bearer` header. Kong validates the JWT before routing.

#### 5.1.1 Patient Endpoints

| Method | Path | Description | Roles |
|--------|------|-------------|-------|
| GET | `/patients/me` | Get own patient profile | patient |
| GET | `/patients/me/consents` | List own consent grants | patient |
| POST | `/patients/me/consents` | Grant new consent | patient |
| DELETE | `/patients/me/consents/{id}` | Revoke consent | patient |
| GET | `/patients/me/audit-trail` | View own audit trail | patient |
| GET | `/patients/me/access-tokens` | List active access tokens for own records | patient |
| DELETE | `/patients/me/access-tokens/{id}` | Revoke an access token | patient |
| GET | `/patients/me/documents` | List own documents | patient |
| GET | `/patients/me/documents/{id}` | Download specific document | patient |

#### 5.1.2 Provider Endpoints

| Method | Path | Description | Roles |
|--------|------|-------------|-------|
| GET | `/providers/me/consents` | List consents granted to me | provider |
| POST | `/providers/access-requests` | Request access to patient records | provider |
| GET | `/providers/access-requests` | List my pending requests | provider |
| POST | `/providers/emergency-access` | Break-the-glass emergency access | provider |
| GET | `/providers/patients/{id}/records` | Get patient records (requires valid token) | provider |
| GET | `/providers/patients/{id}/records/{type}` | Get specific record type | provider |

#### 5.1.3 Hospital Admin Endpoints

| Method | Path | Description | Roles |
|--------|------|-------------|-------|
| GET | `/admin/organization` | Get org configuration | hospital_admin |
| PUT | `/admin/organization` | Update org configuration | hospital_admin |
| GET | `/admin/users` | List org users | hospital_admin |
| POST | `/admin/users` | Provision new user | hospital_admin |
| DELETE | `/admin/users/{id}` | Deprovision user | hospital_admin |
| GET | `/admin/audit-trail` | Org-wide audit trail | hospital_admin, auditor |
| GET | `/admin/emergency-overrides` | List emergency access events | hospital_admin, auditor |
| GET | `/admin/compliance/report` | Generate compliance report | hospital_admin, auditor |
| GET | `/admin/compliance/evidence/{id}` | Download evidence package | auditor |

#### 5.1.4 Platform Admin Endpoints

| Method | Path | Description | Roles |
|--------|------|-------------|-------|
| GET | `/platform/clients` | List all hospital clients | platform_admin |
| POST | `/platform/clients` | Onboard new client | platform_admin |
| GET | `/platform/clients/{id}` | Get client details | platform_admin |
| PUT | `/platform/clients/{id}` | Update client config | platform_admin |
| DELETE | `/platform/clients/{id}` | Offboard client | platform_admin |
| GET | `/platform/health` | Platform health status | platform_admin |
| GET | `/platform/blockchain/status` | Blockchain network status | platform_admin |
| POST | `/platform/blockchain/chaincode/upgrade` | Trigger chaincode upgrade | platform_admin |

#### 5.1.5 Integration Endpoints (Hospital EHR)

| Method | Path | Description | Auth |
|--------|------|-------------|------|
| POST | `/integration/fhir/webhook` | Receive FHIR subscription notifications | HMAC signature |
| POST | `/integration/fhir/batch-sync` | Trigger batch FHIR sync | Service account JWT |
| GET | `/integration/fhir/sync-status` | Check sync status | Service account JWT |
| POST | `/integration/hl7v2` | Receive HL7v2 messages (legacy) | mTLS + service account |

### 5.2 Request/Response Schemas

**Consent Grant Request**:
```json
{
    "providerId": "string (UUID)",
    "recordTypes": ["Patient", "Observation", "MedicationRequest"],
    "purpose": "treatment",
    "expiresAt": "2026-06-26T00:00:00Z",
    "consentDocumentKey": "string (MinIO key to signed consent PDF)"
}
```

**Consent Grant Response** (201 Created):
```json
{
    "id": "uuid",
    "patientId": "uuid",
    "providerId": "uuid",
    "organizationId": "uuid",
    "recordTypes": ["Patient", "Observation", "MedicationRequest"],
    "purpose": "treatment",
    "grantedAt": "2026-03-26T15:00:00Z",
    "expiresAt": "2026-06-26T00:00:00Z",
    "status": "active",
    "blockchainTxId": "fabric-tx-abc123",
    "consentDocumentUrl": "https://api.helixstax.com/ehr/v1/patients/me/documents/consent-xyz"
}
```

**Error Response** (all errors follow this format):
```json
{
    "error": {
        "code": "CONSENT_EXPIRED",
        "message": "The consent grant has expired",
        "details": {
            "consentId": "uuid",
            "expiredAt": "2026-03-25T00:00:00Z"
        },
        "requestId": "req-abc123"
    }
}
```

**Error codes**:

| HTTP Status | Code | Description |
|-------------|------|-------------|
| 400 | `VALIDATION_ERROR` | Request body validation failed |
| 401 | `UNAUTHORIZED` | Missing or invalid JWT |
| 403 | `ACCESS_DENIED` | Valid JWT but insufficient permissions |
| 403 | `CONSENT_REQUIRED` | No active consent for this access |
| 403 | `CONSENT_EXPIRED` | Consent grant has expired |
| 404 | `NOT_FOUND` | Resource does not exist |
| 409 | `CONSENT_EXISTS` | Duplicate consent grant |
| 429 | `RATE_LIMITED` | Too many requests |
| 500 | `INTERNAL_ERROR` | Unexpected server error |
| 502 | `BLOCKCHAIN_ERROR` | Blockchain network unavailable |
| 503 | `EHR_UNAVAILABLE` | Hospital EHR system unreachable |

### 5.3 Kong Configuration

```yaml
# Kong route for EHR API
apiVersion: configuration.konghq.com/v1
kind: KongIngress
metadata:
  name: ehr-api-config
  namespace: kong
spec:
  route:
    strip_path: false
    protocols:
      - https
  upstream:
    hash_on: header
    hash_on_header: x-client-id

---
# JWT validation plugin (Zitadel)
apiVersion: configuration.konghq.com/v1
kind: KongPlugin
metadata:
  name: ehr-jwt-auth
  namespace: kong
spec:
  plugin: jwt
  config:
    claims_to_verify:
      - exp
    key_claim_name: iss
    # Zitadel JWKS endpoint
    # Configured per environment via SealedSecret

---
# Rate limiting per client
apiVersion: configuration.konghq.com/v1
kind: KongPlugin
metadata:
  name: ehr-rate-limit
  namespace: kong
spec:
  plugin: rate-limiting
  config:
    minute: 300        # 300 requests/minute per consumer
    hour: 10000        # 10,000 requests/hour per consumer
    policy: redis      # Use Valkey for distributed rate limiting
    redis_host: valkey-master.valkey.svc.cluster.local
    redis_port: 6379

---
# Request size limit (prevent large payload attacks)
apiVersion: configuration.konghq.com/v1
kind: KongPlugin
metadata:
  name: ehr-request-size
  namespace: kong
spec:
  plugin: request-size-limiting
  config:
    allowed_payload_size: 10  # 10MB max
    size_unit: megabytes

---
# IP restriction for hospital integration endpoints
apiVersion: configuration.konghq.com/v1
kind: KongPlugin
metadata:
  name: ehr-ip-restrict
  namespace: kong
spec:
  plugin: ip-restriction
  config:
    allow:
      # Populated per-client from organization config
```

### 5.4 API Versioning Strategy

- URL-based versioning: `/ehr/v1/`, `/ehr/v2/`
- Breaking changes increment major version
- Non-breaking additions (new fields, new endpoints) within same version
- Deprecated versions supported for minimum 12 months
- Version sunset communicated 6 months in advance via API headers (`Sunset`, `Deprecation`)

---

## 6. Monitoring and Compliance Dashboards (Grafana)

### 6.1 Dashboard Architecture

All dashboards provisioned via ConfigMap with `grafana_dashboard: "1"` label and `grafana_folder` annotation, following established Helix Stax patterns.

| Dashboard | Folder | UID | Audience |
|-----------|--------|-----|----------|
| EHR Platform Overview | EHR Compliance | `ehr-platform-overview` | Platform admin |
| Blockchain Network Health | EHR Compliance | `ehr-blockchain-health` | Platform admin |
| Client Compliance Summary | EHR Compliance | `ehr-client-compliance` | Hospital admin, auditor |
| Access Audit Trail | EHR Compliance | `ehr-audit-trail` | Hospital admin, auditor, patient |
| HIPAA Evidence Dashboard | EHR Compliance | `ehr-hipaa-evidence` | Auditor |
| Anomaly Detection | EHR Compliance | `ehr-anomaly-detection` | Platform admin, hospital admin |

### 6.2 Real-Time Panels

**EHR Platform Overview**:
- Active consent grants (gauge, by client)
- Access requests per hour (time series, by client and outcome)
- Unauthorized access attempts (stat panel, last 24h)
- Smart contract executions per minute (time series, by chaincode)
- Blockchain node health (status map, all peers and orderers)
- Storage utilization (bar gauge, MinIO buckets)
- API response time P50/P95/P99 (time series)
- Active patients (stat panel, by client)

**Blockchain Network Health**:
- Block height (counter, per channel)
- Transaction throughput (time series, TPS)
- Block commit latency (histogram)
- Peer gossip health (status indicators)
- Orderer leader election events (event list)
- CouchDB state database size (bar gauge)
- Chaincode container resource usage (CPU/memory)

**Access Audit Trail** (per-client, filterable):
- Recent access events table (sortable, filterable by patient, accessor, action, outcome)
- Access heat map (time of day vs. day of week)
- Emergency override events (highlighted, separate panel)
- Consent grant/revoke timeline
- Data export events (highlighted)

### 6.3 Compliance Dashboards

**HIPAA Evidence Dashboard**:
- Access control review status (what % of users have been reviewed this quarter)
- Encryption verification (all data at rest encrypted: yes/no per client)
- Backup verification (last successful backup, restore test date)
- Risk assessment status (last assessment date, open findings)
- Breach notification readiness (workflow test date, response time SLA)
- Training completion (% of users completed HIPAA training)
- BAA status per client (signed, pending, expired)

**Anomaly Detection**:
- Access volume anomalies (Z-score > 3 from baseline)
- After-hours access events
- Bulk data export attempts
- Failed authentication spikes
- Geographic access anomalies (access from unusual locations)
- Provider accessing patients outside their department
- Single patient record accessed by many providers in short window

### 6.4 Alert Rules (PrometheusRule)

```yaml
groups:
  - name: ehr-platform-alerts
    rules:
      # Unauthorized access attempt
      - alert: EHRUnauthorizedAccess
        expr: increase(ehr_access_denied_total[5m]) > 10
        for: 0m
        labels:
          severity: critical
          compliance: hipaa
        annotations:
          summary: "High rate of unauthorized access attempts"
          description: "{{ $value }} denied access attempts in the last 5 minutes for org {{ $labels.organization }}"

      # Smart contract failure
      - alert: EHRChaincodeError
        expr: increase(ehr_chaincode_errors_total[5m]) > 0
        for: 0m
        labels:
          severity: critical
        annotations:
          summary: "Chaincode execution failure"
          description: "Chaincode {{ $labels.chaincode }} failed: {{ $labels.error_type }}"

      # Blockchain node down
      - alert: EHRPeerDown
        expr: up{job="fabric-peer"} == 0
        for: 2m
        labels:
          severity: critical
        annotations:
          summary: "Fabric peer {{ $labels.instance }} is down"

      # Orderer node down
      - alert: EHROrdererDown
        expr: up{job="fabric-orderer"} == 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "Fabric orderer {{ $labels.instance }} is down"

      # Storage threshold
      - alert: EHRStorageHigh
        expr: minio_bucket_usage_total_bytes{bucket=~"ehr-.*"} / minio_bucket_quota_total_bytes{bucket=~"ehr-.*"} > 0.85
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "EHR storage bucket {{ $labels.bucket }} is above 85%"

      # Emergency override spike
      - alert: EHREmergencyOverrideSpike
        expr: increase(ehr_emergency_override_total[1h]) > 5
        for: 0m
        labels:
          severity: warning
          compliance: hipaa
        annotations:
          summary: "Unusual number of emergency overrides"
          description: "{{ $value }} emergency overrides in the last hour for org {{ $labels.organization }}"

      # FHIR sync failure
      - alert: EHRSyncFailure
        expr: ehr_sync_status{status="error"} == 1
        for: 15m
        labels:
          severity: warning
        annotations:
          summary: "FHIR sync failing for org {{ $labels.organization }}, resource {{ $labels.resource_type }}"

      # Blockchain consensus degraded
      - alert: EHRConsensusDown
        expr: count(up{job="fabric-orderer"} == 1) < 2
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "Fabric Raft consensus degraded - fewer than 2 orderers available"
```

### 6.5 Metrics Collection

**Prometheus scrape targets**:

| Target | Metrics Port | Path | Interval |
|--------|-------------|------|----------|
| Fabric Peers | 9443 | /metrics | 15s |
| Fabric Orderers | 8443 | /metrics | 15s |
| CouchDB | 9984 | /_node/_local/_stats | 30s |
| Core API | 8080 | /metrics | 15s |
| FHIR Adapter | 8081 | /metrics | 30s |
| Kong | 8001 | /metrics | 15s |
| MinIO | 9000 | /minio/v2/metrics/cluster | 30s |

**Custom metrics exposed by Core API**:

| Metric | Type | Labels | Description |
|--------|------|--------|-------------|
| `ehr_consent_grants_total` | counter | org, purpose, action(grant/revoke) | Total consent operations |
| `ehr_access_requests_total` | counter | org, outcome(success/denied/emergency) | Total access attempts |
| `ehr_access_denied_total` | counter | org, reason | Denied access attempts |
| `ehr_emergency_override_total` | counter | org | Emergency access events |
| `ehr_chaincode_duration_seconds` | histogram | chaincode, function | Chaincode execution latency |
| `ehr_chaincode_errors_total` | counter | chaincode, error_type | Chaincode failures |
| `ehr_fhir_sync_duration_seconds` | histogram | org, resource_type | FHIR sync duration |
| `ehr_documents_total` | gauge | org, resource_type | Total documents stored |
| `ehr_active_tokens_total` | gauge | org | Currently active access tokens |

**Loki log collection**:

All pods in `ehr-*` namespaces have structured JSON logging. Loki labels:
- `namespace`, `pod`, `container` (standard)
- `org_id`, `patient_id` (from structured log fields, used for filtering)
- `action`, `outcome` (from audit log entries)

---

## 7. Automation Layer (n8n)

### 7.1 Workflow Catalog

| # | Workflow | Trigger | Frequency | Critical Path |
|---|----------|---------|-----------|---------------|
| 1 | Patient Onboarding | API webhook | On demand | Yes |
| 2 | Provider Access Request/Approval | API webhook | On demand | Yes |
| 3 | Automatic Access Revocation | Cron | Every 15 minutes | Yes |
| 4 | Emergency Override Alert | API webhook | On demand | Yes |
| 5 | Daily Compliance Summary | Cron | Daily 06:00 UTC | No |
| 6 | Monthly HIPAA Evidence Package | Cron | 1st of month | No |
| 7 | Anomaly Detection Pipeline | Cron | Every 5 minutes | No |
| 8 | Backup Verification | Cron | Daily 02:00 UTC | No |
| 9 | Certificate Rotation | Cron | 30 days before expiry | Yes |
| 10 | Client Onboarding | API webhook | On demand | Yes |
| 11 | FHIR Sync Monitor | Cron | Every 10 minutes | No |
| 12 | Breach Notification | API webhook | On demand | Yes |

### 7.2 Critical Workflow Designs

#### Workflow 1: Patient Onboarding

```
Trigger: POST /n8n/webhook/patient-onboard
    |
    v
Validate patient data (JSON schema)
    |
    v
Generate patient DEK (AES-256 key)
    |
    v
Wrap DEK with client KEK (from SealedSecret)
    |
    v
Store wrapped DEK in PostgreSQL (patients table)
    |
    v
Register patient identity in Zitadel
    (role: patient, org: {client})
    |
    v
Record onboarding event in blockchain (audit-cc)
    |
    v
Notify patient (email via Zitadel actions)
    |
    v
Return: patient ID, Zitadel user ID
```

#### Workflow 2: Provider Access Request -> Approval -> Smart Contract Update

```
Trigger: POST /n8n/webhook/access-request
    |
    v
Validate request (provider ID, patient ID, purpose, record types)
    |
    v
Check existing consent (blockchain: consent-cc.CheckAccess)
    |
    +-- Consent exists and active --> Issue access token (token-cc.IssueToken)
    |                                     |
    |                                     v
    |                                 Return token to provider
    |
    +-- No consent --> Create pending request in PostgreSQL
                          |
                          v
                       Notify patient (push notification / email)
                          |
                          v
                       Wait for patient response (callback webhook)
                          |
                          +-- Approved --> GrantConsent (blockchain)
                          |                   |
                          |                   v
                          |               IssueToken (blockchain)
                          |                   |
                          |                   v
                          |               Notify provider
                          |
                          +-- Denied --> Record denial
                          |                |
                          |                v
                          |            Notify provider
                          |
                          +-- Timeout (48h) --> Auto-deny
                                               |
                                               v
                                           Notify both parties
```

#### Workflow 12: HIPAA Breach Notification

```
Trigger: POST /n8n/webhook/breach-detected
    |
    v
Classify breach severity (# records, data types, risk level)
    |
    v
Create incident record (PostgreSQL)
    |
    v
Lock affected patient accounts (Zitadel: set account locked)
    |
    v
Generate affected patient list
    |
    +-- [PARALLEL]
    |   |
    |   +-- Notify affected patients (within 60 days per HIPAA)
    |   |       Email via Zitadel actions
    |   |       Generate notification letter (PDF)
    |   |
    |   +-- Notify HHS (if >500 records)
    |   |       Generate HHS breach report
    |   |       Submit via HHS breach portal API
    |   |
    |   +-- Notify media (if >500 records in single state)
    |   |       Generate press release template
    |   |
    |   +-- Notify Helix Stax compliance team
    |       Rocket.Chat alert
    |       Create ClickUp incident task
    |
    v
Record all notifications in blockchain (audit-cc)
    |
    v
Schedule 30-day follow-up review
```

### 7.3 n8n-to-Hyperledger Connection

n8n connects to the blockchain through the **Core API** (never directly to Fabric peers).

```
n8n --> HTTP Request node --> Core API /internal/blockchain/*
                                |
                                v
                          Core API (Go)
                                |
                                v
                          Fabric Go SDK
                                |
                                v
                          Fabric Peer (chaincode)
```

Internal blockchain endpoints (not exposed via Kong, only accessible within cluster):

| Method | Path | Description |
|--------|------|-------------|
| POST | `/internal/blockchain/consent/grant` | Grant consent |
| POST | `/internal/blockchain/consent/revoke` | Revoke consent |
| GET | `/internal/blockchain/consent/check` | Check access |
| POST | `/internal/blockchain/audit/record` | Record audit entry |
| GET | `/internal/blockchain/audit/query` | Query audit trail |
| POST | `/internal/blockchain/token/issue` | Issue access token |
| POST | `/internal/blockchain/token/validate` | Validate token |

### 7.4 n8n-to-Hospital FHIR Connection

n8n does NOT connect directly to hospital FHIR endpoints. All hospital communication goes through the FHIR Adapter, which handles:
- OAuth 2.0 / SMART on FHIR token management
- FHIR conformance validation
- Rate limiting toward hospital systems
- Error handling and retry logic

n8n triggers sync operations via the Core API:

| Method | Path | Description |
|--------|------|-------------|
| POST | `/internal/fhir/sync` | Trigger sync for specific org + resource type |
| GET | `/internal/fhir/sync/status` | Check sync status |

---

## 8. Identity Layer (Zitadel)

### 8.1 Organization Structure

```
Zitadel Instance (zitadel.helixstax.net)
|
+-- Organization: Helix Stax (platform)
|   |
|   +-- Project: EHR Platform
|       +-- Application: EHR Core API (service account)
|       +-- Application: EHR Patient App (PKCE)
|       +-- Application: EHR Provider Portal (PKCE)
|       +-- Application: EHR Admin Console (PKCE)
|       +-- Application: n8n Integration (service account)
|       +-- Application: Grafana (OIDC)
|
+-- Organization: {Hospital Client 1}
|   +-- Users: hospital staff provisioned via AD federation
|   +-- Roles: doctor, nurse, hospital_admin, auditor
|
+-- Organization: {Hospital Client 2}
    +-- Users: ...
    +-- Roles: ...
```

### 8.2 Role Definitions

| Role | Scope | Permissions |
|------|-------|------------|
| `patient` | Own records only | View own audit trail, grant/revoke consent, view own documents |
| `doctor` | Patients with active consent | Request access, view records, emergency override |
| `nurse` | Patients with active consent | Request access, view records (subset), emergency override |
| `hospital_admin` | Organization-wide | Manage users, view org audit trail, generate compliance reports |
| `auditor` | Organization-wide (read-only) | View all audit trails, generate evidence packages, access compliance dashboards |
| `platform_admin` | All organizations | Manage clients, view platform health, upgrade chaincode, manage blockchain network |

### 8.3 MFA Requirements

| Role | MFA Requirement | Method |
|------|----------------|--------|
| `patient` | Optional (recommended) | TOTP, WebAuthn, SMS |
| `doctor` | Required | TOTP or WebAuthn |
| `nurse` | Required | TOTP or WebAuthn |
| `hospital_admin` | Required | WebAuthn (hardware key preferred) |
| `auditor` | Required | WebAuthn (hardware key required) |
| `platform_admin` | Required | WebAuthn (hardware key required) |

### 8.4 Hospital AD/LDAP Federation

Zitadel supports LDAP and SAML identity providers per organization.

**Per-client configuration**:
1. Create organization in Zitadel for the hospital
2. Configure LDAP IdP pointing to hospital's Active Directory (via Cloudflare Tunnel or VPN)
3. Map AD groups to Zitadel roles:
   - `CN=Physicians` -> `doctor`
   - `CN=Nursing` -> `nurse`
   - `CN=IT-Admin` -> `hospital_admin`
   - `CN=Compliance` -> `auditor`
4. Enable JIT (Just-in-Time) provisioning: users created on first login
5. Configure deprovisioning: disabled AD accounts deactivated in Zitadel within 15 minutes (n8n sync workflow)

**Alternative: SAML 2.0 federation** for hospitals that expose SAML (ADFS, Okta, Azure AD):
1. Configure SAML IdP in Zitadel org settings
2. Map SAML attributes to Zitadel roles
3. Same JIT provisioning and deprovisioning

### 8.5 Token Design

| Token Type | Lifetime | Audience | Claims |
|------------|----------|----------|--------|
| Access token (patient app) | 15 minutes | ehr-api | sub, org_id, roles[], patient_id |
| Access token (provider portal) | 15 minutes | ehr-api | sub, org_id, roles[], provider_id, department |
| Access token (admin console) | 15 minutes | ehr-api | sub, org_id, roles[] |
| Refresh token | 8 hours (sliding) | zitadel | sub |
| Service account token (Core API) | 1 hour | internal | sub, org_id, service_type |
| Service account token (n8n) | 1 hour | internal | sub, service_type |

---

## 9. Client Isolation (K3s)

### 9.1 Isolation Model

**Decision**: Per-client namespace (NOT per-client cluster).

| Option | Pros | Cons | Verdict |
|--------|------|------|---------|
| **Per-client namespace** | Resource efficient, shared blockchain infra, simpler ops | Namespace-level isolation only, shared control plane | **Selected** |
| Per-client cluster | Strongest isolation | Very expensive, operational nightmare at scale | Rejected |
| Per-client vCluster | Good isolation, shared hardware | Added complexity, vCluster overhead | Future option for high-security clients |

**Rationale**: The blockchain layer is shared by design (peers in the platform org participate in all channels). Per-client namespaces provide sufficient isolation for the API, FHIR adapter, and database layers. Network policies enforce hard boundaries.

### 9.2 Namespace Layout

```
Namespaces:
  ehr-blockchain          # Shared: orderers, platform peers, Fabric CA
  ehr-{client-slug}       # Per-client: Core API, FHIR adapter, client peer, CNPG cluster
  kong                    # Shared: Kong gateway
  identity                # Shared: Zitadel
  monitoring              # Shared: Prometheus, Grafana, Loki
  automation              # Shared: n8n
  storage                 # Shared: MinIO
```

### 9.3 Network Policies

```yaml
# Default deny all ingress/egress in client namespaces
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-all
  namespace: ehr-{client}
spec:
  podSelector: {}
  policyTypes:
    - Ingress
    - Egress

---
# Allow Core API to receive from Kong
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-kong-to-api
  namespace: ehr-{client}
spec:
  podSelector:
    matchLabels:
      app: core-api
  policyTypes:
    - Ingress
  ingress:
    - from:
        - namespaceSelector:
            matchLabels:
              name: kong
      ports:
        - port: 8080
          protocol: TCP

---
# Allow Core API to reach blockchain peers
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-api-to-blockchain
  namespace: ehr-{client}
spec:
  podSelector:
    matchLabels:
      app: core-api
  policyTypes:
    - Egress
  egress:
    - to:
        - namespaceSelector:
            matchLabels:
              name: ehr-blockchain
      ports:
        - port: 7051  # Peer
          protocol: TCP
        - port: 7050  # Orderer
          protocol: TCP

---
# Allow Core API to reach own CNPG cluster
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-api-to-db
  namespace: ehr-{client}
spec:
  podSelector:
    matchLabels:
      app: core-api
  policyTypes:
    - Egress
  egress:
    - to:
        - podSelector:
            matchLabels:
              cnpg.io/cluster: ehr-{client}-db
      ports:
        - port: 5432
          protocol: TCP

---
# Allow Core API to reach MinIO
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-api-to-minio
  namespace: ehr-{client}
spec:
  podSelector:
    matchLabels:
      app: core-api
  policyTypes:
    - Egress
  egress:
    - to:
        - namespaceSelector:
            matchLabels:
              name: storage
      ports:
        - port: 9000
          protocol: TCP

---
# Block cross-client communication
# (implicit via default-deny + specific allows above)
```

### 9.4 Resource Quotas

```yaml
apiVersion: v1
kind: ResourceQuota
metadata:
  name: ehr-client-quota
  namespace: ehr-{client}
spec:
  hard:
    # Tier-based (see business model section)
    requests.cpu: "2"        # Starter
    requests.memory: "4Gi"   # Starter
    limits.cpu: "4"          # Starter
    limits.memory: "8Gi"     # Starter
    persistentvolumeclaims: "10"
    services: "10"
    pods: "20"
```

| Tier | CPU Request | Memory Request | CPU Limit | Memory Limit | PVCs | Pods |
|------|------------|---------------|-----------|--------------|------|------|
| Starter | 2 | 4Gi | 4 | 8Gi | 10 | 20 |
| Professional | 4 | 8Gi | 8 | 16Gi | 20 | 40 |
| Enterprise | 8 | 16Gi | 16 | 32Gi | 50 | 100 |

### 9.5 Client Onboarding Sequence

```mermaid
sequenceDiagram
    participant Admin as Platform Admin
    participant API as Core API
    participant Zitadel as Zitadel
    participant K8s as K3s
    participant Fabric as Blockchain
    participant n8n as n8n
    participant GitLab as GitLab

    Admin->>API: POST /platform/clients (org details)
    API->>Zitadel: Create organization
    API->>Zitadel: Configure LDAP/SAML federation
    API->>Zitadel: Create default roles + admin user

    API->>GitLab: Create client directory in gitops repo
    GitLab->>K8s: ArgoCD syncs new namespace + resources
    Note over K8s: Creates: namespace, NetworkPolicy, ResourceQuota, CNPG cluster, Core API, FHIR Adapter

    API->>Fabric: Create channel (consent-{client})
    API->>Fabric: Join platform peers to channel
    API->>Fabric: Deploy client peer
    API->>Fabric: Install + approve chaincode on channel
    API->>Fabric: Join client peer to channel

    API->>n8n: Trigger onboarding workflow
    n8n->>n8n: Configure FHIR sync schedule
    n8n->>n8n: Configure compliance report schedule
    n8n->>n8n: Run initial FHIR sync

    API-->>Admin: Client onboarded (status: active)
```

**Estimated onboarding time**: 30-60 minutes (automated), +1-2 weeks for hospital FHIR endpoint setup and AD federation testing.

---

## 10. Deployment Pipeline (GitLab + ArgoCD)

### 10.1 Repository Structure

```
helix-ehr-platform/
  .gitlab-ci.yml                  # Root CI config
  chaincode/
    consent-cc/
      main.go
      consent.go
      consent_test.go
      go.mod
      Dockerfile
      .gitlab-ci.yml              # Chaincode-specific pipeline
    audit-cc/
      main.go
      audit.go
      audit_test.go
      go.mod
      Dockerfile
      .gitlab-ci.yml
    token-cc/
      main.go
      token.go
      token_test.go
      go.mod
      Dockerfile
      .gitlab-ci.yml
  services/
    core-api/
      cmd/server/main.go
      internal/
        blockchain/               # Fabric SDK client
        fhir/                     # FHIR adapter
        consent/                  # Consent service
        audit/                    # Audit service
        token/                    # Token service
        storage/                  # MinIO client
        db/                       # PostgreSQL repositories
      go.mod
      Dockerfile
      .gitlab-ci.yml
  gitops/
    blockchain/                   # Fabric network manifests
    clients/                      # Per-client overlays
    platform/                     # Shared platform manifests
    monitoring/                   # Grafana dashboards, PrometheusRules
    automation/                   # n8n workflow exports
  docs/
    api/                          # OpenAPI specs
    architecture/                 # This document
    runbooks/                     # Operational procedures
    compliance/                   # HIPAA mapping, BAA templates
```

### 10.2 CI Pipeline (GitLab)

**Chaincode pipeline** (per chaincode):

```yaml
stages:
  - lint
  - test
  - build
  - package
  - deploy-staging
  - integration-test
  - deploy-production

lint:
  stage: lint
  image: golangci/golangci-lint:latest
  script:
    - golangci-lint run ./...

unit-test:
  stage: test
  image: golang:1.22
  script:
    - go test -v -race -coverprofile=coverage.out ./...
    - go tool cover -func=coverage.out
  coverage: '/total:\s+\(statements\)\s+(\d+.\d+)%/'
  artifacts:
    reports:
      coverage_report:
        coverage_format: cobertura
        path: coverage.xml

build:
  stage: build
  image: docker:latest
  services:
    - docker:dind
  script:
    - docker build -t harbor.helixstax.net/ehr/${CI_PROJECT_NAME}:${CI_COMMIT_SHA} .
    - docker push harbor.helixstax.net/ehr/${CI_PROJECT_NAME}:${CI_COMMIT_SHA}

package-chaincode:
  stage: package
  image: hyperledger/fabric-tools:2.5
  script:
    - peer lifecycle chaincode package ${CI_PROJECT_NAME}.tar.gz
        --path .
        --lang golang
        --label ${CI_PROJECT_NAME}_${CI_COMMIT_SHA}
  artifacts:
    paths:
      - ${CI_PROJECT_NAME}.tar.gz

deploy-staging:
  stage: deploy-staging
  script:
    - # Install on staging peers
    - # Approve for staging channel
    - # Commit chaincode definition
  environment:
    name: staging
  when: manual

integration-test:
  stage: integration-test
  script:
    - # Run integration tests against staging blockchain
    - go test -v -tags=integration ./...
  needs:
    - deploy-staging

deploy-production:
  stage: deploy-production
  script:
    - # Install on production peers
    - # Approve for production channel
    - # Commit chaincode definition
  environment:
    name: production
  when: manual
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
```

**Core API pipeline**:

```yaml
stages:
  - lint
  - test
  - build
  - scan
  - deploy

lint:
  stage: lint
  script:
    - golangci-lint run ./...

test:
  stage: test
  services:
    - postgres:16
  variables:
    POSTGRES_DB: ehr_test
    POSTGRES_USER: test
    POSTGRES_PASSWORD: test
  script:
    - go test -v -race -coverprofile=coverage.out ./...

build:
  stage: build
  script:
    - docker build -t harbor.helixstax.net/ehr/core-api:${CI_COMMIT_SHA} .
    - docker push harbor.helixstax.net/ehr/core-api:${CI_COMMIT_SHA}

trivy-scan:
  stage: scan
  image: aquasec/trivy:latest
  script:
    - trivy image --severity HIGH,CRITICAL --exit-code 1
        harbor.helixstax.net/ehr/core-api:${CI_COMMIT_SHA}

deploy:
  stage: deploy
  script:
    - # Update image tag in gitops/platform/core-api/
    - # ArgoCD auto-syncs
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
```

### 10.3 Smart Contract Upgrade Strategy

**Blue-green is not possible** with Fabric chaincode (chaincode definitions are committed to the channel and all peers must agree). Instead, Fabric uses a **lifecycle upgrade process**:

1. **Package** new chaincode version
2. **Install** on all endorsing peers (new version runs alongside old)
3. **Approve** new definition from each org (each org's admin approves)
4. **Commit** new definition to channel (requires majority approval)
5. **Old version stops**, new version takes over

**Rollback**: Repeat the lifecycle process with the previous version. Fabric retains all installed versions.

**Safeguards**:
- Staging channel tested first
- Integration tests must pass before production approval
- Each org must independently approve (Helix Stax + hospital)
- Chaincode init function validates state migration compatibility

### 10.4 ArgoCD Applications

All ArgoCD applications use the existing Devtron-managed ArgoCD instance.

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: ehr-platform
  namespace: devtron
spec:
  project: ehr
  source:
    repoURL: https://gitlab.helixstax.net/ehr/helix-ehr-platform.git
    targetRevision: main
    path: gitops/platform
  destination:
    server: https://kubernetes.default.svc
    namespace: ehr-blockchain
  syncPolicy:
    automated:
      prune: false    # Never auto-delete blockchain resources
      selfHeal: true
    syncOptions:
      - CreateNamespace=true

---
# Per-client application (templated)
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: ehr-client-{slug}
  namespace: devtron
spec:
  project: ehr
  source:
    repoURL: https://gitlab.helixstax.net/ehr/helix-ehr-platform.git
    targetRevision: main
    path: gitops/clients/{slug}
  destination:
    server: https://kubernetes.default.svc
    namespace: ehr-{slug}
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=true
```

---

## 11. Security Architecture

### 11.1 End-to-End Encryption Flow

```mermaid
flowchart TD
    subgraph Edge["Cloudflare Edge"]
        CF[Cloudflare WAF + DDoS]
    end

    subgraph Cluster["K3s Cluster"]
        subgraph Ingress["Ingress"]
            T[Traefik - TLS termination]
        end

        subgraph API["API Layer"]
            K[Kong - JWT validation]
            CA[Core API - business logic]
        end

        subgraph Blockchain["Blockchain"]
            P1[Peer 1 - mTLS]
            P2[Peer 2 - mTLS]
            O[Orderer - mTLS]
        end

        subgraph Data["Data Layer"]
            PG[(PostgreSQL - TDE via LUKS)]
            M[(MinIO - SSE-C AES-256)]
        end
    end

    subgraph Hospital["Hospital Network"]
        EHR[EHR System]
        AD[Active Directory]
    end

    Patient((Patient)) -->|HTTPS TLS 1.3| CF
    Provider((Provider)) -->|HTTPS TLS 1.3| CF
    CF -->|Origin cert| T
    T -->|Cluster TLS| K
    K -->|Pod-to-pod| CA
    CA -->|mTLS| P1
    CA -->|mTLS| P2
    P1 -->|mTLS| O
    P2 -->|mTLS| O
    CA -->|TLS| PG
    CA -->|TLS + SSE-C| M
    CA -->|HTTPS/mTLS| EHR
    CA -->|LDAPS| AD

    style CF fill:#f5a623
    style T fill:#4a90d9
    style K fill:#7ed321
    style CA fill:#50e3c2
    style P1 fill:#bd10e0
    style P2 fill:#bd10e0
    style O fill:#bd10e0
    style PG fill:#d0021b
    style M fill:#d0021b
```

### 11.2 Trust Boundaries

| Boundary | Between | Controls |
|----------|---------|----------|
| **Internet -> Edge** | Public internet and Cloudflare | Cloudflare WAF, Bot Fight Mode, DDoS protection |
| **Edge -> Cluster** | Cloudflare and K3s | Cloudflare Tunnel (no open ports), origin certificates |
| **Cluster -> Client NS** | Shared infra and per-client namespaces | NetworkPolicy, RBAC, ResourceQuota |
| **Client NS -> Blockchain** | Client APIs and shared blockchain | Fabric MSP certificates, channel access control |
| **API -> Hospital** | Platform and hospital networks | mTLS, SMART on FHIR OAuth, VPN/Tunnel |
| **Admin -> Cluster** | Admin workstations and K3s API | Cloudflare Zero Trust, Zitadel MFA, kubectl RBAC |

### 11.3 Certificate Management

| Certificate Type | Issuer | Lifetime | Rotation | Storage |
|-----------------|--------|----------|----------|---------|
| Edge TLS (public) | Cloudflare | Auto | Auto | Cloudflare |
| Origin TLS (Traefik) | Cloudflare Origin CA | 15 years | Manual | SealedSecret |
| Fabric MSP (peers) | Fabric CA | 1 year | n8n workflow | Fabric CA + SealedSecret |
| Fabric TLS (peers) | Fabric CA | 1 year | n8n workflow | Fabric CA + SealedSecret |
| Fabric Admin certs | Fabric CA | 1 year | n8n workflow | SealedSecret |
| PostgreSQL TLS | cert-manager (internal CA) | 90 days | Auto | K8s Secret |
| MinIO TLS | cert-manager (internal CA) | 90 days | Auto | K8s Secret |
| Service-to-service mTLS | cert-manager (internal CA) | 24 hours | Auto | K8s Secret |

### 11.4 Penetration Testing Scope

| Area | Test Type | Frequency | Tools |
|------|----------|-----------|-------|
| Kong API endpoints | API fuzzing, injection testing | Quarterly | OWASP ZAP, Burp Suite |
| Fabric network | Network segmentation validation | Semi-annually | Nmap, custom scripts |
| Smart contracts | Logic vulnerabilities, reentrancy | Per upgrade | Manual review + Hyperledger Caliper |
| FHIR adapter | FHIR conformance + injection | Quarterly | FHIR validation suite + OWASP ZAP |
| Patient app | OWASP Mobile Top 10 | Semi-annually | MobSF, Burp Suite |
| Infrastructure | K8s CIS benchmark, container escape | Quarterly | kube-bench, Trivy, NeuVector |

### 11.5 Incident Response for Healthcare Data Breach

```
Detection (automated or manual)
    |
    v
Containment (within 1 hour)
    - Lock affected accounts (Zitadel)
    - Revoke compromised tokens (blockchain)
    - Isolate affected namespace (NetworkPolicy update)
    - Preserve evidence (snapshot affected pods and logs)
    |
    v
Assessment (within 24 hours)
    - Determine scope: which patients, which data, which access
    - Query blockchain audit trail for unauthorized access
    - Cross-reference with Loki logs
    - Determine if PHI was actually accessed or just exposed
    |
    v
Classification
    - Was PHI involved? (triggers HIPAA breach notification)
    - Number of affected individuals
    - Type of data compromised
    - Risk of harm assessment
    |
    v
Notification (per HIPAA timeline)
    - Individual notice: without unreasonable delay, no later than 60 days
    - HHS notice: if >500 individuals, within 60 days
    - Media notice: if >500 individuals in a single state/jurisdiction
    - (All triggered by n8n Breach Notification workflow)
    |
    v
Remediation
    - Rotate all affected keys and certificates
    - Patch vulnerability that was exploited
    - Update NetworkPolicies if lateral movement occurred
    - Re-run CIS benchmark scan
    |
    v
Post-Incident
    - Document root cause analysis
    - Update incident response procedures
    - Retrain affected staff
    - Schedule follow-up audit
```

---

## 12. Deployment Strategy

### 12.1 Kubernetes Manifest Structure

```
gitops/
  platform/
    namespace.yaml                # ehr-blockchain namespace
    fabric-ca/
      deployment.yaml
      service.yaml
      pvc.yaml
      sealed-secret.yaml
    orderers/
      statefulset.yaml            # 3 orderers
      service.yaml
      pvc.yaml
      configmap.yaml              # orderer config
    platform-peers/
      statefulset.yaml            # 2 peers
      service.yaml
      pvc.yaml
      couchdb-statefulset.yaml
      configmap.yaml              # core.yaml, peer config
    monitoring/
      servicemonitor-peers.yaml
      servicemonitor-orderers.yaml
      prometheusrule.yaml
      grafana-dashboards/
        ehr-platform-overview.json
        ehr-blockchain-health.json
        ehr-anomaly-detection.json
    kong/
      kongplugin-jwt.yaml
      kongplugin-ratelimit.yaml
      kongplugin-requestsize.yaml
      kongingress.yaml

  clients/
    _template/                    # Kustomize base for new clients
      kustomization.yaml
      namespace.yaml
      networkpolicy.yaml
      resourcequota.yaml
      core-api/
        deployment.yaml
        service.yaml
        sealed-secret.yaml
      fhir-adapter/
        deployment.yaml
        service.yaml
        sealed-secret.yaml
      cnpg/
        cluster.yaml              # CNPG Cluster CR
      peer/
        statefulset.yaml
        couchdb-statefulset.yaml
        service.yaml
      monitoring/
        grafana-dashboards/
          ehr-client-compliance.json
          ehr-audit-trail.json

    {client-slug}/
      kustomization.yaml          # Overlays on _template
      patches/
        core-api-config.yaml      # Client-specific env
        fhir-adapter-config.yaml  # Hospital FHIR endpoint
        resourcequota.yaml        # Tier-specific limits
```

### 12.2 Resource Budget

**Total platform overhead** (excluding per-client):

| Component | Pods | CPU Request | Memory Request | Storage |
|-----------|------|-------------|----------------|---------|
| Fabric Orderers (3) | 3 | 750m | 1.5Gi | 30Gi |
| Fabric CA | 1 | 100m | 256Mi | 5Gi |
| Platform Peers (2) | 2 | 1000m | 2Gi | 40Gi |
| CouchDB (2) | 2 | 500m | 1Gi | 20Gi |
| **Platform Total** | **8** | **2350m** | **4756Mi** | **95Gi** |

**Per-client overhead**:

| Component | Pods | CPU Request | Memory Request | Storage |
|-----------|------|-------------|----------------|---------|
| Client Peer | 1 | 500m | 1Gi | 20Gi |
| Client CouchDB | 1 | 250m | 512Mi | 10Gi |
| Core API | 2 | 500m | 512Mi | - |
| FHIR Adapter | 1 | 250m | 256Mi | - |
| CNPG Cluster (1 primary) | 1 | 500m | 1Gi | 20Gi |
| **Per-Client Total** | **6** | **2000m** | **3280Mi** | **50Gi** |

**Cost projection**:

| Clients | Total CPU | Total RAM | Hetzner Config | Est. Monthly Cost |
|---------|-----------|-----------|----------------|-------------------|
| 1 (MVP) | 4.35 vCPU | 8Gi | Existing forge (64GB) | $0 (existing) |
| 5 | 12.35 vCPU | 21Gi | Existing + 1x CX41 | +$20/mo |
| 10 | 22.35 vCPU | 37Gi | Existing + 2x CX41 | +$40/mo |
| 25 | 52.35 vCPU | 87Gi | 3x dedicated servers | +$150/mo |

---

## 13. Business Model

### 13.1 Pricing Tiers

| | Starter | Professional | Enterprise |
|---|---------|-------------|-----------|
| **Monthly Price** | $2,500/mo | $5,000/mo | $12,000/mo |
| **Setup Fee** | $5,000 | $10,000 | $25,000 |
| **Patients** | Up to 10,000 | Up to 50,000 | Unlimited |
| **Providers** | Up to 100 | Up to 500 | Unlimited |
| **FHIR Resources** | 5 types | All types | All types + custom |
| **Storage** | 100 GB | 500 GB | 2 TB + overages |
| **Compliance Reports** | Monthly | Weekly | Daily + on-demand |
| **SLA** | 99.5% uptime | 99.9% uptime | 99.95% uptime |
| **Support** | Email (24h) | Email + chat (4h) | Dedicated (1h) |
| **AD Federation** | SAML only | SAML + LDAP | SAML + LDAP + custom |
| **Blockchain Peers** | 1 (shared infra) | 1 dedicated | 2+ dedicated |
| **Custom Dashboards** | No | 3 included | Unlimited |
| **Anomaly Detection** | Basic alerts | ML-based | ML + custom rules |
| **Pen Testing** | Annual (shared) | Semi-annual (shared) | Quarterly (dedicated) |
| **CTGA Assessment** | N/A | Annual included | Quarterly included |

### 13.2 Onboarding Timeline

| Week | Activity | Responsible |
|------|----------|-------------|
| 1 | Kickoff, BAA signing, requirements gathering | Account manager |
| 1-2 | CTGA assessment (baseline score) | Consultant |
| 2 | Zitadel org setup, AD/SAML federation testing | Platform admin |
| 2-3 | FHIR endpoint configuration with hospital IT | DevOps + hospital IT |
| 3 | Namespace provisioning, blockchain channel creation | Automated (n8n) |
| 3-4 | Initial data sync, validation, UAT | Hospital IT + users |
| 4 | Go-live, monitoring verification | Platform admin |
| 4+ | Ongoing: compliance reports, CTGA re-assessment | Account manager |

### 13.3 SLA Definitions

| Metric | Starter | Professional | Enterprise |
|--------|---------|-------------|-----------|
| Platform uptime | 99.5% | 99.9% | 99.95% |
| API response time (P95) | <500ms | <200ms | <100ms |
| Blockchain commit latency (P95) | <5s | <3s | <2s |
| FHIR sync frequency | Every 4 hours | Every 1 hour | Every 15 minutes |
| Incident response time | 24 hours | 4 hours | 1 hour |
| Backup RPO | 24 hours | 4 hours | 1 hour |
| Backup RTO | 8 hours | 2 hours | 30 minutes |

### 13.4 CTGA Integration

The CTGA framework scores drive recommendations for platform tier:

| CTGA Score | Interpretation | Recommended Tier |
|------------|---------------|-----------------|
| 100-300 | Basic: Paper-based compliance, no automation | Starter + CTGA remediation consulting |
| 301-500 | Developing: Some automation, gaps in audit trail | Professional |
| 501-700 | Established: Good automation, needs interoperability | Professional + interop add-on |
| 701-900 | Advanced: Full automation, proactive compliance | Enterprise |

Each tier includes CTGA reassessment at defined intervals. Score improvements directly correlate with platform feature adoption, providing tangible ROI for clients.

---

## 14. Architecture Decision Records

### ADR-EHR-001: Hyperledger Fabric over alternatives

**Status**: Accepted
**Decision**: Use Hyperledger Fabric 2.5 for the blockchain layer.
**Rationale**: Only permissioned blockchain suitable for HIPAA. Private channels per hospital. Go chaincode aligns with platform language. No cryptocurrency overhead. Mature healthcare adoption. Linux Foundation governance.
**Alternatives**: Besu (Ethereum-compatible but gas overhead), Corda (licensing concerns), Quorum (less mature permissioned model), PostgreSQL audit tables (not immutable).
**Consequences**: Complex to operate (orderers, CAs, MSP certificates). Requires Fabric-specific expertise for chaincode development. Higher initial resource requirements than database-only approach.

### ADR-EHR-002: Per-client namespace over per-client cluster

**Status**: Accepted
**Decision**: Isolate hospital clients using Kubernetes namespaces, not separate clusters.
**Rationale**: The blockchain layer is inherently shared (platform peers participate in all channels). Resource efficiency at small scale. NetworkPolicies provide sufficient isolation for API and data layers. vCluster remains a future upgrade path for high-security clients.
**Alternatives**: Per-client cluster (operational nightmare), vCluster (added complexity premature).
**Consequences**: Shared control plane means a K8s vulnerability affects all clients. Must enforce strict RBAC and NetworkPolicies. Cannot offer fully isolated blockchain peers per client in this model.

### ADR-EHR-003: MinIO SSE-C over KMS-based encryption

**Status**: Accepted
**Decision**: Use MinIO Server-Side Encryption with Customer-Provided Keys (SSE-C) for EHR document encryption, with per-patient keys managed in PostgreSQL (wrapped by SealedSecrets).
**Rationale**: Per-patient key isolation required for HIPAA minimum necessary standard. SSE-C allows the application to control keys without deploying a full KMS (OpenBao is planned but not yet available). Key rotation is application-managed.
**Alternatives**: MinIO SSE-KMS with OpenBao (blocked on OpenBao deployment), client-side encryption (adds complexity to every consumer), LUKS only (no per-patient isolation).
**Consequences**: Application must manage key lifecycle. Keys transit through Core API memory during encrypt/decrypt. Migration to SSE-KMS when OpenBao is deployed will require re-encryption of all documents.

### ADR-EHR-004: Go for all backend services

**Status**: Accepted
**Decision**: Use Go for Core API, FHIR Adapter, and all chaincode.
**Rationale**: Fabric's native chaincode language is Go (best performance, first-class SDK). Using the same language for the API layer eliminates context switching, enables code sharing (crypto utilities, data models), and aligns with the Fabric SDK client. Strong typing catches errors at compile time for healthcare-critical code.
**Alternatives**: TypeScript/Bun (Helix Stax platform standard, but Fabric SDK is weaker in Node.js), Java (heavyweight for K3s), Rust (team skill gap).
**Consequences**: Diverges from Helix Stax's general Bun preference. Go expertise required for the EHR team. Justified by Fabric alignment.

### ADR-EHR-005: FHIR R4 as the interoperability standard

**Status**: Accepted
**Decision**: Support FHIR R4 as the primary interoperability standard, with HL7v2 as a legacy fallback.
**Rationale**: 21st Century Cures Act mandates FHIR for interoperability. Epic and Cerner both support FHIR R4 endpoints. SMART on FHIR provides standardized OAuth 2.0 for healthcare APIs.
**Alternatives**: HL7v2 only (legacy, no REST), CDA (XML-heavy, being superseded), proprietary adapters per EHR vendor (not scalable).
**Consequences**: Must maintain FHIR conformance testing. HL7v2 adapter adds complexity for legacy hospitals. Must keep up with FHIR spec evolution (R5 coming).

### ADR-EHR-006: Sealed Secrets over OpenBao for MVP

**Status**: Accepted (temporary)
**Decision**: Use Sealed Secrets for all Kubernetes secret management in the EHR platform MVP. Migrate to OpenBao when it is deployed per the infrastructure buildout master plan.
**Rationale**: OpenBao is not yet deployed. The master plan targets OpenBao in Phase 3. Sealed Secrets are already available in the cluster and provide encrypted-at-rest secrets committed to git.
**Alternatives**: Wait for OpenBao (blocks MVP), hardcoded secrets (unacceptable), external secrets store (adds dependency).
**Consequences**: Key rotation is manual. No dynamic secret generation. Migration to OpenBao will require re-sealing all secrets. Document the migration path in runbooks.

---

## 15. Risk Assessment

| # | Risk | Likelihood | Impact | Mitigation |
|---|------|-----------|--------|------------|
| 1 | **Fabric operational complexity** exceeds team capacity | High | High | Start with minimal network (3 orderers, 3 peers). Document every operational procedure. Consider Fabric Operator (hlf-operator) to automate lifecycle. |
| 2 | **Hospital FHIR endpoint variability** causes per-client adapter work | High | Medium | Build adapter with configurable FHIR profiles. Budget 1-2 weeks per hospital for endpoint testing. Document known EHR quirks per vendor. |
| 3 | **HIPAA breach** in early operation | Medium | Critical | Defense-in-depth (10 layers). Comprehensive audit trail. Breach notification workflow pre-built and tested. Cyber insurance. |
| 4 | **Key management failure** (lost patient DEK) | Low | Critical | Wrapped DEKs backed up with Velero. KEK stored in SealedSecrets (multiple copies). Key recovery procedure documented and tested quarterly. |
| 5 | **Blockchain storage growth** exceeds projections | Medium | Medium | Monitor storage with alerts at 70%, 85%, 100%. Archive old blocks to MinIO. CouchDB compaction scheduled. Budget for PVC expansion. |
| 6 | **Smart contract bug** in production | Medium | High | Mandatory staging deployment. Integration test suite. Manual approval gates in CI. Rollback procedure documented. Chaincode logic review checklist. |
| 7 | **Hospital AD federation breaks** (password change, cert rotation) | High | Medium | Monitoring on federation health. Fallback local accounts for admins. n8n alert on federation failure. 15-minute check interval. |
| 8 | **Regulatory change** (new HIPAA rules, state privacy laws) | Medium | Medium | Quarterly compliance review. n8n workflow to check HHS.gov for updates. Modular compliance report generation (swap templates). |
| 9 | **Client offboarding data deletion** requirements | Low | Medium | Document data retention obligations. Cryptographic erasure (destroy patient KEKs). Blockchain entries remain but data is unrecoverable. |
| 10 | **Single-engineer bus factor** for Fabric expertise | High | High | Document everything. Cross-train at least 2 engineers. Consider managed Fabric service for operations. |

---

## 16. Phased Implementation Plan

### Phase 0: Foundation (Weeks 1-2) -- Prerequisites

| Task | File(s) | Complexity | Dependencies | Parallelizable |
|------|---------|-----------|--------------|----------------|
| Create `helix-ehr-platform` GitLab repo | repo setup | Low | None | Yes |
| Set up Go module structure | `go.mod`, directory scaffold | Low | Repo | Yes |
| Create `ehr-blockchain` namespace manifests | `gitops/platform/namespace.yaml` | Low | None | Yes |
| Create ArgoCD project for EHR | `gitops/platform/argocd-project.yaml` | Low | Namespace | No |
| Design and create PostgreSQL schema | `services/core-api/internal/db/migrations/` | Medium | None | Yes |
| Create SealedSecrets for Fabric CA bootstrap | `gitops/platform/fabric-ca/sealed-secret.yaml` | Medium | SealedSecrets controller | Yes |

### Phase 1: Blockchain Network MVP (Weeks 3-5)

| Task | File(s) | Complexity | Dependencies | Parallelizable |
|------|---------|-----------|--------------|----------------|
| Deploy Fabric CA | `gitops/platform/fabric-ca/` | Medium | Phase 0 | No |
| Generate MSP certificates | Scripts + SealedSecrets | High | Fabric CA | No |
| Deploy 3 Raft orderers | `gitops/platform/orderers/` | High | MSP certs | No |
| Deploy 2 platform peers + CouchDB | `gitops/platform/platform-peers/` | High | Orderers | No |
| Create system channel | Channel config + scripts | Medium | Peers + orderers | No |
| Develop consent-cc chaincode | `chaincode/consent-cc/` | High | None | Yes |
| Develop audit-cc chaincode | `chaincode/audit-cc/` | High | None | Yes |
| Develop token-cc chaincode | `chaincode/token-cc/` | Medium | None | Yes |
| Package + install chaincode on peers | CI pipeline | Medium | Peers + chaincode | No |
| Create test channel, deploy chaincode | Scripts | Medium | All above | No |
| Write chaincode integration tests | `chaincode/*/..._test.go` | Medium | Deployed chaincode | No |

### Phase 2: Core API + Data Layer (Weeks 5-7)

| Task | File(s) | Complexity | Dependencies | Parallelizable |
|------|---------|-----------|--------------|----------------|
| Implement Fabric SDK client wrapper | `services/core-api/internal/blockchain/` | High | Phase 1 chaincode | No |
| Implement consent service | `services/core-api/internal/consent/` | Medium | Blockchain client | No |
| Implement audit service | `services/core-api/internal/audit/` | Medium | Blockchain client | Yes (with consent) |
| Implement token service | `services/core-api/internal/token/` | Medium | Blockchain client | Yes |
| Implement MinIO storage client (SSE-C) | `services/core-api/internal/storage/` | Medium | MinIO bucket setup | Yes |
| Implement PostgreSQL repositories | `services/core-api/internal/db/` | Medium | Schema migration | Yes |
| Implement key management (DEK/KEK) | `services/core-api/internal/crypto/` | High | SealedSecrets | No |
| Build Core API HTTP handlers | `services/core-api/cmd/server/` | Medium | All services | No |
| Kong configuration for EHR API | `gitops/platform/kong/` | Medium | Core API deployed | No |
| Zitadel project + applications setup | Manual + documented | Medium | Zitadel running | Yes |

### Phase 3: FHIR + Hospital Integration (Weeks 7-9)

| Task | File(s) | Complexity | Dependencies | Parallelizable |
|------|---------|-----------|--------------|----------------|
| Implement FHIR R4 client (Epic focus) | `services/core-api/internal/fhir/` | High | None | Yes |
| Implement FHIR resource mappers | `services/core-api/internal/fhir/mappers/` | Medium | FHIR client | No |
| Implement FHIR subscription handler | `services/core-api/internal/fhir/webhook.go` | Medium | FHIR client | Yes |
| Implement batch sync engine | `services/core-api/internal/fhir/sync.go` | Medium | FHIR client + DB | No |
| Build FHIR conformance test suite | `services/core-api/internal/fhir/*_test.go` | High | FHIR implementation | No |
| Create client namespace template | `gitops/clients/_template/` | Medium | Phase 2 | Yes |
| Implement client onboarding API | `services/core-api/internal/platform/` | Medium | Template + blockchain | No |
| First test client onboarding (staging) | End-to-end test | High | All above | No |

### Phase 4: Monitoring, Compliance, Automation (Weeks 9-11)

| Task | File(s) | Complexity | Dependencies | Parallelizable |
|------|---------|-----------|--------------|----------------|
| Create Grafana dashboards (6) | `gitops/platform/monitoring/grafana-dashboards/` | Medium | Metrics flowing | Yes |
| Create PrometheusRule alerts | `gitops/platform/monitoring/prometheusrule.yaml` | Medium | Metrics flowing | Yes |
| Create ServiceMonitor for Fabric | `gitops/platform/monitoring/servicemonitor-*.yaml` | Low | Fabric deployed | Yes |
| Build n8n patient onboarding workflow | n8n workflow export | Medium | Core API | Yes |
| Build n8n access request workflow | n8n workflow export | Medium | Core API | Yes |
| Build n8n compliance report workflow | n8n workflow export | Medium | Core API + Grafana | Yes |
| Build n8n anomaly detection workflow | n8n workflow export | High | Loki + Prometheus | No |
| Build n8n breach notification workflow | n8n workflow export | High | Core API + Zitadel | No |
| Build n8n cert rotation workflow | n8n workflow export | Medium | Fabric CA | Yes |
| Build HIPAA evidence dashboard | `gitops/platform/monitoring/grafana-dashboards/` | Medium | All data sources | No |

### Phase 5: Production Hardening (Weeks 11-13)

| Task | File(s) | Complexity | Dependencies | Parallelizable |
|------|---------|-----------|--------------|----------------|
| NetworkPolicy enforcement for all namespaces | `gitops/clients/_template/networkpolicy.yaml` | Medium | All namespaces created | Yes |
| Penetration test (API + blockchain) | External engagement | High | Production-like env | No |
| Load testing (Hyperledger Caliper) | Caliper config + results | Medium | Blockchain network | Yes |
| Backup + restore testing (Velero) | Documented procedure | Medium | Velero + MinIO | Yes |
| Key rotation drill | Documented procedure | Medium | Key management | Yes |
| Breach notification drill | n8n workflow test | Medium | Breach workflow | Yes |
| HIPAA compliance self-assessment | Evidence package | High | All dashboards | No |
| BAA template creation | Legal document | Medium | None | Yes |
| Operational runbooks | `docs/runbooks/` | Medium | All procedures tested | No |
| SOC 2 evidence mapping | Compliance documentation | High | All controls implemented | No |

### Timeline Summary

```
Week  1  2  3  4  5  6  7  8  9  10  11  12  13
      |--P0--|-----Phase 1------|--Phase 2--|
                                |--Phase 3--|
                                      |----Phase 4----|
                                               |---Phase 5---|
```

**Total estimated effort**: ~800-1000 engineering hours
**Wall-clock time**: ~13 weeks with 2 engineers
**MVP (Phase 0-2)**: Functional blockchain + API by week 7
**First client (Phase 0-3)**: Hospital integration by week 9
**Production ready (Phase 0-5)**: Hardened and compliant by week 13

---

## 17. Open Questions

| # | Question | Impact | Who Decides |
|---|----------|--------|-------------|
| 1 | Should we use hlf-operator (Hyperledger Fabric Operator for K8s) instead of raw manifests? | Reduces operational complexity significantly but adds a dependency | Platform team |
| 2 | Do we need HL7v2 support for MVP, or can it wait? | Reduces Phase 3 scope by ~40 hours if deferred | Product/Sales |
| 3 | Should patient identity live in Zitadel or a separate patient portal? | Affects mobile app architecture and identity flow | Product team |
| 4 | When OpenBao is deployed, what is the migration path from SealedSecrets? | Affects every secret in the platform | DevOps + Security |
| 5 | Do we need to support FHIR Bulk Data Export for initial migration? | Large initial data loads may overwhelm normal sync | Engineering |
| 6 | What is the minimum viable anomaly detection model? | Determines Phase 4 complexity for ML components | Data Science |
| 7 | Should we offer a self-hosted option for Enterprise tier? | Changes deployment model fundamentally | Product/Sales |
| 8 | How do we handle the Go vs Bun divergence for the broader Helix Stax platform? | Teams may need to maintain both ecosystems | CTO |
