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
    fee: row.fee != null ? row.fee : 1000,
    pay_date: row.pay_date || null,
    payment_method: row.payment_method || null,
    screenshot_url: row.screenshot_url || null,
  };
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

function authRequired(req, res, next) {
  const h = req.headers.authorization || "";
  const token = h.startsWith("Bearer ") ? h.slice(7) : null;
  if (!token) return res.status(401).json({ error: "Login required. Please log in again." });
  try {
    req.user = jwt.verify(token, JWT_SECRET);
    next();
  } catch (e) {
    return res.status(401).json({ error: "Session expired. Please log in again." });
  }
}

function adminRequired(req, res, next) {
  if (!req.user || req.user.role !== "admin") {
    return res.status(403).json({ error: "Admin only." });
  }
  next();
}

module.exports = { signToken, publicUser, hashPassword, checkPassword, findByLogin, authRequired, adminRequired };
