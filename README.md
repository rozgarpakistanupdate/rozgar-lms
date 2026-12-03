# Rozgar Pakistan Update LMS — GitHub Version

ASF test preparation (free) — the same LMS that is live at
https://rozgar-pakistan-update.netlify.app, rebuilt so that **student
accounts live in a real database** instead of one phone's browser.

## The problem this version fixes

In the current Netlify version, student accounts are stored in the browser's
localStorage. An account created on the admin's phone does **not** work on a
student's phone — the student can only log in on the device where the admin
created the account. In this version the accounts live in **Supabase
Postgres**, so a student logs in from **any device** with the same username
and password.

## What is inside

| Folder | What it is | Where it runs |
| --- | --- | --- |
| `frontend/` | Static site — login, dashboard, courses, lectures, handouts, quizzes, mock test, results, leaderboard, fee page, admin panel | Vercel (free) |
| `backend/` | Node.js + Express API — login/register (bcrypt + JWT), courses, subjects, quizzes, results, leaderboard, admin | Vercel (free, serverless) |
| `supabase/` | `schema.sql` — Postgres tables + all the real content (5 subjects, topics, lectures, notes, 99 ASF Act MCQs, weekly quiz banks, schedule) | Supabase (free) |

All three services have a free tier. No paid plan is needed.

## Content (same as the live LMS — nothing invented)

- 5 subjects: English (ENG101), Mathematics (MTH101), GK (GK101), Islamiat (ISL101), ASF Act (ASF101)
- 6 topics per subject; ASF Act has 10 topics (9 lectures + full video), 99 MCQs, 10 YouTube lectures from Educate Pakistan with Muhammad Nasir
- Video lectures + notes + handouts + practice quiz per topic
- 50-question full mock test (50 MCQs / 50 marks, 30 minutes), subject-wise result
- My Results, Leaderboard, Fee & Admission page (Rs 1,000 — kept exactly as in the live LMS), Admin Panel (add student, on/off access)
- Lecture Schedule: ASF Act first (7–20 Dec 2026), then one subject per week, Sunday mock tests

## Updates — 2 December 2026 (delete fix)

Deleting a student from the Admin Panel only removed the row from
`students` — their rows in `progress`, `quiz_attempts` and `results` stayed
behind, and their 30-day login token kept working. The next student on the
same browser therefore still saw the old student's already-solved quizzes.

- **Delete now cascades.** `DELETE /api/admin/students/:id` deletes the
  student's `progress`, `quiz_attempts` and `results` rows, removes their id
  from every `subject_mocks.assigned_to` array, then deletes the `students`
  row — all in one transaction. The deletes are explicit, not relying on the
  `ON DELETE CASCADE` foreign keys, because live tables created earlier may
  not have them. The admin account still cannot be deleted.
- **Same-tab account switch no longer leaks the previous student's
  quizzes.** The frontend cached each student's attempts/results/schedule
  in memory and never cleared them on login/logout, so logging in as
  student B in the same tab showed student A's already-solved quizzes.
  `resetSessionCaches()` (frontend/js/app.js) now clears those caches at
  the top of `enterApp()` and in the logout handler; the next view refetches
  them with the new login's token. A plain page reload always showed the
  correct state — the bug only appeared on a same-tab switch.
- **Service-worker cache bust (2 Dec 2026, after the first deploy).** The
  PWA worker cached `/js/app.js` cache-first under `rpu-lms-v1`, so the
  live retest kept running the OLD app.js after the delete fix deployed
  and the same-tab test still failed. Fix: cache renamed to `rpu-lms-v2`
  and the worker now fetches `/js/app.js` and `/js/config.js` from the
  network first (cached copy only as an offline fallback). Bump the cache
  name in `frontend/sw.js` on any future deploy that changes the app shell.
- **Deleted/disabled accounts lose access immediately.** `authRequired` now
  checks after verifying the token that the account still exists and is
  Active (one cheap query). A deleted or deactivated student's token gets a
  401, and the frontend clears it and shows the login page. Login itself
  already rejected inactive accounts; only already-issued tokens kept working.
- **One-time cleanup for rows orphaned before this fix.** Students deleted
  earlier left orphaned rows behind. Run this ONCE in the Supabase SQL Editor
  at deploy time (it only touches rows whose student no longer exists, and is
  safe to re-run):

