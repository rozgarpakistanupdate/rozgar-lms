-- Login logs (4 Dec 2026) — who logged in, when, from which device.
-- Run ONCE in the Supabase SQL Editor during the deploy, BEFORE the code
-- push (the new backend inserts into this table on every login, and the
-- Admin Panel reads it — the table must exist before the new backend
-- serves traffic). Safe to re-run: CREATE TABLE / CREATE INDEX IF NOT
-- EXISTS, no data is touched.
-- device is a short human label parsed from the User-Agent header
-- (e.g. "Android / Chrome Mobile") — never the raw User-Agent string,
-- never an IP address. A deleted student's rows vanish via CASCADE.
CREATE TABLE IF NOT EXISTS login_logs (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id   uuid NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  logged_in_at timestamptz NOT NULL DEFAULT now(),
  device       text NOT NULL DEFAULT 'Unknown device'
);
CREATE INDEX IF NOT EXISTS idx_login_logs_student ON login_logs (student_id, logged_in_at DESC);
