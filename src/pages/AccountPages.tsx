import { useCallback, useEffect, useRef, useState, type FormEvent, type ReactNode } from "react";
import { Link, useLocation } from "../app/Router";
import { acceptPrivacyNotice, completeEmailConfirmation, getSession, learnerApi, requestCaregiverEmailChange, requestPasswordReset, signIn, signOut, signUp, updatePasswordFromRecovery } from "../app/auth";
import "./AccountPages.css";

const NOTICE_VERSION = "mathsbridge-privacy-notice-v1";

function Shell({ title, subtitle, children }: { title: string; subtitle: string; children: ReactNode }) {
  useEffect(() => { document.title = `${title} | MathsBridge`; }, [title]);
  const [offline,setOffline]=useState(()=>typeof navigator!=="undefined"&&!navigator.onLine);
  useEffect(()=>{
    const update=()=>setOffline(!navigator.onLine);
    window.addEventListener("online",update);
    window.addEventListener("offline",update);
    return ()=>{window.removeEventListener("online",update);window.removeEventListener("offline",update);};
  },[]);
  const authScreen = ["Create your caregiver account", "Welcome back", "Forgot password?", "Choose a new password"].includes(title);
  return <main className={`account-page${authScreen ? " account-page--auth" : ""}`}>
    <header className="account-header"><Link to="/" className="account-brand">MathsBridge <span>Sepedi • English</span></Link><span className="account-grade">Grades 4–7</span></header>
    {offline&&<p className="account-offline-banner" role="status">You’re offline. Reconnect before changing account details or submitting learning activity.</p>}
    <section className="account-card">
      <p className="account-eyebrow">{title === "Learner access" ? "MATHSBRIDGE LEARNER" : "MATHSBRIDGE CAREGIVER"}</p>
      <h1>{title}</h1><p className="account-subtitle">{subtitle}</p>
      {children}
    </section>
    <footer className="account-footer">Your family’s learning journey starts one step at a time.</footer>
  </main>;
}

function ErrorMessage({ message }: { message: string }) {
  return message ? <p className="account-error" role="alert">{message}</p> : null;
}

export function SignUpPage() {
  const { navigate } = useLocation();
  const [name, setName] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [confirmPassword, setConfirmPassword] = useState("");
  const [adultGuardianAccepted, setAdultGuardianAccepted] = useState(false);
  const [showPassword, setShowPassword] = useState(false);
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  const [noticeRead, setNoticeRead] = useState(false);
  const [accepted, setAccepted] = useState(false);
  const [pendingConfirmation, setPendingConfirmation] = useState(false);

  async function submit(event: FormEvent) {
    event.preventDefault(); setError("");
    if (!adultGuardianAccepted) { setError("Confirm that you are an adult parent or guardian to continue."); return; }
    if (password.length < 12 || !/[a-z]/.test(password) || !/[A-Z]/.test(password) || !/[0-9]/.test(password) || !/[^A-Za-z0-9]/.test(password)) {
      setError("Use at least 12 characters, including lowercase and uppercase letters, a number and a symbol.");
      return;
    }
    if (password !== confirmPassword) { setError("Passwords do not match."); return; }
    if (!noticeRead || !accepted) { setError("Please read the Privacy Notice and explicitly accept it to continue."); return; }
    setBusy(true);
    let accountCreated = false;
    try {
      const result = await signUp(email.trim(), password, name.trim());
      accountCreated = true;
      if (result.signedIn) {
        // Record consent before mounting the caregiver dashboard. Otherwise its
        // first authoritative consent-status read can race this write and show
        // the acceptance prompt immediately after signup.
        await acceptPrivacyNotice(true);
        navigate("/caregiver");
      } else {
        setPendingConfirmation(true);
      }
    } catch (e) {
      if (accountCreated) {
        // The account exists. Continue to the dashboard so the caregiver can
        // retry the authenticated consent step instead of attempting signup again.
        navigate("/caregiver");
      } else {
        setError(e instanceof Error ? e.message : "Account creation failed.");
      }
    } finally { setBusy(false); }
  }

  return <Shell title="Create your caregiver account" subtitle="Set up a safe space to support your learner in Mathematics.">
    {pendingConfirmation ? <div className="account-success"><h2>Check your email</h2><p>Your account was created. Confirm your email, then log in to record your Privacy Notice acceptance and add a learner.</p><Link to="/login" className="account-button">Continue to log in</Link></div> :
    <form className="account-form" onSubmit={submit}>
      <label>Full name<input autoComplete="name" value={name} onChange={e=>setName(e.target.value)} required minLength={2} maxLength={80} /></label>
      <label>Email address<input type="email" autoComplete="email" value={email} onChange={e=>setEmail(e.target.value)} required /></label>
      <label>Password<input type={showPassword?"text":"password"} autoComplete="new-password" aria-label="Password" value={password} onChange={e=>setPassword(e.target.value)} required minLength={12} /><small>At least 12 characters, with lowercase and uppercase letters, a number and a symbol.</small></label>
      <label>Confirm password<input type={showPassword?"text":"password"} autoComplete="new-password" value={confirmPassword} onChange={e=>setConfirmPassword(e.target.value)} required minLength={12} /></label>
      <label className="notice-read"><input type="checkbox" checked={showPassword} onChange={e=>setShowPassword(e.target.checked)} /> Show password</label>
      <label className="notice-read"><input type="checkbox" checked={adultGuardianAccepted} onChange={e=>setAdultGuardianAccepted(e.target.checked)} /> I am 18 or older and the parent or legal guardian responsible for this learner.</label>
      <section className="notice-panel">
        <h2>Privacy Notice</h2>
        <p><strong>Version:</strong> {NOTICE_VERSION}</p>
        <p>MathsBridge uses the information you provide to create and manage your caregiver account, link learner profiles, and support Mathematics learning for Grades 4–7. Learner information may include a display name, grade, learning activity, practice answers and progress.</p>
        <p>We use this information to provide learning support, show progress to the linked caregiver, protect accounts and improve the learning experience. Do not enter unnecessary sensitive information into learner names or feedback.</p>
        <p>You are responsible for ensuring you are authorised to create and manage the learner profile. You may request help with account or learner information through the project’s designated support channel. The full retention, deletion and contact details must be confirmed by the project owner before production release.</p>
        <label className="notice-read"><input type="checkbox" checked={noticeRead} onChange={e=>setNoticeRead(e.target.checked)} /> I have read the Privacy Notice.</label>
        <label className="notice-read"><input type="checkbox" checked={accepted} onChange={e=>setAccepted(e.target.checked)} /> I explicitly accept this Privacy Notice on behalf of my caregiver account.</label>
      </section>
      <ErrorMessage message={error} />
      <button className="account-button" disabled={busy}>{busy ? "Creating account…" : "Create caregiver account"}</button>
    </form>}
    <p className="account-switch">Already registered? <Link to="/login">Log in</Link></p>
  </Shell>;
}

