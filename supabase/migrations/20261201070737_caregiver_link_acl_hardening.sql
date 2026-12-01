BEGIN;

-- Remove broad table-level privileges from browser-facing roles.
REVOKE ALL PRIVILEGES ON TABLE public.caregiver_learners
FROM anon, authenticated;

-- Remove column-level write and REFERENCES privileges too.
REVOKE UPDATE (
  id,
  caregiver_id,
  learner_id,
  pairing_code_digest,
  pairing_code_hash,
  code_expires_at,
  pairing_failed_attempts,
  pairing_locked_until,
  status,
  created_at
) ON TABLE public.caregiver_learners
FROM anon, authenticated;

REVOKE REFERENCES (
  id,
  caregiver_id,
  learner_id,
  pairing_code_digest,
  pairing_code_hash,
  code_expires_at,
  pairing_failed_attempts,
  pairing_locked_until,
  status,
  created_at
) ON TABLE public.caregiver_learners
FROM anon, authenticated;

-- Retain only the intended caregiver-visible metadata.
GRANT SELECT (
  id,
  caregiver_id,
  learner_id,
  code_expires_at,
  status,
  created_at
) ON TABLE public.caregiver_learners
TO authenticated;

-- Unlinking must use the trusted server-side RPC.
DROP POLICY IF EXISTS caregiver_learners_unlink_own
ON public.caregiver_learners;

-- Restore the helper execution required by existing learner RLS policies.
REVOKE EXECUTE ON FUNCTION private.has_learner_context(uuid)
FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.has_learner_context(uuid)
TO authenticated;

-- Keep the linked-caregiver helper unavailable to anon and PUBLIC.
REVOKE EXECUTE ON FUNCTION private.is_linked_caregiver(uuid)
FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.is_linked_caregiver(uuid)
TO authenticated;

-- This helper is called internally by the SECURITY DEFINER context helper.
REVOKE EXECUTE ON FUNCTION private.current_learner_id()
FROM PUBLIC, anon, authenticated;

COMMIT;
