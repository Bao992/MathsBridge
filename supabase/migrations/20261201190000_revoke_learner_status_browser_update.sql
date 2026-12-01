-- MathsBridge Phase 2: lifecycle status is server-controlled.
-- Forward-only correction; do not edit the already-applied 1400 migration.
-- REVIEW ONLY: apply only after the 1500-1800 sequence is reviewed and tested.

begin;

revoke update (status) on table public.learners from anon, authenticated;
grant update (display_name, grade)
  on table public.learners to authenticated;

commit;
