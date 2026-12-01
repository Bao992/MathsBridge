-- Trusted learner API boundary. Apply ONLY to MathsBridge-Dev after review.
-- Pairing digests are HMAC-SHA-256 values calculated in the Edge Function using
-- MATHSBRIDGE_PAIRING_PEPPER (never stored in Postgres or exposed to clients).

alter table public.caregiver_learners
  add column if not exists pairing_code_digest text;

-- Existing bcrypt codes cannot be safely transformed without their raw values.
-- Invalidate any outstanding legacy codes; caregivers can issue new ones.
update public.caregiver_learners
set pairing_code_hash = null, code_expires_at = null
where pairing_code_hash is not null;

create unique index if not exists caregiver_learners_pairing_digest_uidx
  on public.caregiver_learners(pairing_code_digest)
  where pairing_code_digest is not null;

alter table public.caregiver_learners
  drop constraint if exists pairing_hash_expiry_pair;
alter table public.caregiver_learners
  add constraint pairing_digest_expiry_pair check (
    (pairing_code_digest is null and code_expires_at is null)
    or (pairing_code_digest is not null and code_expires_at is not null)
  );

comment on column public.caregiver_learners.pairing_code_digest is
  'HMAC-SHA-256 of one-time pairing code using an Edge Function-only pepper.';

-- Remove browser-callable learner RPCs from the earlier prototype. Edge Functions
-- invoke the replacement RPCs with the service role after validating identity.
revoke all on function public.create_learner_pairing(text, smallint) from public, anon, authenticated;
revoke all on function public.submit_answer(uuid, text) from public, anon, authenticated;
revoke all on function public.submit_lesson_feedback(uuid, text, text) from public, anon, authenticated;
revoke all on function private.current_learner_id() from public, anon, authenticated;
revoke all on function private.has_learner_context(uuid) from public, anon, authenticated;


-- Internal rate-limit buckets: keyed by an HMAC of client IP + action, never raw IP.
create table if not exists private.api_rate_limits (
  bucket text primary key, window_started_at timestamptz not null, request_count integer not null check (request_count >= 0)
);
revoke all on private.api_rate_limits from public, anon, authenticated;

create or replace function public.mb_consume_rate_limit(p_bucket text,p_max integer,p_window_seconds integer)
returns boolean language plpgsql security definer set search_path = '' as $$
declare v_count integer; v_start timestamptz;
begin
  if p_bucket !~ '^[0-9a-f]{64}$' or p_max < 1 or p_window_seconds < 1 then return false; end if;
  insert into private.api_rate_limits(bucket,window_started_at,request_count) values(p_bucket,now(),1)
    on conflict(bucket) do update set
      request_count=case when private.api_rate_limits.window_started_at <= now() - make_interval(secs => p_window_seconds) then 1 else private.api_rate_limits.request_count + 1 end,
      window_started_at=case when private.api_rate_limits.window_started_at <= now() - make_interval(secs => p_window_seconds) then now() else private.api_rate_limits.window_started_at end
    returning request_count,window_started_at into v_count,v_start;
  return v_count <= p_max;
end; $$;
revoke all on function public.mb_consume_rate_limit(text,integer,integer) from public,anon,authenticated;
grant execute on function public.mb_consume_rate_limit(text,integer,integer) to service_role;

create or replace function public.mb_create_learner_pairing(
  p_caregiver_id uuid, p_display_name text, p_grade smallint, p_code_digest text
) returns table(learner_id uuid, expires_at timestamptz)
language plpgsql security definer set search_path = '' as $$
declare v_learner uuid; v_expiry timestamptz := now() + interval '24 hours';
begin
  if p_caregiver_id is null or p_code_digest !~ '^[0-9a-f]{64}$'
     or p_display_name is null or char_length(btrim(p_display_name)) not between 1 and 60
     or p_grade not between 4 and 7 then raise exception 'Invalid learner details'; end if;
  if not exists (select 1 from public.caregivers c where c.id=p_caregiver_id
      and c.privacy_notice_accepted_at is not null and c.privacy_notice_version is not null) then
    raise exception 'Caregiver consent required';
  end if;
  insert into public.learners(display_name,grade) values(btrim(p_display_name),p_grade) returning id into v_learner;
  insert into public.caregiver_learners(caregiver_id,learner_id,pairing_code_digest,code_expires_at,status)
    values(p_caregiver_id,v_learner,p_code_digest,v_expiry,'Active');
  return query select v_learner,v_expiry;
end; $$;

