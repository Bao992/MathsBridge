// @vitest-environment jsdom
import { render, screen } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { BrowserRouter } from "../../src/app/Router";
import { LearnerAccessPage, LoginPage, SignUpPage } from "../../src/pages/AccountPages";

describe("Account access screens", () => {
  it("shows the caregiver signup form and explicit notice acceptance", () => {
    render(<BrowserRouter><SignUpPage /></BrowserRouter>);
    expect(screen.getByRole("heading", { name: "Create your caregiver account" })).toBeTruthy();
    expect(screen.getByLabelText("Full name")).toBeTruthy();
    expect(screen.getByLabelText("Email address")).toBeTruthy();
    expect(screen.getByText("mathsbridge-privacy-notice-v1")).toBeTruthy();
    expect(screen.getByLabelText("I have read the Privacy Notice.")).toBeTruthy();
    expect(screen.getByLabelText("I explicitly accept this Privacy Notice on behalf of my caregiver account.")).toBeTruthy();
  });

  it("shows caregiver login", () => {
    render(<BrowserRouter><LoginPage /></BrowserRouter>);
    expect(screen.getByRole("heading", { name: "Welcome back" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Log in" })).toBeTruthy();
  });

  it("shows learner pairing and learner login modes", () => {
    render(<BrowserRouter><LearnerAccessPage /></BrowserRouter>);
    expect(screen.getByRole("heading", { name: "Learner access" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Pair this device" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Learner log in" })).toBeTruthy();
  });
});
