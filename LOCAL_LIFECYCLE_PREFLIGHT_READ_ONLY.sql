-- READ ONLY PREFLIGHT — MathsBridge local/dev schema inspection only.
-- SELECT/catalog reads only. Never run against Production.

\echo '1) Current caregiver link status counts'
select status, count(*) as row_count
from public.caregiver_learners
group by status
order by status;

\echo '2) Legacy Active links without HMAC digest and learner PIN'
select cl.id as caregiver_learner_id,
       cl.caregiver_id,
       cl.learner_id,
       cl.status,
       cl.pairing_code_hash is not null as has_legacy_bcrypt_hash,
       cl.pairing_code_digest is not null as has_hmac_digest,
       cl.code_expires_at,
       l.status as learner_status,
       l.pin_hash is not null as learner_has_pin
from public.caregiver_learners cl
join public.learners l on l.id = cl.learner_id
where cl.status = 'Active'
  and cl.pairing_code_digest is null
  and l.pin_hash is null
order by cl.created_at;

\echo '3) Count potentially stale legacy links'
select count(*) as stale_legacy_active_link_count
from public.caregiver_learners cl
join public.learners l on l.id = cl.learner_id
where cl.status = 'Active'
  and cl.pairing_code_digest is null
  and l.pin_hash is null;

\echo '4) Legacy function permissions'
select p.oid::regprocedure as function_signature,
       has_function_privilege('anon', p.oid, 'EXECUTE') as anon_can_execute,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') as authenticated_can_execute,
       has_function_privilege('service_role', p.oid, 'EXECUTE') as service_role_can_execute
from pg_proc p
join pg_namespace n on n.nspname = 'public'
where p.pronamespace = n.oid
  and p.oid in (
    to_regprocedure('public.create_learner_pairing(text,smallint)'),
    to_regprocedure('public.mb_redeem_pairing(text,text)'),
    to_regprocedure('public.mb_redeem_pairing_session(text,text,text)')
  )
order by 1;

\echo '5) Direct unlink policy'
select policyname, cmd, roles, qual, with_check
from pg_policies
where schemaname = 'public'
  and tablename = 'caregiver_learners'
  and policyname = 'caregiver_learners_unlink_own';

\echo '6) UPDATE privileges'
select has_table_privilege('anon', 'public.caregiver_learners', 'UPDATE') as anon_table_update,
       has_table_privilege('authenticated', 'public.caregiver_learners', 'UPDATE') as authenticated_table_update,
       has_column_privilege('anon', 'public.caregiver_learners', 'status', 'UPDATE') as anon_status_update,
       has_column_privilege('authenticated', 'public.caregiver_learners', 'status', 'UPDATE') as authenticated_status_update;

\echo '7) Caregiver link constraints'
select conname, pg_get_constraintdef(oid) as definition
from pg_constraint
where conrelid = 'public.caregiver_learners'::regclass
  and contype = 'c'
order by conname;

\echo '8) Trusted RPC signatures and security attributes'
select p.oid::regprocedure as function_signature,
       pg_get_userbyid(p.proowner) as owner,
       p.prosecdef as security_definer,
       p.proconfig as function_settings
from pg_proc p
join pg_namespace n on n.nspname = 'public'
where p.pronamespace = n.oid
  and p.proname in (
    'mb_create_learner_pairing',
    'mb_redeem_pairing_session',
    'mb_caregiver_learner_progress',
    'mb_caregiver_topic_progress',
    'mb_caregiver_home_activities',
    'mb_caregiver_reset_learner_pin',
    'mb_caregiver_unlink_learner'
  )
order by p.proname, p.oid::regprocedure::text;

\echo 'END — read-only preflight completed.'
