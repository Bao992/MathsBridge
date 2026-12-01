-- Learner lifecycle status is server-controlled; keep this forward-only guard.
begin;

revoke update (status) on table public.learners from anon, authenticated;
grant update (display_name, grade)
  on table public.learners to authenticated;

commit;
