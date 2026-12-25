# Security and Privacy

Derived from HLD §7 (Security and Privacy Design), SRS §5.3 (Security Requirements), §2.5.1 (Data
Locality & Privacy), §5.2 (Safety) and AI/ML §10.

## 1. Principles and trust boundaries

Minimise data; scrub on the device; least privilege; defence in depth [HLD §7.1]. Trust boundaries:
on-device (capture, perception, history, keys) → proxy (holds third-party keys, stores no user data)
→ Supabase (auth, consent records, contributed training data) → third-party services (receive
scrubbed requests only) [HLD §7.1]. Only scrubbed data crosses the on-device/external boundary
[HLD §2.1].

## 2. Data classification

| Class | Data | Protection | Source |
|---|---|---|---|
| Local-only | Captures, results, history, vector index, profile | Encrypted SQLite (SQLCipher AES-256); keys in Android KeyStore; excluded from device backup [HLD §7.4] | SRS NFR-18, NFR-21; DR-01/02 |
| Local media | Image files | App-private storage, excluded from backups and gallery (assumption flagged in HLD) [HLD §7.4] | HLD §7.4 |
| Cloud (Supabase) | Accounts, profiles, consent records, contributed training images | Row-level security per user; training images in protected storage; platform encryption at rest [HLD §7.3, §7.4] | SRS NFR-75; DR-07/08 |
| Credentials | Passwords (never stored locally), session tokens, PIN hash | Supabase-managed passwords; tokens in OS keystore via flutter_secure_storage; PIN only as salted hash [HLD §7.2] | SRS NFR-19, FR-03 |
| Secrets | Gemini / Pl@ntNet / offer keys | Only on the proxy as Cloud Run secrets; rotatable; never in repo or APK [HLD §7.6] | SRS NFR-22; IR-47 |
| Logs | Operational data only | No images, extracted text or personal data; configurable retention [HLD §7.4, §8.5] | SRS NFR-27; DR-14 |

## 3. Authentication and access control

Supabase Auth email/password sign-up and login; email verification; password rules at sign-up;
passwords handled by Supabase, never stored by the app; short-lived access + refresh tokens in the
OS keystore; logout clears tokens and locks the local database; an existing session works offline,
new login needs connection [HLD §7.2; SRS FR-01–08]. Optional biometric/PIN device unlock protects
local history without replacing login [HLD §7.2; SRS FR-04]. Abuse protection: login rate limiting
and temporary lockout [HLD §7.2; SRS NFR-29, FR-06]. Profile separation: every local record carries
the Supabase user ID; queries and vector searches filter by it [HLD §7.3]. Proxy authorisation:
valid Supabase token required; per-user request limits protect cost ceilings and quotas [HLD §7.3].
The current proxy rate limiter is in-memory per process with periodic idle-key pruning (single-instance
limitation; distributed rate limiting is required for SP04 T058). Proxy endpoints enforce
`max_image_base64_length` (default 6 MiB) and the client omits `image_base64` during
`deterministic_prefilter` unless escalating to `vision_classifier` or `equation` [SRS FR-22, IR-45].

## 4. Privacy of captured images

Sensitive content and PII are detected **on the device** before any request leaves it; flagged
content is blocked, blurred or suppressed and the user is informed [SRS FR-21; AI/ML §10; HLD §7.4].
Faces and identity documents are detected (ML Kit face detection + perception module); detected
regions are blurred/removed or the upload is blocked; only the scrubbed payload reaches proxy and
cloud; the proxy does not log image content [HLD §7.4]. Requests to cloud models contain only the
minimum data (crops, text strings, user text, context) with no profile or device identifiers
[SRS IR-45; NFR-24]. Training contribution requires explicit, revocable consent; contributed data is
metadata-free, sensitive-flagged images are never contributed, and deletion requests are honoured
[SRS FR-106–112; NFR-25; AI/ML §10]. Exports exclude profile/credential information and are shared
via Android Share without app upload [SRS FR-104/105; IR-53].

## 5. Storage, transport, retention

At rest: SQLCipher AES-256 with keystore-held keys [HLD §7.4; NFR-18]. In transit: TLS 1.2+
certificate-verified everywhere [HLD §7.4; NFR-20; IR-43]. Retention and deletion: history stays
until the user deletes it; deleting a capture removes results, conversations and vectors; account
deletion removes the Supabase profile, consent records and contributed items; proxy/cloud logs hold
only operational data [HLD §7.4; SRS NFR-26, DR-11].

## 6. Threat list and mitigations

Qualitative register; owners confirm at the security review (T071) — likelihood/impact ratings are
initial estimates.

| # | Threat | Lik. | Imp. | Mitigation | Source |
|---|---|---|---|---|---|
| S1 | Prompt injection via OCR text or external responses | Med | High | Treat extracted text as data, never instructions; responses never reveal configuration, keys or system prompts; delimited text to models; no action without explicit user confirmation | SRS NFR-31, NFR-83, NFR-32; HLD R6 |
| S2 | Malicious markup/links in displayed or spoken text | Med | Med | Sanitise before display/export/playback; links never open automatically, destination revealed | SRS NFR-84, NFR-85 |
| S3 | Credential brute force | Low | Med | Lockout policy, rate limiting in Supabase Auth | SRS FR-06, NFR-29; HLD §7.2 |
| S4 | Personal data reaching a third party | Low | High | On-device scrubbing, upload gateway, minimal payloads, no content in logs | HLD R12, §7.4 |
| S5 | API key leakage | Low | High | Keys only on proxy as secrets; secret scanning; rotate + disable affected service + inform supervisor on exposure | HLD §7.6, §7.7 |
| S6 | Vulnerable dependency | Med | Med | Automated dependency vulnerability alerts/scans before release | HLD §7.7; SRS NFR-33 |
| S7 | Solver abuse (code execution via expressions) | Low | High | Validate parsed expressions; solver never evaluates text as code; time and memory limits | SRS NFR-86 |
| S8 | Unconsented data contribution | Low | High | Contribution gated on active granted consent; sensitive-filtered captures never submitted; consent logged locally and in Supabase | SRS FR-106–110; HLD §7.5 |
| S9 | Malformed cloud response | Med | Low | Validate every domain result against the response schema; discard malformed answers | HLD §9.2; IR-38 |
| S10 | Insecure transport | Low | High | TLS 1.2+ with certificate verification never disabled in any build | SRS NFR-20; IR-43 |

## 7. Legal and compliance

Data handling follows the Sri Lanka Personal Data Protection Act No. 9 of 2022 (consent, purpose
limitation, data minimisation, user control incl. history deletion) [SRS NFR-93, NFR-28; AI/ML §10].
Privacy notice on first run and in settings; training consent sought separately from account
creation [SRS NFR-94]. Third-party data and images carry licence attribution (e.g. Open Food Facts
ODbL / CC BY-SA) [HLD §6.1; SRS NFR-95]. Provider terms (Supabase, Kaggle, cloud model, Pl@ntNet)
are reviewed before processing and recorded [SRS NFR-96; HLD OI-01/OI-04].

## Open Questions

- Confirm the PDPA compliance plan incl. privacy notice and deletion process [SRS C-23] — owner: Compliance Officer.
- Cloud-model provider data-use terms vs privacy notice [HLD OI-04; R14] — owner: Security Lead.
- Final likelihood/impact ratings and security-review scope for T071 — owner: Security Lead.