create or replace function public.mb_redeem_pairing(p_code_digest text,p_pin_hash text)
returns table(learner_id uuid,display_name text,grade smallint)
language plpgsql security definer set search_path = '' as $$
declare v_link public.caregiver_learners%rowtype; v_learner public.learners%rowtype;
begin
  if p_code_digest !~ '^[0-9a-f]{64}$' or p_pin_hash not like '$argon2id$%' then raise exception 'Invalid pairing request'; end if;
  select * into v_link from public.caregiver_learners cl
    where cl.pairing_code_digest=p_code_digest and cl.status='Active'
    for update;
  if not found then raise exception 'Pairing code invalid or expired'; end if;
  if v_link.pairing_locked_until is not null and v_link.pairing_locked_until > now() then raise exception 'Pairing temporarily locked'; end if;
  if v_link.code_expires_at is null or v_link.code_expires_at <= now() then raise exception 'Pairing code invalid or expired'; end if;
  select * into v_learner from public.learners l where l.id=v_link.learner_id and l.status='Active' for update;
  if not found or v_learner.pin_hash is not null then raise exception 'Pairing code invalid or expired'; end if;
  update public.learners set pin_hash=p_pin_hash,pin_changed_at=now(),pin_failed_attempts=0,pin_locked_until=null where id=v_learner.id;
  update public.caregiver_learners set pairing_code_digest=null,code_expires_at=null,pairing_failed_attempts=0,pairing_locked_until=null where id=v_link.id;
  return query select v_learner.id,v_learner.display_name,v_learner.grade;
end; $$;

create or replace function public.mb_get_learner_auth(p_learner_id uuid)
returns table(learner_id uuid,pin_hash text,pin_failed_attempts smallint,pin_locked_until timestamptz,status text)
language sql security definer set search_path = '' as $$
  select l.id,l.pin_hash,l.pin_failed_attempts,l.pin_locked_until,l.status
  from public.learners l where l.id=p_learner_id;
$$;

create or replace function public.mb_record_pin_failure(p_learner_id uuid)
returns table(failed_attempts smallint,locked_until timestamptz)
language plpgsql security definer set search_path = '' as $$
declare v_attempts smallint; v_until timestamptz;
begin
  select pin_failed_attempts into v_attempts from public.learners where id=p_learner_id and status='Active' for update;
  if not found then raise exception 'Learner unavailable'; end if;
  v_attempts := least(v_attempts + 1,5);
  v_until := case when v_attempts >= 5 then now() + interval '15 minutes' else null end;
  update public.learners set pin_failed_attempts=v_attempts,pin_locked_until=v_until where id=p_learner_id;
  return query select v_attempts,v_until;
end; $$;

create or replace function public.mb_issue_learner_session(p_learner_id uuid,p_token_digest text)
returns timestamptz language plpgsql security definer set search_path = '' as $$
declare v_expiry timestamptz := now() + interval '12 hours';
begin
  if p_token_digest !~ '^[0-9a-f]{64}$' then raise exception 'Invalid session'; end if;
  update public.learners set learner_session_token_hash=p_token_digest,
    learner_session_expires_at=v_expiry,learner_session_last_seen_at=now(),
    pin_failed_attempts=0,pin_locked_until=null
  where id=p_learner_id and status='Active' and pin_hash is not null;
  if not found then raise exception 'Learner unavailable'; end if;
  return v_expiry;
end; $$;

create or replace function public.mb_validate_learner_session(p_token_digest text)
returns table(learner_id uuid,display_name text,grade smallint)
language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  select l.id into v_id from public.learners l
  where l.learner_session_token_hash=p_token_digest and l.status='Active'
    and l.learner_session_expires_at > now()
    and l.learner_session_last_seen_at > now() - interval '30 minutes'
  for update;
  if v_id is null then raise exception 'Learner session expired'; end if;
  update public.learners set learner_session_last_seen_at=now() where id=v_id;
  return query select l.id,l.display_name,l.grade from public.learners l where l.id=v_id;
end; $$;

create or replace function public.mb_revoke_learner_session(p_learner_id uuid)
returns void language sql security definer set search_path = '' as $$
  update public.learners set learner_session_token_hash=null,learner_session_expires_at=null,learner_session_last_seen_at=null where id=p_learner_id;
$$;


