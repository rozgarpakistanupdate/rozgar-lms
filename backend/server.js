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
// 1. ASF Act, 2. English, 3. General Knowledge, 4. Mathematics, 5. Islamiat.
// The seed data keeps its own `sort` values; the API orders by this list so
// the live database needs no data migration.
const SUBJECT_ORDER = ["asf", "english", "gk", "maths", "islamiat"];
const SUBJECT_ORDER_SQL =
  "CASE s.id WHEN 'asf' THEN 0 WHEN 'english' THEN 1 WHEN 'gk' THEN 2 WHEN 'maths' THEN 3 WHEN 'islamiat' THEN 4 ELSE 5 END";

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

// ---------- sequential topic locking ----------
// Topic N is open only when topic N-1 is marked complete, or when the topic
// itself is already complete. Topic 0 is always open.
async function isTopicUnlocked(studentId, subjectId, topicIdx) {
  if (+topicIdx <= 0) return true;
  const { rows } = await db.query(
    "SELECT topic_idx, done FROM progress WHERE student_id = $1 AND subject_id = $2 AND topic_idx IN ($3, $4)",
    [studentId, subjectId, +topicIdx, +topicIdx - 1]
  );
  const done = {};
  rows.forEach((r) => {
    done[r.topic_idx] = r.done;
  });
  return !!done[+topicIdx] || !!done[+topicIdx - 1];
}
function lockError() {
  return { error: "Pehle upar wale lectures dekhein — complete the previous lecture first." };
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

// Self-registration (also used by the admin panel form via the admin route).
// Username must be unique (case-insensitive, no spaces); email unique if given.
app.post("/api/auth/register", async (req, res) => {
  try {
    const { name, username, email, whatsapp, course, password, notes } = req.body || {};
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
      return res.status(400).json({ error: "Username or email already taken — choose another one." });
    }
    const hash = await hashPassword(password);
    const { rows } = await db.query(
      `INSERT INTO students (name, username, email, password_hash, password_plain, role, course, status, whatsapp, notes, fee, joined)
       VALUES ($1, $2, $3, $4, $5, 'student', $6, 'Active', $7, $8, 1000, CURRENT_DATE) RETURNING *`,
      [name.trim(), username.trim(), (email || "").trim() || null, hash, password, course || "asf", (whatsapp || "").trim(), (notes || "").trim()]
    );
    const user = publicUser(rows[0]);
    res.status(201).json({ user, token: signToken(user) });
  } catch (e) {
    console.error(e);
    // Blank email is stored as NULL (not ""), so several students can have
    // no email. A race with the duplicate check above still surfaces as a
    // UNIQUE violation — report it as "already taken", not a generic 500.
    if (e.code === "23505") {
      return res.status(400).json({ error: "Username or email already taken — choose another one." });
    }
    res.status(500).json({ error: "Registration failed. Please try again." });
  }
});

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
      `SELECT l.topic_id, l.idx, l.title, l.duration, l.youtube_id FROM lectures l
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
      byTopic[l.topic_id].lectures.push({ idx: l.idx, title: l.title, duration: l.duration, youtube_id: l.youtube_id });
    }
  });
  notes.rows.forEach((n) => {
    if (byTopic[n.topic_id]) {
      byTopic[n.topic_id].notes.push({ idx: n.idx, text_en: n.text_en, text_ru: n.text_ru });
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

app.get("/api/quizzes/lecture", authRequired, async (req, res) => {
  const { subject, topic, lecture } = req.query;
  if (!(await isTopicUnlocked(req.user.id, subject, +topic))) {
    return res.status(403).json(lockError());
  }
  const bank = await getWeeklyBank(subject);
  if (!bank.length) return res.status(404).json({ error: "No questions for this subject." });
  // Lecture number across the subject (same counting as the current LMS).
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
  if (!(await isTopicUnlocked(req.user.id, "asf", topic))) {
    return res.status(403).json(lockError());
  }
  const { rows } = await db.query(
    "SELECT * FROM questions WHERE subject_id = 'asf' AND kind = 'lecture' AND topic_idx = $1 ORDER BY sort",
    [topic]
  );
  if (!rows.length) return res.status(404).json({ error: "No quiz for this lecture." });
  res.json({ title: "ASF Act lecture quiz", time_minutes: rows.length, questions: stripAnswers(rows) });
});

// ASF mock tests: 1 = Lectures 1-6 (70 MCQs), 2 = full ASF Act (99 MCQs).
// Locked behind lecture completion — Mock 1 needs Lectures 1–6 marked
// complete, Mock 2 needs Lectures 1–9. Admins bypass the lock.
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
  const { rows } = await db.query(
    "SELECT * FROM questions WHERE subject_id = 'asf' AND kind = 'lecture' AND topic_idx < $1 ORDER BY topic_idx, sort",
    [upto]
  );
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
  const today = new Date().toISOString().slice(0, 10);
  return mock.open_date <= today;
}

app.get("/api/subject-mocks", authRequired, async (req, res) => {
  const { rows } = await db.query("SELECT * FROM subject_mocks ORDER BY created_at DESC");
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
    return res.status(403).json({ error: "This mock test opens on " + m.open_date + "." });
  }
  const att = await db.query(
    "SELECT attempt_count FROM quiz_attempts WHERE student_id = $1 AND quiz_key = $2 LIMIT 1",
    [req.user.id, "submock:" + m.id]
  );
  const used = att.rows.length ? Math.max(1, +att.rows[0].attempt_count || 1) : 0;
  if (used >= (+m.max_attempts || 1)) {
    return res.status(400).json({ error: "You have used all " + m.max_attempts + " attempt" + (m.max_attempts > 1 ? "s" : "") + " of this mock test." });
  }
  let bank = await getWeeklyBank(m.subject_id);
  if (!bank.length) {
    const lec = await db.query(
      "SELECT * FROM questions WHERE subject_id = $1 AND kind = 'lecture' ORDER BY topic_idx, sort",
      [m.subject_id]
    );
    bank = lec.rows;
  }
  if (!bank.length) return res.status(404).json({ error: "No questions for this subject yet." });
  const qs = stripAnswers(bank.slice(0, Math.max(1, +m.question_count || bank.length)));
  res.json({ title: m.title, time_minutes: qs.length, questions: qs });
});

app.get("/api/admin/subject-mocks", authRequired, adminRequired, async (req, res) => {
  const { rows } = await db.query("SELECT * FROM subject_mocks ORDER BY created_at DESC");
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
      if (lockCheck && !(await isTopicUnlocked(req.user.id, lockCheck.subject, lockCheck.topic))) {
        return res.status(403).json(lockError());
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
    "SELECT id, kind, subject, title, score, total, percentage, taken_at FROM results WHERE student_id = $1 ORDER BY taken_at DESC LIMIT 100",
    [req.user.id]
  );
  res.json(rows);
});

app.get("/api/leaderboard", authRequired, async (req, res) => {
  // The admin account never appears on the leaderboard — students only.
  // (Admin-facing results live in /api/admin/results, which is unfiltered.)
  const { rows } = await db.query(
    `SELECT r.id, r.student_id, s.name AS student_name, s.username AS username, r.kind, r.subject, r.title AS test,
            r.score, r.total, r.percentage, r.taken_at,
            RANK() OVER (ORDER BY r.percentage DESC, r.score DESC, r.taken_at ASC) AS rank
     FROM results r JOIN students s ON s.id = r.student_id
     WHERE s.role <> 'admin'
     ORDER BY r.percentage DESC, r.score DESC, r.taken_at ASC
     LIMIT 200`
  );
  res.json(rows);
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
  // Marking a topic complete is also locked: the previous topic must be done.
  if (done && !(await isTopicUnlocked(req.user.id, subject, +topic))) {
    return res.status(403).json(lockError());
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
      [name.trim(), username.trim(), (email || "").trim() || null, hash, password, course || "asf", (whatsapp || "").trim(), (notes || "").trim(), fee != null ? +fee : 1000, pay_date || null, (payment_method || "").trim() || null, screenshotUrl]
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
            r.score, r.total, r.percentage, r.taken_at
     FROM results r JOIN students s ON s.id = r.student_id
     ORDER BY r.taken_at DESC LIMIT 500`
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
    await ensureAdmin();
  });
} else {
  // Required as a module (Vercel serverless, api/index.js): bootstrap on cold start.
  initSettings();
  ensureAdmin();
}

module.exports = app;
