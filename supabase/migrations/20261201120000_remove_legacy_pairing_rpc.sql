-- Retire the obsolete pairing redemption RPC.
-- The learner API now uses mb_redeem_pairing_session(uuid,text,text,text).

BEGIN;

DROP FUNCTION IF EXISTS public.mb_redeem_pairing(text, text);

COMMIT;