```sql
DELETE FROM quiz_attempts WHERE student_id NOT IN (SELECT id FROM students);
DELETE FROM results WHERE student_id NOT IN (SELECT id FROM students);
DELETE FROM progress WHERE student_id NOT IN (SELECT id FROM students);
```

## Updates — 2 December 2026 (admin panel fixes)

Fixes for the admin's live report the same day (Add Student failing, autofill
in the form, assignment/handout forms). Local only — deploy = upload the
changed files to GitHub, then run the SQL below once in the live Supabase
SQL Editor.

- **Add Student failed with "Could not create the student." — ROOT CAUSE.**
  A blank email was stored as `""`, and `students.email` is UNIQUE, so the
  second blank-email student collided with the first (Saad). Fix: blank
  email is stored as `NULL` in `POST /api/admin/students` and in
  `POST /api/auth/register` (several students may now have no email, as the
  form allows). A UNIQUE race now returns 400 "Username or email already
  taken." instead of a generic 500, and the frontend already shows the
  server's message in the toast. Live SQL (run once):
  `ALTER TABLE assignments ADD COLUMN IF NOT EXISTS start_date date;`
  `UPDATE students SET email = NULL WHERE email = '';`
- **Browser autofill in the Add Student form.** The saved admin login was
  prefilling the Full name field. Fix: `autocomplete="off"` on the form and
  on the name/username/email/WhatsApp/notes fields, `autocomplete="new-password"`
  on the password field, and the form's values are cleared when the Admin
  Panel renders (at once and again 50 ms later, so a late autofill is wiped
  too). The login form was not touched.
- **Add Assignment.** Due date is now a native date picker (`<input
  type="date">`) and there is a new Start date picker (`start_date` column,
  see the SQL above). A file can now be uploaded from the laptop (PDF/image,
  under 3 MB, base64 — same pattern as the payment screenshot) or a Drive
  link pasted; either one is fine, and an uploaded file wins if both are
  given. The student view shows "Start: … · Due: …", renders the file URL
  as a real clickable link (plus the Open button), and linkifies URLs inside
  the details text. The Admin Panel now lists all assignments with a Delete
  button (existing `DELETE /api/admin/assignments/:id`). Also fixed: the old
  student assignment view ran `esc()` over the whole line, so the `<br>` tags
  showed as literal text and values were double-escaped. **Date display bug,
  found live 2 Dec 2026 after deploy:** dates showed as "NaN Dec 2026" —
  Postgres `date` columns arrive as full ISO timestamps
  ("2026-12-03T00:00:00.000Z") and `fmtDate` split the day as
  "03T00:00:00.000Z". Fixed in `frontend/js/app.js`: `fmtDate` strips the
  time part first and guards NaN (same fix also covers subject-mock open
  dates, which are `date` columns too; the mock open date was never affected
  because it is stored as text).
- **Add Handout.** A laptop upload (PDF/image, under 3 MB, base64) is now
  offered next to the Drive-link field; either a file OR a link is required
  (enforced in the form and in `POST /api/admin/handouts`). The Admin Panel
  now lists all handouts with a Delete button (existing
  `DELETE /api/admin/handouts/:id`).
- **Add Quiz: no change** (the user said the question-by-question flow is
  fine); quiz creation is still covered by the regression tests.
- **Self-audit fixes.** (1) The admin's own row in the Students list had a
  working Active/Inactive switch and a Delete button: switching the admin
  off would have locked everyone out (a disabled token stops working), so
  the switch is now disabled for the admin row, the Delete button is hidden
  for it, and `PATCH /api/admin/students/:id` refuses to deactivate an admin
  account. (2) `POST /api/admin/handouts` accepted an empty `file_url`
  even though the form marked it required — the backend now requires it.
  (3) File links are validated server-side: a link must be http(s) or an
  uploaded data URL, and an uploaded file over ~4 MB is rejected (Vercel
  caps one request at 4.5 MB).
- **One-time live reset (run once in the Supabase SQL Editor at deploy
  time, as the user asked for a complete reset of quizzes/results):**
  `DELETE FROM quiz_attempts; DELETE FROM results; DELETE FROM progress;`
  This wipes every student's quiz attempts, results and topic progress
  (including the admin's own test attempts) so all quizzes start fresh.

## Updates — 2 December 2026 (admin panel round 4)

Fixes for the admin's live report the same day (password visibility,
mock-test gating, messy subject-mock list, data visibility). Local only —
deploy = upload the changed files to GitHub, then run the SQL below once
in the live Supabase SQL Editor.

