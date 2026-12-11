// Rozgar Pakistan Update LMS — backend API
// Express + Postgres (Supabase). Free tiers only: Vercel (serverless API + frontend) + Supabase.
// Run locally:  npm install && npm start   (needs DATABASE_URL in .env)
//
// Auth is plain username/password with bcrypt + JWT — no Supabase Auth —
// exactly like the current LMS, but accounts now live in Postgres, so a
// student can log in from ANY device (that was the whole point of this version).
require("dotenv").config();
const express = require("express");
const cors = require("cors");
const db = require("./db");
const {
  signToken,
  publicUser,
  adminUser,
  hashPassword,
  checkPassword,
  findByLogin,
  authRequired,
  adminRequired,
} = require("./auth");

const app = express();
app.use(cors());
app.use(express.json({ limit: "10mb" }));

// Display order of subjects everywhere (course view, handouts, mock test):
// 1. English, 2. ASF Act, 3. Pak Study, 4. General Knowledge,
// 5. Mathematics, 6. Islamiat. (Schedule restructure, Dec 2026 — English
// first, then ASF Act, then Pak Study.) The seed data keeps its own `sort`
// values; the API orders by this list so the live database needs no data
// migration.
const SUBJECT_ORDER = ["english", "pakstudy", "asf", "gk", "maths", "islamiat"];
const SUBJECT_ORDER_SQL =
  "CASE s.id WHEN 'english' THEN 0 WHEN 'pakstudy' THEN 1 WHEN 'asf' THEN 2 WHEN 'gk' THEN 3 WHEN 'maths' THEN 4 WHEN 'islamiat' THEN 5 ELSE 6 END";

// ---------- helpers ----------
function stripAnswers(rows) {
  return rows.map((r) => ({
    id: r.id,
    subject_id: r.subject_id,
    topic_idx: r.topic_idx,
    question: r.question,
    options: r.options,
  }));
}

async function getWeeklyBank(subjectId) {
  const { rows } = await db.query(
    "SELECT * FROM questions WHERE subject_id = $1 AND kind = 'weekly' ORDER BY sort",
    [subjectId]
  );
  return rows;
}

// ---------- password policy (new accounts / new passwords only) ----------
// A password must be at least 8 characters with one capital letter, one
// number and one special character (for example @). Existing accounts are
// NOT changed — the rule only applies when a password is created or reset.
function passwordIssues(pw) {
  const issues = [];
  if (!pw || pw.length < 8) issues.push("at least 8 characters");
  if (!/[A-Z]/.test(pw || "")) issues.push("one capital letter (A-Z)");
  if (!/[0-9]/.test(pw || "")) issues.push("one number (0-9)");
  if (!/[^A-Za-z0-9]/.test(pw || "")) issues.push("one special character (for example @)");
  return issues;
}
function passwordError(pw) {
  const issues = passwordIssues(pw);
  if (!issues.length) return null;
  return "Password must have " + issues.join(", ") + ".";
}

// ---------- settings ----------
// Key/value settings (e.g. mock_open_date). The table is created on first
// boot if it is missing, so a fresh deploy works without a migration.
async function initSettings() {
  try {
    await db.query("CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT)");
  } catch (e) {
    console.log("Settings table init skipped:", e.message);
  }
}
async function getSetting(key) {
  const { rows } = await db.query("SELECT value FROM settings WHERE key = $1", [key]);
  return rows.length ? rows[0].value : null;
}

// ---------- sequential topic locking + date gate ----------
// Today's date in Pakistan time (the server runs on UTC; the schedule is
// in PKT). "2026-12-07" -> "7 December 2026".
function todayPKT() {
  return new Date(Date.now() + 5 * 60 * 60 * 1000).toISOString().slice(0, 10);
}
function isoDate(v) {
  if (!v) return null;
  if (v instanceof Date) return v.toISOString().slice(0, 10);
  const s = String(v);
  return /^\d{4}-\d{2}-\d{2}/.test(s) ? s.slice(0, 10) : null;
}
function formatDateLong(iso) {
  const months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
  const p = String(iso || "").split("-");
  if (p.length !== 3) return iso;
  const d = parseInt(p[2], 10), m = parseInt(p[1], 10);
  if (!months[m - 1] || isNaN(d)) return iso;
  return d + " " + months[m - 1] + " " + p[0];
}

// The topic's open date (topics.topic_date, YYYY-MM-DD). Older display
// strings ("Monday, 7 December 2026") return null, so the gate only
// applies once the schedule migration has set ISO dates.
async function topicOpenDate(subjectId, topicIdx) {
  try {
    const { rows } = await db.query(
      "SELECT topic_date FROM topics WHERE subject_id = $1 AND idx = $2",
      [subjectId, +topicIdx]
    );
    return rows.length ? isoDate(rows[0].topic_date) : null;
  } catch (e) {
    return null;
  }
}

// Full lock check: date gate first (nothing opens before its set time),
// then the sequential rule. Admins bypass both.
async function topicGate(studentId, subjectId, topicIdx, isAdmin) {
  if (isAdmin) return { ok: true };
  const openDate = await topicOpenDate(subjectId, topicIdx);
  if (openDate && openDate > todayPKT()) return { ok: false, reason: "date", openDate };
  if (+topicIdx <= 0) return { ok: true };
  const { rows } = await db.query(
    "SELECT topic_idx, done FROM progress WHERE student_id = $1 AND subject_id = $2 AND topic_idx IN ($3, $4)",
    [studentId, subjectId, +topicIdx, +topicIdx - 1]
  );
  const done = {};
  rows.forEach((r) => {
    done[r.topic_idx] = r.done;
  });
  if (done[+topicIdx] || done[+topicIdx - 1]) return { ok: true };
  return { ok: false, reason: "sequence" };
}
// Topic N is open only when topic N-1 is marked complete, or when the topic
// itself is already complete, AND its open date has arrived. Topic 0 is
// always open once its date arrives. (The backend enforces the same rule
// the frontend shows.)
async function isTopicUnlocked(studentId, subjectId, topicIdx, isAdmin) {
  return (await topicGate(studentId, subjectId, topicIdx, !!isAdmin)).ok;
}
function lockError() {
  return { error: "Pehle upar wale lectures dekhein — complete the previous lecture first." };
}
function dateLockError(subjectId, topicIdx, openDate) {
  return { error: "Lecture " + (+topicIdx + 1) + " opens on " + formatDateLong(openDate) + " — us date se pehle nahi khulega." };
}
// The right lock message for a topic: the opening date when date-locked,
// otherwise the sequence message. Returns null when the topic is open.
async function lockErrorFor(studentId, subjectId, topicIdx, isAdmin) {
  const g = await topicGate(studentId, subjectId, topicIdx, !!isAdmin);
  if (g.ok) return null;
  return g.reason === "date" ? dateLockError(subjectId, topicIdx, g.openDate) : lockError();
}

// A lecture quiz counts as attempted when a quiz_attempts row exists for
// that topic's lecture quiz (lec:<subject>:<topic>:<lecture> or asflec:<topic>).
async function hasLectureQuizAttempt(studentId, subjectId, topicIdx) {
  const pattern = subjectId === "asf"
    ? "asflec:" + (+topicIdx)
    : "lec:" + subjectId + ":" + (+topicIdx) + ":%";
  const { rows } = await db.query(
    "SELECT 1 FROM quiz_attempts WHERE student_id = $1 AND quiz_key LIKE $2 LIMIT 1",
    [studentId, pattern]
  );
  return rows.length > 0;
}

// First topic (0..upto) the student has NOT marked complete, or null when
// all of them are done. Progress is the source of truth; a missing row (or
// done=false) counts as not done. Used to gate mock tests and weekly quizzes
// behind lecture completion.
async function firstIncompleteTopic(studentId, subjectId, upto) {
  const { rows } = await db.query(
    "SELECT topic_idx FROM progress WHERE student_id = $1 AND subject_id = $2 AND done = true AND topic_idx <= $3",
    [studentId, subjectId, upto]
  );
  const done = {};
  rows.forEach((r) => {
    done[+r.topic_idx] = true;
  });
  for (let i = 0; i <= upto; i++) if (!done[i]) return i;
  return null;
}

// ---------- full mock test gating ----------
// The Full Mock Test stays closed until the admin sets an opening date
// (settings key mock_open_date, 'YYYY-MM-DD'; no row = closed). How many
// times a student may take it is the mock_max_attempts setting (default 1,
// admin may set 2 or 3). Attempts are counted from quiz_attempts
// (attempt_count); resetting a student deletes that row + their mock result.
async function mockMaxAttempts() {
  const raw = await getSetting("mock_max_attempts");
  const n = parseInt(raw, 10);
  return Number.isFinite(n) ? Math.min(3, Math.max(1, n)) : 1;
}
async function mockAttemptsUsed(studentId) {
  if (!studentId) return 0;
  const prev = await db.query(
    "SELECT attempt_count FROM quiz_attempts WHERE student_id = $1 AND quiz_key = 'mock:full' LIMIT 1",
    [studentId]
  );
  if (!prev.rows.length) return 0;
  return Math.max(1, +prev.rows[0].attempt_count || 1);
}
async function mockStatus(studentId) {
  const openDate = await getSetting("mock_open_date");
  const maxAttempts = await mockMaxAttempts();
  const attemptsUsed = await mockAttemptsUsed(studentId);
  const today = new Date().toISOString().slice(0, 10);
  const isOpen = !!openDate && openDate <= today;
  return {
    open_date: openDate,
    is_open: isOpen,
    attempted: attemptsUsed >= maxAttempts,
    attempts_used: attemptsUsed,
    max_attempts: maxAttempts,
  };
}

// ---------- public ----------
app.get("/", (req, res) => {
  res.json({
    name: "Rozgar Pakistan Update LMS API",
    version: "1.0.0",
    note: "Free ASF test preparation — login with your username/email + password.",
  });
});

app.get("/api/health", async (req, res) => {
  try {
    await db.query("SELECT 1");
    res.json({ ok: true, db: "connected" });
  } catch (e) {
    res.status(500).json({ ok: false, db: "error", error: e.message });
  }
});

// Self-registration is CLOSED (user decision 2026-12-04 — it was never
// approved; 46 students self-registered on 2026-12-04 while it was live).
// Students are created ONLY by the admin via POST /api/admin/students
// (and the admin bulk-create path). This route stays so a direct POST gets
// a clear 403 instead of a silent 404 — it creates nothing.
app.post("/api/auth/register", async (req, res) => {
  return res.status(403).json({ error: "Registration is closed — ask the admin to create your account." });
});

