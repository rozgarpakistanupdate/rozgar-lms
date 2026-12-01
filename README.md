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
