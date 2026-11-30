---
title: Supabase Auth, RLS and Training Storage — Study Note
task_id: T015
sprint: SP01
branch: Task/T015-supabase-setup
owner: Varminsiva
status: review
version: 0.1
last_updated: 2026-11-30
related_docs: [api.md, security.md, decisions.md]
requirements: [SRS DR-07/08, SRS FR-106..112, SRS NFR-75, ADR-02]
interfaces: [Supabase Auth, Postgres RLS, Supabase Storage]
---

# Supabase Auth, RLS and Training Storage

## 1. Purpose
- Establish Supabase Auth, per-user database access, and private storage for explicitly
  consented training contributions.
- Keep captures, recognition results, conversations, and vectors in local storage, as required
  by ADR-02 [HLD §10.1; SRS DR-07/08].

## 2. Scope
- In scope:
  - Supabase Auth profile synchronization and backend Supabase configuration.
  - Postgres tables for profiles, consent records, and training-contribution metadata.
  - Forced Row-Level Security (RLS) and consent-gated inserts.
  - A private `training-images` bucket with per-user object isolation.
- Explicitly out of scope:
  - Cloud synchronization of local history, results, conversations, or vectors [ADR-02].
  - Storing service-role credentials in the mobile client.
  - Treating metadata flags as a substitute for actually scrubbing image bytes.

## 3. Concepts and How It Works
- **Supabase Auth:** Supabase manages passwords and issues access JWTs after authentication.
  Clients send the access token as a bearer token. A backend must validate the token's
  signature and relevant issuer, audience, and expiry claims, or verify it through Supabase
  Auth; decoding claims without verification is not authentication [HLD §7.2; docs/security.md
  §3].
- **Profile synchronization:** An Auth user creation trigger creates the corresponding
  `public.profiles` row. Foreign keys cascade-delete user records when the Auth user is removed
  [HLD §4.5, §7.4].
- **RLS:** RLS is enabled and forced on `profiles`, `consent_records`, and
  `training_contributions`. Policies compare the row owner with `auth.uid()`. A contribution
  insert additionally requires an active, unrevoked `training_contribution` consent record
  owned by that user [HLD §7.3-7.5; SRS FR-106..112].
- **Private image storage:** `training-images` is not public. Object policies require the first
  path component to equal the authenticated user's ID. The bucket accepts JPEG, PNG, and WebP
  up to 10 MiB [HLD §7.4; SRS NFR-75].
- **JWT verification boundary:** `backend/app/config/supabase.py` loads the Supabase URL and
  keys but does not itself verify JWTs. Verification is an API-proxy responsibility; the
  service-role key, if configured, must remain backend-only [docs/security.md §3; docs/api.md].
- **ADR-02 metadata boundary:** only consented, metadata-free training images may be contributed.
  The contribution row records `exif_stripped` and `pii_scrubbed` as true-only fields; these
  assertions do not remove metadata from image bytes. The client must strip EXIF and scrub or
  block sensitive content before upload [ADR-02; docs/security.md §4].

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | `SUPABASE_URL` | HTTPS environment string | required when configured | Local CLI may use localhost |
| In | `SUPABASE_ANON_KEY` | environment string | required when configured | Public client key; not a service-role key |
| In | `SUPABASE_SERVICE_ROLE_KEY` | environment string | optional | Backend-only privileged key |
| In | Auth access token | JWT bearer token | short-lived | Must be verified before trusting claims |
| In | Training image | JPEG, PNG, or WebP | 1 byte–10 MiB | Must be scrubbed and consented before upload |
| Out | `profiles` | Postgres row | one per Auth user | Profile fields only |
| Out | `consent_records` | Postgres row | per scope and user | Grant/revocation state |
| Out | `training_contributions` | Postgres row | per contribution | Metadata and private object path, not history |
| Out | `training-images` object | private storage object | up to 10 MiB | First path segment is the user UUID |

