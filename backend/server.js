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
  hashPassword,
  checkPassword,
  findByLogin,
  authRequired,
  adminRequired,
} = require("./auth");

const app = express();
app.use(cors());
app.use(express.json({ limit: "10mb" }));

const SUBJECT_ORDER = ["english", "maths", "gk", "islamiat", "asf"];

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
    if (password.length < 6) {
      return res.status(400).json({ error: "Password must be at least 6 characters." });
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
      `INSERT INTO students (name, username, email, password_hash, role, course, status, whatsapp, notes, fee, joined)
       VALUES ($1, $2, $3, $4, 'student', $5, 'Active', $6, $7, 1000, CURRENT_DATE) RETURNING *`,
      [name.trim(), username.trim(), (email || "").trim(), hash, course || "asf", (whatsapp || "").trim(), (notes || "").trim()]
    );
    const user = publicUser(rows[0]);
    res.status(201).json({ user, token: signToken(user) });
  } catch (e) {
    console.error(e);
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
  res.json(rows);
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
     FROM subjects s ORDER BY s.sort`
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
  for (const t of topics.rows) {
    t.lectures = (await db.query(
      "SELECT idx, title, duration, youtube_id FROM lectures WHERE topic_id = $1 ORDER BY idx",
      [t.id]
    )).rows;
    t.notes = (await db.query(
      "SELECT idx, text_en, text_ru FROM notes WHERE topic_id = $1 ORDER BY idx",
      [t.id]
    )).rows;
    t.mcq_count = (await db.query(
      "SELECT COUNT(*) AS c FROM questions WHERE topic_id = $1 AND kind = 'lecture'",
      [t.id]
    )).rows[0].c;
  }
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
app.get("/api/quizzes/weekly", authRequired, async (req, res) => {
  const subject = req.query.subject;
  if (!subject) return res.status(400).json({ error: "subject is required." });
  const bank = await getWeeklyBank(subject);
  if (!bank.length) return res.status(404).json({ error: "No questions for this subject." });
  res.json({ title: subject + " — Weekly Quiz", time_minutes: 10, questions: stripAnswers(bank) });
});

app.get("/api/quizzes/lecture", authRequired, async (req, res) => {
  const { subject, topic, lecture } = req.query;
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
  const { rows } = await db.query(
    "SELECT * FROM questions WHERE subject_id = 'asf' AND kind = 'lecture' AND topic_idx = $1 ORDER BY sort",
    [topic]
  );
  if (!rows.length) return res.status(404).json({ error: "No quiz for this lecture." });
  res.json({ title: "ASF Act lecture quiz", time_minutes: rows.length, questions: stripAnswers(rows) });
});

// ASF mock tests: 1 = Lectures 1-6 (70 MCQs), 2 = full ASF Act (99 MCQs).
app.get("/api/quizzes/asf-mock", authRequired, async (req, res) => {
  const n = +req.query.n || 1;
  const upto = n === 1 ? 6 : 9;
  const { rows } = await db.query(
    "SELECT * FROM questions WHERE subject_id = 'asf' AND kind = 'lecture' AND topic_idx < $1 ORDER BY topic_idx, sort",
    [upto]
  );
  res.json({ title: "ASF Act Mock Test " + n, time_minutes: rows.length, questions: stripAnswers(rows) });
});

// Full mock test: 10 questions from each of the 5 subjects = 50 MCQs, 30 minutes.
app.get("/api/mock", authRequired, async (req, res) => {
  const questions = [];
  for (const s of SUBJECT_ORDER) {
    const bank = await getWeeklyBank(s);
    questions.push(...stripAnswers(bank));
  }
  res.json({ title: "Full Mock Test — ASF written test pattern", time_minutes: 30, questions });
});

// Submit a finished quiz/mock. The server scores it from the database and
// returns the score + full review (correct answers + explanations).
app.post("/api/results", authRequired, async (req, res) => {
  try {
    const { kind, subject, title, quiz_key, question_ids, answers } = req.body || {};
    if (!question_ids || !Array.isArray(question_ids) || !question_ids.length) {
      return res.status(400).json({ error: "No questions submitted." });
    }
    // One attempt only for lecture quizzes.
    if (quiz_key) {
      const prev = await db.query(
        "SELECT id FROM quiz_attempts WHERE student_id = $1 AND quiz_key = $2 LIMIT 1",
        [req.user.id, quiz_key]
      );
      if (prev.rows.length) {
        return res.status(400).json({ error: "You have already attempted this lecture quiz. Each lecture quiz can be attempted only once." });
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
      `INSERT INTO results (student_id, kind, subject, title, score, total, percentage, answers)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8::jsonb) RETURNING id, taken_at`,
      [req.user.id, kind || "quiz", subject || null, title || "Quiz", score, total, percentage, JSON.stringify(review)]
    );
    if (quiz_key) {
      await db.query(
        "INSERT INTO quiz_attempts (student_id, quiz_key, score, total) VALUES ($1, $2, $3, $4) ON CONFLICT DO NOTHING",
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
  const { rows } = await db.query(
    `SELECT r.id, r.student_id, s.name AS student_name, r.kind, r.subject, r.title AS test,
            r.score, r.total, r.percentage, r.taken_at,
            RANK() OVER (ORDER BY r.percentage DESC, r.score DESC, r.taken_at ASC) AS rank
     FROM results r JOIN students s ON s.id = r.student_id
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
    "SELECT quiz_key, score, total, taken_at FROM quiz_attempts WHERE student_id = $1 ORDER BY taken_at DESC",
    [req.user.id]
  );
  res.json(rows);
});

