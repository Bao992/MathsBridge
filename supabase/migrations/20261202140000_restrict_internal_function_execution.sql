-- Restrict internal trigger helpers to database owners.
-- These functions are invoked by PostgreSQL triggers, not through the browser Data API.
REVOKE ALL ON FUNCTION public.handle_new_caregiver() FROM PUBLIC, anon, authenticated;

-- Older development databases may contain this obsolete helper even though
-- no repository migration creates it. Revoke it when present without making
-- clean database builds depend on schema drift.
DO $body$
BEGIN
  IF to_regprocedure('public.rls_auto_enable()') IS NOT NULL THEN
    EXECUTE 'REVOKE ALL ON FUNCTION public.rls_auto_enable() FROM PUBLIC, anon, authenticated';
  END IF;
END;
$body$;

-- All referenced objects/functions are schema-qualified; pin the path to prevent
-- search_path-based object shadowing if the function is ever modified later.
ALTER FUNCTION private.current_learner_id() SET search_path = '';
