-- Final consent invariant: signup metadata is never consent evidence, and only
-- an explicit authenticated adult/guardian attestation authorizes learner
-- creation. This is a forward-only hardening migration; earlier migrations
-- remain immutable.

BEGIN;

CREATE OR REPLACE FUNCTION public.handle_new_caregiver()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  INSERT INTO public.caregivers (
    id, full_name, email, privacy_notice_accepted_at, privacy_notice_version
  )
  VALUES (
    NEW.id,
    COALESCE(NULLIF(btrim(NEW.raw_user_meta_data ->> 'full_name'), ''), 'Caregiver'),
    lower(NEW.email),
    NULL,
    NULL
  )
  ON CONFLICT (id) DO UPDATE SET email = EXCLUDED.email;

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.mb_accept_privacy_notice(
  p_notice_version text,
  p_guardian_attested boolean
)
RETURNS TABLE(accepted_at timestamptz, notice_version text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_caregiver uuid := auth.uid();
  v_accepted_at timestamptz := now();
  v_version constant text := 'mathsbridge-privacy-notice-v1';
BEGIN
  IF v_caregiver IS NULL THEN
    RAISE EXCEPTION 'Caregiver authentication required';
  END IF;

  IF p_notice_version IS DISTINCT FROM v_version THEN
    RAISE EXCEPTION 'Privacy Notice version is not current';
  END IF;

  IF p_guardian_attested IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Adult parent or legal guardian attestation is required';
  END IF;

  UPDATE public.caregivers
  SET privacy_notice_accepted_at = v_accepted_at,
      privacy_notice_version = v_version
  WHERE id = v_caregiver;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Caregiver profile unavailable';
  END IF;

  INSERT INTO private.caregiver_consent_receipts (
    caregiver_id, notice_version, guardian_attested, accepted_at
  )
  VALUES (v_caregiver, v_version, true, v_accepted_at);

  RETURN QUERY SELECT v_accepted_at, v_version;
END;
$function$;

REVOKE ALL ON FUNCTION public.mb_accept_privacy_notice(text, boolean)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mb_accept_privacy_notice(text, boolean)
  TO authenticated;

CREATE OR REPLACE FUNCTION public.mb_has_current_privacy_consent(p_caregiver_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM private.caregiver_consent_receipts r
    WHERE r.caregiver_id = p_caregiver_id
      AND r.notice_version = 'mathsbridge-privacy-notice-v1'
      AND r.guardian_attested IS TRUE
  );
$function$;

REVOKE ALL ON FUNCTION public.mb_has_current_privacy_consent(uuid)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mb_has_current_privacy_consent(uuid)
  TO service_role;

CREATE OR REPLACE FUNCTION public.mb_create_learner_pairing(
  p_caregiver_id uuid,
  p_display_name text,
  p_grade smallint,
  p_code_digest text
)
RETURNS TABLE(pairing_id uuid, learner_id uuid, expires_at timestamptz)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_learner uuid;
  v_pairing uuid;
  v_expiry timestamptz := now() + interval '24 hours';
BEGIN
  IF p_caregiver_id IS NULL
    OR p_code_digest IS NULL
    OR p_code_digest !~ '^[0-9a-f]{64}$'
    OR p_display_name IS NULL
    OR char_length(btrim(p_display_name)) NOT BETWEEN 1 AND 60
    OR p_grade IS NULL
    OR p_grade NOT BETWEEN 4 AND 7 THEN
    RAISE EXCEPTION 'Invalid learner details';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM private.caregiver_consent_receipts r
    WHERE r.caregiver_id = p_caregiver_id
      AND r.notice_version = 'mathsbridge-privacy-notice-v1'
      AND r.guardian_attested IS TRUE
  ) THEN
    RAISE EXCEPTION 'Current guardian-attested caregiver consent required';
  END IF;

  INSERT INTO public.learners(display_name, grade)
  VALUES (btrim(p_display_name), p_grade)
  RETURNING id INTO v_learner;

  INSERT INTO public.caregiver_learners(
    caregiver_id, learner_id, pairing_code_digest, code_expires_at, status
  )
  VALUES (p_caregiver_id, v_learner, p_code_digest, v_expiry, 'Active')
  RETURNING id INTO v_pairing;

  RETURN QUERY SELECT v_pairing, v_learner, v_expiry;
END;
$function$;

REVOKE ALL ON FUNCTION public.mb_create_learner_pairing(uuid, text, smallint, text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mb_create_learner_pairing(uuid, text, smallint, text)
  TO service_role;

COMMIT;
