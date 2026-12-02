import { describe, expect, it } from "vitest";
import { pairingFailure } from "../../supabase/functions/learner-api/pairing-error";

const now = Date.parse("2026-12-01T12:00:00.000Z");
const active = {
  pairing_code_digest: "digest",
  code_expires_at: "2026-12-01T12:30:00.000Z",
  pairing_locked_until: null,
};

describe("pairing redemption failure mapping", () => {
  it.each([
    ["missing pairing", null],
    ["missing digest", { ...active, pairing_code_digest: null }],
    ["missing expiry", { ...active, code_expires_at: null }],
    ["expired code", { ...active, code_expires_at: "2026-12-01T11:59:59.000Z" }],
    ["expiry at current instant", { ...active, code_expires_at: "2026-12-01T12:00:00.000Z" }],
  ])("returns the expired-or-used guidance for %s", (_label, state) => {
    expect(pairingFailure(state, now)).toEqual({
      message: "This code has expired or has already been used. Ask for a new code.",
      status: 401,
    });
  });

  it("returns temporary lockout guidance for a live code under lockout", () => {
    expect(pairingFailure({
      ...active,
      pairing_locked_until: "2026-12-01T12:15:00.000Z",
    }, now)).toEqual({
      message: "Too many attempts. Try again in 15 minutes.",
      status: 429,
    });
  });

  it("treats a lockout that has ended as an incorrect code", () => {
    expect(pairingFailure({
      ...active,
      pairing_locked_until: "2026-12-01T11:59:59.000Z",
    }, now)).toEqual({
      message: "Pairing details are incorrect. Check the code and try again.",
      status: 401,
    });
  });

  it("returns incorrect-code guidance for a live, unlocked pairing", () => {
    expect(pairingFailure(active, now)).toEqual({
      message: "Pairing details are incorrect. Check the code and try again.",
      status: 401,
    });
  });
});
