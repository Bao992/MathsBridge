// @vitest-environment jsdom
import { fireEvent, render, screen, waitFor, within } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { App } from "../../src/app/App";
import { getSession } from "../../src/app/auth";
import { BrowserRouter, useLocation } from "../../src/app/Router";
import { CaregiverPage, LoginPage } from "../../src/pages/AccountPages";

function PathProbe() {
  const { pathname } = useLocation();
  return <output aria-label="Current path">{pathname}</output>;
}

function configureAuth() {
  vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
  vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
}

function seedCaregiverSession() {
  sessionStorage.setItem("mathsbridge-caregiver-session-v1", JSON.stringify({
    access_token: "caregiver-access-token",
    refresh_token: "caregiver-refresh-token",
    expires_at: Math.floor(Date.now() / 1000) + 3600,
    user: { id: "caregiver-1", email: "caregiver@example.test" },
  }));
}

describe("Phase 3 caregiver authentication acceptance", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
    sessionStorage.clear();
    window.history.replaceState({}, "", "/");
  });

  it("T-US2-1 signs in a caregiver and stores the verified session", async () => {
    configureAuth();
    const fetchMock = vi.fn(async () => new Response(JSON.stringify({
      access_token: "caregiver-access-token",
      refresh_token: "caregiver-refresh-token",
      expires_in: 3600,
      user: { id: "caregiver-1", email: "caregiver@example.test" },
    }), { status: 200, headers: { "Content-Type": "application/json" } }));
    vi.stubGlobal("fetch", fetchMock);

    render(<BrowserRouter><LoginPage /><PathProbe /></BrowserRouter>);
    fireEvent.change(screen.getByLabelText("Email address"), { target: { value: "caregiver@example.test" } });
    fireEvent.change(screen.getByLabelText("Password"), { target: { value: "correct-password" } });
    fireEvent.click(screen.getByRole("button", { name: "Log in" }));

    await waitFor(() => expect(screen.getByLabelText("Current path").textContent).toBe("/caregiver"));
    expect(getSession()?.user.id).toBe("caregiver-1");
    expect(fetchMock).toHaveBeenCalledWith(
      expect.stringContaining("/auth/v1/token?grant_type=password"),
      expect.objectContaining({ method: "POST" }),
    );
  });

  it("T-US2-2 shows a generic login error and retains the email after invalid credentials", async () => {
    configureAuth();
    vi.stubGlobal("fetch", vi.fn(async () => new Response(JSON.stringify({
      error_description: "Invalid login credentials",
    }), { status: 400, headers: { "Content-Type": "application/json" } })));

    render(<BrowserRouter><LoginPage /></BrowserRouter>);
    const email = screen.getByLabelText("Email address") as HTMLInputElement;
    fireEvent.change(email, { target: { value: "caregiver@example.test" } });
    fireEvent.change(screen.getByLabelText("Password"), { target: { value: "wrong-password" } });
    fireEvent.click(screen.getByRole("button", { name: "Log in" }));

    expect(await screen.findByText("Email or password is incorrect.")).toBeTruthy();
    expect(email.value).toBe("caregiver@example.test");
    expect(getSession()).toBeNull();
  });

  it("T-AUTH-1 requests password recovery without disclosing whether an account exists", async () => {
    configureAuth();
    const fetchMock = vi.fn(async () => new Response("{}", {
      status: 200,
      headers: { "Content-Type": "application/json" },
    }));
    vi.stubGlobal("fetch", fetchMock);

    render(<BrowserRouter><LoginPage /></BrowserRouter>);
    fireEvent.change(screen.getByLabelText("Email address"), { target: { value: "caregiver@example.test" } });
    fireEvent.click(screen.getByRole("button", { name: "Forgot password?" }));

    expect(await screen.findByRole("status")).toBeTruthy();
    expect(screen.getByText("If an account exists for this email, a password reset link has been sent.")).toBeTruthy();
    expect(fetchMock).toHaveBeenCalledWith(
      expect.stringContaining("/auth/v1/recover?redirect_to="),
      expect.objectContaining({ method: "POST", body: JSON.stringify({ email: "caregiver@example.test" }) }),
    );
  });

  it("T-M1-1 allows a caregiver to cancel logout and remain signed in", async () => {
    configureAuth();
    seedCaregiverSession();
    vi.stubGlobal("fetch", vi.fn(async () => new Response(JSON.stringify({ accepted: false }), {
      status: 200,
      headers: { "Content-Type": "application/json" },
    })));

    render(<BrowserRouter><CaregiverPage /></BrowserRouter>);
    fireEvent.click(await screen.findByRole("button", { name: "Log out" }));
    expect(screen.getByRole("dialog")).toBeTruthy();
    fireEvent.click(screen.getByRole("button", { name: "Cancel" }));

    expect(screen.queryByRole("dialog")).toBeNull();
    expect(getSession()?.user.id).toBe("caregiver-1");
  });

  it("T-M1-2 confirms logout, clears the caregiver session and returns to the welcome route", async () => {
    configureAuth();
    seedCaregiverSession();
    const requests: Array<{ url: string; method: string }> = [];
    vi.stubGlobal("fetch", vi.fn(async (url: RequestInfo | URL, init?: RequestInit) => {
      requests.push({ url: String(url), method: init?.method ?? "GET" });
      return new Response(JSON.stringify({ accepted: false }), {
        status: 200,
        headers: { "Content-Type": "application/json" },
      });
    }));

    render(<BrowserRouter><CaregiverPage /><PathProbe /></BrowserRouter>);
    fireEvent.click(await screen.findByRole("button", { name: "Log out" }));
    fireEvent.click(within(screen.getByRole("dialog")).getByRole("button", { name: "Log out" }));

    await waitFor(() => expect(screen.getByLabelText("Current path").textContent).toBe("/"));
    expect(getSession()).toBeNull();
    expect(requests.some(request => request.url.endsWith("/auth/v1/logout") && request.method === "POST")).toBe(true);
  });

  it("T-NAV-1 redirects unauthenticated caregivers away from the protected dashboard", async () => {
    window.history.replaceState({}, "", "/caregiver");
    render(<App />);

    await waitFor(() => expect(window.location.pathname).toBe("/login"));
    expect(screen.getByRole("heading", { name: "Welcome back" })).toBeTruthy();
  });

  it("T-NAV-2 redirects unauthenticated users away from caregiver settings", async () => {
    window.history.replaceState({}, "", "/settings");
    render(<App />);

    await waitFor(() => expect(window.location.pathname).toBe("/login"));
    expect(screen.getByRole("heading", { name: "Welcome back" })).toBeTruthy();
  });
});
