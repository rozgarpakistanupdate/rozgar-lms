// Database connection (Supabase Postgres via DATABASE_URL).
// Render and local dev both use the same env var — see .env.example.
require("dotenv").config();
const { Pool } = require("pg");

if (!process.env.DATABASE_URL) {
  console.warn("[db] WARNING: DATABASE_URL is not set. Set it in .env (local) or in your host's env vars.");
}

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  // Supabase needs SSL on the hosted pooler.
  ssl: process.env.DATABASE_URL ? { rejectUnauthorized: false } : false,
  max: 10,
  idleTimeoutMillis: 30000,
});

pool.on("error", (err) => console.error("[db] pool error:", err.message));

module.exports = {
  query: (text, params) => pool.query(text, params),
  pool,
};