## 5. Options Considered
| Option | Pros | Cons | Cost / licence | Verdict |
|---|---|---|---|---|
| Per-user RLS in Postgres | Enforces row ownership at the data boundary | Policies must be maintained with schema changes | No separate app component | ADD |
| Application-only ownership checks | Simple application code | A missed check can expose another user's rows | None | REJECT |
| Public training-image bucket | Simple object retrieval | Contributions become publicly accessible | Privacy risk | REJECT |
| Private bucket with user-folder policies | Private by default; aligns with row ownership | Upload paths and policies must remain consistent | Project storage allowance TBD | ADD |
| Cloud-synced capture history | Cross-device availability | Conflicts with local-only history decision | Additional service scope | REJECT (ADR-02) |

## 6. Decision
- **Chosen approach:** Supabase Auth for accounts, Postgres RLS for user-owned profile,
  consent, and contribution records, and a private user-scoped bucket for consented training
  images.
- **Reason:** keep history local while enabling authentication, consent management, and the
  narrowly scoped training contribution path [ADR-02; HLD §7.2-7.5].

## 7. Implementation Notes
- Migration: `supabase/migrations/202611290001_initial_auth_rls_storage.sql`.
- Auth profile creation is synchronized by a trigger on `auth.users`; profile deletion
  cascades from Auth account deletion.
- Database contracts: `backend/app/schemas/supabase.py` defines consent scopes, recognition
  domains, MIME types, byte-size bounds, and user-prefixed storage paths.
- Configuration: `backend/app/config/supabase.py` validates URL and key settings, provides
  Auth/REST/Storage URLs, and defaults the training bucket to `training-images`.
- Each enabled RLS operation is scoped to the owning user; training contribution inserts also
  require active consent. Storage select/insert/delete policies enforce the same user-folder
  boundary.
- `backend/tests/test_supabase_setup.py` checks migration policies, settings, and contracts.

## 8. Limits and Risks
- The SQL migration must be applied to the intended Supabase project before database or storage
  operations are available.
- A private bucket and RLS do not scrub uploaded image bytes; the client must remove EXIF and
  handle sensitive content before contribution [docs/security.md §4].
- JWT validation is not implemented by the settings loader; API authorization must verify
  incoming access tokens and must not trust decoded-but-unverified claims.
- A user's storage path must begin with the exact authenticated user UUID or the storage policy
  denies access.
- The database's true-only scrub flags record client assertions; they cannot independently prove
  the uploaded image is metadata-free.

## 9. Verification and Evidence
- Unit tests verify required migration tables, forced RLS, consent-gated inserts, private
  storage isolation, secure settings validation, and contribution contracts.
- Domain contract tests accept `packaged_product` and `prepared_food`, matching
  `RecognitionDomain`, and reject the legacy `product` and `food` values.
- Live Auth, RLS, storage-policy, and migration-application checks require a configured
  Supabase project and are not replaced by the offline unit tests.

## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Supabase Auth, database, and storage contracts | yes | Backend and mobile must use the same domain and storage-path values |
| `docs/task.md` | yes | T015 status updated to Review |
| `docs/changelog.md` | yes | Added the T015 SP01 entry |
| `docs/security.md` / `docs/api.md` | no | Existing privacy and service boundaries remain the source of truth |

## 11. Sources
1. NexLens, `AGENTS.md`, project and security rules.
2. NexLens, `docs/decisions.md`, ADR-02.
3. NexLens, `docs/security.md`, §§3–5.
4. NexLens, `docs/api.md`, Supabase client-key and RLS boundary.
5. NexLens, `supabase/migrations/202611290001_initial_auth_rls_storage.sql`.
6. NexLens, `backend/app/config/supabase.py` and `backend/app/schemas/supabase.py`.
7. NexLens, `backend/tests/test_supabase_setup.py`.

## 12. Open Questions
- Confirm the deployed project's JWT verification method and signing-key configuration when
  integrating the API proxy — owner: Backend Lead.
- Confirm production migration and storage-policy application before enabling training uploads
  — owner: DevOps Lead.
