// Integration test for the Community Chat routes (backend/server.js).
// Runs the REAL Express app against an in-memory fake Postgres (the `db`
// module is stubbed via the require cache before server.js loads).
// Run:  node test-chat-routes.js        (from backend/)
"use strict";

process.env.JWT_SECRET = "test-secret-for-chat";
process.env.ADMIN_USER = "admin";
process.env.ADMIN_PASS = "Test1234";

const bcrypt = require("bcryptjs");
const jwt = require("jsonwebtoken");
const assert = require("assert");

// ---------- in-memory fake Postgres ----------
const now = () => new Date();
let seq = 0;
function uuid() {
  seq++;
  return "00000000-0000-4000-8000-" + String(seq).padStart(12, "0");
}
const store = {
  students: [],
  chat_messages: [],
  chat_reactions: [],
  chat_pins: [],
  chat_mutes: [],
  chat_hidden: [],
  chat_settings: { announcement_only: false, slow_mode_seconds: 30 },
  subject_mocks: [],
  login_logs: [],
  results: [],
  progress: [],
  quiz_attempts: [],
};

function seedStudent(id, username, name, role, password) {
  store.students.push({
    id, username, name, email: null,
    password_hash: bcrypt.hashSync(password, 10),
    password_plain: password, role, course: "asf", status: "Active",
    whatsapp: null, notes: null, fee: null, pay_date: null,
    payment_method: null, screenshot_url: null, joined: "2026-12-03",
    created_at: now(),
  });
}
const ADMIN_ID = uuid();
const S1_ID = uuid();
const S2_ID = uuid();
seedStudent(ADMIN_ID, "admin", "Admin — Rozgar Pakistan Update", "admin", "Test1234");
seedStudent(S1_ID, "muqaddas", "Muqaddas", "student", "Test1234");
seedStudent(S2_ID, "nauman", "Nauman", "student", "Test1234");
// Leaderboard fixture: Muqaddas has a 10-MCQ and a 5-MCQ result; the
// admin leaderboard must combine them into ONE row (15/15), not two rows.
store.results.push(
  { id: uuid(), student_id: S1_ID, kind: "lecture", subject: "english", title: "English — Lecture Quiz", score: 10, total: 10, percentage: 100, quiz_key: "lec:english:0:0", taken_at: now() },
  { id: uuid(), student_id: S1_ID, kind: "weekly", subject: "gk", title: "General Knowledge — Weekly Quiz", score: 5, total: 5, percentage: 100, quiz_key: "weekly:gk", taken_at: now() },
  { id: uuid(), student_id: S2_ID, kind: "lecture", subject: "english", title: "English — Lecture Quiz", score: 8, total: 10, percentage: 80, quiz_key: "lec:english:0:0", taken_at: now() }
);
store.quiz_attempts.push({ student_id: S1_ID, quiz_key: "lec:english:0:0", score: 10, total: 10, attempt_count: 1, taken_at: now() });

// Subject mocks for the order test: same created_at (one migration
// second), inserted out of order — the API must still return them by
// open date, then subject order, undated last.
const MOCK_CREATED = now();
function seedMock(id, subject_id, title, open_date) {
  store.subject_mocks.push({ id, subject_id, title, question_count: 50, open_date, max_attempts: 1, assigned_to: [], created_at: MOCK_CREATED });
}
seedMock(uuid(), "pakstudy", "Pak Study Mock Test", "2027-01-04");
seedMock(uuid(), "asf", "ASF Act Mock Test 2", "2026-12-27");
seedMock(uuid(), "english", "English Mock Test", "2026-12-13");
seedMock(uuid(), "asf", "ASF Act Mock Test 1", "2026-12-20");
seedMock(uuid(), "gk", "GK Mock Test", null);

function byId(arr, id) { return arr.find((r) => r.id === id); }
function cmpDesc(a, b) {
  const d = new Date(b.created_at) - new Date(a.created_at);
  return d !== 0 ? d : (b.id < a.id ? -1 : b.id > a.id ? 1 : 0);
}

