import { Component, type ComponentType, type ReactNode } from "react";
import { BrowserRouter, useLocation } from "./Router";
import { WelcomePage } from "../pages/WelcomePage";
import { DemoExperiencePage } from "../pages/DemoExperience";
import { CaregiverPage, CaregiverSettingsPage, EmailConfirmationPage, ForgotPasswordPage, LearnerAccessPage, LoginPage, ResetPasswordPage, SignUpPage } from "../pages/AccountPages";

interface StartupBoundaryState { failed: boolean; }

class StartupErrorBoundary extends Component<{ children: ReactNode }, StartupBoundaryState> {
  state: StartupBoundaryState = { failed: false };
  static getDerivedStateFromError(): StartupBoundaryState { return { failed: true }; }
  render() {
    if (this.state.failed) return <WelcomePage startupError />;
    return this.props.children;
  }
}

function AppRoutes() {
  const { pathname } = useLocation();
  const routes: Record<string, ComponentType> = {
    "/": WelcomePage,
    "/sign-up": SignUpPage,
    "/login": LoginPage,
    "/reset-password": ResetPasswordPage,
    "/forgot-password": ForgotPasswordPage,
    "/auth/callback": EmailConfirmationPage,
    "/caregiver": CaregiverPage,
    "/settings": CaregiverSettingsPage,
    "/learner": LearnerAccessPage,
    "/demo": DemoExperiencePage,
  };
  const Screen = routes[pathname] ?? WelcomePage;
  return <Screen />;
}

export function App() {
  return <BrowserRouter><StartupErrorBoundary><AppRoutes /></StartupErrorBoundary></BrowserRouter>;
}
