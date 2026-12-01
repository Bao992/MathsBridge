-- Require and privately record an explicit adult parent/legal-guardian attestation.
-- This is a forward-only change: preserve the original consent migration and
-- replace its one-argument RPC with the stricter two-argument contract.

begin;

alter table private.caregiver_consent_receipts
  add column if not exists guardian_attested boolean not null default false;

drop function if exists public.mb_accept_privacy_notice(text);

create or replace function public.mb_accept_privacy_notice(
  p_notice_version text,
  p_guardian_attested boolean
)
returns table(accepted_at timestamptz, notice_version text)
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_caregiver uuid := auth.uid();
  v_accepted_at timestamptz := now();
  v_version constant text := 'mathsbridge-privacy-notice-v1';
begin
  if v_caregiver is null then
    raise exception 'Caregiver authentication required';
  end if;

  if p_notice_version is distinct from v_version then
    raise exception 'Privacy Notice version is not current';
  end if;

  if p_guardian_attested is distinct from true then
    raise exception 'Adult parent or legal guardian attestation is required';
  end if;

  update public.caregivers
  set privacy_notice_accepted_at = v_accepted_at,
      privacy_notice_version = v_version
  where id = v_caregiver;

  if not found then
    raise exception 'Caregiver profile unavailable';
  end if;

  insert into private.caregiver_consent_receipts (
    caregiver_id,
    notice_version,
    guardian_attested,
    accepted_at
  )
  values (v_caregiver, v_version, true, v_accepted_at);

  return query select v_accepted_at, v_version;
end;
$function$;

revoke all on function public.mb_accept_privacy_notice(text, boolean)
  from public, anon;
grant execute on function public.mb_accept_privacy_notice(text, boolean)
  to authenticated;

commit;