export function LoginPage() {
  const { navigate } = useLocation();
  const [email,setEmail]=useState(""); const [password,setPassword]=useState(""); const [error,setError]=useState(""); const [busy,setBusy]=useState(false); const [showPassword,setShowPassword]=useState(false);
  async function submit(event: FormEvent) {
    event.preventDefault(); setBusy(true); setError("");
    try { await signIn(email.trim(),password); navigate("/caregiver"); }
    catch(e) { setError(e instanceof Error ? e.message : "Could not log in."); }
    finally { setBusy(false); }
  }
  return <Shell title="Welcome back" subtitle="Log in to manage your learner’s Mathematics journey.">
    <form className="account-form" onSubmit={submit}>
      <label>Email address<input type="email" autoComplete="email" value={email} onChange={e=>setEmail(e.target.value)} required /></label>
      <label>Password<input type={showPassword?"text":"password"} autoComplete="current-password" value={password} onChange={e=>setPassword(e.target.value)} required /></label>
      <label className="notice-read"><input type="checkbox" checked={showPassword} onChange={e=>setShowPassword(e.target.checked)} /> Show password</label>
      <ErrorMessage message={error} />
      <button className="account-button" disabled={busy}>{busy ? "Signing in…" : "Log in"}</button>
      <Link to="/forgot-password" className="account-link reset-link">Forgot password?</Link>
    </form>
    <p className="account-switch">New to MathsBridge? <Link to="/sign-up">Create an account</Link></p>
  </Shell>;
}


export function ForgotPasswordPage() {
  const [email,setEmail]=useState("");
  const [error,setError]=useState("");
  const [busy,setBusy]=useState(false);
  const [resetSent,setResetSent]=useState(false);

  async function submit(event:FormEvent) {
    event.preventDefault();
    setBusy(true);
    setError("");
    try {
      await requestPasswordReset(email);
      setResetSent(true);
    } catch(e) {
      setError(e instanceof Error ? e.message : "Could not send password reset instructions.");
    } finally {
      setBusy(false);
    }
  }

  return <Shell title="Forgot password?" subtitle="Enter your email address and we’ll send you instructions to reset your password.">
    {resetSent ? <div className="account-success" role="status">
      <h2>Check your email</h2>
      <p>If an account exists for this email, a secure single-use recovery link has been sent.</p>
      <Link to="/login" className="account-button">Back to log in</Link>
    </div> : <form className="account-form" onSubmit={submit}>
      <label>Email address<input type="email" autoComplete="email" value={email} onChange={e=>setEmail(e.target.value)} required /></label>
      <p className="account-help">We’ll send a secure single-use recovery link.</p>
      <ErrorMessage message={error}/>
      <button className="account-button" disabled={busy||!email.trim()}>{busy?"Sending…":"Send reset instructions"}</button>
    </form>}
    {!resetSent&&<p className="account-switch"><Link to="/login">← Back to log in</Link></p>}
  </Shell>;
}

export function ResetPasswordPage() {
  const { navigate } = useLocation();
  const [password,setPassword]=useState("");
  const [confirm,setConfirm]=useState("");
  const [error,setError]=useState("");
  const [busy,setBusy]=useState(false);
  const [complete,setComplete]=useState(false);
  async function submit(event:FormEvent) {
    event.preventDefault(); setError("");
    if(password.length<12 || !/[a-z]/.test(password) || !/[A-Z]/.test(password) || !/[0-9]/.test(password) || !/[^A-Za-z0-9]/.test(password)) {
      setError("Use at least 12 characters, including lowercase and uppercase letters, a number and a symbol.");
      return;
    }
    if(password!==confirm) { setError("The passwords do not match."); return; }
    setBusy(true);
    try { await updatePasswordFromRecovery(password); setComplete(true); }
    catch(e) { setError(e instanceof Error?e.message:"Could not update your password."); }
    finally { setBusy(false); }
  }
  return <Shell title="Choose a new password" subtitle="Create a new password for your caregiver account.">
    {complete?<div className="account-success"><h2>Password updated</h2><p>You can now log in with your new password.</p><button className="account-button" onClick={()=>navigate("/login")}>Continue to log in</button></div>:
    <form className="account-form" onSubmit={submit}>
      <label>New password<input type="password" autoComplete="new-password" aria-label="New password" minLength={12} value={password} onChange={e=>setPassword(e.target.value)} required /></label>
      <label>Confirm new password<input type="password" autoComplete="new-password" aria-label="Confirm new password" minLength={12} value={confirm} onChange={e=>setConfirm(e.target.value)} required /></label>
      <ErrorMessage message={error}/>
      <button className="account-button" disabled={busy}>{busy?"Updating…":"Update password"}</button>
    </form>}
  </Shell>;
}

export function EmailConfirmationPage() {
  const { navigate } = useLocation();
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(true);
  const [emailChangePending, setEmailChangePending] = useState(false);
  useEffect(() => {    let active = true;    async function complete() {      try {
        const result = await completeEmailConfirmation();
        if (!active) return;
        if (result === "email_change_pending") {
          setEmailChangePending(true);
          setBusy(false);
          return;
        }
        // Email verification establishes identity, not guardian status or
        // Privacy Notice consent. The dashboard obtains a fresh explicit
        // adult guardian attestation before recording the private receipt.
        navigate("/caregiver");
      } catch (e) {
        if (active) {
          setError(e instanceof Error ? e.message : "We could not confirm your email.");
          setBusy(false);
        }
      }
    }
    void complete();
    return () => { active = false; };
  }, [navigate]);

  return <Shell
    title={emailChangePending ? "One confirmation received" : "Confirming your email"}
    subtitle={emailChangePending ? "Your email change needs confirmation from the other inbox." : "We are securely verifying your caregiver account."}
  >
    {busy ? <p role="status">Please wait while we verify your email…</p> :
      emailChangePending ? <div className="account-success" role="status">
        <h2>Check your other inbox</h2>
        <p>Supabase has accepted one confirmation. Open the confirmation message sent to your other email address to complete the change. Your account email will remain unchanged until both confirmations are complete.</p>
        <Link to="/login" className="account-button">Return to log in</Link>
      </div> :
      <div><ErrorMessage message={error} /><p>Return to log in after requesting a new confirmation link.</p><Link to="/login" className="account-button">Go to log in</Link></div>}
  </Shell>;
}

