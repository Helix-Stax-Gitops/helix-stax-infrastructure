# Helix Stax Platform Terms of Service and Privacy Policy

**Effective Date**: March 27, 2026
**Version**: 1.0
**Last Reviewed**: March 27, 2026
**Policy Owner**: Wakeem Williams, Principal Consultant
**Contact**: admin@helixstax.com
**Platform URL**: https://platform.helixstax.net

---

## Table of Contents

**Part A: Terms of Service**

- [1. Definitions](#1-definitions)
- [2. Scope and Applicability](#2-scope-and-applicability)
- [3. Account Registration and Access](#3-account-registration-and-access)
- [4. Acceptable Use Policy](#4-acceptable-use-policy)
- [5. Data Classification](#5-data-classification)
- [6. Intellectual Property](#6-intellectual-property)
- [7. Client Data and Confidentiality](#7-client-data-and-confidentiality)
- [8. Service Availability and Support](#8-service-availability-and-support)
- [9. Suspension and Termination](#9-suspension-and-termination)
- [10. Limitation of Liability](#10-limitation-of-liability)
- [11. Indemnification](#11-indemnification)
- [12. Governing Law and Dispute Resolution](#12-governing-law-and-dispute-resolution)
- [13. Modifications to Terms](#13-modifications-to-terms)

**Part B: Privacy Policy**

- [14. Introduction and Scope](#14-introduction-and-scope)
- [15. Data Controller Information](#15-data-controller-information)
- [16. Personal Data We Collect](#16-personal-data-we-collect)
- [17. How We Use Your Data](#17-how-we-use-your-data)
- [18. Legal Bases for Processing](#18-legal-bases-for-processing)
- [19. Data Sharing and Subprocessors](#19-data-sharing-and-subprocessors)
- [20. Cross-Border Data Transfers](#20-cross-border-data-transfers)
- [21. Data Retention Schedule](#21-data-retention-schedule)
- [22. Data Subject Rights](#22-data-subject-rights)
- [23. U.S. State Privacy Rights](#23-us-state-privacy-rights)
- [24. Cookie Policy](#24-cookie-policy)
- [25. Data Security Measures](#25-data-security-measures)
- [26. Incident Response and Breach Notification](#26-incident-response-and-breach-notification)
- [27. Data Processing Agreement](#27-data-processing-agreement)

**Part C: Compliance and Governance**

- [28. Compliance Framework Mapping](#28-compliance-framework-mapping)
- [29. Audit Rights](#29-audit-rights)
- [30. Vulnerability Disclosure Program](#30-vulnerability-disclosure-program)
- [31. Policy Review and Version History](#31-policy-review-and-version-history)

---

# Part A: Terms of Service

## 1. Definitions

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
| **Restricted Data** | Data subject to regulatory requirements (HIPAA PHI, PCI cardholder data, ITAR/EAR-controlled data, classified government information). |
| **Security Incident** | Any event that compromises the confidentiality, integrity, or availability of Platform data or systems. |

## 2. Scope and Applicability

2.1. These Terms govern all access to and use of the Platform. By creating an Account or accessing the Platform, you agree to be bound by these Terms and the Privacy Policy below.

2.2. If you access the Platform on behalf of an organization, you represent that you have authority to bind that organization to these Terms. The organization assumes responsibility for its Authorized Users' compliance.

2.3. Where a separate consulting agreement or statement of work exists between Helix Stax and a Client, that agreement governs the consulting engagement. These Terms govern Platform use specifically. In the event of conflict, the consulting agreement takes precedence for matters within its scope.

2.4. These Terms do not apply to Helix Stax's public website at helixstax.com, which has its own terms and privacy notice.

### Compliance Mapping

| Requirement | Framework Reference |
|-------------|-------------------|
| Documented acceptable use policy | ISO 27001 A.5.10 |
| User acknowledgment of terms | SOC 2 CC6.1, CC6.3 |
| Scope definition and applicability | NIST CSF GV.PO-01 |

## 3. Account Registration and Access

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

### Compliance Mapping

| Requirement | Framework Reference |
|-------------|-------------------|
| Role-based access control | SOC 2 CC6.3, NIST CSF PR.AA-05 |
| MFA enforcement | NIST CSF PR.AA-03, ISO 27001 A.8.5 |
| Access review process | SOC 2 CC6.1, ISO 27001 A.5.18 |
| Session timeout controls | NIST CSF PR.AC-05 |

## 4. Acceptable Use Policy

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

4.3. **Resource Limits.** Helix Stax may impose reasonable limits on storage, CI/CD minutes, container registry usage, and API requests. Current limits are communicated during onboarding and may be adjusted with 30 days' notice.

4.4. **Monitoring.** The Platform generates audit logs of user activity including authentication events, repository access, administrative actions, and CI/CD pipeline executions. This monitoring exists to maintain security, meet compliance obligations, and investigate security incidents. Users consent to this monitoring as a condition of Platform access.

4.5. **Enforcement.** Violations of this Acceptable Use Policy may result in:

| Severity | Examples | Response |
|----------|----------|----------|
| Low | Accidental credential commit (immediately rotated) | Warning + mandatory security training |
| Medium | Repeated policy violations, unauthorized data storage | Temporary suspension + remediation plan |
| High | Data exfiltration attempt, malware upload, unauthorized access attempt | Immediate suspension + investigation |
| Critical | Confirmed data breach, illegal activity | Immediate termination + law enforcement referral |

### Compliance Mapping

| Requirement | Framework Reference |
|-------------|-------------------|
| Acceptable use rules communicated to users | ISO 27001 A.5.10 |
| Prohibition on credential storage in code | NIST CSF PR.DS-01, SOC 2 CC6.1 |
| System activity monitoring | SOC 2 CC7.2, NIST CSF DE.CM-01 |
| Enforcement and sanctions | ISO 27001 A.5.10 (Clause 5.36) |

## 5. Data Classification

5.1. All data stored on the Platform must be classified according to the following levels:

| Level | Label | Description | Examples | Handling Requirements |
|-------|-------|-------------|----------|----------------------|
| 1 | **Public** | Information intended for public disclosure | Open-source code, public documentation | No restrictions on sharing. May be stored in public repositories. |
| 2 | **Internal** | Business information not intended for public release | Internal tooling, configuration templates, process documentation | Access limited to Helix Stax personnel. Private repositories only. |
| 3 | **Confidential** | Sensitive business or client information | Client assessment data, CTGA scores, consulting deliverables, financial records | Encrypted at rest and in transit. Access restricted to named individuals. Audit logging required. |
| 4 | **Restricted** | Data subject to regulatory requirements | PHI (HIPAA), cardholder data (PCI DSS), PII subject to contractual obligations | Requires completed Data Classification Assessment. Encrypted at rest (AES-256) and in transit (TLS 1.2+). Access requires business justification and manager approval. Data Loss Prevention (DLP) controls apply. |

5.2. **Classification Responsibility.** The User who creates or uploads data is responsible for initial classification. Project owners must verify classification levels during quarterly reviews.

5.3. **Default Classification.** All data uploaded to the Platform is classified as Confidential (Level 3) unless explicitly classified otherwise.

5.4. **Reclassification.** Data classification may be changed by the data owner or a Helix Stax administrator. Reclassification from a lower to higher level must be reviewed and approved by the data owner.

### Compliance Mapping

| Requirement | Framework Reference |
|-------------|-------------------|
| Data classification scheme | NIST CSF ID.AM-07, ISO 27001 A.5.12 |
| Handling requirements per classification | NIST CSF PR.DS-01, PR.DS-02 |
| Default classification level | SOC 2 CC6.1 |

## 6. Intellectual Property

6.1. **Helix Stax IP.** Helix Stax retains all ownership rights in the Platform infrastructure, configurations, CI/CD templates, internal tooling, the CTGA Framework methodology, and all Helix Stax proprietary materials.

6.2. **Client IP.** Clients retain all ownership rights in their code, data, documents, and deliverables stored on the Platform, subject to any intellectual property provisions in the applicable consulting agreement.

6.3. **User Contributions.** Where a User contributes to a Helix Stax open-source project hosted on the Platform, contributions are governed by the license specified in that project's LICENSE file. In the absence of a specified license, contributions are proprietary to Helix Stax.

6.4. **No Implied Licenses.** Nothing in these Terms grants any implied license to any party's intellectual property beyond what is expressly stated.

6.5. **Data Mining Prohibition.** Users may not use Platform data (including code, issues, merge requests, or metadata) to train machine learning models without explicit written consent from all data owners involved.

## 7. Client Data and Confidentiality

7.1. **Ownership.** Client Data remains the property of the Client at all times.

7.2. **Use Restrictions.** Helix Stax will not access, use, or disclose Client Data except:

- As necessary to provide the consulting services described in the applicable statement of work
- As required to maintain and secure the Platform
- As required by law, regulation, or valid legal process (with prior notice to the Client where legally permitted)

7.3. **Data Portability.** Clients may export their data at any time using GitLab's built-in export functionality or the API. Upon termination of a consulting engagement, Helix Stax will make Client Data available for export for 30 calendar days. After this period, Client Data will be securely deleted.

7.4. **Data Isolation.** Client projects are isolated using GitLab's group-level permissions. No cross-client data sharing occurs without explicit written authorization from both parties.

7.5. **Backup and Recovery.** Client Data is included in daily encrypted backups. Backup retention is 30 days. Backups are stored in a geographically separate location from the primary Platform. Restoration requests are fulfilled within 4 business hours.

## 8. Service Availability and Support

8.1. **Availability Target.** Helix Stax targets 99.5% monthly uptime for the Platform, measured as the percentage of minutes in a calendar month during which the Platform is accessible. Scheduled maintenance windows are excluded from this calculation.

8.2. **Maintenance Windows.** Scheduled maintenance occurs Sundays between 02:00-06:00 UTC. Users receive at least 72 hours' advance notice for scheduled maintenance via email and Platform banner notification.

8.3. **Support.** Platform support is available via email at support@helixstax.com during business hours (Monday-Friday, 09:00-18:00 Eastern Time). Emergency security issues may be reported at any time to security@helixstax.com.

8.4. **No SLA Guarantee.** This availability target is a goal, not a guarantee. The Platform is provided "as is" with respect to uptime. Clients requiring formal SLAs should discuss this during consulting engagement scoping.

## 9. Suspension and Termination

9.1. **Suspension by Helix Stax.** We may suspend your access immediately and without notice if:

- We reasonably believe your Account has been compromised
- Your use poses a security risk to the Platform or other Users
- You violate Section 4 (Acceptable Use Policy)
- Required by law or regulation

9.2. **Suspension Notification.** Except where prohibited by law or where immediate action is required to prevent harm, we will notify you of suspension and the reason within 24 hours.

9.3. **Termination by User.** You may request Account termination at any time by contacting admin@helixstax.com. We will process termination within 5 business days.

9.4. **Termination by Helix Stax.** We may terminate your Account with 30 days' written notice for convenience, or immediately for cause (material breach, illegal activity, or repeated Acceptable Use Policy violations after warning).

9.5. **Effect of Termination.** Upon termination:

- Access to the Platform ceases immediately
- Client Data is available for export for 30 days (per Section 7.3)
- Personal Data is handled per the Retention Schedule in Section 21
- Provisions that by their nature should survive termination (Sections 6, 7, 10, 11, 12) remain in effect

## 10. Limitation of Liability

10.1. **Exclusion of Consequential Damages.** To the maximum extent permitted by law, Helix Stax is not liable for any indirect, incidental, special, consequential, or punitive damages, including loss of profits, data, or business opportunity, arising from your use of the Platform.

10.2. **Liability Cap.** Helix Stax's total aggregate liability under these Terms will not exceed the greater of (a) the fees paid by you to Helix Stax for consulting services in the 12 months preceding the claim, or (b) $5,000 USD.

10.3. **Exceptions.** The limitations in Sections 10.1 and 10.2 do not apply to liability arising from (a) Helix Stax's gross negligence or willful misconduct, (b) breach of confidentiality obligations under Section 7, or (c) Helix Stax's indemnification obligations.

## 11. Indemnification

11.1. You agree to indemnify and hold harmless Helix Stax from any claims, damages, or expenses arising from (a) your violation of these Terms, (b) your use of the Platform in a manner not authorized by these Terms, or (c) your violation of any applicable law.

11.2. Helix Stax will indemnify Clients against third-party claims alleging that the Platform itself (excluding Client Data) infringes a third party's intellectual property rights, provided the Client notifies Helix Stax promptly and cooperates in the defense.

## 12. Governing Law and Dispute Resolution

12.1. These Terms are governed by the laws of the Commonwealth of Virginia, United States, without regard to conflict of law principles.

12.2. Any dispute arising from these Terms will first be subject to good-faith negotiation for 30 days. If unresolved, disputes will be resolved by binding arbitration under the rules of the American Arbitration Association, conducted in Virginia.

12.3. Either party may seek injunctive relief in a court of competent jurisdiction to prevent irreparable harm pending arbitration.

## 13. Modifications to Terms

13.1. Helix Stax may modify these Terms at any time. Material changes will be communicated via email and Platform notification at least 30 days before they take effect.

13.2. Continued use of the Platform after the effective date of a modification constitutes acceptance of the modified Terms.

13.3. If you disagree with a modification, you must stop using the Platform and request Account termination before the modification's effective date.

13.4. All versions of these Terms are maintained in the version history (Section 31) and in our Git repository for auditability.

---

# Part B: Privacy Policy

## 14. Introduction and Scope

14.1. This Privacy Policy describes how Helix Stax collects, uses, stores, shares, and protects Personal Data in connection with the Platform.

14.2. This policy applies to all Users of the Platform, regardless of location. Where local law provides greater protections than this policy, the local law controls.

14.3. By accessing the Platform, you acknowledge that you have read this Privacy Policy. Where consent is the legal basis for processing, we will obtain your explicit consent before processing begins.

## 15. Data Controller Information

| Field | Detail |
|-------|--------|
| **Data Controller** | Helix Stax |
| **Principal** | Wakeem Williams |
| **Address** | Virginia, United States |
| **Email** | privacy@helixstax.com |
| **General Inquiries** | admin@helixstax.com |
| **Security Reports** | security@helixstax.com |

15.1. Helix Stax does not currently maintain a Data Protection Officer (DPO) but will designate one if and when required by GDPR Article 37 or other applicable law. Privacy inquiries may be directed to privacy@helixstax.com.

15.2. For Client Data processed under a consulting engagement, Helix Stax acts as a **Data Processor** on behalf of the Client (the Data Controller). The applicable DPA (Section 27) governs that processing relationship.

## 16. Personal Data We Collect

### 16.1. Data Collected Directly from You

| Category | Data Elements | Purpose | Collected When |
|----------|--------------|---------|----------------|
| **Account Data** | Full name, email address, username, profile picture (optional) | Account creation, authentication, communication | Registration |
| **Authentication Data** | Login timestamps, IP addresses, MFA method metadata, session tokens | Security, access control, audit logging | Each login |
| **Contact Data** | Email address, phone number (if provided) | Service communications, security alerts | Registration, voluntary |
| **Professional Data** | Organization name, job title, role | Access provisioning, consulting context | Registration |

### 16.2. Data Generated Through Platform Use

| Category | Data Elements | Purpose | Generated When |
|----------|--------------|---------|----------------|
| **Activity Data** | Repository actions (commits, merges, issues), CI/CD pipeline logs, audit events | Service delivery, security monitoring, compliance | Ongoing |
| **Technical Data** | Browser type, operating system, screen resolution, device identifiers | Security, troubleshooting, compatibility | Each session |
| **Access Logs** | IP address, timestamp, HTTP method, requested URL, response code, user agent | Security monitoring, incident investigation, compliance | Each request |
| **Communication Data** | Issue comments, merge request discussions, code review notes | Collaboration, service delivery | User-initiated |

### 16.3. Data We Do NOT Collect

Helix Stax does not intentionally collect:

- Social Security numbers or national identification numbers
- Financial account numbers or payment card data (we do not process payments through the Platform)
- Health or medical information (unless part of a HIPAA-governed engagement with appropriate safeguards)
- Biometric data
- Racial or ethnic origin, religious beliefs, political opinions, or trade union membership
- Data from children under 16

### 16.4. Client Data Disclaimer

Client Data (code, documents, configurations) uploaded to the Platform may contain Personal Data. Helix Stax processes this data solely as a Data Processor on behalf of the Client. The Client's privacy policy governs the collection and use of Personal Data within Client Data.

## 17. How We Use Your Data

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

17.1. **No Profiling.** Helix Stax does not use Personal Data for automated decision-making, profiling, or targeted advertising.

17.2. **No Data Sales.** Helix Stax does not sell Personal Data. We have never sold Personal Data and have no plans to do so.

## 18. Legal Bases for Processing

For Users in the European Economic Area (EEA), United Kingdom, or other jurisdictions requiring a legal basis for processing:

| Legal Basis | GDPR Article | When We Rely on It |
|-------------|-------------|-------------------|
| **Contract Performance** | Art. 6(1)(b) | Processing necessary to provide the Platform and fulfill our obligations to you |
| **Legitimate Interest** | Art. 6(1)(f) | Security monitoring, fraud prevention, service improvement, compliance with industry standards. We conduct balancing tests to ensure our interests do not override your rights. |
| **Legal Obligation** | Art. 6(1)(c) | Responding to valid legal process, tax recordkeeping, regulatory requirements |
| **Consent** | Art. 6(1)(a) | Where we request consent for optional processing (e.g., optional analytics). You may withdraw consent at any time without affecting the lawfulness of prior processing. |

## 19. Data Sharing and Subprocessors

19.1. **Sharing Principles.** Helix Stax shares Personal Data only when necessary to operate the Platform, comply with law, or protect our rights. We do not share Personal Data with third parties for their marketing purposes.

19.2. **Categories of Recipients.**

| Recipient | Purpose | Data Shared |
|-----------|---------|-------------|
| **Subprocessors** (see table below) | Infrastructure hosting, security, backups | As specified per subprocessor |
| **Client Administrators** | Manage their organization's users | Username, email, role, activity logs for their group |
| **Legal Authorities** | Compliance with valid legal process | As required by the specific request |
| **Professional Advisors** | Legal, accounting, audit services | As necessary, under confidentiality obligations |

### 19.3. Subprocessor List

*Last updated: March 27, 2026*

| Subprocessor | Service | Data Processed | Location | DPA in Place |
|-------------|---------|---------------|----------|-------------|
| **Hetzner Online GmbH** | Cloud server hosting (primary compute and storage) | All Platform data (Account, Activity, Client Data) | Ashburn VA, USA (primary); Falkenstein, Germany (secondary) | Yes |
| **Cloudflare, Inc.** | DNS, CDN, DDoS protection, Zero Trust access, WAF | IP addresses, HTTP headers, TLS metadata, access logs | Global edge network (data transits US and EU points of presence) | Yes |
| **Backblaze, Inc.** | Encrypted offsite backup storage | Encrypted backup archives (all Platform data in encrypted form) | Sacramento CA, USA | Yes |
| **Google LLC (Workspace)** | Business email, calendar, document collaboration (admin use only) | Admin email addresses, support correspondence | United States (Google Cloud) | Yes |
| **GitHub, Inc.** | Source code mirroring (Helix Stax internal repositories only) | Repository metadata, commit data (Helix Stax internal only, not Client Data) | United States | Yes |

19.4. **Subprocessor Changes.** Helix Stax will notify Clients at least 30 days before adding a new Subprocessor. Clients may object to a new Subprocessor within 14 days of notification. If an objection cannot be resolved, the Client may terminate the affected services.

19.5. **Subprocessor Obligations.** Each Subprocessor is bound by a DPA that requires:

- Processing only on documented instructions from Helix Stax
- Appropriate technical and organizational security measures
- Assistance with data subject rights requests
- Notification of security incidents without undue delay
- Deletion or return of data upon termination

## 20. Cross-Border Data Transfers

20.1. **Hosting Locations.** The Platform operates on infrastructure in the United States (Ashburn, Virginia) and Germany (Falkenstein, Saxony). Data may be processed in either location.

20.2. **Transfer Mechanisms.** For transfers of Personal Data from the EEA, UK, or Switzerland to the United States:

| Mechanism | When Used |
|-----------|-----------|
| **EU-U.S. Data Privacy Framework** | Where the recipient is a certified participant |
| **Standard Contractual Clauses (SCCs)** | For transfers to Subprocessors not covered by the DPF. We use the European Commission's SCCs adopted June 4, 2021 (Implementing Decision 2021/914). |
| **UK International Data Transfer Agreement (IDTA)** | For transfers from the UK to non-adequate countries |

20.3. **Transfer Impact Assessment.** Helix Stax maintains Transfer Impact Assessments (TIAs) for data flows to jurisdictions without adequacy decisions. TIAs evaluate the legal framework of the destination country, supplementary measures in place, and the nature of the data transferred. TIAs are reviewed annually or when circumstances change.

20.4. **Germany to US Transfers.** Data replicated from our Falkenstein infrastructure to our Ashburn infrastructure is protected by SCCs between Helix Stax entities and encrypted in transit using TLS 1.3.

20.5. **Client Notification.** If a Client's data will be processed in a jurisdiction not listed in Section 20.1, we will obtain written consent before the transfer.

## 21. Data Retention Schedule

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

21.1. **Deletion Requests.** Data subject deletion requests are processed within 30 days. Certain data may be retained beyond the standard schedule when required by law, regulation, or active legal proceedings (legal hold).

21.2. **Backup Deletion.** Due to the nature of encrypted backup archives, specific records within backups cannot be individually deleted. Backup data is overwritten on a 30-day rolling cycle. Personal Data within backups is not restored after a deletion request has been processed on the primary systems.

## 22. Data Subject Rights

22.1. Under GDPR (and equivalent laws), you have the following rights:

| Right | Description | How to Exercise |
|-------|-------------|-----------------|
| **Access** (Art. 15) | Request a copy of the Personal Data we hold about you | Email privacy@helixstax.com |
| **Rectification** (Art. 16) | Correct inaccurate Personal Data | Update your profile directly, or email privacy@helixstax.com |
| **Erasure** (Art. 17) | Request deletion of your Personal Data | Email privacy@helixstax.com |
| **Restriction** (Art. 18) | Request we limit processing of your data | Email privacy@helixstax.com |
| **Portability** (Art. 20) | Receive your data in a structured, machine-readable format | Use GitLab's export function, or email privacy@helixstax.com |
| **Objection** (Art. 21) | Object to processing based on legitimate interest | Email privacy@helixstax.com |
| **Withdraw Consent** (Art. 7(3)) | Withdraw previously given consent | Email privacy@helixstax.com |

22.2. **Response Timeline.** We respond to data subject requests within 30 days. If a request is complex or we receive a high volume, we may extend this by an additional 60 days with written notice explaining the delay.

22.3. **Identity Verification.** To protect your data, we verify your identity before processing requests. Verification requires you to respond from the email address associated with your Account, or to provide alternative proof of identity.

22.4. **Limitations.** We may decline a request if:

- We cannot verify your identity
- The request is manifestly unfounded or excessive (Art. 12(5))
- Compliance would require disclosing another person's data without their consent
- A legal obligation requires us to retain the data
- The data is part of a repository forked or cloned by another User (deletion would break project integrity)

22.5. **Right to Lodge a Complaint.** You have the right to lodge a complaint with a supervisory authority. For users in the EEA, a list of supervisory authorities is available at [edpb.europa.eu](https://edpb.europa.eu/about-edpb/about-edpb/members_en). For users in the UK, contact the Information Commissioner's Office (ICO) at [ico.org.uk](https://ico.org.uk).

## 23. U.S. State Privacy Rights

### 23.1. California (CCPA/CPRA)

If you are a California resident, you have additional rights under the California Consumer Privacy Act and the California Privacy Rights Act:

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

### 23.2. Virginia (VCDPA), Colorado (CPA), Connecticut (CTDPA), and Other State Laws

Residents of states with comprehensive privacy laws have rights substantially similar to those listed in Sections 22 and 23.1, including the right to access, correct, delete, and port their data, as well as the right to opt out of targeted advertising (which we do not conduct) and the right to appeal a denied request.

**Appeals.** If we deny a privacy rights request, you may appeal by emailing privacy@helixstax.com with the subject line "Privacy Rights Appeal." We will respond within 45 days.

## 24. Cookie Policy

### 24.1. Cookies Used by the Platform

The Platform uses a minimal set of cookies necessary for operation:

| Cookie Name | Purpose | Type | Duration | Required |
|-------------|---------|------|----------|----------|
| `_gitlab_session` | Session management and authentication state | Functional (first-party) | Session (expires on browser close or after 8 hours of inactivity) | Yes |
| `known_sign_in` | Recognizes previously authenticated devices for security alerts | Functional (first-party) | 14 days | Yes |
| `remember_user_token` | Persistent login ("Remember Me" functionality) | Functional (first-party) | 14 days (or until logout) | No (opt-in) |
| `preferred_language` | Stores UI language preference | Functional (first-party) | 1 year | No (preference) |
| `sidebar_collapsed` | Stores sidebar state preference | Functional (first-party) | 1 year | No (preference) |
| `cf_clearance` | Cloudflare bot detection and WAF challenge completion | Security (first-party, set by Cloudflare) | 30 minutes | Yes (if WAF challenge triggered) |

### 24.2. No Analytics or Advertising Cookies

The Platform does not use:

- Third-party analytics cookies (e.g., Google Analytics)
- Advertising or tracking cookies
- Social media tracking pixels
- Cross-site tracking technologies

### 24.3. Cookie Consent

Because the Platform uses only strictly necessary and functional cookies, and does not employ analytics or advertising cookies, a cookie consent banner is not required under GDPR Article 5(3) or the ePrivacy Directive. This assessment will be reviewed if cookie usage changes.

### 24.4. Managing Cookies

You can manage cookies through your browser settings. Note that disabling the `_gitlab_session` cookie will prevent you from using the Platform.

## 25. Data Security Measures

25.1. Helix Stax implements technical and organizational measures to protect Personal Data against unauthorized access, alteration, disclosure, or destruction.

### Technical Measures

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

### Organizational Measures

| Control | Implementation |
|---------|---------------|
| **Access Reviews** | Quarterly review of all user access. Immediate revocation on role change or departure. |
| **Incident Response** | Documented incident response plan (Section 26). |
| **Security Awareness** | All users acknowledge Acceptable Use Policy. |
| **Vendor Management** | Subprocessors evaluated for security posture before onboarding. DPAs in place with all Subprocessors. |
| **Change Management** | All infrastructure changes via version-controlled code (OpenTofu, Helm). Peer review required. |
| **Physical Security** | Servers hosted in SOC 2 Type II and ISO 27001 certified data centers (Hetzner). |

### Compliance Mapping

| Requirement | Framework Reference |
|-------------|-------------------|
| Encryption at rest and in transit | NIST CSF PR.DS-01, PR.DS-02 |
| Access control mechanisms | SOC 2 CC6.1, ISO 27001 A.8.3 |
| System monitoring | SOC 2 CC7.2, NIST CSF DE.CM-01 |
| Vulnerability management | NIST CSF ID.RA-01, ISO 27001 A.8.8 |

## 26. Incident Response and Breach Notification

### 26.1. Incident Classification

| Severity | Description | Examples | Response Time |
|----------|-------------|----------|---------------|
| **P1 - Critical** | Active breach with confirmed data exposure | Unauthorized access to Client Data, credential compromise with evidence of exfiltration | Immediate (within 1 hour) |
| **P2 - High** | Security event with potential for data exposure | Unusual access patterns, privilege escalation attempt, vulnerability actively exploited | Within 4 hours |
| **P3 - Medium** | Security event with limited impact | Failed brute-force attack, policy violation, non-sensitive data exposure | Within 24 hours |
| **P4 - Low** | Security event with no data exposure | Routine scanning, blocked intrusion attempt, minor misconfiguration | Within 72 hours |

### 26.2. Notification Obligations

| Audience | Trigger | Timeline | Method |
|----------|---------|----------|--------|
| **Affected Users** | Confirmed breach involving their Personal Data | Without undue delay, no later than 72 hours after determination | Email to registered address |
| **Clients** | Confirmed breach involving their Client Data | Without undue delay, no later than 48 hours after determination | Email to Client's designated security contact + phone call for P1 |
| **Supervisory Authorities** | Breach likely to result in risk to data subject rights and freedoms (per GDPR Art. 33) | Within 72 hours of becoming aware | Written notification per authority's procedures |
| **U.S. State Attorneys General** | As required by applicable state breach notification laws | Per state-specific timelines (most require 30-60 days) | Written notification per state requirements |

### 26.3. Notification Content

Breach notifications will include:

- Nature of the breach (what happened)
- Categories and approximate number of individuals affected
- Categories of data involved
- Likely consequences of the breach
- Measures taken or proposed to address the breach
- Contact information for the privacy contact (privacy@helixstax.com)
- Recommendations for affected individuals to protect themselves

### 26.4. Post-Incident Actions

After any P1 or P2 incident:

1. Root cause analysis completed within 5 business days
2. Remediation plan documented and implementation begun within 10 business days
3. Incident report provided to affected Clients within 15 business days
4. Lessons learned incorporated into security controls
5. Incident record retained for 36 months

### Compliance Mapping

| Requirement | Framework Reference |
|-------------|-------------------|
| Incident response plan | NIST CSF RS.MA-01, ISO 27001 A.5.24 |
| Breach notification procedures | GDPR Art. 33-34, NIST CSF RS.CO-02 |
| Root cause analysis | NIST CSF RS.AN-03 |
| Post-incident improvement | NIST CSF RC.IM-01 |

## 27. Data Processing Agreement

27.1. Where Helix Stax processes Personal Data on behalf of a Client (as Data Processor), the parties will enter into a Data Processing Agreement that includes:

| DPA Component | Description |
|---------------|-------------|
| **Subject Matter and Duration** | Description of processing activities and duration tied to consulting engagement |
| **Nature and Purpose** | Processing purposes limited to providing consulting services as described in the statement of work |
| **Types of Personal Data** | As specified by the Client and documented in the DPA annex |
| **Categories of Data Subjects** | As specified by the Client (e.g., Client employees, Client's customers) |
| **Controller Obligations** | Client's responsibilities for lawful collection, consent, and instructions |
| **Processor Obligations** | Helix Stax's obligations per GDPR Article 28, including processing only on documented instructions |
| **Technical and Organizational Measures** | Per Section 25 of this policy, with additional measures as agreed |
| **Subprocessor Authorization** | Per Section 19 of this policy |
| **Data Subject Rights Assistance** | Helix Stax will assist the Client in responding to data subject requests |
| **Breach Notification** | Per Section 26 of this policy |
| **Audit Rights** | Per Section 29 of this policy |
| **Data Return and Deletion** | Per Section 7.3 of this policy |
| **Standard Contractual Clauses** | Incorporated where required for cross-border transfers |

27.2. Clients requiring a DPA should contact admin@helixstax.com. Helix Stax provides a standard DPA template aligned with GDPR Article 28 and the European Commission's Standard Contractual Clauses.

---

# Part C: Compliance and Governance

## 28. Compliance Framework Mapping

This policy is designed to satisfy requirements across the following frameworks. The table below maps specific policy sections to framework controls.

### NIST Cybersecurity Framework 2.0

| NIST CSF Function | Category | Control | Policy Section |
|-------------------|----------|---------|---------------|
| **Govern (GV)** | GV.PO | GV.PO-01: Policy established and communicated | 2, 4, 13 |
| **Identify (ID)** | ID.AM | ID.AM-07: Data classification | 5 |
| | ID.RA | ID.RA-01: Vulnerability identification | 25, 30 |
| **Protect (PR)** | PR.AA | PR.AA-03: MFA | 3.3 |
| | PR.AA | PR.AA-05: Access management | 3, 4 |
| | PR.DS | PR.DS-01: Data-at-rest protection | 5, 25 |
| | PR.DS | PR.DS-02: Data-in-transit protection | 25 |
| | PR.AT | PR.AT-01: Security awareness | 4 |
| **Detect (DE)** | DE.CM | DE.CM-01: Monitoring | 4.4, 25 |
| **Respond (RS)** | RS.MA | RS.MA-01: Incident response plan | 26 |
| | RS.CO | RS.CO-02: Incident reporting | 26.2 |
| | RS.AN | RS.AN-03: Root cause analysis | 26.4 |
| **Recover (RC)** | RC.IM | RC.IM-01: Improvements from incidents | 26.4 |

### SOC 2 Trust Services Criteria

| SOC 2 Control | Description | Policy Section |
|--------------|-------------|---------------|
| CC6.1 | Logical and physical access controls | 3, 4, 25 |
| CC6.2 | Access credentials management | 3.1, 3.4 |
| CC6.3 | Role-based access, least privilege | 3.2, 3.5, 25 |
| CC6.6 | Boundary protection | 25 (Network Security) |
| CC7.1 | Detection of unauthorized changes | 4.4, 25 (Monitoring) |
| CC7.2 | System activity monitoring | 4.4, 21 (Audit Logs), 25 |
| CC7.3 | Security incident evaluation | 26.1 |
| CC7.4 | Incident response | 26 |
| CC8.1 | Change management | 25 (Change Management) |

### ISO 27001:2022 Annex A

| ISO 27001 Control | Description | Policy Section |
|-------------------|-------------|---------------|
| A.5.1 | Information security policies | This entire document |
| A.5.10 | Acceptable use of information | 4 |
| A.5.12 | Classification of information | 5 |
| A.5.13 | Labelling of information | 5.1 |
| A.5.18 | Access rights | 3 |
| A.5.24 | Incident management planning | 26 |
| A.5.34 | Privacy and PII protection | 14-24 |
| A.5.36 | Compliance with policies | 4.5 |
| A.8.3 | Information access restriction | 3, 4, 25 |
| A.8.5 | Secure authentication | 3.1, 3.3 |
| A.8.9 | Configuration management | 25 (Change Management) |
| A.8.15 | Logging | 4.4, 21, 25 |
| A.8.24 | Use of cryptography | 25 (Encryption) |

### GDPR Articles

| GDPR Article | Description | Policy Section |
|-------------|-------------|---------------|
| Art. 5 | Processing principles | 17, 18 |
| Art. 6 | Lawful bases | 18 |
| Art. 12 | Transparent information | 14, 16, 17 |
| Art. 13-14 | Information to data subjects | 15, 16, 17 |
| Art. 15 | Right of access | 22 |
| Art. 16 | Right to rectification | 22 |
| Art. 17 | Right to erasure | 22 |
| Art. 18 | Right to restriction | 22 |
| Art. 20 | Right to data portability | 7.3, 22 |
| Art. 21 | Right to object | 22 |
| Art. 28 | Processor obligations | 27 |
| Art. 30 | Records of processing | 16, 17 |
| Art. 32 | Security of processing | 25 |
| Art. 33-34 | Breach notification | 26 |
| Art. 44-49 | International transfers | 20 |

## 29. Audit Rights

29.1. **Client Audit Rights.** Clients with an active consulting engagement and DPA may request evidence of Helix Stax's compliance with the obligations in this policy and the DPA.

29.2. **Audit Scope.** Audits may cover:

- Security controls described in Section 25
- Access control and authentication mechanisms (Section 3)
- Data handling practices consistent with data classification (Section 5)
- Subprocessor management (Section 19)
- Incident response preparedness (Section 26)
- Retention schedule compliance (Section 21)

29.3. **Audit Procedures.**

| Audit Type | Description | Frequency | Cost |
|-----------|-------------|-----------|------|
| **Self-Attestation** | Helix Stax provides a written attestation of compliance with specific controls | On request | No charge |
| **Evidence Package** | Helix Stax provides documentation, screenshots, and log excerpts demonstrating control effectiveness | Annually or on request | No charge |
| **Third-Party Audit** | Client may engage a mutually agreed third-party auditor to assess Helix Stax's controls | Annually (with 30 days' notice) | Client bears cost |
| **On-Site Audit** | Physical or virtual inspection of Helix Stax's operations | By mutual agreement (60 days' notice) | Client bears cost |

29.4. **Limitations.** Audit access does not extend to:

- Other Clients' data or environments
- Helix Stax proprietary tooling or methodologies (CTGA Framework internals)
- Third-party infrastructure not under Helix Stax's direct control (e.g., Hetzner data center physical access)

29.5. **Audit Findings.** Helix Stax will remediate confirmed findings according to the following timelines:

| Finding Severity | Remediation Timeline |
|-----------------|---------------------|
| Critical | 7 calendar days |
| High | 30 calendar days |
| Medium | 90 calendar days |
| Low | Next scheduled review cycle |

## 30. Vulnerability Disclosure Program

30.1. Helix Stax maintains a vulnerability disclosure program. Security researchers and users who discover vulnerabilities in the Platform should report them responsibly.

30.2. **Reporting.**

- **Email**: security@helixstax.com
- **PGP Key**: Available at https://helixstax.com/.well-known/security.txt
- **security.txt**: Published at https://platform.helixstax.net/.well-known/security.txt per RFC 9116

30.3. **What to Report.**

- Authentication or authorization bypasses
- Data exposure or leakage
- Cross-site scripting (XSS), SQL injection, or other injection attacks
- Server-side request forgery (SSRF)
- Privilege escalation
- Any vulnerability that could compromise the confidentiality, integrity, or availability of Platform data

30.4. **Safe Harbor.** Helix Stax will not pursue legal action against researchers who:

- Act in good faith and follow this disclosure policy
- Do not access, modify, or delete data belonging to other Users
- Do not disrupt Platform availability
- Report findings promptly and allow reasonable time for remediation before public disclosure

30.5. **Response Commitment.**

| Action | Timeline |
|--------|----------|
| Acknowledge receipt | Within 2 business days |
| Provide initial assessment | Within 5 business days |
| Remediate critical vulnerabilities | Within 7 calendar days |
| Remediate high vulnerabilities | Within 30 calendar days |
| Credit researcher (if desired) | In release notes and security advisory |

## 31. Policy Review and Version History

31.1. **Review Cadence.** This policy is reviewed:

- Annually (at minimum)
- After any P1 or P2 security incident
- When adding new Subprocessors
- When there are material changes to data processing activities
- When required by changes in applicable law

31.2. **Approval.** Policy changes are approved by Wakeem Williams (Principal Consultant) and documented in version control.

### Version History

| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0 | 2026-03-27 | Wakeem Williams | Initial compliance-grade release. Complete rewrite with NIST CSF, SOC 2, ISO 27001, GDPR, and CCPA mapping. |

---

## Contact Information

| Purpose | Contact |
|---------|---------|
| General inquiries | admin@helixstax.com |
| Privacy requests (data subject rights) | privacy@helixstax.com |
| Security reports (vulnerabilities, incidents) | security@helixstax.com |
| Platform support | support@helixstax.com |

---

*This document is maintained in version control at `docs/policies/gitlab-terms-and-privacy.md` in the Helix Stax infrastructure repository. The canonical version is always the most recent commit on the main branch.*
