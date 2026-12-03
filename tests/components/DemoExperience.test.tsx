// @vitest-environment jsdom
import { fireEvent, render, screen } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { BrowserRouter } from "../../src/app/Router";
import { DemoExperiencePage } from "../../src/pages/DemoExperience";

describe("isolated learner demonstration", () => {
  it("completes topic, lesson, practice and caregiver progress without backend access", () => {
    render(<BrowserRouter><DemoExperiencePage /></BrowserRouter>);

    expect(screen.getByText(/DEMONSTRATION MODE — SYNTHETIC CONTENT/)).toBeTruthy();
    fireEvent.click(screen.getByRole("button", { name: /Division/ }));
    fireEvent.click(screen.getByRole("button", { name: /Sharing equally/ }));
    expect(screen.getByText(/12 ÷ 3 = 4/)).toBeTruthy();

    fireEvent.click(screen.getByLabelText("4"));
    fireEvent.click(screen.getByRole("button", { name: "Check answer" }));
    expect(screen.getByText("Correct! O šomile gabotse.")).toBeTruthy();

    fireEvent.click(screen.getByRole("button", { name: "Next question" }));
    fireEvent.click(screen.getAllByLabelText("3")[1]);
    fireEvent.click(screen.getByRole("button", { name: "Check answer" }));

    fireEvent.click(screen.getByRole("button", { name: "Caregiver view" }));
    expect(screen.getByRole("heading", { name: "Thabo’s learning progress" })).toBeTruthy();
    expect(screen.getAllByText("2", { selector: ".demo-progress-summary strong" })).toHaveLength(2);
    expect(screen.getByText("100%", { selector: ".demo-progress-summary strong" })).toBeTruthy();
    expect(screen.getByText("2 of 2 correct · 100% accuracy")).toBeTruthy();
  });


  it("shows incorrect submissions accurately in caregiver progress", () => {
    render(<BrowserRouter><DemoExperiencePage /></BrowserRouter>);

    fireEvent.click(screen.getByRole("button", { name: /Division/ }));
    fireEvent.click(screen.getByRole("button", { name: /Sharing equally/ }));
    fireEvent.click(screen.getByLabelText("4"));
    fireEvent.click(screen.getByRole("button", { name: "Check answer" }));

    fireEvent.click(screen.getByRole("button", { name: "Next question" }));
    fireEvent.click(screen.getByLabelText("2"));
    fireEvent.click(screen.getByRole("button", { name: "Check answer" }));
    expect(screen.getByText("Five equal groups of 3 make 15.")).toBeTruthy();

    fireEvent.click(screen.getByRole("button", { name: "Caregiver view" }));
    expect(screen.getByText(/1\\s+of\\s+2\\s+correct ·\\s+50\\s*%\\s+accuracy/)).toBeTruthy();
    expect(screen.getByText("50%", { selector: ".demo-progress-summary strong" })).toBeTruthy();
    expect(screen.getByText("2 · Incorrect")).toBeTruthy();
  });

  it("keeps the demonstration state in memory and can reset it", () => {
    render(<BrowserRouter><DemoExperiencePage /></BrowserRouter>);
    fireEvent.click(screen.getByRole("button", { name: /Division/ }));
    fireEvent.click(screen.getByRole("button", { name: /Sharing equally/ }));
    fireEvent.click(screen.getByLabelText("4"));
    fireEvent.click(screen.getByRole("button", { name: "Check answer" }));
    fireEvent.click(screen.getByRole("button", { name: "Reset demonstration" }));
    expect(screen.getByText("0", { selector: ".demo-progress-summary strong" })).toBeTruthy();
  });
});
