# Recovery: Cloudflare DNS Misconfiguration

**Scenario**: DNS records for `helixstax.net` or `helixstax.com` are wrong — wrong targets, missing records, accidentally set to proxied/unproxied, wrong TTLs, MX mis-pointed (mail broken), or an entire zone records wiped. Traffic hits wrong origins; email fails; CF Access policies break.

**Severity**: P0 if email or primary domain broken; P1 for subdomain issues.

**RTO target**: 15 minutes (revert via tofu) to 2 hours (manual rebuild)
**RPO target**: DNS TTL (typically 5 minutes after correction)

---

## Symptoms

- `dig +short helixstax.com` returns unexpected IP or no result
- Outbound email returns `5.7.1 SPF fail` (SPF record missing/wrong)
- Incoming mail bounces: `MX record invalid`
- `ssl_error_bad_cert_domain` on a subdomain (A record points to wrong origin)
- Apps served via CF Tunnel return 1016 (origin DNS error)

---

## Prerequisites

- CF Admin Token (Zone:DNS:Edit scope)
- `opentofu/cloudflare/` with last-known-good state
- Reference doc: `docs/adr/ADR-*-dns-taxonomy.md` or similar source of truth
- Mail tool for validating MX/SPF/DKIM/DMARC (e.g., https://mxtoolbox.com)

---

## Diagnosis

1. Dump current records for the affected zone:
   ```bash
   ZONE_ID=$(curl -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
     "https://api.cloudflare.com/client/v4/zones?name=helixstax.net" | jq -r '.result[0].id')
   curl -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
     "https://api.cloudflare.com/client/v4/zones/$ZONE_ID/dns_records?per_page=200" \
     | jq '.result[] | {name, type, content, proxied, ttl}' > /tmp/dns-current.json
   ```
2. Diff against IaC:
   ```bash
   cd opentofu/cloudflare/
   tofu plan > /tmp/tofu-plan.txt
   # Look for + create (missing records), ~ update (mismatched), - destroy (shouldn't exist)
   ```
3. For suspected hostile changes, check CF Audit Log:
   - Dashboard → profile → Audit Log → filter DNS changes last 24h

---

## Recovery procedure

### Path A — Revert via OpenTofu (preferred)

1. Confirm `opentofu/cloudflare/` tracks the source of truth for DNS:
   ```bash
   cd opentofu/cloudflare/
   grep -c "cloudflare_record" *.tf
   ```
2. Run plan to see the needed changes:
   ```bash
   tofu plan
   ```
3. Apply:
   ```bash
   tofu apply
   ```
4. DNS changes propagate per-record TTL (typically 5 min on CF).

### Path B — Manual record repair via API

For a single record (e.g., MX mis-pointed):

1. Find the record ID:
   ```bash
   curl -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
     "https://api.cloudflare.com/client/v4/zones/$ZONE_ID/dns_records?type=MX&name=helixstax.com" \
     | jq '.result[] | {id, content, priority}'
   ```
2. Update the record:
   ```bash
   curl -X PATCH -H "Authorization: Bearer $CF_ADMIN_TOKEN" \
     -H "Content-Type: application/json" \
     -d '{"type":"MX","name":"helixstax.com","content":"postal.helixstax.com","priority":10,"ttl":3600,"proxied":false}' \
     "https://api.cloudflare.com/client/v4/zones/$ZONE_ID/dns_records/$RECORD_ID"
   ```

### Path C — Zone fully wiped

1. Use `opentofu/cloudflare/` to recreate everything (Path A).
2. If OpenTofu state is also wiped (compound), manually recreate from documentation:
   - `docs/adr/ADR-*-dns-taxonomy.md`
   - Reference the `res.json` gate-2 file for record lists `[NEEDS USER INPUT]: confirm location`
3. Record bootstrapping order — create in this sequence:
   - NS records (managed by CF automatically)
   - SOA (automatic)
   - A/AAAA for apex
   - MX + SPF + DKIM + DMARC (email — do these together)
   - CNAMEs for apps
   - TXT records for verifications (Google, etc.)

### Path D — Email-specific repair

1. Verify these records exist and are correct:
   ```bash
   # MX
   dig +short MX helixstax.com
   # SPF (TXT starts with "v=spf1")
   dig +short TXT helixstax.com | grep spf
   # DKIM
   dig +short TXT default._domainkey.helixstax.com
   # DMARC
   dig +short TXT _dmarc.helixstax.com
   ```
2. Test email round-trip:
   ```bash
   # Send test email from a known working address, verify delivery
   # Or use https://www.mail-tester.com/
   ```

---

## Verification

1. Tofu plan shows zero drift:
   ```bash
   cd opentofu/cloudflare/
   tofu plan
   # Expected: "No changes"
   ```
2. Key records resolve correctly:
   ```bash
   for h in helixstax.com www.helixstax.com grafana.helixstax.net api.helixstax.com; do
     echo "$h -> $(dig +short $h | head -1)"
   done
   ```
3. MXToolbox or similar returns green for email records.
4. Apps protected by CF Tunnel respond (CNAMEs correct).

---

## Post-recovery

- **audience::compliance** — Log incident. Note propagation time (actual vs. TTL).
- Confirm OpenTofu has 100% DNS coverage — if manual records slipped through, bring them into IaC.
- Enable CF **Zone transfer lock** (paid feature on Enterprise; otherwise use audit-log monitoring).
- Set short TTL (60-300s) for production records so corrections propagate fast.
- If changes were hostile → see [cloudflare-account-compromise.md](cloudflare-account-compromise.md).

---

## Related runbooks

- [cloudflare-account-compromise.md](cloudflare-account-compromise.md) — If changes are hostile
- [cf-tunnel-dies.md](cf-tunnel-dies.md) — Tunnel requires DNS CNAMEs
- [opentofu-state-corrupted.md](opentofu-state-corrupted.md) — If tofu state is the problem
