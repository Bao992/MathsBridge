export type PairingFailureState = {
  pairing_code_digest: string | null;
  code_expires_at: string | null;
  pairing_locked_until: string | null;
};

export function pairingFailure(
  state: PairingFailureState | null,
  now = Date.now(),
): { message: string; status: number } {
  if (
    !state ||
    !state.pairing_code_digest ||
    !state.code_expires_at ||
    new Date(state.code_expires_at).getTime() <= now
  ) {
    return {
      message: 'This code has expired or has already been used. Ask for a new code.',
      status: 401,
    };
  }

  if (state.pairing_locked_until && new Date(state.pairing_locked_until).getTime() > now) {
    return { message: 'Too many attempts. Try again in 15 minutes.', status: 429 };
  }

  return { message: 'Pairing details are incorrect. Check the code and try again.', status: 401 };
}
