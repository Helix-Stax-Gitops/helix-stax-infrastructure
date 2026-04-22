---
template: reference
category: operational
classification: internal
---

# Sealed Secrets Key Fingerprint — Identity Record

**Cluster**: helix-stax-control-plane (178.156.140.176)
**Namespace**: platform-sealed-secrets
**Key name**: sealed-secrets-keyqrmk2
**Created**: 2026-04-22T01:24:27Z
**Recorded**: 2026-04-22T02:25Z (apps cluster bootstrap verification run)

## Certificate Fingerprint (SHA-256)

```
5C:23:B0:4E:50:BD:41:FA:C5:2D:03:DD:D0:97:A5:03:C0:25:0D:23:81:84:06:B7:1B:05:D6:B7:AA:1E:59:4B
```

**Short ID (first 16 chars)**: `5C:23:B0:4E:50:BD`

## How to Verify the Current Key Matches This Fingerprint

Run this on any machine with cluster access:

```bash
export KUBECONFIG=~/.kube/helix-apps.yaml
# Or on the node directly:
# sudo /usr/local/bin/k3s kubectl ...

kubectl -n platform-sealed-secrets get secret \
  -l sealedsecrets.bitnami.com/sealed-secrets-key=active \
  -o jsonpath='{.items[0].data.tls\.crt}' \
  | base64 -d \
  | openssl x509 -fingerprint -sha256 -noout
```

Expected output:
```
sha256 Fingerprint=5C:23:B0:4E:50:BD:41:FA:C5:2D:03:DD:D0:97:A5:03:C0:25:0D:23:81:84:06:B7:1B:05:D6:B7:AA:1E:59:4B
```

If the fingerprint does NOT match, the key has been rotated out-of-procedure.
Check the key name — if it has changed from `sealed-secrets-keyqrmk2`, a rotation
occurred. Update this document immediately with the new fingerprint and record
the rotation event.

## Backup Location Inventory (Verified 2026-04-22)

| Location | Status | Detail |
|----------|--------|--------|
| **CF Workers Secret** | PRESENT | `SEALED_SECRETS_MASTER_KEY` in secrets-vault worker — stores tls.crt + fingerprint + metadata. Full private key in B2 (CF 5.1KB limit prevents full key storage here). |
| **B2 bucket** | PRESENT | `helixstax-origin-backups/keys/` — restic-encrypted blob uploaded 2026-04-21T02:54Z. Verify with restic using B2_ORIGIN_ACCOUNT_ID/B2_ORIGIN_APPLICATION_KEY from vault. |
| **Local workstation** | PRESENT | `~/.stax-sealed-secrets-backup/sealed-secrets-key-apps-20260422T012524Z.yaml` — UNENCRYPTED plaintext YAML (7002 bytes). See security note below. |

### Security Note — Local Backup Is Plaintext

The local backup file is unencrypted YAML. This was created because `gpg` was not
available on this workstation during the backup run. The private key material is
exposed at rest in that file.

**Action required (P1)**: Encrypt the local backup file with age or gpg, then
delete the plaintext original:

```bash
# Install age if not present
# Windows: winget install FiloSottile.age

age -e -r <your-age-recipient> \
  ~/.stax-sealed-secrets-backup/sealed-secrets-key-apps-20260422T012524Z.yaml \
  > ~/.stax-sealed-secrets-backup/sealed-secrets-key-apps-20260422T012524Z.yaml.age

# Verify decryption works before deleting original
age -d -i ~/.config/helix-stax/age-sealed-secrets.key \
  ~/.stax-sealed-secrets-backup/sealed-secrets-key-apps-20260422T012524Z.yaml.age \
  | grep -q "tls.crt" && echo "Decrypt OK"

# Only then delete the plaintext
shred -uz ~/.stax-sealed-secrets-backup/sealed-secrets-key-apps-20260422T012524Z.yaml
```

## Full Backup and Restore Procedure

See `docs/runbooks/sealed-secrets-key-backup.md` (on branch `docs/sealed-secrets-backup`
or in the `docs/runbooks/` directory once that branch is merged).

## Next Scheduled Rotation

Quarterly — next due: **2026-07-22**
