-- Fee is now empty by default: no Rs 1,000 anywhere in the LMS.
-- Run this in the Supabase SQL Editor BEFORE deploying the new code —
-- the new code inserts NULL into fee, which the old NOT NULL column
-- would reject. Run together with login_logs_v1.sql in the same deploy.
-- Safe to re-run: DROP NOT NULL / DROP DEFAULT are no-ops when already
-- applied, and the UPDATE only touches rows that still carry a fee.
ALTER TABLE students ALTER COLUMN fee DROP NOT NULL;
ALTER TABLE students ALTER COLUMN fee DROP DEFAULT;

-- Clear the stored fees on student rows only. The admin row (fee 0)
-- is left exactly as-is.
UPDATE students SET fee = NULL WHERE role = 'student';