// Short human device label from a User-Agent header — "Android / Chrome
// Mobile", "Windows / Chrome", "iPhone / Safari". Only the short label is
// stored in login_logs; the raw User-Agent string is never stored, and
// neither is the IP address.
function deviceLabel(ua) {
  ua = ua || "";
  var os = "Unknown device";
  if (/Android/i.test(ua)) os = "Android";
  else if (/iPad/i.test(ua)) os = "iPad";
  else if (/iPhone|iPod/i.test(ua)) os = "iPhone";
  else if (/Windows/i.test(ua)) os = "Windows";
  else if (/Macintosh|Mac OS X/i.test(ua)) os = "Mac";
  else if (/Linux/i.test(ua)) os = "Linux";
  var browser = "";
  if (/Edg\//i.test(ua)) browser = "Edge";
  else if (/OPR\/|Opera/i.test(ua)) browser = "Opera";
  else if (/Chrome\//i.test(ua)) browser = "Chrome";
  else if (/Firefox\//i.test(ua)) browser = "Firefox";
  else if (/Safari\//i.test(ua)) browser = "Safari";
  if (!browser) return os;
  // "Mobile" only matters on Android (desktop-mode Chrome on a phone
  // reports the same UA without it); iPhone/iPad are mobile by nature.
  var mobile = os === "Android" && /Mobile/i.test(ua) ? " Mobile" : "";
  return os + " / " + browser + mobile;
}

app.post("/api/auth/login", async (req, res) => {
  try {
    const { identifier, password } = req.body || {};
    if (!identifier || !password) {
      return res.status(400).json({ error: "Enter your email/username and password." });
    }
    await ensureAdmin();
    const row = await findByLogin(identifier.trim());
    if (!row || !(await checkPassword(password, row.password_hash))) {
      return res.status(401).json({ error: "Wrong email/username or password." });
    }
    if (row.status && row.status.toLowerCase() !== "active") {
      return res.status(403).json({ error: "Your account is inactive. Contact the admin on WhatsApp." });
    }
    const user = publicUser(row);
    // Record the login (who, when, which device) for the Admin Panel's
    // "Recent Logins" list. A logging failure must NEVER break the login
    // itself, so this is inside try/catch and only logs to the console.
    // Failed logins are never logged — this runs only after a successful
    // password check. Admin logins are logged too (the admin is a row in
    // students, same as everyone).
    try {
      await db.query("INSERT INTO login_logs (student_id, device) VALUES ($1, $2)", [row.id, deviceLabel(req.headers["user-agent"])]);
    } catch (e) {
      console.error("login log failed:", e && e.message ? e.message : e);
    }
    res.json({ user, token: signToken(user) });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Login failed. Please try again." });
  }
});

app.get("/api/courses", async (req, res) => {
  const { rows } = await db.query("SELECT id, name, description FROM courses ORDER BY sort");
  res.json(rows);
});

app.get("/api/socials", async (req, res) => {
  const { rows } = await db.query("SELECT label, url FROM socials ORDER BY sort");
  // A stable key per link (the frontend matches on it). All four links are
  // verified live profiles of @rozgarpakistanupdate.
  res.json(rows.map((r) => {
    const l = (r.label || "").toLowerCase();
    const key = l.includes("whatsapp") ? "whatsapp"
      : l.includes("facebook") ? "facebook"
      : l.includes("instagram") ? "instagram"
      : l.includes("tiktok") ? "tiktok"
      : l.replace(/[^a-z0-9]+/g, "");
    return { label: r.label, url: r.url, key };
  }));
});

app.get("/api/announcements", async (req, res) => {
  const { rows } = await db.query("SELECT tag, title, text FROM announcements ORDER BY sort");
  res.json(rows);
});

app.get("/api/schedule", async (req, res) => {
  const plan = await db.query("SELECT day, title, detail FROM asf_plan ORDER BY sort");
  const weeks = await db.query("SELECT week, dates, subject_id, days, sunday FROM schedule_weeks ORDER BY sort");
  res.json({ asf_plan: plan.rows, weeks: weeks.rows });
});

// Full Mock Test status for the logged-in student: opening date, whether it
// is open today, and whether this student already attempted it.
app.get("/api/settings/mock", authRequired, async (req, res) => {
  res.json(await mockStatus(req.user.id));
});

// Admin: read / set the Full Mock Test opening date and max attempts.
// An empty date clears it and the mock test stays closed until a date is set.
app.get("/api/admin/settings", authRequired, adminRequired, async (req, res) => {
  res.json({
    mock_open_date: await getSetting("mock_open_date"),
    mock_max_attempts: await mockMaxAttempts(),
  });
});

app.post("/api/admin/settings", authRequired, adminRequired, async (req, res) => {
  const { mock_open_date, mock_max_attempts } = req.body || {};
  const val =
    mock_open_date && /^\d{4}-\d{2}-\d{2}$/.test(mock_open_date) ? mock_open_date : null;
  if (mock_open_date && !val) {
    return res.status(400).json({ error: "Date must be YYYY-MM-DD." });
  }
  let maxAttempts = await mockMaxAttempts();
  if (mock_max_attempts != null && mock_max_attempts !== "") {
    const n = parseInt(mock_max_attempts, 10);
    if (!Number.isFinite(n) || n < 1 || n > 3) {
      return res.status(400).json({ error: "Max attempts must be 1, 2 or 3." });
    }
    maxAttempts = n;
  }
  await db.query(
    "INSERT INTO settings (key, value) VALUES ('mock_open_date', $1) ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value",
    [val]
  );
  await db.query(
    "INSERT INTO settings (key, value) VALUES ('mock_max_attempts', $1) ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value",
    [String(maxAttempts)]
  );
  res.json({ mock_open_date: val, mock_max_attempts: maxAttempts });
});

// Admin: reset one student's Full Mock Test attempt (their attempt row and
// their mock result are deleted, so they can take it again).
app.post("/api/admin/mock/reset", authRequired, adminRequired, async (req, res) => {
  const { student_id } = req.body || {};
  if (!student_id) return res.status(400).json({ error: "student_id is required." });
  const target = await db.query("SELECT id, name FROM students WHERE id = $1", [student_id]);
  if (!target.rows.length) return res.status(404).json({ error: "Student not found." });
  const att = await db.query(
    "DELETE FROM quiz_attempts WHERE student_id = $1 AND quiz_key = 'mock:full'",
    [student_id]
  );
  const resDel = await db.query(
    "DELETE FROM results WHERE student_id = $1 AND kind = 'mock'",
    [student_id]
  );
  res.json({ ok: true, student: target.rows[0].name, attempts_deleted: att.rowCount || 0, results_deleted: resDel.rowCount || 0 });
});

// ---------- student (logged in) ----------
app.get("/api/me", authRequired, async (req, res) => {
  const { rows } = await db.query("SELECT * FROM students WHERE id = $1", [req.user.id]);
  if (!rows.length) return res.status(404).json({ error: "Account not found." });
  res.json(publicUser(rows[0]));
});

app.get("/api/subjects", authRequired, async (req, res) => {
  const { rows } = await db.query(
    `SELECT s.*,
       (SELECT COUNT(*) FROM topics t WHERE t.subject_id = s.id) AS topic_count,
       (SELECT COUNT(*) FROM lectures l JOIN topics t ON t.id = l.topic_id WHERE t.subject_id = s.id) AS lecture_count,
       (SELECT COUNT(*) FROM questions q WHERE q.subject_id = s.id AND q.kind = 'lecture') AS mcq_count
     FROM subjects s ORDER BY ${SUBJECT_ORDER_SQL}`
  );
  res.json(rows);
});

// Handout notes must never expose internal source/file references
// (e.g. "see seed/mcqs/english-lecture-01-quiz.json") to students.
// Keep the useful part only: "Quiz for this lecture: 10 MCQs."
function cleanNoteText(text) {
  return String(text || "")
    .replace(/Handout source:[^.]*\.\s*/gi, "")
    .replace(/\s*\(see\s+seed\/[^)]+\)/gi, "")
    .replace(/\s*see\s+`?seed\/[^\s.`]+`?\.?/gi, "")
    .trim();
}

app.get("/api/subjects/:id", authRequired, async (req, res) => {
  const { rows } = await db.query("SELECT * FROM subjects WHERE id = $1", [req.params.id]);
  if (!rows.length) return res.status(404).json({ error: "Subject not found." });
  const subject = rows[0];
  const topics = await db.query(
    "SELECT id, idx, title, topic_date FROM topics WHERE subject_id = $1 ORDER BY idx",
    [subject.id]
  );
  // One bulk query per related table, run in parallel — the old code did 3
  // sequential round-trips per topic (lectures, notes, MCQ count), i.e. 30+
  // queries for a 10-topic subject, which is why the course page loaded so
  // slowly. This is 5 queries total no matter how many topics there are.
  const [lectures, notes, counts] = await Promise.all([
    db.query(
      `SELECT l.topic_id, l.idx, l.title, l.duration, l.youtube_id, l.drive_link, l.wistia_link, l.open_date FROM lectures l
       JOIN topics t ON t.id = l.topic_id WHERE t.subject_id = $1 ORDER BY t.idx, l.idx`,
      [subject.id]
    ),
    db.query(
      `SELECT n.topic_id, n.idx, n.text_en, n.text_ru FROM notes n
       JOIN topics t ON t.id = n.topic_id WHERE t.subject_id = $1 ORDER BY t.idx, n.idx`,
      [subject.id]
    ),
    db.query(
      "SELECT topic_id, COUNT(*) AS c FROM questions WHERE subject_id = $1 AND kind = 'lecture' GROUP BY topic_id",
      [subject.id]
    ),
  ]);
  const byTopic = {};
  topics.rows.forEach((t) => {
    t.lectures = [];
    t.notes = [];
    t.mcq_count = 0;
    byTopic[t.id] = t;
  });
  lectures.rows.forEach((l) => {
    if (byTopic[l.topic_id]) {
      byTopic[l.topic_id].lectures.push({ idx: l.idx, title: l.title, duration: l.duration, youtube_id: l.youtube_id, drive_link: l.drive_link, wistia_link: l.wistia_link, open_date: l.open_date });
    }
  });
  notes.rows.forEach((n) => {
    if (byTopic[n.topic_id]) {
      byTopic[n.topic_id].notes.push({ idx: n.idx, text_en: cleanNoteText(n.text_en), text_ru: n.text_ru });
    }
  });
  counts.rows.forEach((c) => {
    if (byTopic[c.topic_id]) byTopic[c.topic_id].mcq_count = +c.c;
  });
  subject.topics = topics.rows;
  res.json(subject);
});

// Weekly quiz bank (10 questions) — answers are NOT sent; scoring is server-side.
app.get("/api/questions", authRequired, async (req, res) => {
  const subject = req.query.subject;
  if (!subject) return res.status(400).json({ error: "subject is required." });
  res.json(stripAnswers(await getWeeklyBank(subject)));
});

// Lecture quiz (non-ASF subjects): 5 questions, same rotation as the current LMS.
// Weekly quiz (10 questions, 10 minutes — same as the current LMS).
// Locked until the student has marked Topic 1 of that subject complete —
// a student who never took Lecture 1 must not be able to attempt it.
// Admins bypass the lock (the admin tests as admin).
app.get("/api/quizzes/weekly", authRequired, async (req, res) => {
  const subject = req.query.subject;
  if (!subject) return res.status(400).json({ error: "subject is required." });
  if (req.user.role !== "admin") {
    const missing = await firstIncompleteTopic(req.user.id, subject, 0);
    if (missing !== null) {
      return res.status(403).json({ error: "Weekly Quiz is locked — pehle Topic 1 complete karo, phir Weekly Quiz khulega." });
    }
  }
  const bank = await getWeeklyBank(subject);
  if (!bank.length) return res.status(404).json({ error: "No questions for this subject." });
  res.json({ title: subject + " — Weekly Quiz", time_minutes: 10, questions: stripAnswers(bank) });
});

// Lecture quiz (non-ASF subjects): serves the lecture's OWN MCQs — every
// lecture has 10, 15 or 20 MCQs with English + Roman Urdu explanations.
// Time: 1 minute per MCQ. (Schedule restructure, Dec 2026: before this,
// the endpoint served 5 rotating questions from the weekly bank, which
// were not the lecture's own questions.)
app.get("/api/quizzes/lecture", authRequired, async (req, res) => {
  const { subject, topic, lecture } = req.query;
  const err = await lockErrorFor(req.user.id, subject, +topic, req.user.role === "admin");
  if (err) return res.status(403).json(err);
  const { rows } = await db.query(
    "SELECT * FROM questions WHERE subject_id = $1 AND kind = 'lecture' AND topic_idx = $2 ORDER BY sort",
    [subject, +topic]
  );
  if (rows.length) {
    return res.json({ title: subject + " lecture quiz", time_minutes: rows.length, questions: stripAnswers(rows) });
  }
  // Fallback for subjects with no lecture MCQs of their own yet (GK,
  // Maths, Islamiat): 5 questions from the subject's weekly bank, as
  // before. Pak Study has neither yet, so it still 404s until its MCQs
  // are written.
  const bank = await getWeeklyBank(subject);
  if (!bank.length) return res.status(404).json({ error: "No quiz for this lecture yet." });
  const { rows: topics } = await db.query(
    "SELECT id, idx FROM topics WHERE subject_id = $1 ORDER BY idx",
    [subject]
  );
  let n = 0;
  for (const t of topics) {
    const lecCount = (await db.query("SELECT COUNT(*) AS c FROM lectures WHERE topic_id = $1", [t.id])).rows[0].c;
    for (let j = 0; j < lecCount; j++) {
      if (t.idx < +topic || (t.idx === +topic && j < +lecture)) n++;
    }
  }
  const start = (n * 3) % bank.length;
  const qs = [];
  for (let k = 0; k < 5; k++) qs.push(bank[(start + k) % bank.length]);
  res.json({ title: subject + " lecture quiz", time_minutes: 5, questions: stripAnswers(qs) });
});

// ASF lecture quiz: the topic's own MCQs.
app.get("/api/quizzes/asf-lecture", authRequired, async (req, res) => {
  const topic = +req.query.topic;
  const err = await lockErrorFor(req.user.id, "asf", topic, req.user.role === "admin");
  if (err) return res.status(403).json(err);
  const { rows } = await db.query(
    "SELECT * FROM questions WHERE subject_id = 'asf' AND kind = 'lecture' AND topic_idx = $1 ORDER BY sort",
    [topic]
  );
  if (!rows.length) return res.status(404).json({ error: "No quiz for this lecture." });
  res.json({ title: "ASF Act lecture quiz", time_minutes: rows.length, questions: stripAnswers(rows) });
});

// ASF mock tests: 1 = Lectures 1-6 (50 MCQs), 2 = full ASF Act (50 MCQs).
// Locked behind lecture completion — Mock 1 needs Lectures 1–6 marked
// complete, Mock 2 needs Lectures 1–9 — and behind the mock's open date
// (20 / 27 December 2026). Admins bypass both locks. The 50 questions
// come from the subject_mocks row's question_ids (set by the migration);
// without it, the endpoint falls back to all of the covered lectures.
app.get("/api/quizzes/asf-mock", authRequired, async (req, res) => {
  const n = +req.query.n || 1;
  const upto = n === 1 ? 6 : 9;
  if (req.user.role !== "admin") {
    const missing = await firstIncompleteTopic(req.user.id, "asf", upto - 1);
    if (missing !== null) {
      return res.status(403).json({
        error:
          "Mock Test " + n + " ke liye Lectures 1–" + upto + " complete hone chahiye — pehle Lecture " + (missing + 1) + " complete karo.",
      });
    }
  }
  const title = n === 1 ? "ASF Act — Mock Test 1" : "ASF Act — Mock Test 2 (Full)";
  const { rows: mocks } = await db.query(
    "SELECT open_date, question_ids FROM subject_mocks WHERE subject_id = 'asf' AND title = $1 ORDER BY created_at DESC LIMIT 1",
    [title]
  );
  if (mocks.length && req.user.role !== "admin") {
    const open = isoDate(mocks[0].open_date);
    if (open && open > todayPKT()) {
      return res.status(403).json({ error: "Mock Test " + n + " opens on " + formatDateLong(open) + "." });
    }
  }
  let rows;
  if (mocks.length && Array.isArray(mocks[0].question_ids) && mocks[0].question_ids.length) {
    const { rows: picked } = await db.query(
      "SELECT * FROM questions WHERE id = ANY($1::uuid[])",
      [mocks[0].question_ids]
    );
    const byId = {};
    picked.forEach((q) => { byId[q.id] = q; });
    rows = mocks[0].question_ids.map((id) => byId[id]).filter(Boolean);
  } else {
    const all = await db.query(
      "SELECT * FROM questions WHERE subject_id = 'asf' AND kind = 'lecture' AND topic_idx < $1 ORDER BY topic_idx, sort",
      [upto]
    );
    rows = all.rows;
  }
  res.json({ title: "ASF Act Mock Test " + n, time_minutes: rows.length, questions: stripAnswers(rows) });
});

// Full mock test: 10 questions from each of the 5 subjects = 50 MCQs, 30 minutes.
// Closed until the admin sets an opening date, and each student gets
// mock_max_attempts attempts (default 1).
app.get("/api/mock", authRequired, async (req, res) => {
  const status = await mockStatus(req.user.id);
  if (status.attempted) {
    return res.status(400).json({
      error:
        "You have used all " + status.max_attempts + " attempt" +
        (status.max_attempts > 1 ? "s" : "") + " of the Full Mock Test.",
    });
  }
  if (!status.is_open) {
    return res.status(403).json({
      error: status.open_date
        ? "The Full Mock Test opens on " + status.open_date + "."
        : "The Full Mock Test is closed. The admin will announce the opening date.",
    });
  }
  const questions = [];
  for (const s of SUBJECT_ORDER) {
    const bank = await getWeeklyBank(s);
    questions.push(...stripAnswers(bank));
  }
  res.json({ title: "Full Mock Test — ASF written test pattern", time_minutes: 30, questions });
});

// ---------- per-subject mock tests (admin-created) ----------
// A subject mock has its own title, question count (from that subject's
// bank), open date and max attempts, and can go to all students or only
// specific ones (assigned_to = array of student ids; empty = everyone).
function mockVisibleTo(mock, studentId) {
  const list = mock.assigned_to || [];
  return !list.length || list.includes(studentId);
}
function mockIsOpen(mock) {
  if (!mock.open_date) return true; // no date = open at once
  // open_date arrives from Postgres as a Date object (or an ISO string);
  // compare ISO dates, not a Date against a string (that is always false).
  const open = isoDate(mock.open_date);
  if (!open) return true;
  return open <= todayPKT();
}

app.get("/api/subject-mocks", authRequired, async (req, res) => {
  // Deterministic order: open date first, then subject order, then
  // creation order. The old ORDER BY created_at DESC was not stable —
  // all four mocks were created by one migration in the same second, so
  // equal created_at values could come back in any order (and did change
  // after an admin date PATCH).
  const { rows } = await db.query(
    `SELECT * FROM subject_mocks ORDER BY open_date ASC NULLS LAST,
       CASE subject_id WHEN 'english' THEN 0 WHEN 'pakstudy' THEN 1 WHEN 'asf' THEN 2
         WHEN 'gk' THEN 3 WHEN 'maths' THEN 4 WHEN 'islamiat' THEN 5 ELSE 6 END,
       created_at ASC`
  );
  const mine = rows.filter((m) => mockVisibleTo(m, req.user.id));
  const out = [];
  for (const m of mine) {
    const att = await db.query(
      "SELECT attempt_count FROM quiz_attempts WHERE student_id = $1 AND quiz_key = $2 LIMIT 1",
      [req.user.id, "submock:" + m.id]
    );
    const used = att.rows.length ? Math.max(1, +att.rows[0].attempt_count || 1) : 0;
    out.push({
      id: m.id, subject_id: m.subject_id, title: m.title,
      question_count: m.question_count, open_date: m.open_date,
      max_attempts: m.max_attempts, is_open: mockIsOpen(m),
      attempts_used: used,
    });
  }
  res.json(out);
});

app.get("/api/subject-mocks/:id/questions", authRequired, async (req, res) => {
  const { rows } = await db.query("SELECT * FROM subject_mocks WHERE id = $1", [req.params.id]);
  if (!rows.length) return res.status(404).json({ error: "Mock test not found." });
  const m = rows[0];
  if (!mockVisibleTo(m, req.user.id)) {
    return res.status(403).json({ error: "This mock test is not assigned to you." });
  }
  if (!mockIsOpen(m)) {
    return res.status(403).json({ error: "This mock test opens on " + formatDateLong(isoDate(m.open_date)) + "." });
  }
  // The two ASF system mocks keep their lecture-completion lock (Mock 1:
  // Lectures 1-6, Mock 2: Lectures 1-9), like /api/quizzes/asf-mock.
  if (m.subject_id === "asf" && req.user.role !== "admin") {
    const upto = m.title === "ASF Act — Mock Test 2 (Full)" ? 8 : (m.title === "ASF Act — Mock Test 1" ? 5 : null);
    if (upto !== null) {
      const missing = await firstIncompleteTopic(req.user.id, "asf", upto);
      if (missing !== null) {
        return res.status(403).json({ error: "Is mock test ke liye Lectures 1–" + (upto + 1) + " complete hone chahiye — pehle Lecture " + (missing + 1) + " complete karo." });
      }
    }
  }
  const att = await db.query(
    "SELECT attempt_count FROM quiz_attempts WHERE student_id = $1 AND quiz_key = $2 LIMIT 1",
    [req.user.id, "submock:" + m.id]
  );
  const used = att.rows.length ? Math.max(1, +att.rows[0].attempt_count || 1) : 0;
  if (used >= (+m.max_attempts || 1)) {
    return res.status(400).json({ error: "You have used all " + m.max_attempts + " attempt" + (m.max_attempts > 1 ? "s" : "") + " of this mock test." });
  }
  // NEW (Dec 2026): a mock with an exact question selection serves exactly
  // those questions, in order (the 50-MCQ English/ASF/Pak Study mocks).
  // Otherwise fall back to the weekly-bank slice as before.
  let qs;
  if (Array.isArray(m.question_ids) && m.question_ids.length) {
    const { rows: picked } = await db.query(
      "SELECT * FROM questions WHERE id = ANY($1::uuid[])",
      [m.question_ids]
    );
    const byId = {};
    picked.forEach((q) => { byId[q.id] = q; });
    qs = stripAnswers(m.question_ids.map((id) => byId[id]).filter(Boolean));
    if (!qs.length) return res.status(404).json({ error: "This mock test has no questions yet." });
  } else {
    let bank = await getWeeklyBank(m.subject_id);
    if (!bank.length) {
      const lec = await db.query(
        "SELECT * FROM questions WHERE subject_id = $1 AND kind = 'lecture' ORDER BY topic_idx, sort",
        [m.subject_id]
      );
      bank = lec.rows;
    }
    if (!bank.length) return res.status(404).json({ error: "No questions for this subject yet." });
    qs = stripAnswers(bank.slice(0, Math.max(1, +m.question_count || bank.length)));
  }
  res.json({ title: m.title, time_minutes: qs.length, questions: qs });
});

app.get("/api/admin/subject-mocks", authRequired, adminRequired, async (req, res) => {
  // Same deterministic date order as the student-facing /api/subject-mocks
  // list (open date, then subject order, then creation order) — the old
  // ORDER BY created_at DESC was not stable because all four mocks were
  // created by one migration in the same second.
  const { rows } = await db.query(
    `SELECT * FROM subject_mocks ORDER BY open_date ASC NULLS LAST,
       CASE subject_id WHEN 'english' THEN 0 WHEN 'pakstudy' THEN 1 WHEN 'asf' THEN 2
         WHEN 'gk' THEN 3 WHEN 'maths' THEN 4 WHEN 'islamiat' THEN 5 ELSE 6 END,
       created_at ASC`
  );
  for (const m of rows) {
    const c = await db.query(
      "SELECT COUNT(DISTINCT student_id) AS c FROM quiz_attempts WHERE quiz_key = $1",
      ["submock:" + m.id]
    );
    m.students_attempted = +c.rows[0].c || 0;
  }
  res.json(rows);
});

app.post("/api/admin/subject-mocks", authRequired, adminRequired, async (req, res) => {
  const { subject_id, title, question_count, open_date, max_attempts, assigned_to } = req.body || {};
  if (!subject_id || !title) {
    return res.status(400).json({ error: "Subject and title are required." });
  }
  const n = parseInt(question_count, 10);
  if (!Number.isFinite(n) || n < 1 || n > 200) {
    return res.status(400).json({ error: "Question count must be between 1 and 200." });
  }
  const max = parseInt(max_attempts, 10);
  if (max_attempts != null && max_attempts !== "" && (!Number.isFinite(max) || max < 1 || max > 3)) {
    return res.status(400).json({ error: "Max attempts must be 1, 2 or 3." });
  }
  const date = open_date && /^\d{4}-\d{2}-\d{2}$/.test(open_date) ? open_date : null;
  if (open_date && !date) return res.status(400).json({ error: "Date must be YYYY-MM-DD." });
  const assigned = Array.isArray(assigned_to) ? assigned_to.filter(Boolean) : [];
  try {
    const { rows } = await db.query(
      `INSERT INTO subject_mocks (subject_id, title, question_count, open_date, max_attempts, assigned_to)
       VALUES ($1, $2, $3, $4, $5, $6::jsonb) RETURNING *`,
      [subject_id, title.trim(), n, date, Number.isFinite(max) ? max : 1, JSON.stringify(assigned)]
    );
    res.status(201).json(rows[0]);
  } catch (e) {
    console.error(e);
    res.status(400).json({ error: "Could not create the mock test. Check the subject." });
  }
});

// Admin: change a subject mock's open date / max attempts — e.g. move the
// English mock from 13 Dec to another day. Changing the date closes or
// reopens the mock at once (mockIsOpen reads the same column).
app.patch("/api/admin/subject-mocks/:id", authRequired, adminRequired, async (req, res) => {
  const { open_date, max_attempts } = req.body || {};
  const sets = [];
  const params = [];
  if (open_date !== undefined) {
    const date = open_date && /^\d{4}-\d{2}-\d{2}$/.test(open_date) ? open_date : null;
    if (open_date && !date) return res.status(400).json({ error: "Date must be YYYY-MM-DD." });
    params.push(date); sets.push("open_date = $" + params.length);
  }
  if (max_attempts !== undefined && max_attempts !== "" && max_attempts !== null) {
    const n = parseInt(max_attempts, 10);
    if (!Number.isFinite(n) || n < 1 || n > 3) {
      return res.status(400).json({ error: "Max attempts must be 1, 2 or 3." });
    }
    params.push(n); sets.push("max_attempts = $" + params.length);
  }
  if (!sets.length) return res.status(400).json({ error: "Nothing to update." });
  params.push(req.params.id);
  const { rows } = await db.query(
    "UPDATE subject_mocks SET " + sets.join(", ") + " WHERE id = $" + params.length + " RETURNING *",
    params
  );
  if (!rows.length) return res.status(404).json({ error: "Mock test not found." });
  res.json(rows[0]);
});

app.delete("/api/admin/subject-mocks/:id", authRequired, adminRequired, async (req, res) => {
  const key = "submock:" + req.params.id;
  await db.query("DELETE FROM quiz_attempts WHERE quiz_key = $1", [key]);
  await db.query("DELETE FROM results WHERE kind = 'submock' AND quiz_key = $1", [key]);
  await db.query("DELETE FROM subject_mocks WHERE id = $1", [req.params.id]);
  res.json({ ok: true });
});

// ---------- admin-created MCQ quizzes (Add Quiz) ----------
// Questions live in the questions table (kind='lecture', custom_quiz_id set),
// so the normal quiz engine, scoring and review work unchanged.
app.get("/api/admin/quizzes", authRequired, adminRequired, async (req, res) => {
  const { rows } = await db.query(
    `SELECT q.id, q.subject_id, q.title, q.created_at,
            (SELECT COUNT(*) FROM questions WHERE custom_quiz_id = q.id) AS question_count
     FROM custom_quizzes q ORDER BY q.created_at DESC`
  );
  res.json(rows);
});

app.post("/api/admin/quizzes", authRequired, adminRequired, async (req, res) => {
  const { subject, title, questions } = req.body || {};
  if (!subject || !title) return res.status(400).json({ error: "Subject and title are required." });
  if (!Array.isArray(questions) || !questions.length || questions.length > 20) {
    return res.status(400).json({ error: "Add between 1 and 20 questions." });
  }
  for (let i = 0; i < questions.length; i++) {
    const q = questions[i] || {};
    if (!q.question || !Array.isArray(q.options) || q.options.length !== 4 || q.options.some((o) => !String(o || "").trim())) {
      return res.status(400).json({ error: "Question " + (i + 1) + " needs a question and 4 options." });
    }
    if (!Number.isInteger(q.answer) || q.answer < 0 || q.answer > 3) {
      return res.status(400).json({ error: "Question " + (i + 1) + " needs a correct answer (A–D)." });
    }
  }
  try {
    const { rows } = await db.query(
      "INSERT INTO custom_quizzes (subject_id, title) VALUES ($1, $2) RETURNING *",
      [subject, title.trim()]
    );
    const quiz = rows[0];
    for (let i = 0; i < questions.length; i++) {
      const q = questions[i];
      await db.query(
        `INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru, custom_quiz_id)
         VALUES ($1, NULL, NULL, 'lecture', $2, $3, $4::jsonb, $5, NULL, NULL, $6)`,
        [subject, i, q.question.trim(), JSON.stringify(q.options.map((o) => String(o).trim())), q.answer, quiz.id]
      );
    }
    res.status(201).json({ id: quiz.id, subject_id: quiz.subject_id, title: quiz.title, question_count: questions.length });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not create the quiz." });
  }
});

app.delete("/api/admin/quizzes/:id", authRequired, adminRequired, async (req, res) => {
  await db.query("DELETE FROM questions WHERE custom_quiz_id = $1", [req.params.id]);
  await db.query("DELETE FROM custom_quizzes WHERE id = $1", [req.params.id]);
  res.json({ ok: true });
});

app.get("/api/quizzes/custom-list", authRequired, async (req, res) => {
  const subject = req.query.subject;
  if (!subject) return res.status(400).json({ error: "subject is required." });
  const { rows } = await db.query(
    `SELECT q.id, q.subject_id, q.title,
            (SELECT COUNT(*) FROM questions WHERE custom_quiz_id = q.id) AS question_count
     FROM custom_quizzes q WHERE q.subject_id = $1 ORDER BY q.created_at DESC`,
    [subject]
  );
  for (const q of rows) {
    const att = await db.query(
      "SELECT score, total FROM quiz_attempts WHERE student_id = $1 AND quiz_key = $2 LIMIT 1",
      [req.user.id, "custom:" + q.id]
    );
    q.attempted = att.rows.length ? att.rows[0] : null;
  }
  res.json(rows);
});

app.get("/api/quizzes/custom", authRequired, async (req, res) => {
  const quizId = req.query.quiz;
  if (!quizId) return res.status(400).json({ error: "quiz is required." });
  const { rows: qz } = await db.query("SELECT * FROM custom_quizzes WHERE id = $1", [quizId]);
  if (!qz.length) return res.status(404).json({ error: "Quiz not found." });
  const { rows } = await db.query(
    "SELECT * FROM questions WHERE custom_quiz_id = $1 ORDER BY sort",
    [quizId]
  );
  if (!rows.length) return res.status(404).json({ error: "This quiz has no questions yet." });
  res.json({ title: qz[0].title, time_minutes: rows.length, questions: stripAnswers(rows) });
});
app.post("/api/results", authRequired, async (req, res) => {
  try {
    const { kind, subject, title, quiz_key, question_ids, answers } = req.body || {};
    if (!question_ids || !Array.isArray(question_ids) || !question_ids.length) {
      return res.status(400).json({ error: "No questions submitted." });
    }
    // Attempts: lecture/custom quizzes are one attempt only. The Full Mock
    // Test and per-subject mocks allow up to their configured max attempts.
    if (quiz_key) {
      // A locked topic cannot be submitted even by calling the API directly.
      let lockCheck = null;
      if (quiz_key.startsWith("lec:")) {
        const parts = quiz_key.split(":");
        lockCheck = { subject: parts[1], topic: +parts[2] };
      } else if (quiz_key.startsWith("asflec:")) {
        lockCheck = { subject: "asf", topic: +quiz_key.split(":")[1] };
      }
      // Admins bypass the lock; students get the dated message when the
      // topic is still date-locked.
      if (lockCheck && req.user.role !== "admin") {
        const lockErr = await lockErrorFor(req.user.id, lockCheck.subject, lockCheck.topic, false);
        if (lockErr) return res.status(403).json(lockErr);
      }
      if (quiz_key === "mock:full") {
        const st = await mockStatus(req.user.id);
        if (st.attempts_used >= st.max_attempts) {
          return res.status(400).json({ error: "You have used all " + st.max_attempts + " attempt" + (st.max_attempts > 1 ? "s" : "") + " of the Full Mock Test." });
        }
      } else if (quiz_key.startsWith("submock:")) {
        const mockId = quiz_key.slice("submock:".length);
        const m = await db.query("SELECT max_attempts FROM subject_mocks WHERE id = $1", [mockId]);
        const max = m.rows.length ? (+m.rows[0].max_attempts || 1) : 1;
        const cnt = await db.query(
          "SELECT attempt_count FROM quiz_attempts WHERE student_id = $1 AND quiz_key = $2 LIMIT 1",
          [req.user.id, quiz_key]
        );
        const used = cnt.rows.length ? Math.max(1, +cnt.rows[0].attempt_count || 1) : 0;
        if (used >= max) {
          return res.status(400).json({ error: "You have used all " + max + " attempt" + (max > 1 ? "s" : "") + " of this mock test." });
        }
      } else {
        const prev = await db.query(
          "SELECT id FROM quiz_attempts WHERE student_id = $1 AND quiz_key = $2 LIMIT 1",
          [req.user.id, quiz_key]
        );
        if (prev.rows.length) {
          return res.status(400).json({ error: "You have already attempted this quiz. Each quiz can be attempted only once." });
        }
      }
    }
    const { rows: qs } = await db.query(
      "SELECT * FROM questions WHERE id = ANY($1::uuid[])",
      [question_ids]
    );
    const byId = {};
    qs.forEach((q) => (byId[q.id] = q));
    let score = 0;
    const review = question_ids.map((id, i) => {
      const q = byId[id];
      if (!q) return { index: i, missing: true };
      const chosen = answers && answers[id] != null ? +answers[id] : null;
      const correct = chosen === q.answer;
      if (correct) score++;
      return {
        index: i,
        question: q.question,
        options: q.options,
        chosen,
        correct_answer: q.answer,
        correct,
        explanation: q.explanation || null,
        explanation_ru: q.explanation_ru || null,
        subject_id: q.subject_id,
      };
    });
    const total = question_ids.length;
    const percentage = Math.round((score / total) * 100);
    const { rows: saved } = await db.query(
      `INSERT INTO results (student_id, kind, subject, title, score, total, percentage, answers, quiz_key)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8::jsonb, $9) RETURNING id, taken_at`,
      [req.user.id, kind || "quiz", subject || null, title || "Quiz", score, total, percentage, JSON.stringify(review), quiz_key || null]
    );
    if (quiz_key) {
      // One row per (student, quiz): a repeat mock attempt updates the row
      // and bumps attempt_count instead of failing on the unique key.
      await db.query(
        `INSERT INTO quiz_attempts (student_id, quiz_key, score, total, attempt_count)
         VALUES ($1, $2, $3, $4, 1)
         ON CONFLICT (student_id, quiz_key) DO UPDATE SET
           score = EXCLUDED.score, total = EXCLUDED.total, taken_at = now(),
           attempt_count = COALESCE(quiz_attempts.attempt_count, 1) + 1`,
        [req.user.id, quiz_key, score, total]
      );
      // Quiz-gated unlocking (Dec 2026): submitting a lecture quiz marks
      // that topic complete at once, so the next lecture opens. (It never
      // fails the response — the result is already saved.)
      if (quiz_key.startsWith("lec:") || quiz_key.startsWith("asflec:")) {
        try {
          const parts = quiz_key.split(":");
          const subj = quiz_key.startsWith("asflec:") ? "asf" : parts[1];
          const topic = quiz_key.startsWith("asflec:") ? +parts[1] : +parts[2];
          if (subj && Number.isFinite(topic)) {
            await db.query(
              `INSERT INTO progress (student_id, subject_id, topic_idx, done)
               VALUES ($1, $2, $3, true)
               ON CONFLICT (student_id, subject_id, topic_idx) DO UPDATE SET done = true`,
              [req.user.id, subj, topic]
            );
          }
        } catch (e) { console.error("auto-mark complete failed:", e.message); }
      }
    }
    res.json({
      result_id: saved[0].id,
      score,
      total,
      percentage,
      status: percentage >= 50 ? "Pass" : "Needs improvement",
      review,
    });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not save the result. Please try again." });
  }
});

app.get("/api/results/mine", authRequired, async (req, res) => {
  const { rows } = await db.query(
    "SELECT id, kind, subject, title, score, total, percentage, quiz_key, taken_at FROM results WHERE student_id = $1 ORDER BY taken_at DESC LIMIT 100",
    [req.user.id]
  );
  res.json(rows);
});

// One past result WITH its per-question review — the report view
// (My Results -> View report). A student sees only their own results;
// the admin can open any student's report.
app.get("/api/results/:id", authRequired, async (req, res) => {
  const { rows } = await db.query(
    "SELECT id, student_id, kind, subject, title, score, total, percentage, answers, taken_at FROM results WHERE id = $1",
    [req.params.id]
  );
  if (!rows.length) return res.status(404).json({ error: "Result not found." });
  if (req.user.role !== "admin" && rows[0].student_id !== req.user.id) {
    return res.status(403).json({ error: "This result is not yours." });
  }
  const r = rows[0];
  res.json({
    result_id: r.id, kind: r.kind, subject: r.subject, title: r.title,
    score: r.score, total: r.total, percentage: r.percentage,
    taken_at: r.taken_at, review: r.answers || [],
  });
});

app.get("/api/leaderboard", authRequired, adminRequired, async (req, res) => {
  // Admin-only leaderboard: one row per student with all quiz/mock marks
  // combined. (Previously every result was its own row, so one student
  // appeared repeatedly and 5-MCQ and 10-MCQ quizzes were ranked as if
  // they were the same test.) Students only ever see their own results.
  const { rows } = await db.query(
    `SELECT s.id AS student_id, s.name AS student_name, s.username AS username,
            COUNT(r.id)::int AS tests_taken,
            COALESCE(SUM(r.score), 0)::int AS score,
            COALESCE(SUM(r.total), 0)::int AS total,
            CASE WHEN COALESCE(SUM(r.total), 0) > 0
              THEN ROUND((SUM(r.score)::numeric / SUM(r.total)::numeric) * 100)::int
              ELSE 0 END AS percentage,
            MAX(r.taken_at) AS last_taken_at
     FROM results r JOIN students s ON s.id = r.student_id
     WHERE s.role <> 'admin'
     GROUP BY s.id, s.name, s.username
     ORDER BY percentage DESC, score DESC, last_taken_at ASC
     LIMIT 500`
  );
  res.json(rows.map((r, i) => ({ ...r, rank: i + 1 })));
});

// Topic complete marks (per student — replaces the old per-device localStorage).
app.get("/api/progress", authRequired, async (req, res) => {
  const { rows } = await db.query(
    "SELECT subject_id, topic_idx, done FROM progress WHERE student_id = $1",
    [req.user.id]
  );
  res.json(rows);
});

app.post("/api/progress", authRequired, async (req, res) => {
  const { subject, topic, done } = req.body || {};
  const isAdmin = req.user.role === "admin";
  // Marking a topic complete is locked: the previous topic must be done
  // and the topic must be open (date gate). Admins bypass.
  if (done && !isAdmin) {
    const lockErr = await lockErrorFor(req.user.id, subject, +topic, false);
    if (lockErr) return res.status(403).json(lockErr);
    // Quiz gate (Dec 2026): a topic can only be marked complete after its
    // lecture quiz has been attempted — the quiz is what opens the next
    // lecture. Topics with no lecture quiz at all (e.g. the 100-MCQs video)
    // stay manually completable.
    const { rows: qc } = await db.query(
      "SELECT COUNT(*) AS c FROM questions WHERE subject_id = $1 AND kind = 'lecture' AND topic_idx = $2",
      [subject, +topic]
    );
    if (+qc[0].c > 0 && !(await hasLectureQuizAttempt(req.user.id, subject, +topic))) {
      return res.status(403).json({ error: "Pehle is lecture ka quiz do — quiz attempt karne ke baad hi topic complete hoga." });
    }
  }
  await db.query(
    `INSERT INTO progress (student_id, subject_id, topic_idx, done)
     VALUES ($1, $2, $3, $4)
     ON CONFLICT (student_id, subject_id, topic_idx) DO UPDATE SET done = EXCLUDED.done`,
    [req.user.id, subject, +topic, !!done]
  );
  res.json({ ok: true });
});

// Lecture-quiz attempts already used (so the frontend can show "Attempted").
app.get("/api/attempts", authRequired, async (req, res) => {
  const { rows } = await db.query(
    "SELECT quiz_key, score, total, attempt_count, taken_at FROM quiz_attempts WHERE student_id = $1 ORDER BY taken_at DESC",
    [req.user.id]
  );
  res.json(rows);
});

app.get("/api/assignments", authRequired, async (req, res) => {
  const { rows } = await db.query(
    "SELECT id, title, type, subject_id, course, detail, start_date, due_date, file_url, created_at FROM assignments ORDER BY created_at DESC"
  );
  res.json(rows);
});

app.get("/api/handouts", authRequired, async (req, res) => {
  const subject = req.query.subject;
  const { rows } = subject
    ? await db.query("SELECT * FROM handouts WHERE subject_id = $1 ORDER BY created_at DESC", [subject])
    : await db.query("SELECT * FROM handouts ORDER BY created_at DESC");
  res.json(rows);
});

// Full MCQ set of one topic WITH answers — for the handout viewer and the
// handout PDF only. (The quiz endpoints never return answers.)
app.get("/api/handouts/topic", authRequired, async (req, res) => {
  const subject = req.query.subject;
  const topic = parseInt(req.query.topic, 10);
  if (!subject || Number.isNaN(topic)) return res.status(400).json({ error: "subject and topic are required" });
  const { rows } = await db.query(
    "SELECT id, question, options, answer, explanation, explanation_ru FROM questions WHERE subject_id = $1 AND topic_idx = $2 ORDER BY sort",
    [subject, topic]
  );
  res.json({ mcqs: rows });
});

// ---------- admin ----------
app.get("/api/admin/students", authRequired, adminRequired, async (req, res) => {
  const { rows } = await db.query(
    `SELECT id, name, username, email, password_plain, role, course, status, whatsapp, notes, fee, pay_date, payment_method, screenshot_url, joined, created_at
     FROM students ORDER BY created_at DESC`
  );
  res.json(rows);
});

app.post("/api/admin/students", authRequired, adminRequired, async (req, res) => {
  try {
    const { name, username, email, whatsapp, course, password, notes, fee, pay_date, payment_method, screenshot } = req.body || {};
    if (!name || !username || !password) {
      return res.status(400).json({ error: "Name, username and password are required." });
    }
    if (/\s/.test(username)) {
      return res.status(400).json({ error: "Username cannot contain spaces." });
    }
    const pwErr = passwordError(password);
    if (pwErr) {
      return res.status(400).json({ error: pwErr });
    }
    const taken = await db.query(
      "SELECT id FROM students WHERE lower(username) = lower($1) OR ($2 <> '' AND email IS NOT NULL AND email <> '' AND lower(email) = lower($2)) LIMIT 1",
      [username, email || ""]
    );
    if (taken.rows.length) {
      return res.status(400).json({ error: "Username or email already taken." });
    }
    let screenshotUrl = null;
    if (screenshot && typeof screenshot === "string") {
      if (screenshot.startsWith("http")) screenshotUrl = screenshot;
      else if (screenshot.startsWith("data:image") && screenshot.length < 6 * 1024 * 1024) screenshotUrl = screenshot;
    }
    const hash = await hashPassword(password);
    const { rows } = await db.query(
      `INSERT INTO students (name, username, email, password_hash, password_plain, role, course, status, whatsapp, notes, fee, pay_date, payment_method, screenshot_url, joined)
       VALUES ($1, $2, $3, $4, $5, 'student', $6, 'Active', $7, $8, $9, $10, $11, $12, CURRENT_DATE) RETURNING *`,
      [name.trim(), username.trim(), (email || "").trim() || null, hash, password, course || "asf", (whatsapp || "").trim(), (notes || "").trim(), fee != null && fee !== "" ? +fee : null, pay_date || null, (payment_method || "").trim() || null, screenshotUrl]
    );
    res.status(201).json(publicUser(rows[0]));
  } catch (e) {
    console.error(e);
    // Blank email is stored as NULL (not ""), so several students can have
    // no email — email is UNIQUE, and "" would collide with the first
    // blank-email student (that was the "Could not create the student"
    // failure). A race with the duplicate check above still surfaces as a
    // UNIQUE violation — report it as "already taken", not a generic 500.
    if (e.code === "23505") {
      return res.status(400).json({ error: "Username or email already taken." });
    }
    res.status(500).json({ error: "Could not create the student." });
  }
});

// Enable / disable a student's access (login stops immediately when off),
// and optionally set their payment method. Accepts { active: true/false }
// or { status: "Active"/"Inactive" } — the admin panel sends status.
app.patch("/api/admin/students/:id", authRequired, adminRequired, async (req, res) => {
  const { active, status, payment_method } = req.body || {};
  let nextStatus = null;
  if (typeof status === "string" && (status === "Active" || status === "Inactive")) nextStatus = status;
  else if (active !== undefined) nextStatus = active === false || active === "false" ? "Inactive" : "Active";
  const sets = [];
  const params = [];
  if (nextStatus) { params.push(nextStatus); sets.push("status = $" + params.length); }
  if (typeof payment_method === "string") { params.push(payment_method.trim() || null); sets.push("payment_method = $" + params.length); }
  if (!sets.length) return res.status(400).json({ error: "Nothing to update." });
  // The admin account must never be deactivated from the panel — its own
  // token would stop working on the next request and nobody could log back
  // in to re-enable it.
  if (nextStatus === "Inactive") {
    const target = await db.query("SELECT role FROM students WHERE id = $1", [req.params.id]);
    if (target.rows.length && target.rows[0].role === "admin") {
      return res.status(400).json({ error: "The admin account cannot be deactivated." });
    }
  }
  params.push(req.params.id);
  const { rows } = await db.query(
    "UPDATE students SET " + sets.join(", ") + " WHERE id = $" + params.length + " RETURNING *",
    params
  );
  if (!rows.length) return res.status(404).json({ error: "Student not found." });
  res.json(publicUser(rows[0]));
});

// Change a student's password (admin only — including the admin account
// itself, so the admin can change their own password from the panel). The
// admin sets every student's password, so the panel also shows it: login
// keeps using password_hash, and password_plain stores the readable copy
// for the admin. Weak passwords are rejected with the same policy as
// account creation.
app.post("/api/admin/students/:id/reset-password", authRequired, adminRequired, async (req, res) => {
  try {
    const { password } = req.body || {};
    const pwErr = passwordError(password);
    if (pwErr) return res.status(400).json({ error: pwErr });
    const target = await db.query("SELECT id FROM students WHERE id = $1", [req.params.id]);
    if (!target.rows.length) return res.status(404).json({ error: "Student not found." });
    const hash = await hashPassword(password);
    const { rows } = await db.query(
      "UPDATE students SET password_hash = $1, password_plain = $2 WHERE id = $3 RETURNING *",
      [hash, password, req.params.id]
    );
    res.json(adminUser(rows[0]));
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not change the password." });
  }
});

// Deleting a student removes ALL of their data — progress, quiz attempts,
// results — and unassigns them from any per-subject mock, then deletes the
// account itself, all in one transaction. The deletes are explicit: the
// schema has ON DELETE CASCADE, but live tables created earlier may not, and
// without the cascade a deleted student's solved quizzes stayed behind and
// kept showing up for the next student on the same browser.
app.delete("/api/admin/students/:id", authRequired, adminRequired, async (req, res) => {
  const target = await db.query("SELECT role FROM students WHERE id = $1", [req.params.id]);
  if (!target.rows.length) return res.status(404).json({ error: "Student not found." });
  if (target.rows[0].role === "admin") {
    return res.status(400).json({ error: "The admin account cannot be deleted." });
  }
  const client = await db.pool.connect();
  try {
    await client.query("BEGIN");
    await client.query("DELETE FROM progress WHERE student_id = $1", [req.params.id]);
    await client.query("DELETE FROM quiz_attempts WHERE student_id = $1", [req.params.id]);
    await client.query("DELETE FROM results WHERE student_id = $1", [req.params.id]);
    await client.query(
      "UPDATE subject_mocks SET assigned_to = assigned_to - $1::text WHERE assigned_to @> $2::jsonb",
      [req.params.id, JSON.stringify([req.params.id])]
    );
    await client.query("DELETE FROM students WHERE id = $1", [req.params.id]);
    await client.query("COMMIT");
    res.json({ ok: true });
  } catch (e) {
    await client.query("ROLLBACK").catch(() => {});
    console.error(e);
    res.status(500).json({ error: "Could not delete the student." });
  } finally {
    client.release();
  }
});

app.get("/api/admin/results", authRequired, adminRequired, async (req, res) => {
  const { rows } = await db.query(
    `SELECT r.id, s.name AS student_name, s.username AS username, s.email, r.kind, r.subject, r.title AS test,
            r.score, r.total, r.percentage, r.quiz_key, r.taken_at
     FROM results r JOIN students s ON s.id = r.student_id
     ORDER BY r.taken_at DESC LIMIT 500`
  );
  res.json(rows);
});

// Recent logins for the Admin Panel: the latest 100 logins, newest first,
// with the student's username + name. Admin only — students never see it.
// (A deleted student's rows vanish via the CASCADE on login_logs.)
app.get("/api/admin/login-logs", authRequired, adminRequired, async (req, res) => {
  const { rows } = await db.query(
    `SELECT l.id, l.student_id, l.logged_in_at, l.device, s.username, s.name
     FROM login_logs l JOIN students s ON s.id = l.student_id
     ORDER BY l.logged_in_at DESC, l.id DESC LIMIT 100`
  );
  res.json(rows);
});

// A file link must be a real link (Drive/website) or an uploaded file
// (base64 data URL). Anything else is a typo that would render as a dead link.
function badFileUrl(u) {
  return !!u && !(u.startsWith("http://") || u.startsWith("https://") || u.startsWith("data:"));
}
function tooBigFileUrl(u) {
  // Uploads travel as base64 inside the JSON body; Vercel caps one request
  // at 4.5 MB, so a data URL over ~4 MB can never arrive intact.
  return !!u && u.startsWith("data:") && u.length > 4 * 1024 * 1024;
}

app.post("/api/admin/assignments", authRequired, adminRequired, async (req, res) => {
  const { title, type, subject, course, detail, start_date, due_date, file_url } = req.body || {};
  if (!title) return res.status(400).json({ error: "Title is required." });
  const badDate = (d) => d && !/^\d{4}-\d{2}-\d{2}$/.test(d);
  if (badDate(start_date) || badDate(due_date)) {
    return res.status(400).json({ error: "Dates must be YYYY-MM-DD." });
  }
  if (badFileUrl(file_url)) return res.status(400).json({ error: "File link must be a Drive/website link or an uploaded file." });
  if (tooBigFileUrl(file_url)) return res.status(400).json({ error: "Uploaded file must be under 3 MB." });
  const { rows } = await db.query(
    `INSERT INTO assignments (title, type, subject_id, course, detail, start_date, due_date, file_url)
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8) RETURNING *`,
    [title, type || "Assignment", subject || null, course || "asf", detail || null, start_date || null, due_date || null, file_url || null]
  );
  res.status(201).json(rows[0]);
});

app.delete("/api/admin/assignments/:id", authRequired, adminRequired, async (req, res) => {
  await db.query("DELETE FROM assignments WHERE id = $1", [req.params.id]);
  res.json({ ok: true });
});

app.post("/api/admin/handouts", authRequired, adminRequired, async (req, res) => {
  const { subject, topic, title, file_url } = req.body || {};
  if (!subject || !title) return res.status(400).json({ error: "Subject and title are required." });
  if (!file_url) return res.status(400).json({ error: "Upload a file or paste a Drive link." });
  if (badFileUrl(file_url)) return res.status(400).json({ error: "File link must be a Drive/website link or an uploaded file." });
  if (tooBigFileUrl(file_url)) return res.status(400).json({ error: "Uploaded file must be under 3 MB." });
  const { rows } = await db.query(
    "INSERT INTO handouts (subject_id, topic_idx, title, file_url) VALUES ($1, $2, $3, $4) RETURNING *",
    [subject, topic != null ? +topic : null, title, file_url || null]
  );
  res.status(201).json(rows[0]);
});

app.delete("/api/admin/handouts/:id", authRequired, adminRequired, async (req, res) => {
  await db.query("DELETE FROM handouts WHERE id = $1", [req.params.id]);
  res.json({ ok: true });
});

const chatPolicy = require("./chatPolicy");

// ---------- Community Chat (v1, 3 Dec 2026) ----------
// One group chat for all students. Identity is the username only — real
// names are never shown in chat. Admin posts as "Admin", the auto-moderation
// bot as "Rozgar Bot". Link policy (user decision): NO links except YouTube
// video links; any other link is rejected and Rozgar Bot posts a warning
// (at most one warning per minute). This is NOT the WhatsApp bot — the
// WhatsApp bridge is a separate phase 2 and is not built here.
async function initChat() {
  try {
    await db.query(`CREATE TABLE IF NOT EXISTS chat_messages (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      student_id uuid REFERENCES students(id) ON DELETE SET NULL,
      sender_type text NOT NULL DEFAULT 'student' CHECK (sender_type IN ('student','admin','bot')),
      display_id text NOT NULL,
      body text NOT NULL DEFAULT '',
      kind text NOT NULL DEFAULT 'text' CHECK (kind IN ('text','photo','voice','sticker')),
      media_data text,
      reply_to_id uuid REFERENCES chat_messages(id) ON DELETE SET NULL,
      created_at timestamptz NOT NULL DEFAULT now(),
      edited_at timestamptz,
      deleted_at timestamptz
    )`);
    await db.query("CREATE INDEX IF NOT EXISTS idx_chat_messages_created ON chat_messages (created_at DESC, id DESC)");
    await db.query("CREATE INDEX IF NOT EXISTS idx_chat_messages_student ON chat_messages (student_id, created_at DESC)");
    await db.query(`CREATE TABLE IF NOT EXISTS chat_reactions (
      message_id uuid NOT NULL REFERENCES chat_messages(id) ON DELETE CASCADE,
      student_id uuid NOT NULL REFERENCES students(id) ON DELETE CASCADE,
      emoji text NOT NULL,
      created_at timestamptz NOT NULL DEFAULT now(),
      PRIMARY KEY (message_id, student_id, emoji)
    )`);
    await db.query(`CREATE TABLE IF NOT EXISTS chat_pins (
      message_id uuid PRIMARY KEY REFERENCES chat_messages(id) ON DELETE CASCADE,
      pinned_by uuid REFERENCES students(id) ON DELETE SET NULL,
      pinned_at timestamptz NOT NULL DEFAULT now()
    )`);
    await db.query(`CREATE TABLE IF NOT EXISTS chat_mutes (
      student_id uuid PRIMARY KEY REFERENCES students(id) ON DELETE CASCADE,
      muted_until timestamptz NOT NULL,
      reason text,
      muted_by uuid REFERENCES students(id) ON DELETE SET NULL,
      created_at timestamptz NOT NULL DEFAULT now()
    )`);
    // "Delete for me" (v2, 4 Dec 2026): one row per (message, student).
    // A hidden message stays visible to everyone else — this is only a
    // per-user hide, enforced in every chat list query below.
    await db.query(`CREATE TABLE IF NOT EXISTS chat_hidden (
      message_id uuid NOT NULL REFERENCES chat_messages(id) ON DELETE CASCADE,
      student_id uuid NOT NULL REFERENCES students(id) ON DELETE CASCADE,
      created_at timestamptz NOT NULL DEFAULT now(),
      PRIMARY KEY (message_id, student_id)
    )`);
    await db.query("CREATE INDEX IF NOT EXISTS idx_chat_hidden_student ON chat_hidden (student_id)");
    await db.query(`CREATE TABLE IF NOT EXISTS chat_settings (
      id integer PRIMARY KEY DEFAULT 1 CHECK (id = 1),
      announcement_only boolean NOT NULL DEFAULT false,
      slow_mode_seconds integer NOT NULL DEFAULT 30,
      updated_at timestamptz NOT NULL DEFAULT now()
    )`);
    await db.query(
      "INSERT INTO chat_settings (id, announcement_only, slow_mode_seconds) VALUES (1, false, 30) ON CONFLICT (id) DO NOTHING"
    );
  } catch (e) {
    console.log("Chat tables init skipped:", e.message);
  }
}

async function getChatSettings() {
  const { rows } = await db.query("SELECT announcement_only, slow_mode_seconds FROM chat_settings WHERE id = 1");
  if (!rows.length) return { announcement_only: false, slow_mode_seconds: 30 };
  const s = +rows[0].slow_mode_seconds;
  return { announcement_only: !!rows[0].announcement_only, slow_mode_seconds: Number.isFinite(s) ? s : 30 };
}

async function getChatMute(studentId) {
  const { rows } = await db.query(
    "SELECT muted_until, reason FROM chat_mutes WHERE student_id = $1 AND muted_until > now()",
    [studentId]
  );
  return rows.length ? rows[0] : null;
}

// Rozgar Bot warning, rate-limited to at most one per minute — otherwise a
// student pasting links in a loop would flood the chat with bot messages.
async function maybePostBotWarning() {
  const { rows } = await db.query(
    "SELECT created_at FROM chat_messages WHERE sender_type = 'bot' ORDER BY created_at DESC LIMIT 1"
  );
  if (rows.length && Date.now() - new Date(rows[0].created_at).getTime() < 60 * 1000) return false;
  await db.query(
    "INSERT INTO chat_messages (student_id, sender_type, display_id, body, kind) VALUES (NULL, 'bot', 'Rozgar Bot', $1, 'text')",
    [chatPolicy.BOT_WARNING]
  );
  return true;
}

// Shape chat rows for the frontend: reaction counts (+ whether I reacted),
// reply preview, pinned flag, and whether the message is mine. Never
// includes password fields — display_id is a username, never a real name.
async function shapeChatMessages(rows, meId) {
  const ids = rows.map(function (r) { return r.id; });
  const replyIds = Array.from(new Set(rows.map(function (r) { return r.reply_to_id; }).filter(Boolean)));
  const reactions = {};
  const replies = {};
  const pinned = new Set();
  if (ids.length) {
    const rr = await db.query(
      "SELECT message_id, emoji, student_id FROM chat_reactions WHERE message_id = ANY($1::uuid[])",
      [ids]
    );
    rr.rows.forEach(function (r) {
      reactions[r.message_id] = reactions[r.message_id] || {};
      var cell = reactions[r.message_id][r.emoji] || { emoji: r.emoji, count: 0, mine: false };
      cell.count++;
      if (r.student_id === meId) cell.mine = true;
      reactions[r.message_id][r.emoji] = cell;
    });
    const pr = await db.query("SELECT message_id FROM chat_pins WHERE message_id = ANY($1::uuid[])", [ids]);
    pr.rows.forEach(function (r) { pinned.add(r.message_id); });
  }
  if (replyIds.length) {
    const rp = await db.query("SELECT id, display_id, body, kind FROM chat_messages WHERE id = ANY($1::uuid[])", [replyIds]);
    rp.rows.forEach(function (r) {
      replies[r.id] = { id: r.id, display_id: r.display_id, body: r.body, kind: r.kind };
    });
  }
  return rows.map(function (r) {
    return {
      id: r.id,
      display_id: r.display_id,
      sender_type: r.sender_type,
      body: r.body,
      kind: r.kind,
      media_data: r.media_data,
      reply_to: r.reply_to_id ? (replies[r.reply_to_id] || { id: r.reply_to_id, display_id: "", body: "", kind: "text" }) : null,
      created_at: r.created_at,
      edited_at: r.edited_at,
      deleted_at: r.deleted_at || null,
      pinned: pinned.has(r.id),
      mine: r.student_id === meId,
      reactions: Object.values(reactions[r.id] || {}),
    };
  });
}

// Latest 50 messages (oldest first for display), or older ones with a
// `before` timestamp + `before_id` cursor, or search with `q` (newest
// first). Deleted messages are never returned here — the admin list below
// is the only endpoint that shows them.
app.get("/api/chat/messages", authRequired, async (req, res) => {
  try {
    const limit = 50;
    const q = (req.query.q || "").trim();
    const before = req.query.before || null;
    const beforeId = req.query.before_id || null;
    const settings = await getChatSettings();
    const mute = req.user.role === "admin" ? null : await getChatMute(req.user.id);
    let rows;
    let hasMore = false;
    if (q) {
      // Escape LIKE wildcards in the search term so "%" cannot match everything.
      const like = "%" + q.replace(/[%_\\]/g, "\\$&") + "%";
      const r = await db.query(
        "SELECT * FROM chat_messages WHERE deleted_at IS NULL AND body ILIKE $1 ESCAPE '\\' AND id NOT IN (SELECT message_id FROM chat_hidden WHERE student_id = $2) ORDER BY created_at DESC, id DESC LIMIT $3",
        [like, req.user.id, limit]
      );
      rows = r.rows;
      return res.json({
        messages: await shapeChatMessages(rows, req.user.id),
        settings: settings,
        muted_until: mute ? mute.muted_until : null,
        has_more: false,
        search: true,
      });
    }
    if (before && beforeId) {
      const r = await db.query(
        "SELECT * FROM chat_messages WHERE deleted_at IS NULL AND (created_at, id) < ($1::timestamptz, $2::uuid) AND id NOT IN (SELECT message_id FROM chat_hidden WHERE student_id = $3) ORDER BY created_at DESC, id DESC LIMIT $4",
        [before, beforeId, req.user.id, limit]
      );
      rows = r.rows.reverse();
      hasMore = r.rows.length === limit;
    } else {
      const r = await db.query(
        "SELECT * FROM chat_messages WHERE deleted_at IS NULL AND id NOT IN (SELECT message_id FROM chat_hidden WHERE student_id = $1) ORDER BY created_at DESC, id DESC LIMIT $2",
        [req.user.id, limit]
      );
      rows = r.rows.reverse();
      hasMore = r.rows.length === limit;
    }
    res.json({
      messages: await shapeChatMessages(rows, req.user.id),
      settings: settings,
      muted_until: mute ? mute.muted_until : null,
      has_more: hasMore,
      search: false,
    });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not load the chat." });
  }
});

app.get("/api/chat/pins", authRequired, async (req, res) => {
  try {
    const { rows } = await db.query(
      `SELECT m.* FROM chat_messages m JOIN chat_pins p ON p.message_id = m.id
       WHERE m.deleted_at IS NULL AND m.id NOT IN (SELECT message_id FROM chat_hidden WHERE student_id = $1) ORDER BY p.pinned_at DESC LIMIT 10`,
      [req.user.id]
    );
    res.json(await shapeChatMessages(rows, req.user.id));
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not load pinned messages." });
  }
});

// Mentions (v2, 4 Dec 2026): messages where the current user was
// @mentioned, newest first. Admin is mentioned as @admin; a student as
// @username. The @ must start a token and the name must end at a word
// boundary, so @muqaddas never matches @muqaddas2.
app.get("/api/chat/mentions", authRequired, async (req, res) => {
  try {
    const target = req.user.role === "admin" ? "admin" : String(req.user.username || "").toLowerCase();
    if (!target) return res.json([]);
    const escRe = target.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    const pattern = "(^|[\\s(])@" + escRe + "($|[^A-Za-z0-9._-])";
    const { rows } = await db.query(
      "SELECT * FROM chat_messages WHERE deleted_at IS NULL AND id NOT IN (SELECT message_id FROM chat_hidden WHERE student_id = $1) AND body ~* $2 ORDER BY created_at DESC, id DESC LIMIT 50",
      [req.user.id, pattern]
    );
    res.json(await shapeChatMessages(rows, req.user.id));
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not load mentions." });
  }
});

app.post("/api/chat/messages", authRequired, async (req, res) => {
  try {
    const { body, kind, media_data, reply_to_id } = req.body || {};
    const k = kind || "text";
    if (["text", "photo", "voice", "sticker"].indexOf(k) < 0) {
      return res.status(400).json({ error: "Unknown message type." });
    }
    const settings = await getChatSettings();
    const isAdmin = req.user.role === "admin";
    // Announcement-only mode: only the admin can post.
    if (!isAdmin && settings.announcement_only) {
      return res.status(403).json({ error: "Sirf admin message kar sakta hai — announcement mode on hai." });
    }
    if (!isAdmin) {
      // Timed mute: muted students can read but cannot post.
      const mute = await getChatMute(req.user.id);
      if (mute) {
        return res.status(403).json({
          error: "Aap ko " + new Date(mute.muted_until).toLocaleString() + " tak restrict kiya gaya hai." +
            (mute.reason ? " Reason: " + mute.reason : ""),
        });
      }
      // Slow mode: one message per slow_mode_seconds per student.
      if (settings.slow_mode_seconds > 0) {
        const last = await db.query(
          "SELECT created_at FROM chat_messages WHERE student_id = $1 AND deleted_at IS NULL ORDER BY created_at DESC LIMIT 1",
          [req.user.id]
        );
        if (last.rows.length) {
          const wait = Math.ceil(settings.slow_mode_seconds - (Date.now() - new Date(last.rows[0].created_at).getTime()) / 1000);
          if (wait > 0) {
            return res.status(429).json({ error: "Slow mode on hai — " + wait + " second baad dobara message karein.", retry_after: wait });
          }
        }
      }
    }
    let text = (body || "").trim();
    if (k === "text") {
      if (!text) return res.status(400).json({ error: "Message likhein." });
      if (text.length > 2000) return res.status(400).json({ error: "Message 2000 characters se zyada nahi ho sakta." });
    } else if (k === "sticker") {
      if (!chatPolicy.STICKER_IDS[text]) return res.status(400).json({ error: "Unknown sticker." });
    } else {
      // Photo / voice: base64 data URL, under 3 MB (base64 string under 4 MB —
      // Vercel caps one request at 4.5 MB, same pattern as handout uploads).
      if (!media_data || typeof media_data !== "string" || media_data.indexOf("data:") !== 0) {
        return res.status(400).json({ error: "File upload failed — dobara try karein." });
      }
      if (media_data.length > 4 * 1024 * 1024) return res.status(400).json({ error: "File 3 MB se bara hai." });
      if (k === "photo" && media_data.indexOf("data:image") !== 0) {
        return res.status(400).json({ error: "Sirf image upload kar sakte hain." });
      }
      if (k === "voice" && media_data.indexOf("data:audio") !== 0) {
        return res.status(400).json({ error: "Sirf voice note upload kar sakte hain." });
      }
      text = "";
    }
    if (k === "text") {
      if (chatPolicy.containsBadWord(text)) {
        return res.status(400).json({ error: "Is message mein aise words hain jo allowed nahi hain." });
      }
      const links = chatPolicy.checkLinks(text);
      if (links.blocked.length) {
        // The message is rejected AND Rozgar Bot warns in the chat.
        await maybePostBotWarning();
        return res.status(400).json({ error: "Links share karna allowed nahi hai — sirf YouTube video ka link share kar sakte hain." });
      }
    }
    let replyTo = null;
    if (reply_to_id) {
      const r = await db.query("SELECT id FROM chat_messages WHERE id = $1 AND deleted_at IS NULL", [reply_to_id]);
      if (r.rows.length) replyTo = reply_to_id;
    }
    const displayId = isAdmin ? "Admin" : (req.user.username || "student");
    const senderType = isAdmin ? "admin" : "student";
    const { rows } = await db.query(
      `INSERT INTO chat_messages (student_id, sender_type, display_id, body, kind, media_data, reply_to_id)
       VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING *`,
      [req.user.id, senderType, displayId, text, k, (k === "text" || k === "sticker") ? null : media_data, replyTo]
    );
    const shaped = await shapeChatMessages(rows, req.user.id);
    res.status(201).json(shaped[0]);
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not send the message." });
  }
});

// Toggle a reaction on a message (tap again to remove it).
app.post("/api/chat/messages/:id/react", authRequired, async (req, res) => {
  try {
    const { emoji } = req.body || {};
    if (chatPolicy.REACTION_EMOJIS.indexOf(emoji) < 0) {
      return res.status(400).json({ error: "Unknown reaction." });
    }
    const m = await db.query("SELECT id FROM chat_messages WHERE id = $1 AND deleted_at IS NULL", [req.params.id]);
    if (!m.rows.length) return res.status(404).json({ error: "Message not found." });
    const ins = await db.query(
      "INSERT INTO chat_reactions (message_id, student_id, emoji) VALUES ($1, $2, $3) ON CONFLICT DO NOTHING",
      [req.params.id, req.user.id, emoji]
    );
    if (ins.rowCount === 0) {
      await db.query(
        "DELETE FROM chat_reactions WHERE message_id = $1 AND student_id = $2 AND emoji = $3",
        [req.params.id, req.user.id, emoji]
      );
    }
    const counts = await db.query(
      "SELECT emoji, COUNT(*) AS c, bool_or(student_id = $2) AS mine FROM chat_reactions WHERE message_id = $1 GROUP BY emoji ORDER BY c DESC",
      [req.params.id, req.user.id]
    );
    res.json({ reactions: counts.rows.map(function (r) { return { emoji: r.emoji, count: +r.c, mine: !!r.mine }; }) });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not react." });
  }
});

// Soft-delete a message: your own, or any message if you are the admin.
// A deleted message's pin is removed with it.
app.delete("/api/chat/messages/:id", authRequired, async (req, res) => {
  try {
    const { rows } = await db.query(
      "SELECT id, student_id FROM chat_messages WHERE id = $1 AND deleted_at IS NULL",
      [req.params.id]
    );
    if (!rows.length) return res.status(404).json({ error: "Message not found." });
    if (req.user.role !== "admin" && rows[0].student_id !== req.user.id) {
      return res.status(403).json({ error: "Aap sirf apna message delete kar sakte hain." });
    }
    await db.query("UPDATE chat_messages SET deleted_at = now() WHERE id = $1", [req.params.id]);
    await db.query("DELETE FROM chat_pins WHERE message_id = $1", [req.params.id]);
    res.json({ ok: true });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not delete the message." });
  }
});

// "Delete for me" (v2, 4 Dec 2026): hide a message only for the requesting
// user — it stays visible to everyone else. Any user can hide any visible
// message (own or someone else's), like WhatsApp's "Delete for me".
// Permanent, like WhatsApp — there is no unhide.
app.post("/api/chat/messages/:id/hide", authRequired, async (req, res) => {
  try {
    const m = await db.query("SELECT id FROM chat_messages WHERE id = $1 AND deleted_at IS NULL", [req.params.id]);
    if (!m.rows.length) return res.status(404).json({ error: "Message not found." });
    await db.query(
      "INSERT INTO chat_hidden (message_id, student_id) VALUES ($1, $2) ON CONFLICT DO NOTHING",
      [req.params.id, req.user.id]
    );
    res.json({ ok: true });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not delete the message." });
  }
});

// Edit your own text message, within 10 minutes of sending it. The edited
// text passes the word filter and the link policy again.
app.patch("/api/chat/messages/:id", authRequired, async (req, res) => {
  try {
    const text = ((req.body || {}).body || "").trim();
    if (!text) return res.status(400).json({ error: "Message likhein." });
    if (text.length > 2000) return res.status(400).json({ error: "Message 2000 characters se zyada nahi ho sakta." });
    const { rows } = await db.query(
      "SELECT id, student_id, kind, created_at FROM chat_messages WHERE id = $1 AND deleted_at IS NULL",
      [req.params.id]
    );
    if (!rows.length) return res.status(404).json({ error: "Message not found." });
    const m = rows[0];
    if (m.student_id !== req.user.id) {
      return res.status(403).json({ error: "Aap sirf apna message edit kar sakte hain." });
    }
    if (m.kind !== "text") return res.status(400).json({ error: "Sirf text message edit ho sakta hai." });
    if (Date.now() - new Date(m.created_at).getTime() > 10 * 60 * 1000) {
      return res.status(400).json({ error: "Message sirf 10 minute ke andar edit ho sakta hai." });
    }
    if (chatPolicy.containsBadWord(text)) {
      return res.status(400).json({ error: "Is message mein aise words hain jo allowed nahi hain." });
    }
    const links = chatPolicy.checkLinks(text);
    if (links.blocked.length) {
      await maybePostBotWarning();
      return res.status(400).json({ error: "Links share karna allowed nahi hai — sirf YouTube video ka link share kar sakte hain." });
    }
    const upd = await db.query(
      "UPDATE chat_messages SET body = $1, edited_at = now() WHERE id = $2 RETURNING *",
      [text, req.params.id]
    );
    const shaped = await shapeChatMessages(upd.rows, req.user.id);
    res.json(shaped[0]);
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not edit the message." });
  }
});

// Pin / unpin a message (admin only).
app.post("/api/chat/messages/:id/pin", authRequired, adminRequired, async (req, res) => {
  try {
    const m = await db.query("SELECT id FROM chat_messages WHERE id = $1 AND deleted_at IS NULL", [req.params.id]);
    if (!m.rows.length) return res.status(404).json({ error: "Message not found." });
    await db.query(
      "INSERT INTO chat_pins (message_id, pinned_by) VALUES ($1, $2) ON CONFLICT (message_id) DO NOTHING",
      [req.params.id, req.user.id]
    );
    res.json({ ok: true });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not pin the message." });
  }
});
app.delete("/api/chat/messages/:id/pin", authRequired, adminRequired, async (req, res) => {
  try {
    await db.query("DELETE FROM chat_pins WHERE message_id = $1", [req.params.id]);
    res.json({ ok: true });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not unpin the message." });
  }
});

// ---------- admin: chat settings, mutes, moderation ----------
app.get("/api/admin/chat/settings", authRequired, adminRequired, async (req, res) => {
  try {
    const settings = await getChatSettings();
    const mutes = await db.query(
      `SELECT m.student_id, s.username, s.name, m.muted_until, m.reason, m.created_at
       FROM chat_mutes m JOIN students s ON s.id = m.student_id
       WHERE m.muted_until > now() ORDER BY m.muted_until DESC`
    );
    res.json({ settings: settings, mutes: mutes.rows });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not load chat settings." });
  }
});

app.post("/api/admin/chat/settings", authRequired, adminRequired, async (req, res) => {
  try {
    const { announcement_only, slow_mode_seconds } = req.body || {};
    const slow = parseInt(slow_mode_seconds, 10);
    if (slow_mode_seconds != null && slow_mode_seconds !== "" && (!Number.isFinite(slow) || slow < 0 || slow > 300)) {
      return res.status(400).json({ error: "Slow mode 0 se 300 second ke beech mein ho." });
    }
    const { rows } = await db.query(
      `INSERT INTO chat_settings (id, announcement_only, slow_mode_seconds, updated_at)
       VALUES (1, $1, $2, now())
       ON CONFLICT (id) DO UPDATE SET announcement_only = EXCLUDED.announcement_only, slow_mode_seconds = EXCLUDED.slow_mode_seconds, updated_at = now()
       RETURNING announcement_only, slow_mode_seconds`,
      [!!announcement_only, Number.isFinite(slow) ? slow : 30]
    );
    res.json({ settings: { announcement_only: !!rows[0].announcement_only, slow_mode_seconds: +rows[0].slow_mode_seconds } });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not save chat settings." });
  }
});

// Timed mute: 1 hour, 6 hours, 24 hours or 7 days. The muted student can
// read the chat but cannot post until the time is up (or the admin unmutes).
app.post("/api/admin/chat/mute", authRequired, adminRequired, async (req, res) => {
  try {
    const { student_id, duration_hours, reason } = req.body || {};
    const hrs = parseInt(duration_hours, 10);
    if (!student_id) return res.status(400).json({ error: "Student is required." });
    if ([1, 6, 24, 168].indexOf(hrs) < 0) {
      return res.status(400).json({ error: "Duration 1 hour, 6 hours, 24 hours ya 7 days ho sakti hai." });
    }
    const target = await db.query("SELECT id, username, role FROM students WHERE id = $1", [student_id]);
    if (!target.rows.length) return res.status(404).json({ error: "Student not found." });
    if (target.rows[0].role === "admin") return res.status(400).json({ error: "Admin ko mute nahi kar sakte." });
    await db.query(
      `INSERT INTO chat_mutes (student_id, muted_until, reason, muted_by)
       VALUES ($1, now() + ($2 || ' hours')::interval, $3, $4)
       ON CONFLICT (student_id) DO UPDATE SET muted_until = EXCLUDED.muted_until, reason = EXCLUDED.reason, muted_by = EXCLUDED.muted_by, created_at = now()`,
      [student_id, String(hrs), (reason || "").trim() || null, req.user.id]
    );
    res.json({ ok: true, username: target.rows[0].username, muted_hours: hrs });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not mute the student." });
  }
});

app.delete("/api/admin/chat/mute/:student_id", authRequired, adminRequired, async (req, res) => {
  try {
    await db.query("DELETE FROM chat_mutes WHERE student_id = $1", [req.params.student_id]);
    res.json({ ok: true });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not unmute the student." });
  }
});

// Recent messages for moderation — the only endpoint that shows deleted
// messages (marked deleted). Admin deletes from here with the same
// DELETE /api/chat/messages/:id route.
app.get("/api/admin/chat/messages", authRequired, adminRequired, async (req, res) => {
  try {
    const limit = Math.min(100, Math.max(1, parseInt(req.query.limit, 10) || 50));
    const { rows } = await db.query(
      "SELECT * FROM chat_messages ORDER BY created_at DESC, id DESC LIMIT $1",
      [limit]
    );
    res.json(await shapeChatMessages(rows, req.user.id));
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not load chat messages." });
  }
});

// ---------- admin bootstrap ----------
// Makes sure the admin account exists (from ADMIN_USER / ADMIN_PASS).
// Idempotent and safe to run on every cold start and on every login.
let adminPromise = null;
function ensureAdmin() {
  if (!adminPromise) {
    adminPromise = (async () => {
      try {
        const adminUser = process.env.ADMIN_USER || "admin";
        const { rows } = await db.query("SELECT id FROM students WHERE lower(username) = lower($1) LIMIT 1", [adminUser]);
        if (!rows.length) {
          const hash = await hashPassword(process.env.ADMIN_PASS || "admin123");
          await db.query(
            `INSERT INTO students (name, username, email, password_hash, password_plain, role, course, status, fee, joined)
             VALUES ($1, $2, NULL, $3, $4, 'admin', 'asf', 'Active', 0, CURRENT_DATE)
             ON CONFLICT (username) DO NOTHING`,
            ["Admin — Rozgar Pakistan Update", adminUser, hash, process.env.ADMIN_PASS || "admin123"]
          );
          console.log("Admin account created:", adminUser);
        }
      } catch (e) {
        // DB may not be reachable/seeded yet; the request will surface the real error.
        console.log("Admin auto-create skipped:", e.message);
        adminPromise = null; // allow a retry on the next login
      }
    })();
  }
  return adminPromise;
}

// ---------- start ----------
// Direct run (npm start, local or a normal host): start the HTTP server.
if (require.main === module) {
  const PORT = process.env.PORT || 3000;
  app.listen(PORT, async () => {
    console.log("Rozgar LMS API listening on port " + PORT);
    await initSettings();
    await initChat();
    await ensureAdmin();
  });
} else {
  // Required as a module (Vercel serverless, api/index.js): bootstrap on cold start.
  initSettings();
  initChat();
  ensureAdmin();
}

module.exports = app;
