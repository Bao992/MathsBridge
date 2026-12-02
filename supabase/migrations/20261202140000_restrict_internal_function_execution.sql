-- Restrict internal trigger/event-trigger helpers to database owners.
-- These functions are invoked by PostgreSQL triggers, not through the browser Data API.
REVOKE ALL ON FUNCTION public.handle_new_caregiver() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.rls_auto_enable() FROM PUBLIC, anon, authenticated;

-- All referenced objects/functions are schema-qualified; pin the path to prevent
-- search_path-based object shadowing if the function is ever modified later.
ALTER FUNCTION private.current_learner_id() SET search_path = '';