interface Learner { learner_id: string; display_name: string; grade: number; }
interface LearnerProgress {
  learner_id: string; display_name: string; grade: number; total_attempts: number;
  correct_attempts: number; accuracy_percent: number; last_activity: string | null;
}
interface CaregiverTopicProgress {
  learner_id: string; topic_id: string; topic_title: string; total_attempts: number;
  correct_attempts: number; accuracy_percent: number; topic_status: string; last_attempt_at: string | null;
}
interface CaregiverHomeActivity {
  learner_id: string; learner_name: string; topic_title: string; activity_title: string; materials: string; steps: string;
}
interface Pairing { pairingId: string; learnerId: string; pairingCode: string; expiresAt: string; }
function createSubmissionKey(): string {
  if (typeof crypto !== "undefined" && typeof crypto.randomUUID === "function") {
    return crypto.randomUUID();
  }
  const bytes = new Uint8Array(16);
  crypto.getRandomValues(bytes);
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  const hex = [...bytes].map(value => value.toString(16).padStart(2, "0"));
  return `${hex.slice(0,4).join("")}-${hex.slice(4,6).join("")}-${hex.slice(6,8).join("")}-${hex.slice(8,10).join("")}-${hex.slice(10,16).join("")}`;
}
function pendingSubmissionStorageKey(learnerId: string, questionId: string): string {
  return `mathsbridge-pending-answer:${learnerId}:${questionId}`;
}
function getOrCreateSubmissionKey(learnerId: string, questionId: string): string {
  const storageKey = pendingSubmissionStorageKey(learnerId, questionId);
  try {
    const existing = sessionStorage.getItem(storageKey);
    if (existing && /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(existing)) {
      return existing;
    }
    const created = createSubmissionKey();
    sessionStorage.setItem(storageKey, created);
    return created;
  } catch {
    return createSubmissionKey();
  }
}
function clearPendingSubmissionKey(learnerId: string, questionId: string): void {
  try { sessionStorage.removeItem(pendingSubmissionStorageKey(learnerId, questionId)); } catch { /* storage may be unavailable */ }
}
function pendingSubmissionOptionStorageKey(learnerId: string, questionId: string): string {
  return `${pendingSubmissionStorageKey(learnerId, questionId)}:option`;
}
function getPendingSubmissionOption(learnerId: string, questionId: string): string {
  try { return sessionStorage.getItem(pendingSubmissionOptionStorageKey(learnerId, questionId)) ?? ""; } catch { return ""; }
}
function savePendingSubmissionOption(learnerId: string, questionId: string, option: string): void {
  try { sessionStorage.setItem(pendingSubmissionOptionStorageKey(learnerId, questionId), option); } catch { /* storage may be unavailable */ }
}
function pendingFeedbackStorageKey(learnerId: string, lessonId: string): string {
  return `mathsbridge-pending-feedback:${learnerId}:${lessonId}`;
}
function getOrCreateFeedbackSubmissionKey(learnerId: string, lessonId: string, category: string, note: string): string {
  const storageKey = pendingFeedbackStorageKey(learnerId, lessonId);
  const payload = JSON.stringify({ category, note });
  try {
    const existing = sessionStorage.getItem(storageKey);
    if (existing) {
      const parsed = JSON.parse(existing) as { key?: string; payload?: string };
      if (parsed.payload === payload && parsed.key && /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(parsed.key)) {
        return parsed.key;
      }
    }
    const key = createSubmissionKey();
    sessionStorage.setItem(storageKey, JSON.stringify({ key, payload }));
    return key;
  } catch {
    return createSubmissionKey();
  }
}
function clearPendingFeedbackSubmissionKey(learnerId: string, lessonId: string): void {
  try { sessionStorage.removeItem(pendingFeedbackStorageKey(learnerId, lessonId)); } catch { /* storage may be unavailable */ }
}

