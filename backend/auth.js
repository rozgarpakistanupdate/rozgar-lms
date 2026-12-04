// Auth helpers: bcrypt passwords + JWT. No Supabase Auth — plain username/password
// login, exactly like the current LMS (admin-created accounts), but the accounts
// now live in Postgres, so a student can log in from any device.
const bcrypt = require("bcryptjs");
const jwt = require("jsonwebtoken");
const db = require("./db");

const JWT_SECRET = process.env.JWT_SECRET || "change-me-in-production";
const TOKEN_DAYS = 30;

function signToken(user) {
  return jwt.sign(
    { id: user.id, username: user.username, role: user.role || "student" },
    JWT_SECRET,
    { expiresIn: TOKEN_DAYS + "d" }
  );
}

function publicUser(row) {
  if (!row) return null;
  return {
    id: row.id,
    name: row.name,
    username: row.username,
    email: row.email || null,
    role: row.role || "student",
    course: row.course || "asf",
    status: row.status || "Active",
    whatsapp: row.whatsapp || null,
    joined: row.joined || null,
    fee: row.fee != null ? row.fee : null,
    pay_date: row.pay_date || null,
    payment_method: row.payment_method || null,
    screenshot_url: row.screenshot_url || null,
  };
}

// Admin-only view of a student: everything publicUser returns, plus the
// readable password. The admin sets every student's password, so the panel
// shows it (masked, with an eye toggle) and can change it. This serializer
// must NEVER be used for a student-facing response — publicUser is the only
// shape students ever see, and it has no password field at all.
function adminUser(row) {
  if (!row) return null;
  const u = publicUser(row);
  u.password_plain = row.password_plain || null;
  return u;
}

async function hashPassword(plain) {
  return bcrypt.hash(plain, 10);
}

async function checkPassword(plain, hash) {
  return bcrypt.compare(plain, hash || "");
}

// Find a student by username OR email (case-insensitive, like the current LMS).
async function findByLogin(identifier) {
  const { rows } = await db.query(
    "SELECT * FROM students WHERE lower(username) = lower($1) OR (email IS NOT NULL AND email <> '' AND lower(email) = lower($1)) LIMIT 1",
    [identifier]
  );
  return rows[0] || null;
}

async function authRequired(req, res, next) {
  const h = req.headers.authorization || "";
  const token = h.startsWith("Bearer ") ? h.slice(7) : null;
  if (!token) return res.status(401).json({ error: "Login required. Please log in again." });
  let payload;
  try {
    payload = jwt.verify(token, JWT_SECRET);
  } catch (e) {
    return res.status(401).json({ error: "Session expired. Please log in again." });
  }
  // The account must still exist and be Active. A token lives 30 days, so
  // without this check a deleted (or disabled) student's token would keep
  // working — and keep serving their old solved quizzes — long after the
  // account is gone. The frontend clears the token on a real 401.
  try {
    const { rows } = await db.query("SELECT id, status FROM students WHERE id = $1", [payload.id]);
    if (!rows.length || rows[0].status !== "Active") {
      return res.status(401).json({ error: "This account no longer exists. Please log in again." });
    }
  } catch (e) {
    // DB unreachable: let the request through. The endpoint itself needs the
    // DB and will fail there, and a transient outage must not log everyone out.
    console.error("[auth] account check failed:", e.message);
  }
  req.user = payload;
  next();
}

function adminRequired(req, res, next) {
  if (!req.user || req.user.role !== "admin") {
    return res.status(403).json({ error: "Admin only." });
  }
  next();
}

module.exports = { signToken, publicUser, adminUser, hashPassword, checkPassword, findByLogin, authRequired, adminRequired };
