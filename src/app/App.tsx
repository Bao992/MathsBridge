import { Component, type ComponentType, type ReactNode } from "react";
import { BrowserRouter, useLocation } from "./Router";
import { getSession } from "./auth";
import { WelcomePage } from "../pages/WelcomePage";
import { CaregiverPage, LearnerAccessPage, LoginPage, SignUpPage } from "../pages/AccountPages";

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
    "/caregiver": CaregiverPage,
    "/learner": LearnerAccessPage,
  };
  const Screen = routes[pathname] ?? WelcomePage;
  return <Screen />;
}

export function App() {
  return <BrowserRouter><StartupErrorBoundary><AppRoutes /></StartupErrorBoundary></BrowserRouter>;
}