export function CaregiverPage() {
  const { navigate } = useLocation();
  const session = getSession();
  const [name,setName]=useState(""); const [grade,setGrade]=useState("4");
  const [pairing,setPairing]=useState<Pairing|null>(null); const [learners,setLearners]=useState<Learner[]>([]);
  const [progress,setProgress]=useState<LearnerProgress[]>([]);
  const [topicProgress,setTopicProgress]=useState<CaregiverTopicProgress[]>([]);
  const [homeActivities,setHomeActivities]=useState<CaregiverHomeActivity[]>([]);
  const [resetPins,setResetPins]=useState<Record<string,string>>({});
  const [controlMessage,setControlMessage]=useState(""); const [controlError,setControlError]=useState("");
  const [showLogoutConfirm,setShowLogoutConfirm]=useState(false);
  const logoutTriggerRef=useRef<HTMLButtonElement|null>(null);
  const logoutDialogRef=useRef<HTMLElement|null>(null);
  const [error,setError]=useState(""); const [busy,setBusy]=useState(false);
  // Server consent status is authoritative; never trust a cached browser flag.
  const [consentAccepted,setConsentAccepted]=useState(false);
  const [consentChecked,setConsentChecked]=useState(false);
  const [consentLoadError,setConsentLoadError]=useState("");
  const [guardianAttested,setGuardianAttested]=useState(false);
  useEffect(()=>{
    if(!showLogoutConfirm) return;
    const dialog=logoutDialogRef.current;
    const trigger=logoutTriggerRef.current;
    const getFocusable=()=>Array.from(dialog?.querySelectorAll<HTMLElement>(
      'button:not([disabled]), [href], input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])'
    )??[]).filter(element=>element.getAttribute("aria-hidden")!=="true");
    getFocusable()[0]?.focus();
    function handleDialogKeyDown(event:KeyboardEvent) {
      if(event.key==="Escape") { event.preventDefault(); setShowLogoutConfirm(false); return; }
      if(event.key!=="Tab") return;
      const focusable=getFocusable();
      if(focusable.length===0) { event.preventDefault(); return; }
      const first=focusable[0];
      const last=focusable[focusable.length-1];
      if(event.shiftKey && (document.activeElement===first || !dialog?.contains(document.activeElement))) {
        event.preventDefault(); last.focus();
      } else if(!event.shiftKey && (document.activeElement===last || !dialog?.contains(document.activeElement))) {
        event.preventDefault(); first.focus();
      }
    }
    document.addEventListener("keydown",handleDialogKeyDown);
    return ()=>{
      document.removeEventListener("keydown",handleDialogKeyDown);
      trigger?.focus();
    };
  },[showLogoutConfirm]);
  const signedIn = Boolean(session?.access_token);
  useEffect(()=>{ if(!signedIn) navigate("/login"); },[signedIn,navigate]);
  useEffect(()=>{ if(signedIn && !consentChecked) {
    learnerApi<{accepted:boolean}>({action:"caregiver.consentStatus"})
      .then(result=>setConsentAccepted(result.accepted))
      .catch(e=>setConsentLoadError(e instanceof Error ? e.message : "We could not verify your Privacy Notice status."))
      .finally(()=>setConsentChecked(true));
  } },[signedIn,consentChecked]);
  useEffect(()=>{ if(signedIn && consentAccepted) {
    learnerApi<{learners:Learner[]}>({action:"caregiver.learners"}).then(result=>setLearners(result.learners)).catch(()=>undefined);
    learnerApi<{learners:LearnerProgress[]}>({action:"caregiver.progress"}).then(result=>setProgress(result.learners)).catch(()=>undefined);
    learnerApi<{topics:CaregiverTopicProgress[]}>({action:"caregiver.topicProgress"}).then(result=>setTopicProgress(result.topics)).catch(()=>undefined);
    learnerApi<{activities:CaregiverHomeActivity[]}>({action:"caregiver.homeActivities"}).then(result=>setHomeActivities(result.activities)).catch(()=>undefined);
  } },[signedIn,consentAccepted]);
  if (!session) return null;

  async function recordConsent() {
    setBusy(true); setError("");
    try { await acceptPrivacyNotice(guardianAttested); setConsentAccepted(true); }
    catch(e) { setError(e instanceof Error ? e.message : "Could not record acceptance."); }
    finally { setBusy(false); }
  }

  async function createLearner(event: FormEvent) {
    event.preventDefault(); setBusy(true); setError(""); setPairing(null);
    try {
      const result=await learnerApi<Pairing>({action:"caregiver.createLearner",displayName:name.trim(),grade:Number(grade)});
      setPairing(result); setName("");
      const list=await learnerApi<{learners:Learner[]}>({action:"caregiver.learners"});
      setLearners(list.learners);
      const progressResult=await learnerApi<{learners:LearnerProgress[]}>({action:"caregiver.progress"});
      setProgress(progressResult.learners);
      const topicsResult=await learnerApi<{topics:CaregiverTopicProgress[]}>({action:"caregiver.topicProgress"});
      setTopicProgress(topicsResult.topics);
      const activitiesResult=await learnerApi<{activities:CaregiverHomeActivity[]}>({action:"caregiver.homeActivities"});
      setHomeActivities(activitiesResult.activities);    } catch(e) { setError(e instanceof Error ? e.message : "Could not create learner."); }
    finally { setBusy(false); }  }
  async function resetLearnerPin(learnerId:string) {    const pin=resetPins[learnerId] ?? "";
    if(!/^[0-9]{4}$/.test(pin)) { setControlError("Enter a new four-digit learner PIN."); return; }    setBusy(true); setError(""); setControlError(""); setControlMessage("");
    try {
      await learnerApi({action:"caregiver.resetLearnerPin",learnerId,pin});
      setResetPins(current=>({...current,[learnerId]:""}));
      setControlMessage("Learner PIN reset. Their current session has been signed out.");
    } catch(e) { setError(e instanceof Error?e.message:"Could not reset learner PIN."); }
    finally { setBusy(false); }
  }
  async function unlinkLearner(learnerId:string) {
    if(!window.confirm("Unlink this learner? Their active learner session will be revoked.")) return;
    setBusy(true); setError(""); setControlMessage("");
    try {
      await learnerApi({action:"caregiver.unlinkLearner",learnerId});
      setLearners(current=>current.filter(item=>item.learner_id!==learnerId));
      setProgress(current=>current.filter(item=>item.learner_id!==learnerId));
      setTopicProgress(current=>current.filter(item=>item.learner_id!==learnerId));
      setHomeActivities(current=>current.filter(item=>item.learner_id!==learnerId));
      setControlMessage("Learner unlinked and their active session revoked.");
    } catch(e) { setError(e instanceof Error?e.message:"Could not unlink learner."); }
    finally { setBusy(false); }
  }
  async function logout() { await signOut(); navigate("/"); }
  return <Shell title="Your learning dashboard" subtitle="Create a learner profile and securely pair their device.">
    <div className="caregiver-toolbar"><span>Signed in as {session.user.email}</span><div><button className="account-link" onClick={()=>navigate("/settings")}>Settings</button><button ref={logoutTriggerRef} className="account-link" onClick={()=>setShowLogoutConfirm(true)}>Log out</button></div></div>
    {showLogoutConfirm&&<div className="dialog-backdrop"><section ref={logoutDialogRef} className="confirm-dialog" role="dialog" aria-modal="true" aria-labelledby="logout-title" tabIndex={-1}>
      <h2 id="logout-title">Log out?</h2><p>You’ll need to sign in again to manage this learner.</p>
      <div><button type="button" className="small-action" onClick={()=>setShowLogoutConfirm(false)}>Cancel</button><button type="button" className="small-action danger-action" onClick={logout}>Log out</button></div>
    </section></div>}
    {!consentChecked && <p className="account-subtitle" role="status">Checking your Privacy Notice acceptance…</p>}
    {consentChecked && consentLoadError && <section className="notice-panel" aria-labelledby="consent-check-title">
      <h2 id="consent-check-title">Could not verify your account status</h2>
      <p>We could not confirm whether you have accepted the Privacy Notice. For your protection, learner profiles remain unavailable until this check succeeds.</p>
      <ErrorMessage message={consentLoadError}/>
      <button type="button" className="account-button" onClick={()=>{setConsentLoadError("");setConsentChecked(false);}}>Retry verification</button>
    </section>}
    {consentChecked && !consentLoadError && !consentAccepted && <section className="notice-panel">
      <h2>Privacy Notice acceptance required</h2>
      <p><strong>Version:</strong> mathsbridge-privacy-notice-v1</p>
      <p>MathsBridge uses the information you provide to create and manage your caregiver account, link learner profiles, and support Mathematics learning for Grades 4–7. Learner information may include a display name, grade, learning activity, practice answers and progress.</p>
      <p>We use this information to provide learning support, show progress to the linked caregiver, protect accounts and improve the learning experience. Do not enter unnecessary sensitive information into learner names or feedback.</p>
      <p>You are responsible for ensuring you are authorised to create and manage the learner profile. You may request help with account or learner information through the project’s designated support channel. The full retention, deletion and contact details must be confirmed by the project owner before production release.</p>
      <label className="notice-read"><input type="checkbox" checked={guardianAttested} onChange={e=>setGuardianAttested(e.target.checked)} /> I am 18 or older and the parent or legal guardian responsible for this learner.</label>
      <button type="button" className="account-button" disabled={busy||!guardianAttested} onClick={recordConsent}>{busy ? "Recording…" : "I have read and accept the Privacy Notice"}</button>
      <ErrorMessage message={error} />
    </section>}
    {consentChecked && !consentLoadError && consentAccepted && <form className="account-form learner-create" onSubmit={createLearner}>
      <h2>Add a learner</h2>
      <label>Learner display name<input value={name} onChange={e=>setName(e.target.value)} required maxLength={60} placeholder="Learner name" /></label>
      <label>Grade<select value={grade} onChange={e=>setGrade(e.target.value)}>{[4,5,6,7].map(g=><option key={g} value={g}>Grade {g}</option>)}</select></label>
      <ErrorMessage message={error} />
      <button className="account-button" disabled={busy}>{busy ? "Creating…" : "Create learner & pairing code"}</button>
    </form>}
    {pairing && <section className="pairing-result"><h2>Pairing code created</h2><p>Enter this code and the pairing ID on the learner’s device. Choose a four-digit learner PIN there.</p><dl><dt>Pairing code</dt><dd>{pairing.pairingCode}</dd><dt>Pairing ID</dt><dd className="pairing-id">{pairing.pairingId}</dd><dt>Expires</dt><dd>{new Date(pairing.expiresAt).toLocaleString()}</dd></dl><button className="account-button account-button--light" onClick={()=>navigator.clipboard?.writeText(`Pairing code: ${pairing.pairingCode}\nPairing ID: ${pairing.pairingId}`)}>Copy pairing details</button></section>}
    {learners.length>0 && <section className="learner-list"><h2>Linked learners</h2>
      <ErrorMessage message={error}/>{controlMessage&&<p className="account-success" role="status">{controlMessage}</p>}
      {learners.map(l=>{
        const learnerProgress = progress.find(item=>item.learner_id===l.learner_id);
        const latestTopic = topicProgress
          .filter(item=>item.learner_id===l.learner_id && item.last_attempt_at)
          .sort((a,b)=>new Date(b.last_attempt_at as string).getTime()-new Date(a.last_attempt_at as string).getTime())[0];
        const lastActivity = learnerProgress?.last_activity ? new Date(learnerProgress.last_activity) : null;
        const lastActivityLabel = lastActivity && !Number.isNaN(lastActivity.getTime())
          ? lastActivity.toLocaleDateString(undefined,{day:"numeric",month:"short",year:"numeric"})
          : "No practice yet";
        const latestTopicLabel = latestTopic?.topic_title ?? "No topic activity yet";
        const latestTopicStatus = latestTopic?.topic_status ?? "Ready to begin";
        return <article key={l.learner_id} className="linked-learner-card">
          <div className="linked-learner-heading"><div><strong>{l.display_name}</strong><p className="learner-card-grade">Grade {l.grade}</p></div><span className="learner-status">{latestTopicStatus}</span></div>
          <div className="learner-card-context">
            <div><span className="learner-context-label">Last topic</span><strong>{latestTopicLabel}</strong></div>
            <div><span className="learner-context-label">Last activity</span><strong>{lastActivityLabel}</strong></div>
            {learnerProgress&&<div><span className="learner-context-label">Practice accuracy</span><strong>{Number(learnerProgress.accuracy_percent).toFixed(1)}%</strong></div>}
          </div>
          <button type="button" className="account-button learner-card-primary" onClick={()=>navigate(`/learner?learnerId=${encodeURIComponent(l.learner_id)}`)}>Open learner sign-in</button>
          <details className="learner-card-controls">
            <summary>Manage learner access</summary>
            <ErrorMessage message={controlError}/>
            <div className="learner-profile-id"><span>Profile ID: <code>{l.learner_id}</code></span><button type="button" className="small-action" onClick={()=>navigator.clipboard?.writeText(l.learner_id)}>Copy ID</button></div>
            <div className="learner-controls">
              <label>Reset PIN<input aria-label={`New PIN for ${l.display_name}`} inputMode="numeric" type="password" pattern="[0-9]{4}" maxLength={4} placeholder="4 digits" value={resetPins[l.learner_id]??""} onChange={e=>{setResetPins(current=>({...current,[l.learner_id]:e.target.value}));setControlError("");}}/></label>
              <button type="button" className="small-action" disabled={busy} onClick={()=>resetLearnerPin(l.learner_id)}>Reset PIN</button>
              <button type="button" className="small-action danger-action" disabled={busy} onClick={()=>unlinkLearner(l.learner_id)}>Unlink learner</button>
            </div>
          </details>
        </article>;
      })}
    </section>}
    {consentAccepted && <section className="learner-list caregiver-progress"><h2>Learning progress</h2>
      {progress.length===0 ? <p>No practice activity has been recorded yet. Progress will appear after learners complete practice questions.</p> : progress.map(item=><article key={item.learner_id} className="progress-row">
        <div><strong>{item.display_name}</strong><span>Grade {item.grade} · {item.total_attempts} practice attempts</span></div>
        <div className="progress-metric"><strong>{Number(item.accuracy_percent).toFixed(1)}%</strong><span>{item.correct_attempts} correct</span></div>
      </article>)}
    </section>}
    {consentAccepted && topicProgress.length>0 && <section className="learner-list caregiver-topic-progress"><h2>Progress by topic</h2>
      {topicProgress.map(item=><article key={`${item.learner_id}-${item.topic_id}`}>
        <div><strong>{item.topic_title}</strong><span>{learners.find(l=>l.learner_id===item.learner_id)?.display_name??"Learner"} · {item.topic_status}</span></div>
        <div className="progress-metric"><strong>{item.accuracy_percent}%</strong><span>{item.correct_attempts}/{item.total_attempts} correct</span></div>
      </article>)}
    </section>}
    {consentAccepted && homeActivities.length>0 && <section className="learner-list caregiver-home-activities"><h2>Support learning at home</h2>
      {homeActivities.map(activity=><article key={`${activity.learner_id}-${activity.topic_title}-${activity.activity_title}`}>
        <div><strong>{activity.activity_title}</strong><span>{activity.learner_name} · {activity.topic_title}</span><p><b>Materials:</b> {activity.materials}</p><p><b>Steps:</b> {activity.steps}</p></div>
      </article>)}
    </section>}
  </Shell>;
}


