# Platform Terms of Service and Privacy Policy

---

## TLDR

Platform Terms of Service and Privacy Policy governs all access to and use of the Helix Stax GitLab CE platform (platform.helixstax.net), covering acceptable use, data classification, privacy, and incident response. Required by SOC 2 Type II, ISO 27001, NIST CSF 2.0, GDPR, CCPA/CPRA, FedRAMP, StateRAMP, CJIS, and ITAR. Approved by Wakeem Williams.

---

## Policy Header

### Metadata

```
---
policy: Platform Terms of Service and Privacy Policy
policy_id: POL-002
version: 2.0
effective_date: 2026-03-27
last_updated: 2026-03-27
next_review: 2026-06-27
author: Wakeem Williams
classification: Internal
status: Approved
---
```

### Scope and Applicability

**This policy applies to:**
- [x] All Helix Stax employees
- [x] All contractors and vendors
- [x] All systems within scope: The self-hosted GitLab Community Edition instance at platform.helixstax.net, including all APIs, integrations, CI/CD runners, and the Zitadel identity provider at auth.helixstax.net
- [x] All data classifications: Public / Internal / Confidential / Restricted

**Exempt from this policy:** The Helix Stax public website at helixstax.com, which has its own terms and privacy notice.

---

## Policy Purpose and Authority

### Purpose Statement

This policy exists because the Helix Stax platform handles client source code, consulting deliverables, CTGA assessment data, and personally identifiable information. Without documented terms of service and privacy controls, there is no enforceable boundary between acceptable and unacceptable use, no basis for incident response, and no evidence trail for compliance audits.

Where a separate consulting agreement or statement of work exists between Helix Stax and a Client, that agreement governs the consulting engagement. These Terms govern Platform use specifically. In the event of conflict, the consulting agreement takes precedence for matters within its scope.

### Compliance Drivers

This policy is required by:

| Framework | Control ID | Requirement |
|-----------|-----------|-------------|
| SOC 2 | CC6.1, CC6.3, CC7.2 | Access controls, user acknowledgment, monitoring |
| ISO 27001 | A.5.1, A.5.10, A.5.12, A.5.34 | Security policies, acceptable use, classification, privacy |
| NIST CSF 2.0 | GV.PO-01, PR.AA-03/05, DE.CM-01 | Governance, access, monitoring |
| GDPR | Art. 5, 13-14, 17, 20, 25, 32, 33 | Processing principles, transparency, erasure, portability, DPbD, security, breach notification |
| CCPA/CPRA | Cal. Civ. Code 1798.100-199 | Consumer rights, disclosure, deletion, correction |
| TX-RAMP | TX-RAMP 3.0 | Texas Risk and Authorization Management Program requirements for state agencies |
| IL-RAMP | IL-RAMP | Illinois cloud security certification for state/local government |
| FedRAMP | NIST 800-53 (Moderate baseline) | Federal cloud security authorization |
| StateRAMP | NIST 800-53 (adapted for state/local) | State and local government cloud authorization |
| CJIS | CJIS Security Policy 5.9+ | Criminal justice information systems access, encryption, audit |
| ITAR | 22 CFR 120-130 | Defense article/technical data access restrictions, U.S. person requirements |

### Policy Authority

| Role | Name | Approval Date | Signature |
|------|------|---------------|-----------|
| **Approved By** | Wakeem Williams | 2026-03-27 | On file |
| **Policy Owner** | Wakeem Williams | 2026-03-27 | On file |
| **Compliance Lead** | Wakeem Williams | 2026-03-27 | On file |
| **CEO** | Wakeem Williams | 2026-03-27 | On file |

---

## Policy Principles and Requirements

### Core Principles

**Principle 1**: Least privilege governs all Platform access. Users receive the minimum permissions required for their role. No exceptions without documented approval.

**Principle 2**: All data defaults to Confidential (Level 3) unless explicitly classified otherwise. Restricted Data (Level 4) requires a completed Data Classification Assessment before upload.

**Principle 3**: Privacy by Design. Personal Data collection is limited to what is necessary for Platform operation. No profiling. No data sales. No advertising cookies.

---

## Detailed Policy Requirements

### Requirement 1: Definitions

**Requirement Statement**: All parties must use consistent terminology when interpreting these Terms and the Privacy Policy.

**Rationale**: Ambiguous definitions create compliance gaps. Every audit starts with "define your terms."

**Scope**: All Users, Clients, and Helix Stax personnel.

| Term | Definition |
|------|-----------|
| **Platform** | The self-hosted GitLab Community Edition instance operated by Helix Stax at platform.helixstax.net, including all associated APIs, integrations, and CI/CD runners. |
| **Helix Stax** ("we", "us", "our") | Helix Stax, an IT consulting firm operated by Wakeem Williams, with principal operations in the United States. |
| **User** ("you", "your") | Any individual who accesses or uses the Platform, whether as an employee, contractor, client, or authorized third party. |
| **Client** | An organization or individual that has entered into a consulting engagement with Helix Stax. |
| **Client Data** | Any data, code, documents, configurations, or other materials uploaded to the Platform by or on behalf of a Client in connection with a consulting engagement. |
| **Account** | A registered user profile on the Platform, authenticated through Zitadel (identity provider) at auth.helixstax.net. |
| **Authorized User** | An individual granted access to the Platform by Helix Stax or by a Client administrator. |
| **Personal Data** | Any information relating to an identified or identifiable natural person, as defined under GDPR Article 4(1) and applicable U.S. state privacy laws. |
| **Processing** | Any operation performed on Personal Data, including collection, storage, modification, retrieval, disclosure, or deletion. |
| **Subprocessor** | A third-party service provider that processes Personal Data on behalf of Helix Stax. |
| **DPA** | Data Processing Agreement, a binding contract governing the processing of Personal Data between Helix Stax and a Client or Subprocessor. |
| **Restricted Data** | Data subject to regulatory requirements (HIPAA PHI, PCI cardholder data, ITAR/EAR-controlled data, CJIS criminal justice information, classified government information). |
| **Security Incident** | Any event that compromises the confidentiality, integrity, or availability of Platform data or systems. |

**Compliance Evidence**: This definitions table reviewed and updated at each policy review cycle.

**Responsible Party**: Wakeem Williams (Policy Owner)

---

### Requirement 2: Account Registration and Access

**Requirement Statement**: All Platform access must be authenticated through Zitadel with MFA enforced for write-access accounts. Accounts are provisioned by administrators only -- no self-registration.

**Rationale**: Centralized identity with MFA prevents credential-based attacks, the most common initial access vector in breaches.

**Scope**: All Users.

**Implementation Guidance**:

3.1. **Authentication.** All Platform access requires authentication through Zitadel (auth.helixstax.net). Helix Stax does not store passwords directly; authentication is delegated to the identity provider.

3.2. **Account Provisioning.** Accounts are provisioned by Helix Stax administrators. The Platform does not offer self-registration. Access is granted based on role and business need.

3.3. **Multi-Factor Authentication.** MFA is required for all accounts with write access to repositories or administrative functions. Users must enroll at least one MFA method within 24 hours of account creation.

3.4. **Account Responsibilities.** You are responsible for:

- Maintaining the security of your authentication credentials
- All activity that occurs under your Account
- Notifying Helix Stax immediately at security@helixstax.com if you suspect unauthorized access
- Logging out of shared or public devices after each session

3.5. **Access Reviews.** Helix Stax conducts quarterly access reviews. Accounts inactive for 90 consecutive days are disabled. Accounts inactive for 180 days are deleted after written notice to the account holder.

3.6. **Session Management.** Sessions expire after 8 hours of inactivity. Maximum session duration is 24 hours, after which re-authentication is required.

**Compliance Evidence**: Quarterly access review reports, MFA enrollment logs, session timeout configuration screenshots, Zitadel admin audit logs.

**Responsible Party**: Wakeem Williams (System Administrator / Policy Owner)

| Requirement | Framework Reference |
|-------------|-------------------|
| Role-based access control | SOC 2 CC6.3, NIST CSF PR.AA-05 |
| MFA enforcement | NIST CSF PR.AA-03, ISO 27001 A.8.5, CJIS 5.6.2.2 |
| Access review process | SOC 2 CC6.1, ISO 27001 A.5.18 |
| Session timeout controls | NIST CSF PR.AC-05, FedRAMP AC-12 |

---

### Requirement 3: Acceptable Use Policy

**Requirement Statement**: The Platform is restricted to legitimate business purposes. All prohibited conduct is enumerated. Violations are classified by severity with defined consequences.

**Rationale**: Without explicit acceptable use rules, enforcement actions have no policy basis, and audit evidence is incomplete.

**Scope**: All Users.

**Implementation Guidance**:

4.1. **Permitted Use.** The Platform is provided for legitimate business purposes related to Helix Stax consulting engagements, internal operations, and authorized collaborative work. Permitted activities include:

- Source code management and version control
- CI/CD pipeline execution for authorized projects
- Issue tracking and project management
- Code review and collaboration
- Documentation hosting
- Container registry usage for authorized images

4.2. **Prohibited Conduct.** Users must not:

- Store credentials, secrets, API keys, or tokens in repositories (use the platform's CI/CD variable store or an approved secrets manager)
- Upload or process Restricted Data without prior written authorization and a completed Data Classification Assessment
- Attempt to access repositories, groups, or projects to which you have not been granted access
- Use the Platform for cryptocurrency mining, denial-of-service attacks, or any illegal activity
- Reverse-engineer, decompile, or attempt to extract source code from proprietary Platform components
- Share Account credentials or create shared/generic accounts
- Use automated tools (scrapers, bots) against the Platform without written authorization
- Upload malware, backdoors, or intentionally vulnerable code
- Circumvent or disable security controls, logging, or monitoring
- Use the Platform to store, process, or transmit data that violates any applicable law or regulation
- Exfiltrate data from the Platform for unauthorized purposes
- Store, process, or transmit ITAR-controlled technical data without prior written authorization confirming all access is limited to U.S. Persons
- Store, process, or transmit CJIS data without a completed CJIS Security Addendum

4.3. **Resource Limits.** Helix Stax may impose reasonable limits on storage, CI/CD minutes, container registry usage, and API requests. Current limits are communicated during onboarding and may be adjusted with 30 days' notice.

4.4. **Monitoring.** The Platform generates audit logs of user activity including authentication events, repository access, administrative actions, and CI/CD pipeline executions. This monitoring exists to maintain security, meet compliance obligations, and investigate security incidents. Users consent to this monitoring as a condition of Platform access.

4.5. **Enforcement.**

| Severity | Examples | Response |
|----------|----------|----------|
| Low | Accidental credential commit (immediately rotated) | Warning + mandatory security training |
| Medium | Repeated policy violations, unauthorized data storage | Temporary suspension + remediation plan |
| High | Data exfiltration attempt, malware upload, unauthorized access attempt | Immediate suspension + investigation |
| Critical | Confirmed data breach, illegal activity, ITAR violation | Immediate termination + law enforcement referral |

**Compliance Evidence**: Audit log samples, enforcement action records, training completion records.

**Responsible Party**: Wakeem Williams

| Requirement | Framework Reference |
|-------------|-------------------|
| Acceptable use rules communicated to users | ISO 27001 A.5.10 |
| Prohibition on credential storage in code | NIST CSF PR.DS-01, SOC 2 CC6.1 |
| System activity monitoring | SOC 2 CC7.2, NIST CSF DE.CM-01, CJIS 5.4.1 |
| Enforcement and sanctions | ISO 27001 A.5.10 (Clause 5.36) |
| ITAR access restrictions | 22 CFR 120-130 |

---

### Requirement 4: Data Classification

**Requirement Statement**: All data on the Platform must be classified into one of four levels. Default classification is Confidential (Level 3).

**Rationale**: Data classification drives handling requirements, access controls, and regulatory compliance. Misclassified data is unprotected data.

**Scope**: All data stored on the Platform.

**Implementation Guidance**:

| Level | Label | Description | Examples | Handling Requirements |
|-------|-------|-------------|----------|----------------------|
| 1 | **Public** | Information intended for public disclosure | Open-source code, public documentation | No restrictions on sharing. May be stored in public repositories. |
| 2 | **Internal** | Business information not intended for public release | Internal tooling, configuration templates, process documentation | Access limited to Helix Stax personnel. Private repositories only. |
| 3 | **Confidential** | Sensitive business or client information | Client assessment data, CTGA scores, consulting deliverables, financial records | Encrypted at rest and in transit. Access restricted to named individuals. Audit logging required. |
| 4 | **Restricted** | Data subject to regulatory requirements | PHI (HIPAA), cardholder data (PCI DSS), PII subject to contractual obligations, CJIS data, ITAR-controlled data | Requires completed Data Classification Assessment. Encrypted at rest (AES-256) and in transit (TLS 1.2+). Access requires business justification and manager approval. DLP controls apply. ITAR data: U.S. Person access only. CJIS data: CJIS Security Addendum required. |

5.2. **Classification Responsibility.** The User who creates or uploads data is responsible for initial classification. Project owners must verify classification levels during quarterly reviews.

5.3. **Default Classification.** All data uploaded to the Platform is classified as Confidential (Level 3) unless explicitly classified otherwise.

5.4. **Reclassification.** Data classification may be changed by the data owner or a Helix Stax administrator. Reclassification from a lower to higher level must be reviewed and approved by the data owner.

**Compliance Evidence**: Classification labels on repositories, quarterly review records, Data Classification Assessment forms for Restricted data.

**Responsible Party**: Data owners (initial classification), Wakeem Williams (review and enforcement)

| Requirement | Framework Reference |
|-------------|-------------------|
| Data classification scheme | NIST CSF ID.AM-07, ISO 27001 A.5.12, FedRAMP RA-2 |
| Handling requirements per classification | NIST CSF PR.DS-01, PR.DS-02, CJIS 5.10.1 |
| Default classification level | SOC 2 CC6.1 |
| ITAR access controls | 22 CFR 120-130 |

---

### Requirement 5: Intellectual Property

**Requirement Statement**: Helix Stax retains ownership of Platform infrastructure and CTGA methodology. Clients retain ownership of their code, data, and deliverables. No implied licenses.

**Rationale**: IP ambiguity kills client trust and creates legal exposure.

**Scope**: All Users and Clients.

**Implementation Guidance**:

6.1. **Helix Stax IP.** Helix Stax retains all ownership rights in the Platform infrastructure, configurations, CI/CD templates, internal tooling, the CTGA Framework methodology, and all Helix Stax proprietary materials.

6.2. **Client IP.** Clients retain all ownership rights in their code, data, documents, and deliverables stored on the Platform, subject to any intellectual property provisions in the applicable consulting agreement.

6.3. **User Contributions.** Where a User contributes to a Helix Stax open-source project hosted on the Platform, contributions are governed by the license specified in that project's LICENSE file. In the absence of a specified license, contributions are proprietary to Helix Stax.

6.4. **No Implied Licenses.** Nothing in these Terms grants any implied license to any party's intellectual property beyond what is expressly stated.

6.5. **Data Mining Prohibition.** Users may not use Platform data (including code, issues, merge requests, or metadata) to train machine learning models without explicit written consent from all data owners involved.

**Compliance Evidence**: Consulting agreements on file, LICENSE files in repositories.

**Responsible Party**: Wakeem Williams

---

### Requirement 6: Client Data and Confidentiality

**Requirement Statement**: Client Data remains Client property. Helix Stax accesses it only as needed to deliver services, maintain the Platform, or comply with law. Clients can export their data at any time.

**Rationale**: Client data sovereignty is non-negotiable. The moment clients doubt you control their data, the engagement is over.

**Scope**: All Client Data.

**Implementation Guidance**:

7.1. **Ownership.** Client Data remains the property of the Client at all times.

7.2. **Use Restrictions.** Helix Stax will not access, use, or disclose Client Data except:

- As necessary to provide the consulting services described in the applicable statement of work
- As required to maintain and secure the Platform
- As required by law, regulation, or valid legal process (with prior notice to the Client where legally permitted)

7.3. **Data Portability.** Clients may export their data at any time using GitLab's built-in export functionality or the API. Upon termination of a consulting engagement, Helix Stax will make Client Data available for export for 30 calendar days. After this period, Client Data will be securely deleted.

7.4. **Data Isolation.** Client projects are isolated using GitLab's group-level permissions. No cross-client data sharing occurs without explicit written authorization from both parties.

7.5. **Backup and Recovery.** Client Data is included in daily encrypted backups. Backup retention is 30 days. Backups are stored in a geographically separate location from the primary Platform. Restoration requests are fulfilled within 4 business hours.

**Compliance Evidence**: Group permission configurations, backup logs, data export records, deletion certificates.

**Responsible Party**: Wakeem Williams

| Requirement | Framework Reference |
|-------------|-------------------|
| Data portability | GDPR Art. 20, CCPA/CPRA 1798.100 |
| Data isolation | SOC 2 CC6.1, ISO 27001 A.8.3, FedRAMP AC-4 |
| Backup and recovery | NIST CSF PR.IP-04, ISO 27001 A.8.13 |

---

### Requirement 7: Service Availability and Support

**Requirement Statement**: Helix Stax targets 99.5% monthly uptime. Scheduled maintenance occurs Sundays 02:00-06:00 UTC with 72 hours' notice. No formal SLA unless negotiated.

**Rationale**: Documented availability targets set expectations and provide a measurable benchmark.

**Scope**: The Platform.

**Implementation Guidance**:

8.1. **Availability Target.** 99.5% monthly uptime, measured as the percentage of minutes in a calendar month during which the Platform is accessible. Scheduled maintenance windows are excluded.

8.2. **Maintenance Windows.** Sundays between 02:00-06:00 UTC. At least 72 hours' advance notice via email and Platform banner notification.

8.3. **Support.** Platform support is available via email at support@helixstax.com during business hours (Monday-Friday, 09:00-18:00 Eastern Time). Emergency security issues may be reported at any time to security@helixstax.com.

8.4. **No SLA Guarantee.** This availability target is a goal, not a guarantee. The Platform is provided "as is" with respect to uptime. Clients requiring formal SLAs should discuss this during consulting engagement scoping.

**Compliance Evidence**: Uptime monitoring dashboards (Grafana), maintenance notification records.

**Responsible Party**: Wakeem Williams

---

### Requirement 8: Suspension and Termination

**Requirement Statement**: Helix Stax may suspend access immediately for security threats or policy violations. Users may request termination at any time. Client Data is available for export for 30 days post-termination.

**Rationale**: Clear termination rules protect both parties and ensure data is handled predictably.

**Scope**: All Users and Clients.

**Implementation Guidance**:

9.1. **Suspension by Helix Stax.** We may suspend your access immediately and without notice if:

- We reasonably believe your Account has been compromised
- Your use poses a security risk to the Platform or other Users
- You violate the Acceptable Use Policy (Requirement 3)
- Required by law or regulation

9.2. **Suspension Notification.** Except where prohibited by law or where immediate action is required to prevent harm, we will notify you of suspension and the reason within 24 hours.

9.3. **Termination by User.** You may request Account termination at any time by contacting admin@helixstax.com. We will process termination within 5 business days.

9.4. **Termination by Helix Stax.** We may terminate your Account with 30 days' written notice for convenience, or immediately for cause (material breach, illegal activity, or repeated Acceptable Use Policy violations after warning).

9.5. **Effect of Termination.** Upon termination:

- Access to the Platform ceases immediately
- Client Data is available for export for 30 days (per Requirement 6)
- Personal Data is handled per the Retention Schedule (Requirement 13)
- Provisions that by their nature should survive termination (Requirements 5, 6, Limitation of Liability, Indemnification, Governing Law) remain in effect

**Compliance Evidence**: Suspension/termination logs, notification emails, data export records.

**Responsible Party**: Wakeem Williams

---

### Requirement 9: Limitation of Liability

**Requirement Statement**: Helix Stax's aggregate liability is capped at the greater of 12 months' consulting fees or $5,000 USD. Consequential damages are excluded except for gross negligence, willful misconduct, or breach of confidentiality.

**Rationale**: Liability caps are standard in SaaS/platform terms. Exceptions ensure accountability for genuinely wrongful conduct.

**Scope**: All Users and Clients.

**Implementation Guidance**:

10.1. **Exclusion of Consequential Damages.** To the maximum extent permitted by law, Helix Stax is not liable for any indirect, incidental, special, consequential, or punitive damages, including loss of profits, data, or business opportunity, arising from your use of the Platform.

10.2. **Liability Cap.** Helix Stax's total aggregate liability under these Terms will not exceed the greater of (a) the fees paid by you to Helix Stax for consulting services in the 12 months preceding the claim, or (b) $5,000 USD.

10.3. **Exceptions.** The limitations in 10.1 and 10.2 do not apply to liability arising from (a) Helix Stax's gross negligence or willful misconduct, (b) breach of confidentiality obligations under Requirement 6, or (c) Helix Stax's indemnification obligations.

**Compliance Evidence**: Consulting agreements on file.

**Responsible Party**: Wakeem Williams

---

### Requirement 10: Indemnification

**Requirement Statement**: Users indemnify Helix Stax for violations of these Terms. Helix Stax indemnifies Clients against IP infringement claims related to the Platform itself.

**Rationale**: Mutual indemnification allocates risk to the party that controls it.

**Scope**: All Users and Clients.

**Implementation Guidance**:

11.1. You agree to indemnify and hold harmless Helix Stax from any claims, damages, or expenses arising from (a) your violation of these Terms, (b) your use of the Platform in a manner not authorized by these Terms, or (c) your violation of any applicable law.

11.2. Helix Stax will indemnify Clients against third-party claims alleging that the Platform itself (excluding Client Data) infringes a third party's intellectual property rights, provided the Client notifies Helix Stax promptly and cooperates in the defense.

**Compliance Evidence**: Indemnification clauses in consulting agreements.

**Responsible Party**: Wakeem Williams

---

### Requirement 11: Governing Law and Dispute Resolution

**Requirement Statement**: Georgia law governs. Disputes resolved by 30 days' negotiation, then binding arbitration in Atlanta under AAA rules.

**Rationale**: Predictable jurisdiction and dispute resolution protect both parties.

**Scope**: All Users and Clients.

**Implementation Guidance**:

12.1. These Terms are governed by the laws of the State of Georgia, United States, without regard to conflict of law principles.

12.2. Any dispute arising from these Terms will first be subject to good-faith negotiation for 30 days. If unresolved, disputes will be resolved by binding arbitration under the rules of the American Arbitration Association, conducted in Atlanta, Georgia.

12.3. Either party may seek injunctive relief in a court of competent jurisdiction to prevent irreparable harm pending arbitration.

**Compliance Evidence**: Arbitration agreements on file.

**Responsible Party**: Wakeem Williams

---

### Requirement 12: Modifications to Terms

**Requirement Statement**: Helix Stax may modify these Terms with 30 days' notice for material changes. Continued use after the effective date constitutes acceptance.

**Rationale**: Documented modification procedures satisfy audit requirements and protect users from surprise changes.

**Scope**: All Users and Clients.

**Implementation Guidance**:

13.1. Helix Stax may modify these Terms at any time. Material changes will be communicated via email and Platform notification at least 30 days before they take effect.

13.2. Continued use of the Platform after the effective date of a modification constitutes acceptance of the modified Terms.

13.3. If you disagree with a modification, you must stop using the Platform and request Account termination before the modification's effective date.

13.4. All versions of these Terms are maintained in the version history and in our Git repository for auditability.

**Compliance Evidence**: Email notification records, Platform banner screenshots, Git commit history.

**Responsible Party**: Wakeem Williams

---

## Part B: Privacy Policy

### Requirement 13: Privacy -- Introduction, Scope, and Data Controller

**Requirement Statement**: This Privacy Policy describes how Helix Stax collects, uses, stores, shares, and protects Personal Data in connection with the Platform. Helix Stax is the Data Controller for Platform-generated data and Data Processor for Client Data.

**Rationale**: GDPR Articles 13-14 and CCPA/CPRA require transparent disclosure of data practices before processing begins.

**Scope**: All Users, regardless of location. Where local law provides greater protections than this policy, the local law controls.

**Implementation Guidance**:

14.1. By accessing the Platform, you acknowledge that you have read this Privacy Policy. Where consent is the legal basis for processing, we will obtain your explicit consent before processing begins.

**Data Controller Information:**

| Field | Detail |
|-------|--------|
| **Data Controller** | Helix Stax |
| **Principal** | Wakeem Williams |
| **Address** | Atlanta, Georgia, United States |
| **Email** | privacy@helixstax.com |
| **General Inquiries** | admin@helixstax.com |
| **Security Reports** | security@helixstax.com |

15.1. Helix Stax does not currently maintain a Data Protection Officer (DPO) but will designate one if and when required by GDPR Article 37 or other applicable law. Privacy inquiries may be directed to privacy@helixstax.com.

15.2. For Client Data processed under a consulting engagement, Helix Stax acts as a **Data Processor** on behalf of the Client (the Data Controller). The applicable DPA governs that processing relationship.

**Compliance Evidence**: Privacy policy publication, DPA templates, consent records.

**Responsible Party**: Wakeem Williams

| Requirement | Framework Reference |
|-------------|-------------------|
| Privacy notice | GDPR Art. 13-14, CCPA 1798.100 |
| Data controller identification | GDPR Art. 13(1)(a), Art. 14(1)(a) |
| Data Protection by Design | GDPR Art. 25, FedRAMP PL-8 |

---

### Requirement 14: Personal Data Collection

**Requirement Statement**: Helix Stax collects only the Personal Data necessary to operate the Platform. All data categories, purposes, and collection triggers are documented below.

**Rationale**: GDPR Article 5(1)(c) requires data minimization. CCPA/CPRA requires disclosure of categories collected.

**Scope**: All Users.

**Implementation Guidance**:

**Data Collected Directly from You:**

| Category | Data Elements | Purpose | Collected When |
|----------|--------------|---------|----------------|
| **Account Data** | Full name, email address, username, profile picture (optional) | Account creation, authentication, communication | Registration |
| **Authentication Data** | Login timestamps, IP addresses, MFA method metadata, session tokens | Security, access control, audit logging | Each login |
| **Contact Data** | Email address, phone number (if provided) | Service communications, security alerts | Registration, voluntary |
| **Professional Data** | Organization name, job title, role | Access provisioning, consulting context | Registration |

**Data Generated Through Platform Use:**

| Category | Data Elements | Purpose | Generated When |
|----------|--------------|---------|----------------|
| **Activity Data** | Repository actions (commits, merges, issues), CI/CD pipeline logs, audit events | Service delivery, security monitoring, compliance | Ongoing |
| **Technical Data** | Browser type, operating system, screen resolution, device identifiers | Security, troubleshooting, compatibility | Each session |
| **Access Logs** | IP address, timestamp, HTTP method, requested URL, response code, user agent | Security monitoring, incident investigation, compliance | Each request |
| **Communication Data** | Issue comments, merge request discussions, code review notes | Collaboration, service delivery | User-initiated |

**Data We Do NOT Collect:**

Helix Stax does not intentionally collect:

- Social Security numbers or national identification numbers
- Financial account numbers or payment card data (we do not process payments through the Platform)
- Health or medical information (unless part of a HIPAA-governed engagement with appropriate safeguards)
- Biometric data
- Racial or ethnic origin, religious beliefs, political opinions, or trade union membership
- Data from children under 16

**Client Data Disclaimer:**

Client Data (code, documents, configurations) uploaded to the Platform may contain Personal Data. Helix Stax processes this data solely as a Data Processor on behalf of the Client. The Client's privacy policy governs the collection and use of Personal Data within Client Data.

**Compliance Evidence**: Data inventory, data flow diagrams, consent records.

**Responsible Party**: Wakeem Williams

---

### Requirement 15: Data Use, Legal Bases, and No-Sale Commitment

**Requirement Statement**: Personal Data is used only for documented purposes with identified legal bases. Helix Stax does not sell Personal Data, does not profile users, and does not use data for advertising.

**Rationale**: GDPR Article 5 and Article 6 require documented purposes and lawful bases. CCPA/CPRA requires disclosure of sale/sharing.

**Scope**: All Users.

**Implementation Guidance**:

**How We Use Your Data:**

| Purpose | Data Categories Used | Legal Basis |
|---------|---------------------|-------------|
| Provide and maintain the Platform | Account, Authentication, Technical | Contract performance |
| Authenticate users and enforce access controls | Authentication, Account | Contract performance, Legitimate interest (security) |
| Monitor for security threats and unauthorized access | Access Logs, Activity, Technical | Legitimate interest (security), Legal obligation |
| Investigate and respond to security incidents | All categories as relevant | Legitimate interest (security), Legal obligation |
| Communicate service updates and security alerts | Contact | Contract performance |
| Comply with legal obligations | As required | Legal obligation |
| Conduct access reviews and audits | Account, Authentication, Activity | Legitimate interest (compliance), Legal obligation |
| Maintain audit trail for compliance | Activity, Access Logs | Legitimate interest (compliance), Legal obligation |
| Improve Platform performance and reliability | Technical, Activity (aggregated) | Legitimate interest (service improvement) |

**No Profiling.** Helix Stax does not use Personal Data for automated decision-making, profiling, or targeted advertising.

**No Data Sales.** Helix Stax does not sell Personal Data. We have never sold Personal Data and have no plans to do so.

**Legal Bases for Processing (EEA/UK/Switzerland):**

| Legal Basis | GDPR Article | When We Rely on It |
|-------------|-------------|-------------------|
| **Contract Performance** | Art. 6(1)(b) | Processing necessary to provide the Platform and fulfill our obligations to you |
| **Legitimate Interest** | Art. 6(1)(f) | Security monitoring, fraud prevention, service improvement, compliance with industry standards. We conduct balancing tests to ensure our interests do not override your rights. |
| **Legal Obligation** | Art. 6(1)(c) | Responding to valid legal process, tax recordkeeping, regulatory requirements |
| **Consent** | Art. 6(1)(a) | Where we request consent for optional processing (e.g., optional analytics). You may withdraw consent at any time without affecting the lawfulness of prior processing. |

**Compliance Evidence**: Records of processing activities (GDPR Art. 30), legitimate interest assessments.

**Responsible Party**: Wakeem Williams

---

### Requirement 16: Data Sharing and Subprocessors

**Requirement Statement**: Helix Stax shares Personal Data only when necessary to operate the Platform, comply with law, or protect rights. All Subprocessors are bound by DPAs. Clients receive 30 days' notice before new Subprocessors are added.

**Rationale**: GDPR Article 28 requires documented Subprocessor relationships. SOC 2 requires vendor management controls.

**Scope**: All Personal Data.

**Implementation Guidance**:

**Categories of Recipients:**

| Recipient | Purpose | Data Shared |
|-----------|---------|-------------|
| **Subprocessors** (see table below) | Infrastructure hosting, security, backups | As specified per subprocessor |
| **Client Administrators** | Manage their organization's users | Username, email, role, activity logs for their group |
| **Legal Authorities** | Compliance with valid legal process | As required by the specific request |
| **Professional Advisors** | Legal, accounting, audit services | As necessary, under confidentiality obligations |

**Subprocessor List** (Last updated: 2026-03-27):

| Subprocessor | Service | Data Processed | Location | DPA in Place |
|-------------|---------|---------------|----------|-------------|
| **Hetzner Online GmbH** | Cloud server hosting (primary compute and storage) | All Platform data (Account, Activity, Client Data) | Ashburn VA, USA (primary); Falkenstein, Germany (secondary) | Yes |
| **Cloudflare, Inc.** | DNS, CDN, DDoS protection, Zero Trust access, WAF | IP addresses, HTTP headers, TLS metadata, access logs | Global edge network (data transits US and EU points of presence) | Yes |
| **Backblaze, Inc.** | Encrypted offsite backup storage | Encrypted backup archives (all Platform data in encrypted form) | Sacramento CA, USA | Yes |
| **Google LLC (Workspace)** | Business email, calendar, document collaboration (admin use only) | Admin email addresses, support correspondence | United States (Google Cloud) | Yes |
| **GitHub, Inc.** | Source code mirroring (Helix Stax internal repositories only) | Repository metadata, commit data (Helix Stax internal only, not Client Data) | United States | Yes |

**Subprocessor Changes.** Helix Stax will notify Clients at least 30 days before adding a new Subprocessor. Clients may object to a new Subprocessor within 14 days of notification. If an objection cannot be resolved, the Client may terminate the affected services.

**Subprocessor Obligations.** Each Subprocessor is bound by a DPA that requires:

- Processing only on documented instructions from Helix Stax
- Appropriate technical and organizational security measures
- Assistance with data subject rights requests
- Notification of security incidents without undue delay
- Deletion or return of data upon termination

**Compliance Evidence**: DPAs on file, Subprocessor register, change notification records.

**Responsible Party**: Wakeem Williams

---

### Requirement 17: Cross-Border Data Transfers

**Requirement Statement**: Data is hosted in the United States and Germany. Transfers from EEA/UK/Switzerland use the EU-U.S. Data Privacy Framework, Standard Contractual Clauses, or UK IDTA as appropriate.

**Rationale**: GDPR Articles 44-49 prohibit transfers to non-adequate countries without safeguards. Schrems II requires Transfer Impact Assessments.

**Scope**: All Personal Data transferred across borders.

**Implementation Guidance**:

**Hosting Locations.** The Platform operates on infrastructure in the United States (Ashburn, Virginia) and Germany (Falkenstein, Saxony). Data may be processed in either location.

**Transfer Mechanisms:**

| Mechanism | When Used |
|-----------|-----------|
| **EU-U.S. Data Privacy Framework** | Where the recipient is a certified participant |
| **Standard Contractual Clauses (SCCs)** | For transfers to Subprocessors not covered by the DPF. We use the European Commission's SCCs adopted June 4, 2021 (Implementing Decision 2021/914). |
| **UK International Data Transfer Agreement (IDTA)** | For transfers from the UK to non-adequate countries |

**Transfer Impact Assessment.** Helix Stax maintains Transfer Impact Assessments (TIAs) for data flows to jurisdictions without adequacy decisions. TIAs evaluate the legal framework of the destination country, supplementary measures in place, and the nature of the data transferred. TIAs are reviewed annually or when circumstances change.

**Germany to US Transfers.** Data replicated from our Falkenstein infrastructure to our Ashburn infrastructure is protected by SCCs between Helix Stax entities and encrypted in transit using TLS 1.3.

**Client Notification.** If a Client's data will be processed in a jurisdiction not listed above, we will obtain written consent before the transfer.

**ITAR Restriction.** ITAR-controlled technical data must not be transferred outside the United States or accessed by non-U.S. Persons without a valid export license or exemption.

**Compliance Evidence**: TIA documents, SCC execution records, DPF certification verification.

**Responsible Party**: Wakeem Williams

| Requirement | Framework Reference |
|-------------|-------------------|
| Transfer safeguards | GDPR Art. 44-49 |
| Transfer Impact Assessments | Schrems II (CJEU C-311/18) |
| ITAR transfer restrictions | 22 CFR 120-130 |

---

### Requirement 18: Data Retention Schedule

**Requirement Statement**: All data categories have defined retention periods, legal bases, and deletion methods. Deletion requests are processed within 30 days.

**Rationale**: GDPR Article 5(1)(e) requires storage limitation. SOC 2 and ISO 27001 require documented retention policies.

**Scope**: All Platform data.

**Implementation Guidance**:

| Data Category | Retention Period | Legal Basis | Deletion Method |
|--------------|-----------------|-------------|-----------------|
| **Account Data** | Duration of account + 30 days after deletion request | Contract performance | Secure deletion from database and backups within 90 days |
| **Authentication Logs** | 12 months from event | Legitimate interest (security), SOC 2 CC7.2 | Automated purge |
| **Access Logs** | 12 months from event | Legitimate interest (security/compliance) | Automated purge |
| **Audit Logs** | 24 months from event | Legal obligation, SOC 2 CC7.2, ISO 27001 A.8.15 | Automated purge |
| **CI/CD Pipeline Logs** | 90 days from pipeline completion | Contract performance | Automated purge |
| **Repository Data** | Duration of project existence + 30 days after deletion | Contract performance | Secure deletion |
| **Client Data** | Duration of engagement + 30 days post-termination export window | Contract performance | Secure deletion with certificate of destruction on request |
| **Encrypted Backups** | 30 days (rolling) | Legitimate interest (business continuity) | Automated overwrite |
| **Security Incident Records** | 36 months from resolution | Legal obligation, NIST CSF RS.AN | Secure deletion |
| **Legal Hold Data** | Duration of hold + 30 days | Legal obligation | Secure deletion after hold release |

**Deletion Requests.** Data subject deletion requests are processed within 30 days. Certain data may be retained beyond the standard schedule when required by law, regulation, or active legal proceedings (legal hold).

**Backup Deletion.** Due to the nature of encrypted backup archives, specific records within backups cannot be individually deleted. Backup data is overwritten on a 30-day rolling cycle. Personal Data within backups is not restored after a deletion request has been processed on the primary systems.

**CJIS Retention Note.** CJIS data, if present, is subject to FBI CJIS Security Policy retention requirements, which may differ from the schedule above. The more restrictive retention period applies.

**Compliance Evidence**: Automated purge job logs, deletion request tracker, legal hold register.

**Responsible Party**: Wakeem Williams

---

### Requirement 19: Data Subject Rights (GDPR)

**Requirement Statement**: Users may exercise their GDPR rights (access, rectification, erasure, restriction, portability, objection, withdraw consent) by emailing privacy@helixstax.com. Response within 30 days.

**Rationale**: GDPR Articles 15-22 grant these rights. Failure to respond within timeline triggers supervisory authority complaints.

**Scope**: All Users, with particular applicability to EEA/UK residents.

**Implementation Guidance**:

| Right | Description | How to Exercise |
|-------|-------------|-----------------|
| **Access** (Art. 15) | Request a copy of the Personal Data we hold about you | Email privacy@helixstax.com |
| **Rectification** (Art. 16) | Correct inaccurate Personal Data | Update your profile directly, or email privacy@helixstax.com |
| **Erasure** (Art. 17) | Request deletion of your Personal Data | Email privacy@helixstax.com |
| **Restriction** (Art. 18) | Request we limit processing of your data | Email privacy@helixstax.com |
| **Portability** (Art. 20) | Receive your data in a structured, machine-readable format | Use GitLab's export function, or email privacy@helixstax.com |
| **Objection** (Art. 21) | Object to processing based on legitimate interest | Email privacy@helixstax.com |
| **Withdraw Consent** (Art. 7(3)) | Withdraw previously given consent | Email privacy@helixstax.com |

**Response Timeline.** We respond to data subject requests within 30 days. If a request is complex or we receive a high volume, we may extend this by an additional 60 days with written notice explaining the delay.

**Identity Verification.** To protect your data, we verify your identity before processing requests. Verification requires you to respond from the email address associated with your Account, or to provide alternative proof of identity.

**Limitations.** We may decline a request if:

- We cannot verify your identity
- The request is manifestly unfounded or excessive (Art. 12(5))
- Compliance would require disclosing another person's data without their consent
- A legal obligation requires us to retain the data
- The data is part of a repository forked or cloned by another User (deletion would break project integrity)

**Right to Lodge a Complaint.** You have the right to lodge a complaint with a supervisory authority. For users in the EEA, a list of supervisory authorities is available at [edpb.europa.eu](https://edpb.europa.eu/about-edpb/about-edpb/members_en). For users in the UK, contact the Information Commissioner's Office (ICO) at [ico.org.uk](https://ico.org.uk).

**Compliance Evidence**: Data subject request log, response records, identity verification records.

**Responsible Party**: Wakeem Williams

---

### Requirement 20: U.S. State Privacy Rights

**Requirement Statement**: California residents have CCPA/CPRA rights (know, delete, correct, opt-out). Residents of Virginia, Colorado, Connecticut, Texas, and other states with comprehensive privacy laws have substantially similar rights.

**Rationale**: Non-compliance with state privacy laws exposes Helix Stax to AG enforcement actions and civil penalties.

**Scope**: U.S. residents in states with comprehensive privacy laws.

**Implementation Guidance**:

**California (CCPA/CPRA):**

| Right | Description |
|-------|-------------|
| **Right to Know** | Request disclosure of Personal Data collected, used, and shared in the prior 12 months |
| **Right to Delete** | Request deletion of Personal Data (subject to exceptions) |
| **Right to Correct** | Request correction of inaccurate Personal Data |
| **Right to Opt-Out of Sale/Sharing** | We do not sell or share Personal Data for cross-context behavioral advertising. No opt-out is necessary. |
| **Right to Non-Discrimination** | We will not discriminate against you for exercising your privacy rights |

**Categories of Personal Data Collected (per CCPA categories):**

| CCPA Category | Examples | Collected | Sold | Shared for Advertising |
|--------------|----------|-----------|------|----------------------|
| A. Identifiers | Name, email, IP address, username | Yes | No | No |
| B. Personal information (Cal. Civ. Code 1798.80) | Name, address, phone | Yes (if provided) | No | No |
| D. Commercial information | Consulting engagement history | Yes | No | No |
| F. Internet/electronic activity | Access logs, usage data | Yes | No | No |
| G. Geolocation | IP-derived approximate location | Yes | No | No |

**Virginia (VCDPA), Colorado (CPA), Connecticut (CTDPA), Texas (TDPSA), and Other State Laws:**

Residents of states with comprehensive privacy laws have rights substantially similar to those listed in the GDPR and CCPA sections, including the right to access, correct, delete, and port their data, as well as the right to opt out of targeted advertising (which we do not conduct) and the right to appeal a denied request.

**TX-RAMP Applicability.** Where Helix Stax provides services to Texas state agencies, TX-RAMP certification requirements apply. Helix Stax will comply with TX-RAMP 3.0 data residency and security requirements as applicable.

**IL-RAMP Applicability.** Where Helix Stax provides services to Illinois state or local government entities, IL-RAMP cloud security certification requirements apply.

**Appeals.** If we deny a privacy rights request, you may appeal by emailing privacy@helixstax.com with the subject line "Privacy Rights Appeal." We will respond within 45 days.

**Compliance Evidence**: Privacy rights request log, CCPA disclosure records, appeal records.

**Responsible Party**: Wakeem Williams

---

### Requirement 21: Cookie Policy

**Requirement Statement**: The Platform uses only strictly necessary and functional cookies. No analytics, advertising, or cross-site tracking cookies.

**Rationale**: Minimizing cookie usage eliminates the need for a consent banner and reduces regulatory exposure.

**Scope**: All Users.

**Implementation Guidance**:

**Cookies Used by the Platform:**

| Cookie Name | Purpose | Type | Duration | Required |
|-------------|---------|------|----------|----------|
| `_gitlab_session` | Session management and authentication state | Functional (first-party) | Session (expires on browser close or after 8 hours of inactivity) | Yes |
| `known_sign_in` | Recognizes previously authenticated devices for security alerts | Functional (first-party) | 14 days | Yes |
| `remember_user_token` | Persistent login ("Remember Me" functionality) | Functional (first-party) | 14 days (or until logout) | No (opt-in) |
| `preferred_language` | Stores UI language preference | Functional (first-party) | 1 year | No (preference) |
| `sidebar_collapsed` | Stores sidebar state preference | Functional (first-party) | 1 year | No (preference) |
| `cf_clearance` | Cloudflare bot detection and WAF challenge completion | Security (first-party, set by Cloudflare) | 30 minutes | Yes (if WAF challenge triggered) |

**No Analytics or Advertising Cookies.** The Platform does not use third-party analytics cookies (e.g., Google Analytics), advertising or tracking cookies, social media tracking pixels, or cross-site tracking technologies.

**Cookie Consent.** Because the Platform uses only strictly necessary and functional cookies, and does not employ analytics or advertising cookies, a cookie consent banner is not required under GDPR Article 5(3) or the ePrivacy Directive. This assessment will be reviewed if cookie usage changes.

**Managing Cookies.** You can manage cookies through your browser settings. Note that disabling the `_gitlab_session` cookie will prevent you from using the Platform.

**Compliance Evidence**: Cookie audit results, browser inspection screenshots.

**Responsible Party**: Wakeem Williams

---

### Requirement 22: Data Security Measures

**Requirement Statement**: Helix Stax implements defense-in-depth security controls covering encryption, network security, access control, logging, vulnerability management, and backup.

**Rationale**: GDPR Article 32 and NIST CSF PR.DS require appropriate technical and organizational measures. SOC 2 CC6/CC7 require documented controls.

**Scope**: All Platform systems and data.

**Implementation Guidance**:

**Technical Measures:**

| Control | Implementation |
|---------|---------------|
| **Encryption in Transit** | TLS 1.2+ required for all connections. TLS 1.3 preferred. HSTS enabled with 1-year max-age. |
| **Encryption at Rest** | AES-256 encryption for all stored data. Full-disk encryption on all servers. |
| **Network Security** | Cloudflare WAF and DDoS protection. Private networking between cluster nodes (WireGuard encrypted). Firewall allows only port 443 inbound. |
| **Access Control** | Role-based access control (RBAC). Principle of least privilege. MFA required for administrative access. |
| **Authentication** | Centralized through Zitadel. Bcrypt password hashing. Account lockout after 5 failed attempts. |
| **Secrets Management** | Cloudflare Secrets Store for edge secrets. CI/CD variables encrypted at rest. No secrets in source code. |
| **Logging and Monitoring** | Centralized logging via Loki. Metrics via Prometheus. Alerting via Grafana. Audit logs tamper-evident. |
| **Vulnerability Management** | Container image scanning via Harbor. Dependency scanning in CI/CD pipelines. Regular OS patching. |
| **Backup** | Daily encrypted backups. 30-day retention. Geographically separate storage. Restoration tested quarterly. |

**Organizational Measures:**

| Control | Implementation |
|---------|---------------|
| **Access Reviews** | Quarterly review of all user access. Immediate revocation on role change or departure. |
| **Incident Response** | Documented incident response plan (Requirement 23). |
| **Security Awareness** | All users acknowledge Acceptable Use Policy. |
| **Vendor Management** | Subprocessors evaluated for security posture before onboarding. DPAs in place with all Subprocessors. |
| **Change Management** | All infrastructure changes via version-controlled code (OpenTofu, Helm). Peer review required. |
| **Physical Security** | Servers hosted in SOC 2 Type II and ISO 27001 certified data centers (Hetzner). |

**CJIS-Specific Controls (when applicable):**

- Advanced authentication (per CJIS 5.6.2.2) enforced through Zitadel MFA
- FIPS 140-2 validated encryption modules for CJIS data at rest
- Personnel security screening for anyone with access to CJIS data

**Compliance Evidence**: Security configuration screenshots, vulnerability scan reports, backup restoration test records, access review reports.

**Responsible Party**: Wakeem Williams

| Requirement | Framework Reference |
|-------------|-------------------|
| Encryption at rest and in transit | NIST CSF PR.DS-01, PR.DS-02, CJIS 5.10.1.2 |
| Access control mechanisms | SOC 2 CC6.1, ISO 27001 A.8.3, FedRAMP AC-3 |
| System monitoring | SOC 2 CC7.2, NIST CSF DE.CM-01, CJIS 5.4.1 |
| Vulnerability management | NIST CSF ID.RA-01, ISO 27001 A.8.8 |
| Security of processing | GDPR Art. 32 |
| Data Protection by Design | GDPR Art. 25 |

---

### Requirement 23: Incident Response and Breach Notification

**Requirement Statement**: Security incidents are classified P1-P4 with defined response times. Breach notifications to affected Users within 72 hours, to Clients within 48 hours, to supervisory authorities within 72 hours (GDPR Art. 33).

**Rationale**: GDPR Articles 33-34, NIST CSF RS, and state breach notification laws require documented response procedures and notification timelines.

**Scope**: All Platform systems and data.

**Implementation Guidance**:

**Incident Classification:**

| Severity | Description | Examples | Response Time |
|----------|-------------|----------|---------------|
| **P1 - Critical** | Active breach with confirmed data exposure | Unauthorized access to Client Data, credential compromise with evidence of exfiltration | Immediate (within 1 hour) |
| **P2 - High** | Security event with potential for data exposure | Unusual access patterns, privilege escalation attempt, vulnerability actively exploited | Within 4 hours |
| **P3 - Medium** | Security event with limited impact | Failed brute-force attack, policy violation, non-sensitive data exposure | Within 24 hours |
| **P4 - Low** | Security event with no data exposure | Routine scanning, blocked intrusion attempt, minor misconfiguration | Within 72 hours |

**Notification Obligations:**

| Audience | Trigger | Timeline | Method |
|----------|---------|----------|--------|
| **Affected Users** | Confirmed breach involving their Personal Data | Without undue delay, no later than 72 hours after determination | Email to registered address |
| **Clients** | Confirmed breach involving their Client Data | Without undue delay, no later than 48 hours after determination | Email to Client's designated security contact + phone call for P1 |
| **Supervisory Authorities** | Breach likely to result in risk to data subject rights and freedoms (per GDPR Art. 33) | Within 72 hours of becoming aware | Written notification per authority's procedures |
| **U.S. State Attorneys General** | As required by applicable state breach notification laws | Per state-specific timelines (most require 30-60 days) | Written notification per state requirements |
| **FBI CJIS Division** | Breach involving CJIS data | Immediately upon discovery | Per CJIS Security Policy notification procedures |

**Notification Content:**

Breach notifications will include:

- Nature of the breach (what happened)
- Categories and approximate number of individuals affected
- Categories of data involved
- Likely consequences of the breach
- Measures taken or proposed to address the breach
- Contact information for the privacy contact (privacy@helixstax.com)
- Recommendations for affected individuals to protect themselves

**Post-Incident Actions:**

After any P1 or P2 incident:

1. Root cause analysis completed within 5 business days
2. Remediation plan documented and implementation begun within 10 business days
3. Incident report provided to affected Clients within 15 business days
4. Lessons learned incorporated into security controls
5. Incident record retained for 36 months

**Compliance Evidence**: Incident response plan, incident log, notification records, root cause analysis reports.

**Responsible Party**: Wakeem Williams

| Requirement | Framework Reference |
|-------------|-------------------|
| Incident response plan | NIST CSF RS.MA-01, ISO 27001 A.5.24, FedRAMP IR-1 |
| Breach notification procedures | GDPR Art. 33-34, NIST CSF RS.CO-02, CJIS 5.3 |
| Root cause analysis | NIST CSF RS.AN-03 |
| Post-incident improvement | NIST CSF RC.IM-01 |

---

### Requirement 24: Data Processing Agreement

**Requirement Statement**: Where Helix Stax processes Personal Data on behalf of a Client (as Data Processor), a DPA aligned with GDPR Article 28 governs the relationship.

**Rationale**: GDPR Article 28 mandates a binding agreement between Controller and Processor. Without a DPA, processing is unlawful.

**Scope**: All Client engagements involving Personal Data.

**Implementation Guidance**:

| DPA Component | Description |
|---------------|-------------|
| **Subject Matter and Duration** | Description of processing activities and duration tied to consulting engagement |
| **Nature and Purpose** | Processing purposes limited to providing consulting services as described in the statement of work |
| **Types of Personal Data** | As specified by the Client and documented in the DPA annex |
| **Categories of Data Subjects** | As specified by the Client (e.g., Client employees, Client's customers) |
| **Controller Obligations** | Client's responsibilities for lawful collection, consent, and instructions |
| **Processor Obligations** | Helix Stax's obligations per GDPR Article 28, including processing only on documented instructions |
| **Technical and Organizational Measures** | Per Requirement 22 of this policy, with additional measures as agreed |
| **Subprocessor Authorization** | Per Requirement 16 of this policy |
| **Data Subject Rights Assistance** | Helix Stax will assist the Client in responding to data subject requests |
| **Breach Notification** | Per Requirement 23 of this policy |
| **Audit Rights** | Per the Audit Rights section of this policy |
| **Data Return and Deletion** | Per Requirement 6 of this policy |
| **Standard Contractual Clauses** | Incorporated where required for cross-border transfers |

Clients requiring a DPA should contact admin@helixstax.com. Helix Stax provides a standard DPA template aligned with GDPR Article 28 and the European Commission's Standard Contractual Clauses.

**Compliance Evidence**: Executed DPAs on file, DPA template.

**Responsible Party**: Wakeem Williams

---

## Roles and Responsibilities

### Role Definitions

| Role | Responsibilities | Accountable For |
|------|------------------|-----------------|
| **Policy Owner** (Wakeem Williams) | Maintain policy, respond to policy questions, approve exceptions | Policy accuracy, annual review, all enforcement decisions |
| **System Administrator** (Wakeem Williams) | Implement technical controls, manage Zitadel/GitLab/infrastructure | System configuration, access provisioning, security controls |
| **All Users** | Follow policy, report violations, classify data correctly | Policy adherence, credential security, data classification |
| **Client Administrators** | Manage their organization's users within their group | User access within their group, data classification for their projects |

---

## Exceptions and Waivers

### Exception Process

**Exceptions to this policy may be granted ONLY under these conditions:**

1. **Exception request submitted** to policy owner with business justification
2. **Risk assessment completed** identifying the security and privacy impact
3. **Mitigation controls defined** to offset the risk
4. **Approval by** Wakeem Williams
5. **Documented in** exception register with expiration date (max 12 months)
6. **Re-approval required** before expiration

**ITAR and CJIS exceptions**: No exceptions are permitted that would violate ITAR export control requirements or CJIS Security Policy requirements. These are governed by federal law and cannot be waived.

**Exception register location**: `docs/policies/exception-register.md`

---

## Policy Violation and Enforcement

### Violation Reporting

**Any policy violations must be reported to:**

- **Security Lead**: security@helixstax.com (critical violations, security incidents)
- **Privacy Contact**: privacy@helixstax.com (privacy violations, data subject complaints)
- **Policy Owner**: admin@helixstax.com (general policy violations)

### Consequences of Violation

| Violation Type | First Occurrence | Second Occurrence | Third Occurrence |
|---------------|-----------------|------------------|------------------|
| Minor (e.g., weak password, missing classification) | Verbal warning + training | Written warning | Disciplinary action |
| Serious (e.g., unauthorized data access, credential sharing) | Investigation + suspension | Termination | |
| Critical (e.g., data breach, ITAR violation, CJIS violation, data exfiltration) | Immediate suspension + investigation | Termination + law enforcement referral | |

---

## Implementation and Monitoring

### Control Implementation

| Control | Implementation Method | Responsibility | Timeline |
|---------|----------------------|-----------------|----------|
| Authentication and MFA | Automated (Zitadel) | System Administrator | Implemented |
| Access reviews | Manual (quarterly) | Policy Owner | Ongoing quarterly |
| Audit logging | Automated (GitLab + Loki + Prometheus) | System Administrator | Implemented |
| Encryption at rest | Automated (AES-256, full-disk) | System Administrator | Implemented |
| Encryption in transit | Automated (TLS 1.2+/1.3, HSTS) | System Administrator | Implemented |
| Backup and recovery | Automated (Velero + Backblaze B2) | System Administrator | Implemented |
| Vulnerability scanning | Automated (Harbor, CI/CD pipelines) | System Administrator | Implemented |
| Data retention purge | Automated (Loki retention, cron jobs) | System Administrator | Implemented |
| Privacy rights response | Manual (email-based workflow) | Policy Owner | Per request |
| Subprocessor DPA management | Manual (annual review) | Policy Owner | Ongoing annually |

### Monitoring and Compliance Verification

**How compliance is monitored:**

- [x] **Manual audit**: Frequency: Quarterly access reviews, annual full policy review
- [x] **Automated detection**: Tool: Prometheus + Grafana + Loki (logs reviewed by: Wakeem Williams)
- [ ] **User certification**: Annual attestation required: Yes (planned)
- [ ] **Third-party validation**: Annual SOC 2 / ISO 27001 audit (planned)

### Key Control Indicators (KCIs)

| Indicator | Target | Frequency | Owner | Current Status |
|-----------|--------|-----------|-------|----------------|
| % accounts with MFA enabled | 100% (write access) | Monthly | Wakeem Williams | Monitoring |
| Access review completion | 100% quarterly | Quarterly | Wakeem Williams | Monitoring |
| Mean time to disable departed user | < 24 hours | Per event | Wakeem Williams | Monitoring |
| Data subject request response time | < 30 days | Per request | Wakeem Williams | Monitoring |
| Subprocessor DPA coverage | 100% | Annually | Wakeem Williams | 100% |
| Backup restoration test success | 100% | Quarterly | Wakeem Williams | Monitoring |
| Audit log retention compliance | 24 months | Monthly | Wakeem Williams | Monitoring |

---

## Policy Training and Awareness

### Training Requirements

**All users must:**

- [x] Acknowledge the Acceptable Use Policy upon account creation
- [ ] Complete annual policy refresh training (planned)
- [ ] Acknowledge understanding via signed attestation (planned)

**Training provided by**: Wakeem Williams (Policy Owner)
**Completion tracking**: Zitadel account metadata + training log

---

## Policy Review and Updates

### Review Schedule

- [x] **Annual review** (next review: 2026-06-27)
- [x] **Triggered review** (after P1/P2 security incidents, new Subprocessors, material changes to processing, changes in applicable law)
- [ ] **Sunset date**: This policy remains valid until superseded by a newer version

### Change Management

If this policy requires updates:

1. **Change request** submitted to policy owner
2. **Impact assessment** conducted (privacy, security, compliance)
3. **Stakeholder review** (legal if needed)
4. **Approval** by Wakeem Williams
5. **Version increment** and effective date documented
6. **User notification** at least 30 days before material changes take effect
7. **Training** conducted for significant changes

---

## Part C: Compliance and Governance

### Audit Rights

**Client Audit Rights.** Clients with an active consulting engagement and DPA may request evidence of Helix Stax's compliance with the obligations in this policy and the DPA.

**Audit Scope.** Audits may cover:

- Security controls (Requirement 22)
- Access control and authentication mechanisms (Requirement 2)
- Data handling practices consistent with data classification (Requirement 4)
- Subprocessor management (Requirement 16)
- Incident response preparedness (Requirement 23)
- Retention schedule compliance (Requirement 18)

**Audit Procedures:**

| Audit Type | Description | Frequency | Cost |
|-----------|-------------|-----------|------|
| **Self-Attestation** | Helix Stax provides a written attestation of compliance with specific controls | On request | No charge |
| **Evidence Package** | Helix Stax provides documentation, screenshots, and log excerpts demonstrating control effectiveness | Annually or on request | No charge |
| **Third-Party Audit** | Client may engage a mutually agreed third-party auditor to assess Helix Stax's controls | Annually (with 30 days' notice) | Client bears cost |
| **On-Site Audit** | Physical or virtual inspection of Helix Stax's operations | By mutual agreement (60 days' notice) | Client bears cost |

**Limitations.** Audit access does not extend to:

- Other Clients' data or environments
- Helix Stax proprietary tooling or methodologies (CTGA Framework internals)
- Third-party infrastructure not under Helix Stax's direct control (e.g., Hetzner data center physical access)

**Audit Findings Remediation:**

| Finding Severity | Remediation Timeline |
|-----------------|---------------------|
| Critical | 7 calendar days |
| High | 30 calendar days |
| Medium | 90 calendar days |
| Low | Next scheduled review cycle |

### Vulnerability Disclosure Program

**Reporting:**

- **Email**: security@helixstax.com
- **PGP Key**: Available at https://helixstax.com/.well-known/security.txt
- **security.txt**: Published at https://platform.helixstax.net/.well-known/security.txt per RFC 9116

**What to Report:**

- Authentication or authorization bypasses
- Data exposure or leakage
- Cross-site scripting (XSS), SQL injection, or other injection attacks
- Server-side request forgery (SSRF)
- Privilege escalation
- Any vulnerability that could compromise the confidentiality, integrity, or availability of Platform data

**Safe Harbor.** Helix Stax will not pursue legal action against researchers who:

- Act in good faith and follow this disclosure policy
- Do not access, modify, or delete data belonging to other Users
- Do not disrupt Platform availability
- Report findings promptly and allow reasonable time for remediation before public disclosure

**Response Commitment:**

| Action | Timeline |
|--------|----------|
| Acknowledge receipt | Within 2 business days |
| Provide initial assessment | Within 5 business days |
| Remediate critical vulnerabilities | Within 7 calendar days |
| Remediate high vulnerabilities | Within 30 calendar days |
| Credit researcher (if desired) | In release notes and security advisory |

---

## Related Policies and Documents

**Related policies**:
- Exception Register: `docs/policies/exception-register.md`
- Incident Response Plan: `docs/runbooks/security/incident-response.md`

**Supporting procedures/runbooks**:
- Access Review Procedure
- Data Subject Request Procedure
- Subprocessor Onboarding Procedure

**Standards/frameworks referenced**:
- [NIST Cybersecurity Framework 2.0](https://www.nist.gov/cyberframework)
- [SOC 2 Trust Services Criteria](https://us.aicpa.org/interestareas/frc/assuranceadvisoryservices/aaborgtssoci2criteria)
- [ISO/IEC 27001:2022](https://www.iso.org/standard/27001)
- [GDPR](https://gdpr.eu/)
- [CCPA/CPRA](https://oag.ca.gov/privacy/ccpa)
- [FBI CJIS Security Policy](https://www.fbi.gov/services/cjis/cjis-security-policy-resource-center)
- [ITAR (22 CFR 120-130)](https://www.ecfr.gov/current/title-22/chapter-I/subchapter-M)
- [FedRAMP](https://www.fedramp.gov/)
- [StateRAMP](https://stateramp.org/)
- [TX-RAMP](https://dir.texas.gov/information-security/texas-risk-and-authorization-management-program-tx-ramp)

---

## Compliance Mapping

### Framework Mapping

**NIST Cybersecurity Framework 2.0:**

| NIST CSF Function | Category | Control | Policy Section |
|-------------------|----------|---------|---------------|
| **Govern (GV)** | GV.PO | GV.PO-01: Policy established and communicated | Scope, Acceptable Use, Modifications |
| **Identify (ID)** | ID.AM | ID.AM-07: Data classification | Data Classification |
| | ID.RA | ID.RA-01: Vulnerability identification | Data Security, Vulnerability Disclosure |
| **Protect (PR)** | PR.AA | PR.AA-03: MFA | Account Registration |
| | PR.AA | PR.AA-05: Access management | Account Registration, Acceptable Use |
| | PR.DS | PR.DS-01: Data-at-rest protection | Data Classification, Data Security |
| | PR.DS | PR.DS-02: Data-in-transit protection | Data Security |
| | PR.AT | PR.AT-01: Security awareness | Acceptable Use |
| **Detect (DE)** | DE.CM | DE.CM-01: Monitoring | Acceptable Use (4.4), Data Security |
| **Respond (RS)** | RS.MA | RS.MA-01: Incident response plan | Incident Response |
| | RS.CO | RS.CO-02: Incident reporting | Incident Response |
| | RS.AN | RS.AN-03: Root cause analysis | Incident Response |
| **Recover (RC)** | RC.IM | RC.IM-01: Improvements from incidents | Incident Response |

**SOC 2 Trust Services Criteria:**

| SOC 2 Control | Description | Policy Section |
|--------------|-------------|---------------|
| CC6.1 | Logical and physical access controls | Account Registration, Acceptable Use, Data Security |
| CC6.2 | Access credentials management | Account Registration |
| CC6.3 | Role-based access, least privilege | Account Registration, Data Security |
| CC6.6 | Boundary protection | Data Security (Network Security) |
| CC7.1 | Detection of unauthorized changes | Acceptable Use (4.4), Data Security (Monitoring) |
| CC7.2 | System activity monitoring | Acceptable Use (4.4), Data Retention (Audit Logs), Data Security |
| CC7.3 | Security incident evaluation | Incident Response |
| CC7.4 | Incident response | Incident Response |
| CC8.1 | Change management | Data Security (Change Management) |

**ISO 27001:2022 Annex A:**

| ISO 27001 Control | Description | Policy Section |
|-------------------|-------------|---------------|
| A.5.1 | Information security policies | This entire document |
| A.5.10 | Acceptable use of information | Acceptable Use |
| A.5.12 | Classification of information | Data Classification |
| A.5.13 | Labelling of information | Data Classification |
| A.5.18 | Access rights | Account Registration |
| A.5.24 | Incident management planning | Incident Response |
| A.5.34 | Privacy and PII protection | Privacy Policy (Requirements 13-24) |
| A.5.36 | Compliance with policies | Acceptable Use (Enforcement) |
| A.8.3 | Information access restriction | Account Registration, Acceptable Use, Data Security |
| A.8.5 | Secure authentication | Account Registration |
| A.8.9 | Configuration management | Data Security (Change Management) |
| A.8.15 | Logging | Acceptable Use (4.4), Data Retention, Data Security |
| A.8.24 | Use of cryptography | Data Security (Encryption) |

**GDPR Articles:**

| GDPR Article | Description | Policy Section |
|-------------|-------------|---------------|
| Art. 5 | Processing principles (lawfulness, fairness, transparency, purpose limitation, data minimization, accuracy, storage limitation, integrity, accountability) | Data Use and Legal Bases |
| Art. 6 | Lawful bases for processing | Data Use and Legal Bases |
| Art. 12 | Transparent information | Privacy Introduction, Data Collection, Data Use |
| Art. 13-14 | Information to be provided to data subjects | Data Controller, Data Collection, Data Use |
| Art. 15 | Right of access | Data Subject Rights |
| Art. 16 | Right to rectification | Data Subject Rights |
| Art. 17 | Right to erasure | Data Subject Rights |
| Art. 18 | Right to restriction of processing | Data Subject Rights |
| Art. 20 | Right to data portability | Client Data (7.3), Data Subject Rights |
| Art. 21 | Right to object | Data Subject Rights |
| Art. 25 | Data protection by design and by default | Core Principles (Principle 3), Data Security |
| Art. 28 | Processor obligations | Data Processing Agreement |
| Art. 30 | Records of processing activities | Data Collection, Data Use |
| Art. 32 | Security of processing | Data Security |
| Art. 33 | Notification of breach to supervisory authority | Incident Response |
| Art. 34 | Communication of breach to data subject | Incident Response |
| Art. 44-49 | International transfers | Cross-Border Transfers |

**CCPA/CPRA:**

| CCPA/CPRA Section | Description | Policy Section |
|-------------------|-------------|---------------|
| 1798.100 | Right to know, disclosure | U.S. State Privacy Rights |
| 1798.105 | Right to delete | U.S. State Privacy Rights, Data Subject Rights |
| 1798.106 | Right to correct | U.S. State Privacy Rights, Data Subject Rights |
| 1798.110 | Categories of PI collected | Data Collection, U.S. State Privacy Rights |
| 1798.115 | Categories disclosed/sold | Data Sharing, U.S. State Privacy Rights |
| 1798.120 | Right to opt-out of sale | U.S. State Privacy Rights (N/A -- no sale) |
| 1798.125 | Non-discrimination | U.S. State Privacy Rights |

**FedRAMP (NIST 800-53 Moderate Baseline, selected controls):**

| Control ID | Description | Policy Section |
|-----------|-------------|---------------|
| AC-2 | Account management | Account Registration |
| AC-3 | Access enforcement | Account Registration, Data Security |
| AC-4 | Information flow enforcement | Client Data (isolation) |
| AC-12 | Session termination | Account Registration (session management) |
| AU-2 | Audit events | Acceptable Use (monitoring) |
| IR-1 | Incident response policy | Incident Response |
| PL-8 | Security and privacy architectures | Data Security, Privacy Policy |
| RA-2 | Security categorization | Data Classification |

**StateRAMP:** Follows FedRAMP controls above, adapted for state and local government requirements.

**TX-RAMP 3.0:** Follows FedRAMP controls above with additional Texas-specific data residency and reporting requirements.

**IL-RAMP:** Follows FedRAMP controls above with Illinois-specific cloud security certification requirements.

**CJIS Security Policy:**

| CJIS Section | Description | Policy Section |
|-------------|-------------|---------------|
| 5.3 | Incident response | Incident Response |
| 5.4.1 | Auditing and accountability | Acceptable Use (monitoring), Data Security |
| 5.6.2.2 | Advanced authentication | Account Registration (MFA) |
| 5.10.1 | Encryption | Data Security |
| 5.10.1.2 | Encryption at rest | Data Security, Data Classification |

**ITAR (22 CFR 120-130):**

| Requirement | Description | Policy Section |
|------------|-------------|---------------|
| U.S. Person access restriction | ITAR-controlled data accessible only to U.S. Persons | Acceptable Use, Data Classification |
| Export license compliance | No transfer without valid license/exemption | Cross-Border Transfers |
| Access logging | Documented access to controlled data | Acceptable Use (monitoring), Data Security |

---

## Footer

| Field | Value |
|-------|-------|
| **Author** | Wakeem Williams |
| **Policy ID** | POL-002 |
| **Version** | 2.0 |
| **Effective Date** | 2026-03-27 |
| **Next Review** | 2026-06-27 |
| **Classification** | Internal |

### Version History

| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0 | 2026-03-27 | Wakeem Williams | Initial compliance-grade release. Complete rewrite with NIST CSF, SOC 2, ISO 27001, GDPR, and CCPA mapping. |
| 2.0 | 2026-03-27 | Wakeem Williams | Restructured to compliance-policy-document template (POL-002). Added FedRAMP, StateRAMP, CJIS, ITAR, TX-RAMP, IL-RAMP framework mappings. Added GDPR Art. 25 (DPbD) coverage. Expanded CCPA/CPRA mapping. Added roles, exceptions, enforcement, monitoring, and training sections. |

---

## Contact Information

| Purpose | Contact |
|---------|---------|
| General inquiries | admin@helixstax.com |
| Privacy requests (data subject rights) | privacy@helixstax.com |
| Security reports (vulnerabilities, incidents) | security@helixstax.com |
| Platform support | support@helixstax.com |

---

*This document is maintained in version control at `docs/gitlab/policies/gitlab-terms-and-privacy.md` in the Helix Stax infrastructure repository. The canonical version is always the most recent commit on the main branch.*
