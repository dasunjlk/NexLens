-- =============================================================================
-- NexLens Initial Supabase Schema: Auth Profiles, Consent, Training Storage & RLS
-- Task: T015 | Sources: HLD §4.5, §7.2-7.5; SRS DR-07/08, FR-01..08, FR-106..112, NFR-75
-- Persistence Boundary (ADR-02): Captures, results, conversations, and vectors
-- remain strictly on-device. Supabase stores ONLY auth profiles, consent records,
-- and consented metadata-free training contributions.
-- =============================================================================

create extension if not exists "pgcrypto";

-- -----------------------------------------------------------------------------
-- 1. User Profiles (1:1 with auth.users, cascade-deleted on account deletion)
-- -----------------------------------------------------------------------------
create table if not exists public.profiles (
    id uuid primary key references auth.users (id) on delete cascade,
    display_name text not null default '',
    privacy_notice_version text,
    privacy_notice_accepted_at timestamptz,
    created_at timestamptz not null default timezone('utc', now()),
    updated_at timestamptz not null default timezone('utc', now())
);

comment on table public.profiles is
    'Minimal user profile synced from Supabase Auth (HLD §4.5, SRS DR-07).';

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
    new.updated_at = timezone('utc', now());
    return new;
end;
$$;

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
before update on public.profiles
for each row execute function public.set_updated_at();

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
    insert into public.profiles (id, display_name)
    values (
        new.id,
        coalesce(nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''), '')
    )
    on conflict (id) do nothing;
    return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.profiles force row level security;

drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own"
on public.profiles
for select
to authenticated
using (auth.uid() = id);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own"
on public.profiles
for insert
to authenticated
with check (auth.uid() = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
on public.profiles
for update
to authenticated
using (auth.uid() = id)
with check (auth.uid() = id);

drop policy if exists "profiles_delete_own" on public.profiles;
create policy "profiles_delete_own"
on public.profiles
for delete
to authenticated
using (auth.uid() = id);

-- -----------------------------------------------------------------------------
-- 2. Consent Records (Explicit, revocable consent per SRS FR-106..112, NFR-93/94)
-- -----------------------------------------------------------------------------
create table if not exists public.consent_records (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references auth.users (id) on delete cascade,
    consent_scope text not null check (consent_scope in ('training_contribution', 'privacy_notice')),
    policy_version text not null,
    granted boolean not null,
    granted_at timestamptz not null default timezone('utc', now()),
    revoked_at timestamptz,
    constraint chk_consent_revocation_state check (
        (granted = true and revoked_at is null)
        or (granted = false and revoked_at is not null)
    )
);

create index if not exists idx_consent_records_user_scope
    on public.consent_records (user_id, consent_scope, granted_at desc);

alter table public.consent_records enable row level security;
alter table public.consent_records force row level security;

drop policy if exists "consent_select_own" on public.consent_records;
create policy "consent_select_own"
on public.consent_records
for select
to authenticated
using (auth.uid() = user_id);

drop policy if exists "consent_insert_own" on public.consent_records;
create policy "consent_insert_own"
on public.consent_records
for insert
to authenticated
with check (auth.uid() = user_id);

drop policy if exists "consent_update_own" on public.consent_records;
create policy "consent_update_own"
on public.consent_records
for update
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "consent_delete_own" on public.consent_records;
create policy "consent_delete_own"
on public.consent_records
for delete
to authenticated
using (auth.uid() = user_id);

-- -----------------------------------------------------------------------------
-- 3. Contributed Training Images Metadata (Metadata-free, consent-gated)
-- -----------------------------------------------------------------------------
create table if not exists public.training_contributions (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references auth.users (id) on delete cascade,
    consent_id uuid not null references public.consent_records (id) on delete restrict,
    domain text not null check (
        domain in ('text', 'packaged_product', 'prepared_food', 'flora_fauna', 'equation')
    ),
    storage_path text not null unique,
    sha256_digest text not null check (sha256_digest ~ '^[a-f0-9]{64}$'),
    mime_type text not null check (mime_type in ('image/jpeg', 'image/png', 'image/webp')),
    byte_size integer not null check (byte_size > 0 and byte_size <= 10485760),
    exif_stripped boolean not null default true check (exif_stripped = true),
    pii_scrubbed boolean not null default true check (pii_scrubbed = true),
    created_at timestamptz not null default timezone('utc', now()),
    constraint chk_storage_path_user_prefix check (
        split_part(storage_path, '/', 1) = user_id::text
    )
);

create index if not exists idx_training_contributions_user_id
    on public.training_contributions (user_id, created_at desc);

alter table public.training_contributions enable row level security;
alter table public.training_contributions force row level security;

drop policy if exists "training_select_own" on public.training_contributions;
create policy "training_select_own"
on public.training_contributions
for select
to authenticated
using (auth.uid() = user_id);

drop policy if exists "training_insert_own_with_consent" on public.training_contributions;
create policy "training_insert_own_with_consent"
on public.training_contributions
for insert
to authenticated
with check (
    auth.uid() = user_id
    and exists (
        select 1
        from public.consent_records c
        where c.id = consent_id
          and c.user_id = auth.uid()
          and c.consent_scope = 'training_contribution'
          and c.granted = true
          and c.revoked_at is null
    )
);

drop policy if exists "training_delete_own" on public.training_contributions;
create policy "training_delete_own"
on public.training_contributions
for delete
to authenticated
using (auth.uid() = user_id);

-- -----------------------------------------------------------------------------
-- 4. Private Storage Bucket: training-images (Per-user folder isolation)
-- -----------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
    'training-images',
    'training-images',
    false,
    10485760,
    array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "training_objects_select_own" on storage.objects;
create policy "training_objects_select_own"
on storage.objects
for select
to authenticated
using (
    bucket_id = 'training-images'
    and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "training_objects_insert_own" on storage.objects;
create policy "training_objects_insert_own"
on storage.objects
for insert
to authenticated
with check (
    bucket_id = 'training-images'
    and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "training_objects_delete_own" on storage.objects;
create policy "training_objects_delete_own"
on storage.objects
for delete
to authenticated
using (
    bucket_id = 'training-images'
    and (storage.foldername(name))[1] = auth.uid()::text
);