- **Admin can see and change every student's password (admin's explicit
  instruction).** New column `password_plain` on `students` — login still
  uses `password_hash` only. The plaintext is stored on admin-create,
  self-register, and password change. `GET /api/admin/students` returns it;
  every student-facing response uses `publicUser()`, which has no password
  field at all (verified: `/api/me`, leaderboard, admin results as a
  student → 403). The Students list shows a Password column (masked
  ••••••, eye toggle to reveal) and a "Change password" action per student
  — including the admin's own row — with the same policy as account
  creation (8+ chars, capital, number, special), via new admin-only
  `POST /api/admin/students/:id/reset-password`. Existing accounts show
  "—" until their password is changed once; no existing password value
  was backfilled. NOTE (admin's instruction, same reason the old Netlify
  LMS saved passwords in Sheet col I): passwords are now stored readable
  for the admin. This is weaker than hash-only storage — it is what the
  admin asked for so a forgotten password can be looked up or reset.
- **ASF Mock Test 1, Mock Test 2 and Weekly Quiz are locked behind
  lecture completion.** They used to be open to everyone, even a student
  who never took Lecture 1. Now: Mock 1 needs ASF Lectures 1–6 marked
  complete, Mock 2 needs Lectures 1–9, and a Weekly Quiz needs Topic 1 of
  that subject complete. Enforced in the backend (403 naming the first
  still-missing lecture) and shown locked in the frontend with the same
  message; admins bypass the locks. The Full Mock Test keeps its own date
  gate (opens 31 Dec 2026) and admin-created subject mocks keep their own
  open-date/assigned-to rules — neither was changed.
