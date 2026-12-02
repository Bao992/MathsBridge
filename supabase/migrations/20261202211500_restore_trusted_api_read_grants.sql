BEGIN;

-- The learner-api Edge Function uses the service role for trusted,
-- server-side reads after validating the caregiver or learner session.
-- ACL hardening removed the default table grants, so these reads failed
-- with SQLSTATE 42501. Do not grant these privileges to browser roles.
GRANT SELECT ON TABLE
  public.caregiver_learners,
  public.learners,
  public.topics
TO service_role;

COMMIT;
