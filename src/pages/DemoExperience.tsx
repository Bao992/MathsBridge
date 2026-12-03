import { useMemo, useState } from "react";
import { Link } from "../app/Router";
import "./DemoExperience.css";

const demoTopic = {
  id: "demo-grade4-division",
  title: "Division • Go aroganya",
  description: "A synthetic Grade 4 demonstration topic. Not approved curriculum.",
  lesson: {
    title: "Sharing equally",
    sepedi: "Ge re aroganya, re aba palo ka go lekana go batho goba dihlopha. A re aroganyeng dilo tše 12 ka dihlopha tše 3.",
    terms: "Division = go aroganya; equal groups = dihlopha tše di lekanago; quotient = karabo ya go aroganya.",
    example: "12 ÷ 3 = 4. Re ka aba dilo tše 12 ka dihlopha tše 3. Sehlopha se sengwe le se sengwe se hwetša tše 4."
  },
  questions: [
    { id: "demo-q1", prompt: "12 ÷ 3 = ?", options: ["3", "4", "5"], answer: "4", explanation: "12 shared equally into 3 groups gives 4 in each group." },
    { id: "demo-q2", prompt: "15 ÷ 5 = ?", options: ["2", "3", "5"], answer: "3", explanation: "Five equal groups of 3 make 15." }
  ]
};

