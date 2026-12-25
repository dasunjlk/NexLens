-- =============================================================================
-- NexLens Account Deletion RPC (SRS FR-07; HLD §7.4)
-- Allows an authenticated user to delete their own auth.users account,
-- cascading to public.profiles, public.consent_records, and
-- public.training_contributions.
-- =============================================================================

create or replace function public.delete_own_account()
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
declare
    v_uid uuid := auth.uid();
begin
    if v_uid is null then
        raise exception 'Not authenticated';
    end if;

    delete from public.training_contributions where user_id = v_uid;
    delete from public.consent_records where user_id = v_uid;
    delete from public.profiles where id = v_uid;
    delete from auth.users where id = v_uid;
end;
$$;

revoke all on function public.delete_own_account() from public;
grant execute on function public.delete_own_account() to authenticated;