app.get("/api/assignments", authRequired, async (req, res) => {
  const { rows } = await db.query(
    "SELECT id, title, type, subject_id, course, detail, due_date, file_url, created_at FROM assignments ORDER BY created_at DESC"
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
    `SELECT id, name, username, email, role, course, status, whatsapp, notes, fee, pay_date, screenshot_url, joined, created_at
     FROM students ORDER BY created_at DESC`
  );
  res.json(rows);
});

app.post("/api/admin/students", authRequired, adminRequired, async (req, res) => {
  try {
    const { name, username, email, whatsapp, course, password, notes, fee, pay_date, screenshot } = req.body || {};
    if (!name || !username || !password) {
      return res.status(400).json({ error: "Name, username and password are required." });
    }
    if (/\s/.test(username)) {
      return res.status(400).json({ error: "Username cannot contain spaces." });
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
      `INSERT INTO students (name, username, email, password_hash, role, course, status, whatsapp, notes, fee, pay_date, screenshot_url, joined)
       VALUES ($1, $2, $3, $4, 'student', $5, 'Active', $6, $7, $8, $9, $10, CURRENT_DATE) RETURNING *`,
      [name.trim(), username.trim(), (email || "").trim(), hash, course || "asf", (whatsapp || "").trim(), (notes || "").trim(), fee != null ? +fee : 1000, pay_date || null, screenshotUrl]
    );
    res.status(201).json(publicUser(rows[0]));
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: "Could not create the student." });
  }
});

// Enable / disable a student's access (login stops immediately when off).
app.patch("/api/admin/students/:id", authRequired, adminRequired, async (req, res) => {
  const { active } = req.body || {};
  const status = active === false || active === "false" ? "Inactive" : "Active";
  const { rows } = await db.query(
    "UPDATE students SET status = $1 WHERE id = $2 RETURNING *",
    [status, req.params.id]
  );
  if (!rows.length) return res.status(404).json({ error: "Student not found." });
  res.json(publicUser(rows[0]));
});

app.delete("/api/admin/students/:id", authRequired, adminRequired, async (req, res) => {
  const target = await db.query("SELECT role FROM students WHERE id = $1", [req.params.id]);
  if (!target.rows.length) return res.status(404).json({ error: "Student not found." });
  if (target.rows[0].role === "admin") {
    return res.status(400).json({ error: "The admin account cannot be deleted." });
  }
  await db.query("DELETE FROM students WHERE id = $1", [req.params.id]);
  res.json({ ok: true });
});

app.get("/api/admin/results", authRequired, adminRequired, async (req, res) => {
  const { rows } = await db.query(
    `SELECT r.id, s.name AS student_name, s.email, r.kind, r.subject, r.title AS test,
            r.score, r.total, r.percentage, r.taken_at
     FROM results r JOIN students s ON s.id = r.student_id
     ORDER BY r.taken_at DESC LIMIT 500`
  );
  res.json(rows);
});

app.post("/api/admin/assignments", authRequired, adminRequired, async (req, res) => {
  const { title, type, subject, course, detail, due_date, file_url } = req.body || {};
  if (!title) return res.status(400).json({ error: "Title is required." });
  const { rows } = await db.query(
    `INSERT INTO assignments (title, type, subject_id, course, detail, due_date, file_url)
     VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING *`,
    [title, type || "Assignment", subject || null, course || "asf", detail || null, due_date || null, file_url || null]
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
            `INSERT INTO students (name, username, email, password_hash, role, course, status, fee, joined)
             VALUES ($1, $2, '', $3, 'admin', 'asf', 'Active', 0, CURRENT_DATE)
             ON CONFLICT (username) DO NOTHING`,
            ["Admin — Rozgar Pakistan Update", adminUser, hash]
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
    await ensureAdmin();
  });
} else {
  // Required as a module (Vercel serverless, api/index.js): bootstrap on cold start.
  ensureAdmin();
}

module.exports = app;