type Attempt = { question: string; selected: string; correct: boolean };
export function DemoExperiencePage() {
  const [view, setView] = useState<"learner" | "caregiver">("learner");
  const [selectedTopic, setSelectedTopic] = useState(false);
  const [showLesson, setShowLesson] = useState(false);
  const [questionIndex, setQuestionIndex] = useState(0);
  const [selectedAnswer, setSelectedAnswer] = useState("");
  const [attempts, setAttempts] = useState<Attempt[]>([]);
  const [feedback, setFeedback] = useState("");
  const currentQuestion = demoTopic.questions[questionIndex];
  const accuracy = useMemo(() => attempts.length ? Math.round(attempts.filter(a => a.correct).length / attempts.length * 100) : 0, [attempts]);
  function submitAnswer() {
    if (!selectedAnswer || attempts.some(a => a.question === currentQuestion.id)) return;
    setAttempts(current => [...current, { question: currentQuestion.id, selected: selectedAnswer, correct: selectedAnswer === currentQuestion.answer }]);
    setFeedback(selectedAnswer === currentQuestion.answer ? "Correct! O šomile gabotse." : currentQuestion.explanation);
  }
  function nextQuestion() {
    setQuestionIndex(index => Math.min(index + 1, demoTopic.questions.length - 1));
    setSelectedAnswer("");
    setFeedback("");
  }
  function resetDemo() {
    setSelectedTopic(false); setShowLesson(false); setQuestionIndex(0); setSelectedAnswer(""); setAttempts([]); setFeedback("");
    setView("learner");
  }
  return <main className="demo-page">
    <header className="demo-header"><Link to="/" className="demo-brand">MathsBridge <span>Sepedi • English</span></Link><Link to="/learner">Real learner sign-in</Link></header>
    <section className="demo-notice" role="note">
      <strong>DEMONSTRATION MODE — SYNTHETIC CONTENT</strong>
      <p>This is a self-contained demonstration. It does not sign in, call Supabase, save learner records or publish curriculum. The sample lesson is illustrative and has not been reviewed for CAPS or Sepedi accuracy.</p>
    </section>
    <div className="demo-switch" role="group" aria-label="Demonstration view">
      <button className={view === "learner" ? "active" : ""} onClick={() => setView("learner")}>Learner view</button>
      <button className={view === "caregiver" ? "active" : ""} onClick={() => setView("caregiver")}>Caregiver view</button>
    </div>
    {view === "learner" ? <section className="demo-panel">
      <p className="demo-eyebrow">GRADE 4 MATHEMATICS · SAMPLE LEARNER</p>
      <h1>Dumela, Thabo!</h1>
      <p>Your learning space · Kgetha sehlogo sa gago sa go ithuta.</p>
      <div className="demo-progress-summary"><span>Practice attempts</span><strong>{attempts.length}</strong><span>Accuracy</span><strong>{accuracy}%</strong></div>
      <h2>Topics • Dihlogo</h2>
      <button className="demo-topic" onClick={() => { setSelectedTopic(true); setShowLesson(false); }}>
        <strong>{demoTopic.title}</strong><span>{demoTopic.description}</span>
      </button>
      {selectedTopic && <section className="demo-subsection">
        <h2>Lessons • Dithuto</h2>
        <button className="demo-topic" onClick={() => setShowLesson(true)}><strong>{demoTopic.lesson.title}</strong><span>Sepedi explanation · English terms · Worked example</span></button>
      </section>}
      {showLesson && <section className="demo-subsection demo-lesson">
        <h2>Let’s learn • A re ithuteng</h2>
        <h3>Sepedi explanation</h3><p>{demoTopic.lesson.sepedi}</p>
        <h3>English Mathematics terms</h3><p>{demoTopic.lesson.terms}</p>
        <h3>Worked example</h3><p>{demoTopic.lesson.example}</p>
        <h2>Practice • Itlwaetše</h2>
        {demoTopic.questions.map((question, index) => <div key={question.id} className="demo-question">
          <p>Question {index + 1} of {demoTopic.questions.length}</p><h3>{question.prompt}</h3>
          {question.options.map(option => <label className="demo-option" key={option}><input type="radio" name={question.id} value={option} checked={questionIndex === index && selectedAnswer === option} disabled={attempts.some(a => a.question === question.id)} onChange={() => { setQuestionIndex(index); setSelectedAnswer(option); setFeedback(""); }} />{option}</label>)}
          {questionIndex === index && !attempts.some(a => a.question === question.id) && <button className="demo-primary" disabled={!selectedAnswer} onClick={submitAnswer}>Check answer</button>}
          {attempts.find(a => a.question === question.id) && <p className="demo-result" role="status">{attempts.find(a => a.question === question.id)?.correct ? "Correct!" : question.explanation}</p>}
          {questionIndex === index && feedback && <p className="demo-result" role="status">{feedback}</p>}
          {index === questionIndex && index < demoTopic.questions.length - 1 && attempts.some(a => a.question === question.id) && <button className="demo-primary" onClick={nextQuestion}>Next question</button>}
        </div>)}
      </section>}
      <button className="demo-reset" onClick={resetDemo}>Reset demonstration</button>
    </section> : <section className="demo-panel">
      <p className="demo-eyebrow">CAREGIVER OVERVIEW · SYNTHETIC DATA</p>
      <h1>Thabo’s learning progress</h1>
      <p>Grade 4 · Linked learner (demonstration only)</p>
      <div className="demo-progress-summary"><span>Practice attempts</span><strong>{attempts.length}</strong><span>Correct answers</span><strong>{attempts.filter(a => a.correct).length}</strong><span>Accuracy</span><strong>{accuracy}%</strong></div>
      <h2>Progress by topic</h2>
      <article className="demo-topic"><strong>{demoTopic.title}</strong><span>{attempts.length ? "In progress" : "Ready to begin"}</span><p>{attempts.filter(a => a.correct).length} of {attempts.length} correct · {accuracy}% accuracy</p></article>
      <h2>Recent practice</h2>
      {attempts.length ? attempts.map((attempt, index) => <article className="demo-attempt" key={attempt.question}><strong>Question {index + 1}</strong><span>{attempt.selected} · {attempt.correct ? "Correct" : "Incorrect"}</span></article>) : <p>No practice activity yet. Complete a question in Learner view to see progress update here.</p>}
      <button className="demo-reset" onClick={() => setView("learner")}>Return to learner view</button>
    </section>}
    <footer className="demo-footer">Synthetic, in-memory demonstration only · Real learner data remains protected by the authenticated learner API.</footer>
  </main>;
}