export function CaregiverSettingsPage() {
  const { navigate } = useLocation();
  const session = getSession();
  const [email,setEmail]=useState("");
  const [busy,setBusy]=useState(false);
  const [error,setError]=useState("");
  const [message,setMessage]=useState("");
  useEffect(()=>{ if(!session) navigate("/login"); },[session,navigate]);
  if(!session) return null;
  async function updateEmail(event:FormEvent) {
    event.preventDefault(); setBusy(true); setError(""); setMessage("");
    const normalizedEmail=email.trim();
    if(!normalizedEmail || !normalizedEmail.includes("@") || !normalizedEmail.split("@")[1]?.includes(".")) { setError("Enter a valid email address."); setBusy(false); return; }
    try {
      await requestCaregiverEmailChange(normalizedEmail);
      setMessage("Check your current and new email inboxes to confirm the address change.");
      setEmail("");
    } catch(e) { setError(e instanceof Error?e.message:"We couldn’t request the email change. Try again."); }
    finally { setBusy(false); }
  }
  return <Shell title="Profile and settings" subtitle="Manage your caregiver account and privacy choices.">
    <div className="caregiver-toolbar"><span>Account: {session.user.email}</span><button className="account-link" onClick={()=>navigate("/caregiver")}>Back to dashboard</button></div>
    <section className="learner-list settings-section">
      <h2>Change email address</h2>
      <p>Supabase will send confirmation messages before your new email address becomes active.</p>
      <form className="account-form" onSubmit={updateEmail}>
        <label>New email address<input type="email" autoComplete="email" value={email} onChange={e=>setEmail(e.target.value)} required /></label>
        <ErrorMessage message={error}/>
        {message&&<p className="account-success" role="status">{message}</p>}
        <button className="account-button" disabled={busy||!email.trim()}>{busy?"Requesting…":"Request email change"}</button>
      </form>
    </section>
    <section className="learner-list settings-section">
      <h2>Privacy and learner information</h2>
      <p><strong>Current notice:</strong> {NOTICE_VERSION}</p>
      <p>MathsBridge processes caregiver account details and learner display name, grade, learning activity, practice answers and progress to provide learning support and show progress to the linked caregiver.</p>
      <p>Do not include sensitive personal information in learner display names or feedback. Only create profiles for learners for whom you are authorised to act as a parent or legal guardian.</p>
      <p>Account deletion and data-retention requests are not yet self-service. A documented deletion workflow must be reviewed and implemented before production release; do not assume unlinking deletes a learner’s records.</p>
    </section>
    <button type="button" className="small-action" onClick={()=>navigate("/caregiver")}>Return to dashboard</button>
  </Shell>;
}