create or replace function public.mb_submit_answer(p_learner_id uuid,p_question_id uuid,p_selected_option text)
returns table(attempt_id uuid,is_correct boolean,explanation text)
language plpgsql security definer set search_path = '' as $$
declare v_question public.practice_questions%rowtype; v_count integer; v_correct boolean; v_attempt uuid;
begin
  perform pg_advisory_xact_lock(hashtextextended(p_learner_id::text,0));
  if not exists(select 1 from public.learners l where l.id=p_learner_id and l.status='Active'
    and l.learner_session_expires_at>now() and l.learner_session_last_seen_at>now()-interval '30 minutes') then
    raise exception 'Learner session expired';
  end if;
  select q.* into v_question from public.practice_questions q
    join public.lessons le on le.id=q.lesson_id join public.topics t on t.id=le.topic_id
    where q.id=p_question_id and q.status='Published' and le.status='Published' and t.status='Published';
  if not found then raise exception 'Question unavailable'; end if;
  if p_selected_option is null or not(v_question.options @> jsonb_build_array(p_selected_option)) then raise exception 'Invalid answer'; end if;
  select count(*) into v_count from public.attempts a where a.learner_id=p_learner_id and a.submitted_at>now()-interval '10 minutes';
  if v_count>=20 then raise exception 'Answer submission limit reached'; end if;
  v_correct := p_selected_option=v_question.correct_option;
  insert into public.attempts(learner_id,question_id,selected_option,is_correct)
    values(p_learner_id,p_question_id,p_selected_option,v_correct) returning id into v_attempt;
  update public.learners set learner_session_last_seen_at=now() where id=p_learner_id;
  return query select v_attempt,v_correct,v_question.explanation;
end; $$;

create or replace function public.mb_submit_lesson_feedback(p_learner_id uuid,p_lesson_id uuid,p_category text,p_note text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_count integer;
begin
  perform pg_advisory_xact_lock(hashtextextended(p_learner_id::text||':feedback',0));
  if not exists(select 1 from public.learners l where l.id=p_learner_id and l.status='Active'
    and l.learner_session_expires_at>now() and l.learner_session_last_seen_at>now()-interval '30 minutes') then raise exception 'Learner session expired'; end if;
  if p_category not in ('Sepedi wording','Mathematics explanation','Other issue') or (p_note is not null and char_length(p_note)>300) then raise exception 'Invalid feedback'; end if;
  if not exists(select 1 from public.lessons l where l.id=p_lesson_id and l.status='Published') then raise exception 'Lesson unavailable'; end if;
  select count(*) into v_count from public.lesson_feedback f where f.learner_id=p_learner_id and f.created_at>=date_trunc('day',now() at time zone 'UTC') at time zone 'UTC';
  if v_count>=5 then raise exception 'Daily feedback limit reached'; end if;
  insert into public.lesson_feedback(learner_id,lesson_id,category,note) values(p_learner_id,p_lesson_id,p_category,p_note) returning id into v_id;
  update public.learners set learner_session_last_seen_at=now() where id=p_learner_id;
  return v_id;
end; $$;

-- No RPC in this migration is callable by browser roles.
revoke all on function public.mb_create_learner_pairing(uuid,text,smallint,text) from public,anon,authenticated;
revoke all on function public.mb_redeem_pairing(text,text) from public,anon,authenticated;
revoke all on function public.mb_get_learner_auth(uuid) from public,anon,authenticated;
revoke all on function public.mb_record_pin_failure(uuid) from public,anon,authenticated;
revoke all on function public.mb_issue_learner_session(uuid,text) from public,anon,authenticated;
revoke all on function public.mb_validate_learner_session(text) from public,anon,authenticated;
revoke all on function public.mb_revoke_learner_session(uuid) from public,anon,authenticated;
revoke all on function public.mb_submit_answer(uuid,uuid,text) from public,anon,authenticated;
revoke all on function public.mb_submit_lesson_feedback(uuid,uuid,text,text) from public,anon,authenticated;
grant execute on function public.mb_create_learner_pairing(uuid,text,smallint,text) to service_role;
grant execute on function public.mb_redeem_pairing(text,text) to service_role;
grant execute on function public.mb_get_learner_auth(uuid) to service_role;
grant execute on function public.mb_record_pin_failure(uuid) to service_role;
grant execute on function public.mb_issue_learner_session(uuid,text) to service_role;
grant execute on function public.mb_validate_learner_session(text) to service_role;
grant execute on function public.mb_revoke_learner_session(uuid) to service_role;
grant execute on function public.mb_submit_answer(uuid,uuid,text) to service_role;
grant execute on function public.mb_submit_lesson_feedback(uuid,uuid,text,text) to service_role;