- **Subject Mock Test lists redesigned.** Both lists crammed everything
  into one long line. Admin list rows now show title, subject, question
  count, attempts allowed, open date, assigned students by NAME (was: "N
  student(s) assigned"), attempted count, Delete. Student rows in the
  Quizzes tab now show title, question count, attempts allowed, open date
  and attempts used on two short lines. All actions (delete, open) kept.
- **Data visibility.** New "Data" card in the Admin Panel with live counts
  (students, active students, quiz results, assignments, handouts, custom
  quizzes, subject mocks, mock tests taken), and a Download CSV button on
  EVERY list (students + results already had one; assignments, handouts,
  custom quizzes and subject mocks added). Counts come from the existing
  admin endpoints — no new endpoint, no new storage. All data lives in the
  Supabase database; there is no Google Sheet sync (no live Apps Script
  URL exists to sync to — the old Netlify LMS was the one with a sheet).
- **Live SQL (run once):**
  `ALTER TABLE students ADD COLUMN IF NOT EXISTS password_plain text;`

## Updates — 2 December 2026 (admin + student walkthrough feedback round)

Implemented from the user's full admin + student walkthrough on 2 December.
Local only — not deployed yet. No seeded content was changed; no existing
account password was changed; subject order and the Rs 1,000 fee text are
unchanged; the Full Mock Test is still closed by default with no opening date
set (the user has not given one).

- **Lecture-play bug — ROOT CAUSE FOUND AND FIXED.** After Lecture 1 was
  watched, Lectures 2 and 3 would not open (tap flashed blue, nothing
  happened). Cause: in `frontend/index.html` the `<b id="modalLectureTitle">`
  element sat *inside* `<div class="player">`. `openVideo()` first set the
  title text, then replaced `player.innerHTML` with the YouTube iframe —
  destroying the title element. `closeVideo()` cleared `player.innerHTML`,
  so the element never came back; the second `openVideo()` threw
  `TypeError: Cannot set properties of null (setting 'textContent')` before
  the modal could open. Fix: the title moved to a modal-body `<h3>`,
  `openVideo` null-guards the title set, and a duplicate `data-lecture`
  attribute on the lecture thumbnail button (which fired `openVideo` twice
  per click) was removed. Reproduced in jsdom before the fix (exact
  TypeError) and verified 7/7 after it.
- **Lock message** is now "Pehle upar wale lectures dekhein", with numbering
  and a date-aware variant where a real schedule date exists in the DB
  (e.g. "Lecture 2 — 8 December pehle complete karein"). No dates invented.
- **Handout locks**: English, General Knowledge, Mathematics and Islamiat
  handouts stay locked while that subject has no lecture with a video URL —
  message "Lectures upload hone ke baad handouts khulenge". ASF Act handouts
  stay open. Applies in the subject Handouts tab and in Handouts/Downloads.
- **Quiz Finish button**: a visible gold Finish button during every quiz
  opens the review-before-submit screen, then Submit shows the result
  screen. Quizzes opened from the Video Lectures tab return to the lectures
  tab on finish/leave; from the Quizzes list they return to the quizzes
  list (`quizReturnFor` threads the source through every start function).
  Quizzes intro shortened to exactly "One quiz for every lecture. One
  attempt only."
- **Full Mock Test**: admin can set max attempts (1/2/3, default 1) next to
  the opening-date card (`POST /api/admin/settings` now accepts
  `mock_max_attempts`); attempts are counted from `quiz_attempts`.
  Admin can reset one student's mock attempt from the Admin Panel
  (`POST /api/admin/mock/reset` — deletes the attempt row + mock result).
- **Per-subject mock tests**: admin creates a mock for one subject (title,
  subject, question count from that subject's bank, open date, max attempts)
  and assigns it to specific students (multi-select) or all students
  (`subject_mocks` table, `assigned_to` jsonb). Students see their assigned
  mocks under the subject's Quizzes and on the Full Mock Test page. Question
  fetch uses the weekly bank, falling back to lecture MCQs for ASF (which
  has no weekly bank). Attempt limits are enforced per mock.
- **Add Quiz** (Admin Panel): create an MCQ quiz (subject, title, 1–20
  questions with 4 options + correct answer A–D, one attempt). Questions
  live in the `questions` table (`custom_quiz_id`), so the normal quiz
  engine, scoring and review screen work unchanged. Listed in that
  subject's Quizzes with Attempted state.
- **Leaderboard / results**: student-facing leaderboard excludes the admin
  account (`WHERE s.role <> 'admin'`); admin-facing results still show
  everyone. Top 3 ranks are highlighted gold/silver/bronze with bigger
  names. Admin Panel Results lists every student's attempts including mock.
- **Contact Admin FIXED**: the button used to open the Instructions tab —
  it now opens a real Contact view (WhatsApp channel button + all socials
  as real links). All four links were verified live on 2 December:
  WhatsApp channel, Facebook, Instagram and TikTok
  (@rozgarpakistanupdate). The `/api/socials` endpoint now returns a `key`
  per link. Also fixed a latent bug: the Admin Panel mock-date card read
  `open_date` while the API returns `mock_open_date`, so a saved date never
  showed again after re-render.
- **Add Student**: image/payment-screenshot upload wired to the backend
  (base64 data URI, under 3 MB, stored as `screenshot_url`); notes field
  saves and shows; Students list shows every saved field (name, username,
  email, WhatsApp, course, notes, fee + payment method, screenshot
  thumbnail, status). No password is stored or shown in the list. Active
  on/off is now a real switch — this also fixes a real bug where the old
  Disable button sent `{status}` but the backend only read `{active}`, so
  disabling never worked. **Password policy** (frontend AND backend,
  400 on weak): minimum 8 characters, one capital letter, one number, one
  special character — the error message lists each unmet rule; eye toggle
  shows the password while the admin sets it. Applies to new/changed
  passwords only. Registration enforces the same policy.
- **Design**: dashboard batch announcement renders as a numbered list
  (ASF Act first). Subject cards have a visual band — ASF Act uses the real
  `assets/asf.jpg`, other subjects use a clean gradient tile (never a
  stretched photo); ASF Act stays highlighted as the current subject.
  Subject Overview tab has a banner image (same rule). Account Book shows
  Payment Method on the fee card (`payment_method`, editable by admin when
  marking fee paid / in Add Student).
- **Mobile**: tables (schedule, results, leaderboard, students) scroll
  inside `.table-wrap` instead of overflowing; `overflow-x: clip` on the
  page; 360px media query (content padding, quiz cards, lecture rows,
  table font/padding, full-width big buttons). Sidebar navigation on mobile
  was already a slide-in drawer.
- **Deploy note — run on live Supabase before/after deploy**: new
  statements in `supabase/schema.sql` — tables `subject_mocks` and
  `custom_quizzes`, plus `questions.custom_quiz_id`,
  `quiz_attempts.attempt_count`, `results.quiz_key`,
  `students.payment_method`. The `settings` table is auto-created by the
  backend, so no manual step is needed for `mock_max_attempts`.
- **Verification (local, stubbed DB + jsdom)**: `node --check` passes on
  all JS; backend boots with no DB and degrades gracefully; backend suite
  `round2.test.js` 71/71 (password policy, admin create + list fields,
  status toggle, leaderboard admin exclusion, mock reset + max attempts,
  per-subject mock create/assign/attempt, full mock gate, custom quiz
  create/take/one-attempt, locking, subject order, 5-query subject detail,
  socials); DOM suite `dom-lecture-bug.test.js` 7/7 (lecture-play
  regression); DOM suite `dom-round2.test.js` 36/36 (announcement list,
  subject cards/banner, handout locks, quiz Finish + return-to-lectures,
  leaderboard top-3 classes, contact navigation, fee payment method, mock
  max-attempts text, admin panel cards/builder/eye toggle/switch, password
  error). Test files live in `/tmp/rozgar-lms-tests/` (not in the repo).

## Updates — 1 December 2026 (student feedback round)

Implemented from the user's detailed feedback. No seeded content was changed
— only display order, UI, speed and access rules.

- **Subject order everywhere** (course view, subject lists, handouts, admin
  dropdowns): 1. ASF Act, 2. English, 3. General Knowledge, 4. Mathematics,
  5. Islamiat. The Lecture Schedule keeps its chronological week order
  (ASF Act 7–20 Dec, then English, Maths, GK, Islamiat by week) because
  reordering it by subject would scramble the dates.
- **Course view redesigned**: hero banner, overall progress bar, numbered
  subject cards (01–05) with per-subject progress and a "Continue here" chip
  on the first unfinished subject.
- **Speed**: subject detail now runs 5 DB queries instead of 1 + 1 + 3×N
  (lectures/notes/MCQ counts fetched in bulk, in parallel); login loads only
  the essentials in parallel and lazy-loads schedule, attempts and results;
  course/subject/handout/results views show loading skeletons while fetching.
- **Video lectures**: ASF lectures (the only ones with a YouTube ID) now play
  **inline** in the LMS via an embedded player; other lectures show an
  honest "video not added yet" message instead of the old "Unlisted on
  YouTube" dialog. The embedded player is cleared on modal close so audio
  stops.
- **Handouts**: the list no longer fetches full handout content — content
  loads only when a handout is opened; handouts are grouped per subject and
  topic in the same order as the lectures, and admin-uploaded handouts are
  slotted under their topic.
- **Quiz UI redesigned in QuizWing style**: cream background, dark green +
  yellow, "Question x of y" progress bar, big centred question, options as
  large tappable cards, dot navigation, and a clean result screen with a
  score ring and per-question review.
- **Quiz return**: leaving or finishing a quiz returns to the topic/quiz
  list the student came from — never the dashboard.
- **Sequential topic locking**: a topic stays locked until the previous one
  is marked complete ("Upar wale topics pehle complete karo"). Enforced in
  the frontend (lectures, handouts, quizzes) and guarded on the backend
  (`POST /api/progress`, quiz fetches, `POST /api/results`).
- **Full Mock Test**: one attempt only, enforced on the backend
  (`GET /api/mock` 403s when already attempted). It is **closed by
  default** until an admin sets an opening date in the Admin Panel
  (`POST /api/admin/settings`, `mock_open_date`); students see
  "Mock test [date] ko open hoga" (or "abhi band hai" when no date is set).
- **Leaderboard**: names render (fixed the `student_name` vs `name` bug);
  the current student is pinned in a "You" card at the top and highlighted
  in the table.
- **Account Book + Instructions**: redesigned as clean light cards with
  better spacing/typography. The Rs 1,000 fee text is unchanged.
- **Light theme only**: the OS dark-mode override was removed; the whole LMS
  is now consistently cream/white + dark green + yellow.
- **Session persistence**: the token is cleared only on a real 401/403;
  cold-start timeouts retry once and keep the session instead of logging
  the student out.

## Updates — 3 December 2026 (Community Chat v1)

One group chat for all students, WhatsApp-group style, inside the LMS
(student sidebar: "Community Chat"; admin: "Chat" card in the Admin Panel).
Implemented from the user's approval on 3 December 2026.

- **Identity: username only.** Chat shows each student's username (their
  ID) — real names are never shown. The admin posts as "Admin" with a
  badge; the auto-moderation bot posts as "Rozgar Bot".
- **Features:** text messages; @admin / @username mentions (highlighted);
  reply to a message (quoted); emoji reactions (10 emojis, with counts);
  delete own message (admin can delete any); edit own text message within
  10 minutes; admin pins (pinned bar at the top); emoji keyboard; sticker
  picker with 12 stickers (8 large emoji + 4 generated PNG stickers in
  `frontend/assets/stickers/`); search old messages; photos (upload under
  3 MB, base64 — same pattern as the payment-screenshot upload); voice
  notes (record in the browser via MediaRecorder, webm, max 2 minutes,
  under 3 MB, playable with an audio element). Chat refreshes by polling
  every 5 seconds while the tab is open; page size 50, newest at bottom;
  "Load older messages" loads earlier pages. Only logged-in students can
  read/post.
- **Restrictions (admin-controlled, enforced server-side):**
  announcement-only mode (only the admin can post); slow mode (seconds
  between messages per student, default 30, 0 = off); timed mute — the
  admin can restrict a student for 1 hour / 6 hours / 24 hours / 7 days
  (muted students can read but not post), with unmute.
- **Word filter** (Urdu + English abusive words, `backend/chatPolicy.js`).
- **Link policy (server-side, strict):** NO links except YouTube video
  links (youtube.com/watch, youtu.be, shorts — study material). Any other
  URL (whatsapp.com, chat.whatsapp.com, t.me, bit.ly, any other http(s)
  link) is REJECTED and Rozgar Bot immediately posts a visible warning in
  the chat ("Links share karna allowed nahi hai — sirf YouTube video ka
  link share kar sakte hain"), rate-limited to at most one warning per
  minute. This bot is a system sender inside the LMS chat — it is NOT the
  WhatsApp bot; the WhatsApp bridge is a separate phase 2 and is NOT
  built here.
- **Deploy needs a database migration first.** Run
  `supabase/chat_migration.sql` ONCE in the Supabase SQL Editor (project
  `iswnurrwxqqloncoddry`) — it creates `chat_messages`, `chat_reactions`,
  `chat_pins`, `chat_mutes`, `chat_settings`. The same tables are also in
  `supabase/schema.sql` so a fresh setup includes them. The backend also
  creates the tables on cold start (`initChat()`), but run the migration
  anyway so the live database is correct before the deploy.
- **Cache bust:** `frontend/sw.js` cache renamed to `rpu-lms-v3` (was
  `rpu-lms-v2`) — bump it on any future deploy that changes the app shell.
- **Tests (local, no live DB):** `backend/test-chatPolicy.js` (link policy,
  word filter, mentions, stickers) and `backend/test-chat-routes.js`
  (55 checks against the real Express app with a fake Postgres: login,
  send, slow mode, mute, announcement mode, blocked link + bot warning,
  YouTube allowed, bad word, reply, reactions, edit, delete, pin, search,
  photo, voice, sticker, admin list). Both pass. One real bug found by the
  tests and fixed: `getChatSettings()` used `+slow || 30`, so slow mode
  could never be set to 0 (0 silently became 30).

## Deploy in 5 steps

### Step 1 — Put it on GitHub

1. Create a new repository on GitHub (for example `rozgar-lms`).
2. Upload this whole folder (`frontend/`, `backend/`, `supabase/`, `README.md`) to it — either with the GitHub web upload or:
   ```bash
   git init
   git add .
   git commit -m "Rozgar Pakistan Update LMS"
   git remote add origin https://github.com/YOUR-USERNAME/rozgar-lms.git
   git push -u origin main
   ```

### Step 2 — Create the free Supabase project

1. Go to https://supabase.com and create a free project.
2. Open the **SQL Editor** in the Supabase dashboard.
3. Copy the whole contents of `supabase/schema.sql` and run it. This creates the tables and seeds all the subjects, topics, lectures, notes and quiz questions.
4. Go to **Project Settings → Database** and copy the **Connection string** (URI). It looks like:
   `postgresql://postgres:YOUR-PASSWORD@db.xxxxx.supabase.co:5432/postgres`
   Keep this private — it is the database password.

### Step 3 — Create the free Vercel backend

The backend runs as a Vercel serverless function — free on the Hobby plan, no credit card needed. (Render also works, but it asks for a card before the first deploy; Koyeb's free plan is closed to new users since the Mistral acquisition.)

1. Go to https://vercel.com → **Add New → Project** → import the same GitHub repo.
2. Set **Root Directory** to `backend`.
3. Add these **Environment Variables**:
   | Variable | Value |
   | --- | --- |
   | `DATABASE_URL` | The Supabase connection string from Step 2 (use the Transaction pooler URI, port 6543) |
   | `JWT_SECRET` | Any long random text, for example 40+ random letters and numbers |
   | `ADMIN_USER` | `admin` |
   | `ADMIN_PASS` | Choose a strong password for the admin account |
4. Deploy. When it is live, copy the project URL — it looks like `https://rozgar-lms-backend.vercel.app`.
   - **Note:** the API is serverless, so the first request after a while idle takes a few seconds to wake up. That is normal.
   - **Note:** Vercel's free plan limits a single request to 4.5 MB — keep any screenshot uploaded in the admin panel small (under ~3 MB).

### Step 4 — Create the free Vercel frontend

1. Go to https://vercel.com → **Add New → Project** → import the same GitHub repo.
2. Set **Root Directory** to `frontend`.
3. Before deploying, open `frontend/js/config.js` and paste your backend URL from Step 3:
   ```js
   window.RPU_CONFIG = {
     API_BASE_URL: "https://rozgar-lms-backend.vercel.app"
   };
   ```
   Then commit and push that change to GitHub (Vercel deploys it automatically).
4. Deploy. Vercel gives you a link like `https://rozgar-lms.vercel.app` — **this is the new LMS link for students.**

### Step 5 — First login

- Log in with the admin account you set in Step 3 (`ADMIN_USER` / `ADMIN_PASS`).
- In the **Admin Panel** you can add students (name + username + password). Students can also register themselves from the login page — both ways create the account in the database, so it works from any device.
- **Change the default admin password** after the first login if you used a simple one.

## How auto-deploy works

Push any change to GitHub → Vercel rebuilds the backend and the frontend automatically. The new version is live in a few minutes. No manual upload, no re-sharing a link — the Vercel link stays the same.

## Run it on your own computer (for testing)

**Backend:**
```bash
cd backend
npm install
cp .env.example .env        # then fill in DATABASE_URL and JWT_SECRET
npm start                   # runs on http://localhost:3000
```

**Frontend:**
```bash
cd frontend
# point config.js at http://localhost:3000 for local testing
python3 -m http.server 8080
# open http://localhost:8080
```

## Netlify/Sheet version vs GitHub version

| | Netlify + Google Sheet (current) | GitHub + Vercel + Supabase (this version) |
| --- | --- | --- |
| Student login | Works only on the device where the account was created (browser localStorage) | Works from **any device** — accounts in a real database |
| Database | Google Sheet + Apps Script | Supabase Postgres (real database) |
| Updates | Manual export + redeploy to Netlify | Push to GitHub → auto-deployed in minutes |
| Admin | Adds accounts in the browser | Admin panel writes straight to the database |
| Self-registration | No (admin creates accounts only) | Yes — students can register themselves, or the admin can add them |
| Quiz results | Stored in the browser / Sheet | Stored in the database — results and leaderboard work across devices |
| Cost | Free | Free (both services have a free tier) |
| Link for students | https://rozgar-pakistan-update.netlify.app | Your new Vercel link (Step 4) |

## What could not be replicated from the current LMS

- **The "Backend Settings (Google Sheet Auto-Save)" admin section** — it is specific to the Google Sheet backend. The new version writes straight to Postgres, so there is nothing to auto-save to a Sheet. The admin CSV exports (students / results) are still there.
- **Admin-uploaded handout files** — the new backend stores only a file URL. Upload the file to Google Drive and paste the link in the admin panel (the form says this). There is no free file storage on the backend.
- **Payment screenshots** — stored as a base64 image in the database (under 6 MB) instead of a Google Drive folder.
- **Demo logins** (student@demo.pk / admin@demo.pk) — these do not exist in the live LMS either, so they are not replicated. The admin account is created from the `ADMIN_USER` / `ADMIN_PASS` environment variables on first start.
- **Non-ASF lecture videos** — the live LMS has no YouTube video for English / Maths / GK / Islamiat lectures (it shows a "video plays here in the live LMS" note). Replicated exactly as-is.
- **No live end-to-end test** was possible in this environment (no Postgres instance to run the seed against). The code was syntax-checked and the API/frontend contract was verified by hand — run the seed once on Supabase and test a login before sharing the link with students.