interface Topic { id: string; grade: number; title: string; description: string; title_sepedi?: string | null; description_sepedi?: string | null; topic_order: number; }
interface Lesson { id: string; topic_id: string; sepedi_explanation: string; english_terms: string; worked_example: string; worked_example_sepedi?: string | null; title_sepedi?: string | null; description_sepedi?: string | null; }
interface Question { id: string; lesson_id: string; question_text: string; options: string[]; question_text_sepedi?: string | null; options_sepedi?: string[] | null; explanation?: string; explanation_sepedi?: string | null; }

export function LearnerAccessPage() {
  const [mode,setMode]=useState<"pair"|"login">(()=>new URLSearchParams(window.location.search).has("learnerId")?"login":"pair");
  const [language,setLanguage]=useState<"en"|"nso">(()=>{try{return localStorage.getItem("mathsbridge-language")==="nso"?"nso":"en";}catch{return "en";}});
  function changeLanguage(next:"en"|"nso"){setLanguage(next);try{localStorage.setItem("mathsbridge-language",next);}catch{/* preference storage may be unavailable */}}
  const [pairingId,setPairingId]=useState(""); const [code,setCode]=useState(""); const [pin,setPin]=useState(""); const [learnerId,setLearnerId]=useState(()=>new URLSearchParams(window.location.search).get("learnerId")??"");
  const [error,setError]=useState(""); const [busy,setBusy]=useState(false); const [success,setSuccess]=useState("");
  const [learner,setLearner]=useState<{learner_id:string;display_name:string;grade:number}|null>(()=> {
    try { const raw=sessionStorage.getItem("mathsbridge-learner-profile"); return raw ? JSON.parse(raw) : null; } catch { return null; }
  });
  const [topics,setTopics]=useState<Topic[]>([]); const [lessons,setLessons]=useState<Lesson[]>([]);
  const [questions,setQuestions]=useState<Question[]>([]); const [answerResult,setAnswerResult]=useState(""); const [answerResultSepedi,setAnswerResultSepedi]=useState("");
  const [currentQuestionIndex,setCurrentQuestionIndex]=useState(0);
  const [selectedAnswer,setSelectedAnswer]=useState("");
  const [hasAnswered,setHasAnswered]=useState(false);
  const [answerSubmitting,setAnswerSubmitting]=useState(false);
  const [submissionKeys,setSubmissionKeys]=useState<Record<string,string>>({});
  const [feedbackSubmitting,setFeedbackSubmitting]=useState(false);
  const [learnerProgress,setLearnerProgress]=useState<Array<{topic_id:string;topic_title:string;total_attempts:number;correct_attempts:number;accuracy_percent:number;topic_status:string;last_attempt_at:string|null}>>([]);
  const [homeActivities,setHomeActivities]=useState<Array<{topic_id:string;topic_title:string;title:string;materials:string;steps:string;topic_title_sepedi?:string|null;title_sepedi?:string|null;materials_sepedi?:string|null;steps_sepedi?:string|null}>>([]);
  const [feedbackCategory,setFeedbackCategory]=useState("Sepedi wording"); const [feedbackNote,setFeedbackNote]=useState(""); const [feedbackMessage,setFeedbackMessage]=useState("");
  const [selectedTopic,setSelectedTopic]=useState(""); const [selectedLesson,setSelectedLesson]=useState("");

  const handleLearnerAccessError = useCallback((error:unknown,fallback:string) => {
    const message=error instanceof Error?error.message:fallback;
    if(message==="CAREGIVER_UNLINKED" || message.includes("Learner session expired")) {
      sessionStorage.removeItem("mathsbridge-learner-session");
      sessionStorage.removeItem("mathsbridge-learner-profile");
      setLearner(null); setTopics([]); setLessons([]); setQuestions([]);
      setLearnerProgress([]); setHomeActivities([]); setSelectedTopic(""); setSelectedLesson("");
      setError(message==="CAREGIVER_UNLINKED" ? "You no longer have access to this learner." : "Your learner session has expired. Sign in again.");
      return;
    }
    setError(message);
  }, []);

  useEffect(()=> {
    if (sessionStorage.getItem("mathsbridge-learner-session") && !learner) {
      learnerApi<{learner:{id:string;display_name:string;grade:number}}>({action:"learner.me"})
        .then(result=>setLearner({learner_id:result.learner.id,display_name:result.learner.display_name,grade:result.learner.grade}))
        .catch(e=>handleLearnerAccessError(e,"Could not restore learner session."));
    }  },[learner,handleLearnerAccessError]);  useEffect(()=>{ if(learner) {
    learnerApi<{topics:Topic[]}>({action:"learner.topics"}).then(result=>setTopics(result.topics)).catch(e=>handleLearnerAccessError(e,"Could not load topics."));
    learnerApi<{topics:typeof learnerProgress}>({action:"learner.progress"}).then(result=>setLearnerProgress(result.topics)).catch(e=>{ if(e instanceof Error && (e.message==="CAREGIVER_UNLINKED" || e.message.includes("Learner session expired"))) handleLearnerAccessError(e,"Could not load progress."); });    learnerApi<{activities:typeof homeActivities}>({action:"learner.homeActivities"}).then(result=>setHomeActivities(result.activities)).catch(e=>{ if(e instanceof Error && (e.message==="CAREGIVER_UNLINKED" || e.message.includes("Learner session expired"))) handleLearnerAccessError(e,"Could not load home activities."); });
  } },[learner,handleLearnerAccessError]);
  async function submit(event:FormEvent) {
    event.preventDefault(); setBusy(true); setError(""); setSuccess("");
    try {
      const result=await learnerApi<{learner:{id?:string;learner_id?:string;display_name:string;grade:number};sessionToken:string;expiresAt:string}>(
        mode==="pair" ? {action:"learner.redeemPairing",pairingId,code,pin} : {action:"learner.login",learnerId,pin}
      );
      const profile={learner_id:result.learner.learner_id ?? result.learner.id ?? "",display_name:result.learner.display_name,grade:result.learner.grade};
      if(!profile.learner_id) throw new Error("Learner profile could not be loaded. Please try again.");
      sessionStorage.setItem("mathsbridge-learner-session",result.sessionToken);
      sessionStorage.setItem("mathsbridge-learner-profile",JSON.stringify(profile));
      setLearner(profile); setSuccess("Welcome, "+profile.display_name+"!"); setPin("");
    } catch(e) { setError(e instanceof Error ? e.message : "Learner access failed."); }
    finally { setBusy(false); }
  }

  async function openTopic(topicId:string) {
    setError(""); setAnswerResult(""); setAnswerResultSepedi(""); setSelectedAnswer(""); setHasAnswered(false); setCurrentQuestionIndex(0); setSelectedTopic(topicId); setSelectedLesson(""); setQuestions([]);
    try { const result=await learnerApi<{lessons:Lesson[]}>({action:"learner.lessons",topicId}); setLessons(result.lessons); }
    catch(e) { handleLearnerAccessError(e,"Could not load lessons."); }
  }
  async function openLesson(lessonId:string) {
    setError(""); setAnswerResult(""); setAnswerResultSepedi(""); setSelectedAnswer(""); setHasAnswered(false); setCurrentQuestionIndex(0); setSelectedLesson(lessonId);
    try {
      const result=await learnerApi<{questions:Question[]}>({action:"learner.questions",lessonId});
      if(result.questions.length===0) {
        // Distinguish a published lesson with no questions from a topic archived
        // after the learner opened its previous page.
        const current=await learnerApi<{lessons:Lesson[]}>({action:"learner.lessons",topicId:selectedTopic});
        if(!current.lessons.some(lesson=>lesson.id===lessonId)) {
          setSelectedTopic(""); setLessons([]); setSelectedLesson(""); setQuestions([]);
          setError("This lesson is no longer available.");
          return;
        }
      }
      setQuestions(result.questions);
      setSubmissionKeys(Object.fromEntries(result.questions.map(question => [question.id, learner ? getOrCreateSubmissionKey(learner.learner_id, question.id) : createSubmissionKey()])));
      setSelectedAnswer(result.questions[0] && learner ? getPendingSubmissionOption(learner.learner_id, result.questions[0].id) : "");
    }
    catch(e) {
      if(e instanceof Error && (e.message==="CAREGIVER_UNLINKED" || e.message.includes("Learner session expired"))) handleLearnerAccessError(e,"Could not load practice.");
      else setError(typeof navigator!=="undefined"&&!navigator.onLine?"You’re offline. Reconnect to load this lesson.":e instanceof Error?e.message:"Could not load practice.");
    }
  }
  async function answer(questionId:string,option:string) {
    if(answerSubmitting || hasAnswered) return;
    const submissionKey = submissionKeys[questionId];
    if (!submissionKey) { setError("Could not prepare this answer. Please reopen the lesson and try again."); return; }
    if (learner) savePendingSubmissionOption(learner.learner_id, questionId, option);
    setAnswerSubmitting(true); setError(""); setAnswerResult(""); setAnswerResultSepedi("");
    try {
      const result=await learnerApi<{result:{is_correct:boolean;explanation:string;explanation_sepedi?:string|null}}>({action:"learner.submitAnswer",questionId,selectedOption:option,submissionKey});
      setAnswerResult(`${result.result.is_correct?"Correct. Well done!":"Not quite. Review the explanation and try another question."} ${result.result.explanation}`);
      setAnswerResultSepedi(`${result.result.is_correct?"O nepagetše. Šoma gabotse!":"Ga se yona. Lebelela tlhaloso gomme o leke potšišo ye nngwe."} ${result.result.explanation_sepedi??result.result.explanation}`);
      if (learner) {
        clearPendingSubmissionKey(learner.learner_id, questionId);
        try { sessionStorage.removeItem(pendingSubmissionOptionStorageKey(learner.learner_id, questionId)); } catch { /* storage may be unavailable */ }
      }
      setHasAnswered(true);
      learnerApi<{topics:typeof learnerProgress}>({action:"learner.progress"})
        .then(updated=>setLearnerProgress(updated.topics))
        .catch(e=>{ if(e instanceof Error && (e.message==="CAREGIVER_UNLINKED" || e.message.includes("Learner session expired"))) handleLearnerAccessError(e,"Could not refresh progress."); });
    }
    catch(e) { handleLearnerAccessError(e,"Could not submit answer."); }
    finally { setAnswerSubmitting(false); }
  }
  async function submitFeedback() {
    if(!selectedLesson || !learner || feedbackSubmitting) return;
    const note = feedbackNote.trim();
    const submissionKey = getOrCreateFeedbackSubmissionKey(learner.learner_id, selectedLesson, feedbackCategory, note);
    setFeedbackSubmitting(true); setFeedbackMessage(""); setError("");
    try {
      await learnerApi({action:"learner.submitFeedback",lessonId:selectedLesson,category:feedbackCategory,note:note||undefined,submissionKey});
      clearPendingFeedbackSubmissionKey(learner.learner_id, selectedLesson);
      setFeedbackMessage("Thanks. Your feedback has been recorded.");
      setFeedbackNote("");
    } catch(e) {
      if(e instanceof Error && (e.message==="CAREGIVER_UNLINKED" || e.message.includes("Learner session expired"))) handleLearnerAccessError(e,"Could not send feedback.");
      else setFeedbackMessage("Feedback wasn’t sent. Try again.");
    }
    finally { setFeedbackSubmitting(false); }
  }
  async function learnerLogout() {
    try { await learnerApi({action:"learner.logout"}); } catch { /* Clear local session even if it has expired. */ }
    sessionStorage.removeItem("mathsbridge-learner-session"); sessionStorage.removeItem("mathsbridge-learner-profile");
    setLearner(null); setTopics([]); setLessons([]); setQuestions([]); setLearnerProgress([]); setHomeActivities([]); setSelectedTopic(""); setSelectedLesson("");
  }

  if(learner) return <Shell title={`Dumela, ${learner.display_name}!`} subtitle={`Grade ${learner.grade} Mathematics • Kgetha sehlogo sa gago sa go ithuta.`}>
    <div className="caregiver-toolbar"><span>{language==="nso"?"Lefelo la gago la go ithuta":"Your learning space"}</span><div className="language-switch" role="group" aria-label="Learning language"><button type="button" className={language==="en"?"active":""} aria-pressed={language==="en"} onClick={()=>changeLanguage("en")}>English</button><button type="button" className={language==="nso"?"active":""} aria-pressed={language==="nso"} onClick={()=>changeLanguage("nso")}>Sepedi</button><button className="account-link" onClick={learnerLogout}>{language==="nso"?"Etšwa":"Log out"}</button></div></div>
    <ErrorMessage message={error}/>
    <section className="learner-list learner-progress"><h2>{language==="nso"?"Kgatelopele ya ka":"My progress"}</h2>
      {learnerProgress.length===0?<p>{language==="nso"?"Araba dipotšišo tša boitlwaetšo go bona kgatelopele ya gago mo.":"Complete practice questions to see your progress here."}</p>:learnerProgress.slice(0,5).map(item=><article key={item.topic_id}>
        <div><strong>{item.topic_title}</strong><span>{item.topic_status} · {item.total_attempts} {language==="nso"?"dikarabo":"attempts"}</span></div>
        <div className="progress-metric"><strong>{item.accuracy_percent}%</strong><span>{item.correct_attempts} correct</span></div>
      </article>)}
    </section>
    {homeActivities.length>0&&<section className="learner-list"><h2>{language==="nso"?"Itlwaetše gae":"Try it at home"}</h2>{homeActivities.map(activity=><article key={activity.topic_id} className="home-activity"><strong>{language==="nso"?(activity.title_sepedi??activity.title):activity.title}</strong><span>{language==="nso"?(activity.topic_title_sepedi??activity.topic_title):activity.topic_title}</span><p><b>{language==="nso"?"Didirišwa:":"Materials:"}</b> {language==="nso"?(activity.materials_sepedi??activity.materials):activity.materials}</p><p><b>{language==="nso"?"Dikgato:":"Steps:"}</b> {language==="nso"?(activity.steps_sepedi??activity.steps):activity.steps}</p></article>)}</section>}
    <section className="learner-list"><h2>Topics • Dihlogo</h2>{topics.length===0?<p>{language==="nso"?"Ga go na dithuto tša mphato wo mo nakong ye.":"No lessons are available for this grade yet. Ask your caregiver to check the learner’s grade or try again later."}</p>:topics.map(topic=><button key={topic.id} className={`topic-choice ${selectedTopic===topic.id?"selected":""}`} onClick={()=>openTopic(topic.id)}><strong>{language==="nso"?(topic.title_sepedi??topic.title):topic.title}</strong><span>{language==="nso"?(topic.description_sepedi??topic.description):topic.description}</span></button>)}</section>
    {selectedTopic && <section className="learner-list"><h2>Lessons • Dithuto</h2>{lessons.length===0?<p>{language==="nso"?"Ga go na thuto ye e phatlaladitšwego mo sehlogong se.":"No published lessons are available in this topic yet."}</p>:lessons.map(lesson=><button key={lesson.id} className={`topic-choice ${selectedLesson===lesson.id?"selected":""}`} onClick={()=>openLesson(lesson.id)}><strong>{language==="nso"?(lesson.title_sepedi??lesson.english_terms):lesson.english_terms}</strong><span>{lesson.sepedi_explanation}</span></button>)}</section>}
    {selectedLesson && <section className="learner-lesson"><h2>{language==="nso"?"A re ithuteng":"Let’s learn"}</h2>{lessons.filter(l=>l.id===selectedLesson).map(lesson=><article key={lesson.id}>{language==="nso"?<><h3>Tlhaloso ya Sepedi</h3><p>{lesson.sepedi_explanation}</p><h3>Mohlala wa go šoma</h3><p>{lesson.worked_example_sepedi??lesson.worked_example}</p></>:<><h3>English Mathematics terms</h3><p>{lesson.english_terms}</p><h3>Worked example</h3><p>{lesson.worked_example}</p></>}</article>)}<h2>{language==="nso"?"Boitlwaetšo":"Practice"}</h2>
      {questions.length===0?<div><p>Practice questions are not available for this lesson yet.</p><button type="button" className="small-action" onClick={()=>{setSelectedLesson("");setQuestions([]);setSelectedAnswer("");setAnswerResult(""); setAnswerResultSepedi("");setHasAnswered(false);}}>Back to lessons</button></div>:<article className="practice-question">
        <p className="question-count">{language==="nso"?"Potšišo":"Question"} {currentQuestionIndex+1} {language==="nso"?"go tše":"of"} {questions.length}</p>
        <h3>{language==="nso"?(questions[currentQuestionIndex]?.question_text_sepedi??questions[currentQuestionIndex]?.question_text):questions[currentQuestionIndex]?.question_text}</h3>
        <div className="answer-choices">{questions[currentQuestionIndex]?.options.map((option,optionIndex)=><label key={option} className={`answer-choice ${selectedAnswer===option?"selected":""}`}>
          <input type="radio" name="practice-answer" value={option} checked={selectedAnswer===option} disabled={hasAnswered || Boolean(learner && getPendingSubmissionOption(learner.learner_id, questions[currentQuestionIndex].id))} onChange={()=>setSelectedAnswer(option)}/>{language==="nso"?(questions[currentQuestionIndex]?.options_sepedi?.[optionIndex]??option):option}
        </label>)}</div>
        {!hasAnswered?<button type="button" className="account-button practice-submit" disabled={!selectedAnswer||answerSubmitting} onClick={()=>answer(questions[currentQuestionIndex].id,selectedAnswer)}>{answerSubmitting?(language==="nso"?"E a hlahloba…":"Checking…"):(language==="nso"?"Lekola karabo":"Check answer")}</button>:<>
          <p className="account-success" role="status">{language==="nso"?(answerResultSepedi||answerResult):answerResult}</p>
          <button type="button" className="account-button practice-submit" onClick={()=>{if(currentQuestionIndex<questions.length-1){setCurrentQuestionIndex(index=>index+1);setSelectedAnswer(learner ? getPendingSubmissionOption(learner.learner_id, questions[currentQuestionIndex+1].id) : "");setAnswerResult(""); setAnswerResultSepedi("");setHasAnswered(false);}else{setSelectedLesson("");setSelectedAnswer("");setAnswerResult(""); setAnswerResultSepedi("");setHasAnswered(false);}}}>{currentQuestionIndex<questions.length-1?(language==="nso"?"Potšišo ye e latelago":"Next question"):(language==="nso"?"Bona kgatelopele":"View progress")}</button>
        </>}
      </article>}
      <section className="lesson-feedback"><h3>Help us improve this lesson</h3>
        <label>What needs attention?<select value={feedbackCategory} onChange={e=>setFeedbackCategory(e.target.value)}><option>Sepedi wording</option><option>Mathematics explanation</option><option>Other issue</option></select></label>
        <label>Optional note<textarea maxLength={300} value={feedbackNote} onChange={e=>setFeedbackNote(e.target.value)} placeholder="Tell us what was confusing (no personal information)." /></label>
        <button type="button" className="small-action" disabled={feedbackSubmitting} onClick={submitFeedback}>{feedbackSubmitting?"Sending…":"Send feedback"}</button>
        {feedbackMessage&&<p className={feedbackMessage.startsWith("Feedback wasn’t sent")?"account-error":"account-success"} role={feedbackMessage.startsWith("Feedback wasn’t sent")?"alert":"status"}>{feedbackMessage}</p>}
      </section>
    </section>}
  </Shell>;

  return <Shell title="Learner access" subtitle="Pair a new learner device or sign in with your learner profile.">
    <div className="account-tabs"><button className={mode==="pair"?"active":""} onClick={()=>setMode("pair")}>Pair this device</button><button className={mode==="login"?"active":""} onClick={()=>setMode("login")}>Learner log in</button></div>
    <form className="account-form" onSubmit={submit}>
      {mode==="pair" ? <><label>Pairing ID<input value={pairingId} onChange={e=>setPairingId(e.target.value)} required /></label><label>8-character pairing code<input value={code} onChange={e=>setCode(e.target.value.toUpperCase())} required minLength={8} maxLength={8} /></label><label>Create a 4-digit PIN<input inputMode="numeric" pattern="[0-9]{4}" type="password" value={pin} onChange={e=>setPin(e.target.value)} required minLength={4} maxLength={4} /></label></> : <><label>Learner profile ID<input value={learnerId} onChange={e=>setLearnerId(e.target.value)} required /></label><label>4-digit PIN<input inputMode="numeric" pattern="[0-9]{4}" type="password" value={pin} onChange={e=>setPin(e.target.value)} required minLength={4} maxLength={4} /></label></>}
      <ErrorMessage message={error} />{success && <p className="account-success" role="status">{success}</p>}
      <button className="account-button" disabled={busy}>{busy?"Please wait…":mode==="pair"?"Pair learner device":"Log in as learner"}</button>
    </form>
    <p className="account-switch"><Link to="/">Back to home</Link></p>
  </Shell>;
}