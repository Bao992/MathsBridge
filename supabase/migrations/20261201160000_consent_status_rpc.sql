-- MathsBridge Phase 2: trusted current-consent status check.
-- Re-versioned to follow the locally applied 1300/1400 migrations.
-- REVIEW ONLY: do not apply until migration-tree reconciliation is approved.

begin;

create or replace function public.mb_has_current_privacy_consent(p_caregiver_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select exists (
    select 1
    from private.caregiver_consent_receipts r
    where r.caregiver_id = p_caregiver_id
      and r.notice_version = 'mathsbridge-privacy-notice-v1'
  );
$function$;

revoke all on function public.mb_has_current_privacy_consent(uuid)
  from public, anon, authenticated;
grant execute on function public.mb_has_current_privacy_consent(uuid)
  to service_role;

commit;