const fakeDb = {
  pool: {},
  query: async (text, params) => {
    params = params || [];
    const t = text.replace(/\s+/g, " ");
    // DDL / no-op inits
    if (/CREATE TABLE|CREATE INDEX|CREATE EXTENSION/.test(t)) return { rows: [], rowCount: 0 };
    if (/INSERT INTO chat_settings \(id, announcement_only, slow_mode_seconds\) VALUES \(1, false, 30\) ON CONFLICT \(id\) DO NOTHING/.test(t)) return { rows: [], rowCount: 0 };
    // Admin bootstrap
    if (/SELECT id FROM students WHERE lower\(username\) = lower\(\$1\) LIMIT 1/.test(t)) {
      const s = store.students.find((x) => x.username.toLowerCase() === String(params[0]).toLowerCase());
      return { rows: s ? [{ id: s.id }] : [] };
    }
    // Username/email taken check (admin Add Student).
    if (/SELECT id FROM students WHERE lower\(username\) = lower\(\$1\) OR/.test(t)) {
      const q = String(params[0]).toLowerCase();
      const e = String(params[1] || "").toLowerCase();
      const s = store.students.find((x) => x.username.toLowerCase() === q || (e !== "" && x.email && x.email.toLowerCase() === e));
      return { rows: s ? [{ id: s.id }] : [] };
    }
    // Admin Add Student: fee comes in as $9 (params[8]); blank/absent = NULL.
    if (/INSERT INTO students \(name, username, email, password_hash, password_plain, role, course, status, whatsapp, notes, fee, pay_date, payment_method, screenshot_url, joined\)/.test(t)) {
      const row = { id: uuid(), name: params[0], username: params[1], email: params[2], password_hash: params[3], password_plain: params[4], role: "student", course: params[5] || "asf", status: "Active", whatsapp: params[6], notes: params[7], fee: params[8], pay_date: params[9], payment_method: params[10], screenshot_url: params[11], joined: "2026-12-04", created_at: now() };
      store.students.push(row);
      return { rows: [row], rowCount: 1 };
    }
    // authRequired account check
    if (/SELECT id, status FROM students WHERE id = \$1/.test(t)) {
      const s = byId(store.students, params[0]);
      return { rows: s ? [{ id: s.id, status: s.status }] : [] };
    }
    // findByLogin
    if (/SELECT \* FROM students WHERE lower\(username\)/.test(t)) {
      const q = String(params[0]).toLowerCase();
      const s = store.students.find((x) => x.username.toLowerCase() === q || (x.email && x.email.toLowerCase() === q));
      return { rows: s ? [s] : [] };
    }
    // chat settings
    if (/SELECT announcement_only, slow_mode_seconds FROM chat_settings/.test(t)) {
      return { rows: [store.chat_settings] };
    }
    if (/INSERT INTO chat_settings \(id, announcement_only, slow_mode_seconds, updated_at\)/.test(t)) {
      store.chat_settings = { announcement_only: !!params[0], slow_mode_seconds: params[1] };
      return { rows: [store.chat_settings] };
    }
    // mutes
    if (/SELECT muted_until, reason FROM chat_mutes WHERE student_id = \$1 AND muted_until > now\(\)/.test(t)) {
      const m = store.chat_mutes.find((x) => x.student_id === params[0] && new Date(x.muted_until) > now());
      return { rows: m ? [{ muted_until: m.muted_until, reason: m.reason }] : [] };
    }
    if (/SELECT m\.student_id, s\.username/.test(t)) {
      const rows = store.chat_mutes
        .filter((m) => new Date(m.muted_until) > now())
        .map((m) => {
          const s = byId(store.students, m.student_id) || {};
          return { student_id: m.student_id, username: s.username, name: s.name, muted_until: m.muted_until, reason: m.reason, created_at: m.created_at };
        })
        .sort((a, b) => new Date(b.muted_until) - new Date(a.muted_until));
      return { rows };
    }
    if (/INSERT INTO chat_mutes/.test(t)) {
      const until = new Date(Date.now() + parseInt(params[1], 10) * 3600 * 1000);
      const ex = store.chat_mutes.find((x) => x.student_id === params[0]);
      if (ex) { ex.muted_until = until; ex.reason = params[2]; ex.muted_by = params[3]; ex.created_at = now(); }
      else store.chat_mutes.push({ student_id: params[0], muted_until: until, reason: params[2], muted_by: params[3], created_at: now() });
      return { rows: [], rowCount: 1 };
    }
    if (/DELETE FROM chat_mutes WHERE student_id = \$1/.test(t)) {
      store.chat_mutes = store.chat_mutes.filter((x) => x.student_id !== params[0]);
      return { rows: [], rowCount: 1 };
    }
    // bot warning throttle
    if (/SELECT created_at FROM chat_messages WHERE sender_type = 'bot'/.test(t)) {
      const bots = store.chat_messages.filter((m) => m.sender_type === "bot").sort(cmpDesc);
      return { rows: bots.length ? [{ created_at: bots[0].created_at }] : [] };
    }
    if (/INSERT INTO chat_messages \(student_id, sender_type, display_id, body, kind\) VALUES \(NULL, 'bot'/.test(t)) {
      store.chat_messages.push({ id: uuid(), student_id: null, sender_type: "bot", display_id: "Rozgar Bot", body: params[0], kind: "text", media_data: null, reply_to_id: null, created_at: now(), edited_at: null, deleted_at: null });
      return { rows: [], rowCount: 1 };
    }
    // slow mode: last own message
    if (/SELECT created_at FROM chat_messages WHERE student_id = \$1 AND deleted_at IS NULL ORDER BY created_at DESC LIMIT 1/.test(t)) {
      const mine = store.chat_messages.filter((m) => m.student_id === params[0] && !m.deleted_at).sort(cmpDesc);
      return { rows: mine.length ? [{ created_at: mine[0].created_at }] : [] };
    }
    // message insert
    if (/INSERT INTO chat_messages \(student_id, sender_type, display_id, body, kind, media_data, reply_to_id\)/.test(t)) {
      const row = { id: uuid(), student_id: params[0], sender_type: params[1], display_id: params[2], body: params[3], kind: params[4], media_data: params[5], reply_to_id: params[6], created_at: now(), edited_at: null, deleted_at: null };
      store.chat_messages.push(row);
      return { rows: [row], rowCount: 1 };
    }
    // message existence checks
    if (/SELECT id FROM chat_messages WHERE id = \$1 AND deleted_at IS NULL/.test(t)) {
      const m = store.chat_messages.find((x) => x.id === params[0] && !x.deleted_at);
      return { rows: m ? [{ id: m.id }] : [] };
    }
    if (/SELECT id, student_id FROM chat_messages WHERE id = \$1 AND deleted_at IS NULL/.test(t)) {
      const m = store.chat_messages.find((x) => x.id === params[0] && !x.deleted_at);
      return { rows: m ? [{ id: m.id, student_id: m.student_id }] : [] };
    }
    if (/SELECT id, student_id, kind, created_at FROM chat_messages WHERE id = \$1 AND deleted_at IS NULL/.test(t)) {
      const m = store.chat_messages.find((x) => x.id === params[0] && !x.deleted_at);
      return { rows: m ? [{ id: m.id, student_id: m.student_id, kind: m.kind, created_at: m.created_at }] : [] };
    }
    // shaping helpers
    if (/SELECT message_id, emoji, student_id FROM chat_reactions WHERE message_id = ANY/.test(t)) {
      return { rows: store.chat_reactions.filter((r) => params[0].includes(r.message_id)) };
    }
    if (/SELECT message_id FROM chat_pins WHERE message_id = ANY/.test(t)) {
      return { rows: store.chat_pins.filter((p) => params[0].includes(p.message_id)).map((p) => ({ message_id: p.message_id })) };
    }
    if (/SELECT id, display_id, body, kind FROM chat_messages WHERE id = ANY/.test(t)) {
      return { rows: store.chat_messages.filter((m) => params[0].includes(m.id)).map((m) => ({ id: m.id, display_id: m.display_id, body: m.body, kind: m.kind })) };
    }
    // message lists (v2: every list excludes messages the requester hid)
    if (/SELECT \* FROM chat_messages WHERE deleted_at IS NULL AND body ILIKE \$1/.test(t)) {
      const q = String(params[0]).replace(/%/g, "").toLowerCase();
      const hidden = new Set(store.chat_hidden.filter((h) => h.student_id === params[1]).map((h) => h.message_id));
      const rows = store.chat_messages.filter((m) => !m.deleted_at && !hidden.has(m.id) && m.body.toLowerCase().includes(q)).sort(cmpDesc).slice(0, params[2]);
      return { rows };
    }
    if (/SELECT \* FROM chat_messages WHERE deleted_at IS NULL AND \(created_at, id\) </.test(t)) {
      const hidden = new Set(store.chat_hidden.filter((h) => h.student_id === params[2]).map((h) => h.message_id));
      const rows = store.chat_messages
        .filter((m) => !m.deleted_at && !hidden.has(m.id) && (new Date(m.created_at) < new Date(params[0]) || (new Date(m.created_at).getTime() === new Date(params[0]).getTime() && m.id < params[1])))
        .sort(cmpDesc).slice(0, params[3]);
      return { rows };
    }
    if (/SELECT \* FROM chat_messages WHERE deleted_at IS NULL AND id NOT IN \(SELECT message_id FROM chat_hidden WHERE student_id = \$1\) AND body ~\* \$2/.test(t)) {
      const hidden = new Set(store.chat_hidden.filter((h) => h.student_id === params[0]).map((h) => h.message_id));
      const re = new RegExp(params[1], "i");
      const rows = store.chat_messages.filter((m) => !m.deleted_at && !hidden.has(m.id) && re.test(m.body)).sort(cmpDesc).slice(0, 50);
      return { rows };
    }
    if (/SELECT \* FROM chat_messages WHERE deleted_at IS NULL AND id NOT IN \(SELECT message_id FROM chat_hidden WHERE student_id = \$1\) ORDER BY created_at DESC/.test(t)) {
      const hidden = new Set(store.chat_hidden.filter((h) => h.student_id === params[0]).map((h) => h.message_id));
      const rows = store.chat_messages.filter((m) => !m.deleted_at && !hidden.has(m.id)).sort(cmpDesc).slice(0, params[1]);
      return { rows };
    }
    if (/SELECT \* FROM chat_messages ORDER BY created_at DESC/.test(t)) {
      const rows = store.chat_messages.slice().sort(cmpDesc).slice(0, params[0]);
      return { rows };
    }
    if (/SELECT m\.\* FROM chat_messages m JOIN chat_pins p/.test(t)) {
      const hidden = new Set(store.chat_hidden.filter((h) => h.student_id === params[0]).map((h) => h.message_id));
      const rows = store.chat_pins
        .map((p) => store.chat_messages.find((m) => m.id === p.message_id))
        .filter((m) => m && !m.deleted_at && !hidden.has(m.id))
        .sort((a, b) => {
          const pa = store.chat_pins.find((p) => p.message_id === a.id);
          const pb = store.chat_pins.find((p) => p.message_id === b.id);
          return new Date(pb.pinned_at) - new Date(pa.pinned_at);
        })
        .slice(0, 10);
      return { rows };
    }
    // reactions
    if (/INSERT INTO chat_reactions/.test(t)) {
      const ex = store.chat_reactions.find((r) => r.message_id === params[0] && r.student_id === params[1] && r.emoji === params[2]);
      if (ex) return { rows: [], rowCount: 0 };
      store.chat_reactions.push({ message_id: params[0], student_id: params[1], emoji: params[2], created_at: now() });
      return { rows: [], rowCount: 1 };
    }
    if (/DELETE FROM chat_reactions WHERE message_id/.test(t)) {
      store.chat_reactions = store.chat_reactions.filter((r) => !(r.message_id === params[0] && r.student_id === params[1] && r.emoji === params[2]));
      return { rows: [], rowCount: 1 };
    }
    if (/SELECT emoji, COUNT\(\*\) AS c, bool_or/.test(t)) {
      const counts = {};
      store.chat_reactions.filter((r) => r.message_id === params[0]).forEach((r) => {
        counts[r.emoji] = counts[r.emoji] || { emoji: r.emoji, c: 0, mine: false };
        counts[r.emoji].c++;
        if (r.student_id === params[1]) counts[r.emoji].mine = true;
      });
      return { rows: Object.values(counts).sort((a, b) => b.c - a.c) };
    }
    // delete / edit / hide-for-me
    if (/INSERT INTO chat_hidden/.test(t)) {
      if (!store.chat_hidden.find((h) => h.message_id === params[0] && h.student_id === params[1])) {
        store.chat_hidden.push({ message_id: params[0], student_id: params[1], created_at: now() });
      }
      return { rows: [], rowCount: 1 };
    }
    if (/UPDATE chat_messages SET deleted_at = now\(\) WHERE id = \$1/.test(t)) {
      const m = byId(store.chat_messages, params[0]);
      if (m) m.deleted_at = now();
      return { rows: [], rowCount: 1 };
    }
    if (/DELETE FROM chat_pins WHERE message_id = \$1/.test(t)) {
      store.chat_pins = store.chat_pins.filter((p) => p.message_id !== params[0]);
      return { rows: [], rowCount: 1 };
    }
    if (/UPDATE chat_messages SET body = \$1, edited_at = now\(\) WHERE id = \$2 RETURNING \*/.test(t)) {
      const m = byId(store.chat_messages, params[1]);
      if (m) { m.body = params[0]; m.edited_at = now(); }
      return { rows: m ? [m] : [] };
    }
    // pins
    if (/INSERT INTO chat_pins/.test(t)) {
      if (!store.chat_pins.find((p) => p.message_id === params[0])) {
        store.chat_pins.push({ message_id: params[0], pinned_by: params[1], pinned_at: now() });
      }
      return { rows: [], rowCount: 1 };
    }
    // mute target lookup
    if (/SELECT id, username, role FROM students WHERE id = \$1/.test(t)) {
      const s = byId(store.students, params[0]);
      return { rows: s ? [{ id: s.id, username: s.username, role: s.role }] : [] };
    }
    // subject mocks (order test): mirror the API's deterministic order —
    // open date first, then subject order, undated last, then creation.
    if (/SELECT \* FROM subject_mocks ORDER BY/.test(t)) {
      const order = { english: 0, asf: 1, pakstudy: 2, gk: 3, maths: 4, islamiat: 5 };
      const rows = store.subject_mocks.slice().sort((a, b) => {
        if (a.open_date !== b.open_date) return !a.open_date ? 1 : (!b.open_date ? -1 : (a.open_date < b.open_date ? -1 : 1));
        const oa = order[a.subject_id] == null ? 99 : order[a.subject_id];
        const ob = order[b.subject_id] == null ? 99 : order[b.subject_id];
        if (oa !== ob) return oa - ob;
        return new Date(a.created_at) - new Date(b.created_at);
      });
      return { rows };
    }
    if (/SELECT attempt_count FROM quiz_attempts WHERE student_id = \$1 AND quiz_key = \$2 LIMIT 1/.test(t)) {
      return { rows: [] };
    }
    // admin mock list: attempts-per-mock count (all 0 in this fixture).
    if (/SELECT COUNT\(DISTINCT student_id\) AS c FROM quiz_attempts WHERE quiz_key = \$1/.test(t)) {
      return { rows: [{ c: 0 }] };
    }
    // login logs: one row per successful login, admin list newest-first.
    if (/INSERT INTO login_logs \(student_id, device\) VALUES \(\$1, \$2\)/.test(t)) {
      store.login_logs.push({ id: uuid(), student_id: params[0], device: params[1], logged_in_at: now() });
      return { rows: [], rowCount: 1 };
    }
    if (/SELECT l\.id, l\.student_id, l\.logged_in_at, l\.device, s\.username, s\.name FROM login_logs l JOIN students s ON s\.id = l\.student_id ORDER BY l\.logged_in_at DESC, l\.id DESC LIMIT 100/.test(t)) {
      const rows = store.login_logs.slice().sort((a, b) => {
        const d = new Date(b.logged_in_at) - new Date(a.logged_in_at);
        return d !== 0 ? d : (b.id < a.id ? -1 : b.id > a.id ? 1 : 0);
      }).slice(0, 100).map((l) => {
        const s = byId(store.students, l.student_id) || {};
        return { id: l.id, student_id: l.student_id, logged_in_at: l.logged_in_at, device: l.device, username: s.username, name: s.name };
      });
      return { rows };
    }
    // Leaderboard (admin-only aggregate: one row per student).
    if (/FROM results r JOIN students s ON s\.id = r\.student_id/.test(t) && /GROUP BY s\.id/.test(t)) {
      const byStudent = {};
      store.results.forEach((r) => {
        const st = byId(store.students, r.student_id);
        if (!st || st.role === "admin") return;
        byStudent[st.id] = byStudent[st.id] || { student_id: st.id, student_name: st.name, username: st.username, tests_taken: 0, score: 0, total: 0, last_taken_at: r.taken_at };
        const row = byStudent[st.id];
        row.tests_taken++; row.score += r.score; row.total += r.total;
        if (new Date(r.taken_at) > new Date(row.last_taken_at)) row.last_taken_at = r.taken_at;
      });
      const rows = Object.values(byStudent).map((r) => ({ ...r, percentage: r.total ? Math.round((r.score / r.total) * 100) : 0 }))
        .sort((a, b) => b.percentage - a.percentage || b.score - a.score);
      return { rows };
    }
    // Progress / mark-complete.
    if (/SELECT COUNT\(\*\) AS c FROM questions WHERE subject_id = \$1 AND kind = 'lecture' AND topic_idx = \$2/.test(t)) {
      return { rows: [{ c: 10 }] };
    }
    if (/SELECT 1 FROM quiz_attempts WHERE student_id = \$1 AND quiz_key LIKE \$2 LIMIT 1/.test(t)) {
      const prefix = String(params[1]).replace(/%$/, "");
      const found = store.quiz_attempts.some((a) => a.student_id === params[0] && a.quiz_key.startsWith(prefix));
      return { rows: found ? [{ "?column?": 1 }] : [] };
    }
    if (/INSERT INTO progress \(student_id, subject_id, topic_idx, done\)/.test(t)) {
      const ex = store.progress.find((x) => x.student_id === params[0] && x.subject_id === params[1] && x.topic_idx === params[2]);
      if (ex) ex.done = !!params[3];
      else store.progress.push({ student_id: params[0], subject_id: params[1], topic_idx: params[2], done: !!params[3] });
      return { rows: [], rowCount: 1 };
    }
    if (/SELECT subject_id, topic_idx, done FROM progress WHERE student_id = \$1/.test(t)) {
      return { rows: store.progress.filter((x) => x.student_id === params[0]) };
    }
    throw new Error("fakeDb: unhandled query: " + text.slice(0, 120));
  },
};

// Stub ./db before server.js loads (both server.js and auth.js use it).
const dbPath = require.resolve("./db.js");
require.cache[dbPath] = { id: dbPath, filename: dbPath, loaded: true, exports: fakeDb };

const app = require("./server.js");
const PORT = 3456;
const BASE = "http://127.0.0.1:" + PORT;

function tokenFor(id, username, role) {
  return jwt.sign({ id, username, role }, "test-secret-for-chat", { expiresIn: "1d" });
}
async function call(method, path, token, body, extraHeaders) {
  const r = await fetch(BASE + path, {
    method,
    headers: { "Content-Type": "application/json", ...(token ? { Authorization: "Bearer " + token } : {}), ...(extraHeaders || {}) },
    body: body ? JSON.stringify(body) : undefined,
  });
  let j = {};
  try { j = await r.json(); } catch (e) {}
  return { status: r.status, body: j };
}

(async () => {
  const server = app.listen(PORT);
  await new Promise((res) => server.once("listening", res));
  let passed = 0;
  function ok(name, cond) {
    assert(cond, "FAILED: " + name);
    passed++;
    console.log("  PASS:", name);
  }
  try {
    const adminTok = tokenFor(ADMIN_ID, "admin", "admin");
    const s1Tok = tokenFor(S1_ID, "muqaddas", "student");
    const s2Tok = tokenFor(S2_ID, "nauman", "student");

    // Auth: real login path works
    let r = await call("POST", "/api/auth/login", null, { identifier: "muqaddas", password: "Test1234" });
    ok("login as student works", r.status === 200 && r.body.user && r.body.user.username === "muqaddas");
    r = await call("POST", "/api/auth/login", null, { identifier: "muqaddas", password: "wrong" });
    ok("wrong password rejected", r.status === 401);
    r = await call("GET", "/api/chat/messages", null);
    ok("chat needs login", r.status === 401);

    // Default settings
    r = await call("GET", "/api/admin/chat/settings", adminTok);
    ok("default settings (announce off, slow 30)", r.status === 200 && r.body.settings.announcement_only === false && r.body.settings.slow_mode_seconds === 30);

    // Empty chat
    r = await call("GET", "/api/chat/messages", s1Tok);
    ok("empty chat loads", r.status === 200 && r.body.messages.length === 0 && r.body.settings.slow_mode_seconds === 30);

    // Send text + mention
    r = await call("POST", "/api/chat/messages", s1Tok, { body: "Assalam o Alaikum @admin, test kab hai?" });
    ok("send text message", r.status === 201 && r.body.display_id === "muqaddas" && r.body.sender_type === "student" && r.body.mine === true);
    const msg1 = r.body.id;

    // Slow mode blocks the second message (30s default)
    r = await call("POST", "/api/chat/messages", s1Tok, { body: "dobara" });
    ok("slow mode blocks immediate second message", r.status === 429 && r.body.retry_after > 0);

    // Admin sets slow mode to 0 -> posting works again
    r = await call("POST", "/api/admin/chat/settings", adminTok, { announcement_only: false, slow_mode_seconds: 0 });
    ok("admin sets slow mode 0", r.status === 200 && r.body.settings.slow_mode_seconds === 0);
    r = await call("POST", "/api/chat/messages", s1Tok, { body: "Ab theek hai" });
    ok("post after slow mode off", r.status === 201);
    const msg2 = r.body.id;

    // Blocked link -> 400 + Rozgar Bot warning appears
    r = await call("POST", "/api/chat/messages", s1Tok, { body: "Join karo https://chat.whatsapp.com/AbCdEf123" });
    ok("WhatsApp link rejected", r.status === 400 && /YouTube/.test(r.body.error));
    r = await call("GET", "/api/chat/messages", s1Tok);
    const bots = r.body.messages.filter((m) => m.sender_type === "bot");
    ok("Rozgar Bot warning posted", bots.length === 1 && bots[0].display_id === "Rozgar Bot" && /Links share karna allowed nahi/.test(bots[0].body));
    ok("rejected link message NOT saved", r.body.messages.filter((m) => /chat\.whatsapp/.test(m.body)).length === 0);

    // Second blocked link within a minute -> still 400, but NO second bot warning
    r = await call("POST", "/api/chat/messages", s1Tok, { body: "t.me/rozgarjobs" });
    ok("Telegram link rejected", r.status === 400);
    r = await call("GET", "/api/chat/messages", s1Tok);
    ok("bot warning rate-limited to 1/min", r.body.messages.filter((m) => m.sender_type === "bot").length === 1);

    // YouTube link allowed
    r = await call("POST", "/api/chat/messages", s1Tok, { body: "Ye video dekho https://www.youtube.com/watch?v=abc123" });
    ok("YouTube link allowed", r.status === 201);
    const msgYt = r.body.id;

    // Bad word rejected
    r = await call("POST", "/api/chat/messages", s1Tok, { body: "wo chutiya hai" });
    ok("bad word rejected", r.status === 400);

    // Second student posts, reply, reactions
    r = await call("POST", "/api/chat/messages", s2Tok, { body: "Hello @muqaddas, kal test hai" });
    ok("second student posts", r.status === 201 && r.body.display_id === "nauman");
    const msg3 = r.body.id;
    r = await call("POST", "/api/chat/messages", s1Tok, { body: "Shukriya!", reply_to_id: msg3 });
    ok("reply to a message", r.status === 201 && r.body.reply_to && r.body.reply_to.id === msg3 && /Hello/.test(r.body.reply_to.body));
    r = await call("POST", "/api/chat/messages/" + msg3 + "/react", s1Tok, { emoji: "👍" });
    ok("react thumbs up", r.status === 200 && r.body.reactions.length === 1 && r.body.reactions[0].count === 1 && r.body.reactions[0].mine === true);
    r = await call("POST", "/api/chat/messages/" + msg3 + "/react", s1Tok, { emoji: "👍" });
    ok("react again toggles off", r.status === 200 && r.body.reactions.length === 0);
    r = await call("POST", "/api/chat/messages/" + msg3 + "/react", s2Tok, { emoji: "❤️" });
    ok("other student reacts", r.status === 200 && r.body.reactions[0].emoji === "❤️");
    r = await call("POST", "/api/chat/messages/" + msg3 + "/react", s1Tok, { emoji: "not-an-emoji" });
    ok("invalid reaction rejected", r.status === 400);

    // Edit own message (within 10 min) + edit rules
    r = await call("PATCH", "/api/chat/messages/" + msg2, s1Tok, { body: "Ab bilkul theek hai" });
    ok("edit own message", r.status === 200 && r.body.body === "Ab bilkul theek hai" && !!r.body.edited_at);
    r = await call("PATCH", "/api/chat/messages/" + msg2, s1Tok, { body: "link https://chat.whatsapp.com/X" });
    ok("edit with blocked link rejected", r.status === 400);
    r = await call("PATCH", "/api/chat/messages/" + msg3, s1Tok, { body: "hacked" });
    ok("cannot edit someone else's message", r.status === 403);

    // Delete: own ok, other's forbidden, admin can delete any
    r = await call("DELETE", "/api/chat/messages/" + msg2, s1Tok);
    ok("delete own message", r.status === 200);
    r = await call("GET", "/api/chat/messages", s1Tok);
    ok("deleted message hidden from chat", r.body.messages.filter((m) => m.id === msg2).length === 0);
    r = await call("DELETE", "/api/chat/messages/" + msg3, s1Tok);
    ok("cannot delete someone else's message", r.status === 403);
    r = await call("DELETE", "/api/chat/messages/" + msg3, adminTok);
    ok("admin deletes any message", r.status === 200);

    // Pin / unpin (admin only)
    r = await call("POST", "/api/chat/messages/" + msgYt + "/pin", s1Tok);
    ok("student cannot pin", r.status === 403);
    r = await call("POST", "/api/chat/messages/" + msgYt + "/pin", adminTok);
    ok("admin pins", r.status === 200);
    r = await call("GET", "/api/chat/pins", s1Tok);
    ok("pinned message listed", r.status === 200 && r.body.length === 1 && r.body[0].id === msgYt);
    r = await call("GET", "/api/chat/messages", s1Tok);
    ok("message shows pinned true after pin (pin-button state)", r.body.messages.some((m) => m.id === msgYt && m.pinned === true));
    r = await call("DELETE", "/api/chat/messages/" + msgYt + "/pin", adminTok);
    ok("admin unpins", r.status === 200);
    r = await call("GET", "/api/chat/pins", s1Tok);
    ok("pin list empty after unpin", r.body.length === 0);
    r = await call("GET", "/api/chat/messages", s1Tok);
    ok("message shows pinned false after unpin (pin-button state)", r.body.messages.some((m) => m.id === msgYt && m.pinned === false));

    // Mute: timed, blocks posting, unmute restores
    r = await call("POST", "/api/admin/chat/mute", adminTok, { student_id: S1_ID, duration_hours: 1, reason: "fazool chat" });
    ok("admin mutes student 1 hour", r.status === 200 && r.body.username === "muqaddas");
    r = await call("POST", "/api/chat/messages", s1Tok, { body: "main bol sakta hoon?" });
    ok("muted student cannot post", r.status === 403 && /restrict/.test(r.body.error));
    r = await call("GET", "/api/chat/messages", s1Tok);
    ok("muted student can still read", r.status === 200 && r.body.muted_until);
    r = await call("POST", "/api/admin/chat/mute", adminTok, { student_id: S1_ID, duration_hours: 99 });
    ok("invalid mute duration rejected", r.status === 400);
    r = await call("DELETE", "/api/admin/chat/mute/" + S1_ID, adminTok);
    ok("admin unmutes", r.status === 200);
    r = await call("GET", "/api/chat/messages", s1Tok);
    ok("muted_until cleared after unmute (notice hides)", r.body.muted_until == null);
    r = await call("POST", "/api/chat/messages", s1Tok, { body: "Wapas aa gaya" });
    ok("posting works after unmute", r.status === 201);

    // Announcement-only mode
    r = await call("POST", "/api/admin/chat/settings", adminTok, { announcement_only: true, slow_mode_seconds: 0 });
    ok("announcement mode on", r.status === 200 && r.body.settings.announcement_only === true);
    r = await call("POST", "/api/chat/messages", s1Tok, { body: "koi sun raha hai?" });
    ok("student blocked in announcement mode", r.status === 403);
    r = await call("GET", "/api/chat/messages", s1Tok);
    ok("announcement_only flag returned for the notice", r.status === 200 && r.body.settings && r.body.settings.announcement_only === true);
    r = await call("POST", "/api/chat/messages", adminTok, { body: "Kal test hai — sab tayyar raho" });
    ok("admin can post in announcement mode", r.status === 201 && r.body.display_id === "Admin" && r.body.sender_type === "admin");
    r = await call("POST", "/api/admin/chat/settings", adminTok, { announcement_only: false, slow_mode_seconds: 0 });
    ok("announcement mode off", r.status === 200);
    r = await call("GET", "/api/chat/messages", s1Tok);
    ok("announcement_only false after mode off (notice hides)", r.body.settings.announcement_only === false);

    // Search
    r = await call("GET", "/api/chat/messages?q=video", s1Tok);
    ok("search finds YouTube message first", r.status === 200 && r.body.search === true && r.body.messages.length === 2 && r.body.messages[0].id === msgYt);
    r = await call("GET", "/api/chat/messages?q=zzzznothing", s1Tok);
    ok("search with no match is empty", r.body.messages.length === 0);

    // Photo, voice, sticker
    r = await call("POST", "/api/chat/messages", s1Tok, { kind: "photo", media_data: "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==" });
    ok("photo message", r.status === 201 && r.body.kind === "photo");
    r = await call("POST", "/api/chat/messages", s1Tok, { kind: "voice", media_data: "data:audio/webm;base64,GkXfo59ChoEBQveBAULygQRC84EIQoKEd2VibUKHgQRChYECGFOAZwH" });
    ok("voice note message", r.status === 201 && r.body.kind === "voice");
    r = await call("POST", "/api/chat/messages", s1Tok, { kind: "sticker", body: "sticker-laugh" });
    ok("sticker message", r.status === 201 && r.body.kind === "sticker");
    r = await call("POST", "/api/chat/messages", s1Tok, { kind: "sticker", body: "sticker-nope" });
    ok("unknown sticker rejected", r.status === 400);
    r = await call("POST", "/api/chat/messages", s1Tok, { kind: "photo", media_data: "data:image/png;base64," + "A".repeat(5 * 1024 * 1024) });
    ok("oversize photo rejected", r.status === 400);

    // Admin moderation list shows deleted messages too
    r = await call("GET", "/api/admin/chat/messages?limit=50", adminTok);
    ok("admin list includes deleted messages", r.status === 200 && r.body.filter((m) => m.deleted_at).length >= 2);
    r = await call("GET", "/api/admin/chat/messages", s1Tok);
    ok("student cannot open admin chat list", r.status === 403);

    // Mentions: messages where I was @mentioned, newest first (v2)
    r = await call("POST", "/api/chat/messages", s1Tok, { body: "@nauman ye wala samjha do" });
    ok("post a mention of nauman", r.status === 201);
    const msgA = r.body.id;
    r = await call("POST", "/api/chat/messages", s2Tok, { body: "Hello @muqaddas, dobara batao" });
    ok("post a mention of muqaddas", r.status === 201);
    const msgB = r.body.id;
    r = await call("GET", "/api/chat/mentions", s1Tok);
    ok("mentions for muqaddas lists only her mentions", r.status === 200 && r.body.length === 1 && r.body[0].id === msgB);
    r = await call("GET", "/api/chat/mentions", s2Tok);
    ok("mentions for nauman lists only his mentions", r.status === 200 && r.body.length === 1 && r.body[0].id === msgA);
    r = await call("GET", "/api/chat/mentions", adminTok);
    ok("mentions for admin lists @admin messages", r.status === 200 && r.body.some((m) => m.id === msg1) && r.body.every((m) => /@admin/i.test(m.body)));
    r = await call("GET", "/api/chat/mentions", null);
    ok("mentions need login", r.status === 401);

    // Delete for me: hidden only for the hider, still visible to everyone else (v2)
    r = await call("POST", "/api/chat/messages/" + msgB + "/hide", s1Tok);
    ok("hide for me works", r.status === 200 && r.body.ok === true);
    r = await call("GET", "/api/chat/messages", s1Tok);
    ok("hidden message gone from my chat", r.body.messages.filter((m) => m.id === msgB).length === 0);
    r = await call("GET", "/api/chat/messages", s2Tok);
    ok("hidden message still visible to others", r.body.messages.filter((m) => m.id === msgB).length === 1);
    r = await call("GET", "/api/chat/mentions", s1Tok);
    ok("hidden message gone from my mentions", r.body.filter((m) => m.id === msgB).length === 0);
    r = await call("POST", "/api/chat/messages/" + msgB + "/hide", s1Tok);
    ok("hide again is idempotent", r.status === 200);
    r = await call("POST", "/api/chat/messages/" + msg2 + "/hide", s1Tok);
    ok("cannot hide a deleted message", r.status === 404);
    r = await call("POST", "/api/chat/messages/00000000-0000-4000-8000-000000000099/hide", s1Tok);
    ok("cannot hide a missing message", r.status === 404);

    // Pins respect hide-for-me too (v2)
    r = await call("POST", "/api/chat/messages/" + msgA + "/pin", adminTok);
    ok("admin pins msgA", r.status === 200);
    r = await call("GET", "/api/chat/pins", s2Tok);
    ok("pinned visible to others", r.body.length === 1 && r.body[0].id === msgA);
    r = await call("POST", "/api/chat/messages/" + msgA + "/hide", s1Tok);
    ok("hide own pinned message for me", r.status === 200);
    r = await call("GET", "/api/chat/pins", s1Tok);
    ok("hidden pinned message gone from my pins", r.body.length === 0);
    r = await call("GET", "/api/chat/pins", s2Tok);
    ok("hidden pinned message still in others' pins", r.body.length === 1);
    r = await call("GET", "/api/chat/messages?q=nauman", s1Tok);
    ok("search also hides my hidden messages", r.body.messages.filter((m) => m.id === msgA).length === 0);

    // Admin bypasses chat restrictions (defect a): announcement-only on,
    // a muted student is blocked, the admin is not.
    r = await call("POST", "/api/admin/chat/settings", adminTok, { announcement_only: true, slow_mode_seconds: 0 });
    ok("announcement-only on", r.status === 200 && r.body.settings.announcement_only === true);
    r = await call("POST", "/api/chat/messages", s1Tok, { body: "student during announcement-only" });
    ok("student blocked while announcement-only is on", r.status === 403);
    r = await call("POST", "/api/chat/messages", adminTok, { body: "Admin announcement — mock tests 13 Dec se" });
    ok("admin can post while announcement-only is on", r.status === 201);
    r = await call("POST", "/api/admin/chat/settings", adminTok, { announcement_only: false, slow_mode_seconds: 0 });
    ok("announcement-only off again", r.status === 200 && r.body.settings.announcement_only === false);
    r = await call("POST", "/api/admin/chat/mute", adminTok, { student_id: S1_ID, duration_hours: 1, reason: "test mute" });
    ok("admin mutes a student", r.status === 200);
    r = await call("GET", "/api/chat/messages", s1Tok);
    ok("muted student sees muted_until", r.status === 200 && !!r.body.muted_until);
    r = await call("GET", "/api/chat/messages", adminTok);
    ok("admin sees no muted_until", r.status === 200 && r.body.muted_until == null);
    r = await call("POST", "/api/chat/messages", s1Tok, { body: "muted student tries to post" });
    ok("muted student cannot post", r.status === 403);
    r = await call("POST", "/api/chat/messages", adminTok, { body: "Admin post while a student is muted" });
    ok("admin can post while a student is muted", r.status === 201);
    r = await call("DELETE", "/api/admin/chat/mute/" + S1_ID, adminTok);
    ok("admin unmutes the student", r.status === 200);
    r = await call("POST", "/api/chat/messages", s1Tok, { body: "back after unmute" });
    ok("student can post after unmute", r.status === 201);

    // Subject mock order (defect d): open date, then subject order,
    // undated last — stable even though all five share one created_at.
    r = await call("GET", "/api/subject-mocks", s1Tok);
    ok("mock list order is open-date then subject order", r.status === 200 && r.body.length === 5 &&
      r.body.map((m) => m.title).join("|") === "English Mock Test|ASF Act Mock Test 1|ASF Act Mock Test 2|Pak Study Mock Test|GK Mock Test");

    // Admin Panel 'Subject Mock Tests' list: same date order as the
    // student list (it renders from /api/admin/subject-mocks, which used
    // to order by created_at DESC — unstable for same-second rows).
    r = await call("GET", "/api/admin/subject-mocks", adminTok);
    ok("admin mock list order is open-date then subject order", r.status === 200 && r.body.length === 5 &&
      r.body.map((m) => m.title).join("|") === "English Mock Test|ASF Act Mock Test 1|ASF Act Mock Test 2|Pak Study Mock Test|GK Mock Test");

    // Login logs: a successful login is recorded (short device label from
    // the User-Agent), a failed login is not; the admin list is
    // newest-first with username + device; students get 403.
    const ANDROID_UA = "Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36";
    r = await call("POST", "/api/auth/login", null, { identifier: "nauman", password: "Test1234" }, { "User-Agent": ANDROID_UA });
    ok("login from Android Chrome works", r.status === 200 && r.body.user.username === "nauman");
    r = await call("POST", "/api/auth/login", null, { identifier: "nauman", password: "wrong" });
    ok("failed login rejected (and not logged)", r.status === 401);
    r = await call("GET", "/api/admin/login-logs", adminTok);
    ok("admin sees login logs newest-first with username and device", r.status === 200 && Array.isArray(r.body) && r.body.length === 2 &&
      r.body[0].username === "nauman" && r.body[0].device === "Android / Chrome Mobile" && !!r.body[0].logged_in_at &&
      r.body[1].username === "muqaddas");
    r = await call("GET", "/api/admin/login-logs", s1Tok);
    ok("student cannot open login logs", r.status === 403);
    r = await call("GET", "/api/admin/login-logs", null);
    ok("login logs need login", r.status === 401);

    // Fee is empty by default: no Rs 1,000 anywhere. Add Student with no
    // fee stores NULL; an explicitly entered fee stores as given.
    r = await call("POST", "/api/admin/students", adminTok, { name: "Fee Test", username: "feetest", password: "Test1234@" });
    ok("Add Student with no fee stores fee null, not 1000", r.status === 201 && r.body.fee === null);
    r = await call("POST", "/api/admin/students", adminTok, { name: "Fee Paid", username: "feepaid", password: "Test1234@", fee: 300 });
    ok("Add Student with an explicit fee stores it as given", r.status === 201 && r.body.fee === 300);
    // Self-registration is CLOSED (user decision 2026-12-04): the
    // register endpoint must refuse with 403 and create nothing, while
    // admin Add Student and login keep working exactly as before.
    r = await call("POST", "/api/auth/register", null, { name: "Reg Test", username: "regtest", password: "Test1234@" });
    ok("self-registration is closed (403, nothing created)", r.status === 403 && /Registration is closed/.test(r.body.error || ""));
    r = await call("POST", "/api/admin/students", adminTok, { name: "After Close", username: "afterclose", password: "Test1234@" });
    ok("admin Add Student still creates a student after register closed", r.status === 201 && r.body.username === "afterclose");
    r = await call("POST", "/api/auth/login", null, { identifier: "muqaddas", password: "Test1234" });
    ok("login still works after register closed", r.status === 200 && r.body.user && r.body.user.username === "muqaddas");

    // Leaderboard is admin-only and aggregated (8 Dec 2026): a student
    // gets 403; the admin sees one combined row per student.
    r = await call("GET", "/api/leaderboard", s1Tok);
    ok("student cannot open leaderboard", r.status === 403);
    r = await call("GET", "/api/leaderboard", adminTok);
    ok("admin leaderboard combines 5 and 10 MCQ results into one row", r.status === 200 && r.body.length === 2 &&
      r.body[0].username === "muqaddas" && r.body[0].tests_taken === 2 && r.body[0].score === 15 && r.body[0].total === 15 && r.body[0].percentage === 100 && r.body[0].rank === 1 &&
      r.body[1].username === "nauman" && r.body[1].score === 8 && r.body[1].total === 10);
    // Mark topic complete after its quiz (regression: qc.rows bug made
    // this throw, so the button appeared to do nothing).
    r = await call("POST", "/api/progress", s1Tok, { subject: "english", topic: 0, done: true });
    ok("mark topic complete works after lecture quiz", r.status === 200 && r.body.ok === true);
    r = await call("GET", "/api/progress", s1Tok);
    ok("progress returns the completed topic", r.status === 200 && r.body.some((x) => x.subject_id === "english" && x.topic_idx === 0 && x.done === true));

    // Pagination: latest 50 then older via cursor
    r = await call("GET", "/api/chat/messages", s1Tok);
    ok("chat list loads with settings + mute info", r.status === 200 && r.body.settings && "muted_until" in r.body);
    const oldest = r.body.messages[0];
    r = await call("GET", "/api/chat/messages?before=" + encodeURIComponent(oldest.created_at) + "&before_id=" + oldest.id, s1Tok);
    ok("older-messages cursor returns empty at start", r.status === 200 && r.body.messages.length === 0);

    console.log("\nCHAT ROUTES: " + passed + " checks passed");
  } catch (e) {
    console.error("\nFAILED:", e.message);
    process.exitCode = 1;
  } finally {
    server.close();
  }
})();
