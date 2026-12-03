# Deploy checklist — LMS schedule restructure (English → ASF Act → Pak Study)

Approved by the user 2026-12-04. Everything below is LOCAL ONLY until these
steps run. **Do NOT run any of this from the wiring task — run it as a
separate deploy, after the Community Chat v2 defect-fix deploy is live**
(the local `frontend/js/app.js`, `backend/server.js` and `frontend/sw.js`
already contain the chat defect fixes, so this push carries them too —
never push from a stale copy that lacks them).

Spec: `docs/schedule-restructure-spec.md` (§10). Content: `seed/mcqs/`,
`seed/handouts/`. Migration generator:
`supabase/generate_schedule_migration.py` (re-run it if a question,
handout or link changes, then re-check the counts below).

## 0. Pre-deploy checks (Supabase SQL Editor, read-only)

```sql
-- Students who already attempted an OLD English lecture quiz (5 rotating
-- weekly-bank questions). The new quiz is one-attempt-only: if any rows
-- exist, those students CANNOT retake the new 10/15/20-MCQ quiz.
-- Expected: 0 rows (the 2026-12-02 full quiz reset wiped all attempts,
-- and only Sami's 3/10 ASF result exists since). If rows exist, decide
-- with the user before deploying — do NOT delete student data silently.
SELECT student_id, quiz_key, score, total FROM quiz_attempts
WHERE quiz_key LIKE 'lec:english:%';
```

## 1. Supabase — run these three files, in this order, in the SQL Editor

1. **`supabase/migrations/schedule_restructure_v1.sql`** — the restructure:
   new columns (`lectures.drive_link/wistia_link/open_date`,
   `subject_mocks.question_ids`); subject sort (English 0, ASF 1,
   Pak Study 2, GK 3, Maths 4, Islamiat 5); English topic titles + ISO
   dates 7–12 Dec; ASF dates 14–24 Dec; 7 Pak Study topics 28 Dec–3 Jan;
   ASF topic-9 note dates corrected to 24/25/26/27 Dec; English lectures
   replaced with 1 edited lecture per topic (Drive + Wistia links,
   durations, open dates); 7 Pak Study lecture rows (PS05–07 links NULL
   on purpose — editing not finished); 75 English + 99 reviewed ASF
   questions; `asf_plan` replaced (29 rows); `schedule_weeks` replaced
   (4 weeks); 4 `subject_mocks` rows with resolved `question_ids`.
2. **`supabase/handout_roman_urdu_v1.sql`** — once only: fills `text_ru`
   for the 30 ASF notes (topics 0–9 × notes 0–2). Safe to re-run
   (`AND text_ru IS NULL`).
3. **`supabase/seed_english_handouts_v1.sql`** — once only: deletes the
   old English notes and seeds the 40 new handout notes (Lec 1: 6,
   Lec 2: 7, Lec 3: 6, Lec 4: 9, Lec 5: 7, Lec 6: 5).

Verify after step 1 (expected counts are in the migration's footer comment):

```sql
SELECT count(*) FROM questions WHERE subject_id='english' AND kind='lecture';  -- 75
SELECT count(*) FROM questions WHERE subject_id='asf' AND kind='lecture';      -- 99
SELECT title, question_count, open_date, jsonb_array_length(question_ids)
FROM subject_mocks ORDER BY open_date;
-- English 13 Dec 50, ASF Mock 1 20 Dec 50, ASF Mock 2 27 Dec 50, Pak Study 4 Jan NULL
SELECT subject_id, idx, topic_date FROM topics
WHERE subject_id IN ('english','asf','pakstudy') ORDER BY subject_id, idx;
SELECT id, code, sort FROM subjects ORDER BY sort;
-- english 0, asf 1, pakstudy 2, gk 3, maths 4, islamiat 5
```

Caveats:
- The English question INSERTs are `ON CONFLICT DO NOTHING`: if an
  English question file is corrected AFTER the first run, the fix does
  NOT apply on re-run — update that row by hand (or change the statement
  to `DO UPDATE`, like the ASF ones).
- Re-running the migration drops + recreates ONLY the 4 new
  `subject_mocks` rows — their attempts (none yet) would be deleted.
  Never re-run it after students have attempted a mock.
- `supabase/schema.sql` still carries the OLD seed (old subject sorts,
  old ASF-first dates, old English topics). A fresh database needs this
  migration run AFTER `schema.sql`.

## 2. GitHub — push these files (Vercel auto-deploys frontend + backend)

```
backend/server.js
frontend/js/app.js
frontend/css/style.css
frontend/index.html          ("all 6 subjects")
frontend/sw.js               (cache rpu-lms-v5 -> rpu-lms-v6)
supabase/migrations/schedule_restructure_v1.sql
supabase/seed_english_handouts_v1.sql
supabase/generate_schedule_migration.py
docs/schedule-restructure-spec.md   (§12 palette reconciled to the approved pattern)
docs/DEPLOY-CHECKLIST.md           (this file)
```

Wait for BOTH Vercel projects (frontend + backend) to show Ready.

## 3. Live verification (browser task, admin + a fresh test student)

- Subjects list order: English, ASF Act, Pak Study, GK, Maths, Islamiat.
- English Lecture 1 shows its date (7 Dec 2026) and is locked before
  7 Dec with "Lecture 1 opens on 7 December 2026"; admin bypasses.
- English Lecture 1 plays inside the LMS from Drive; block Drive (or
  wait 12s) and it falls back to Wistia; the "Watch on Wistia" link
  switches manually. Pak Study Lecture 1 same (Drive + Wistia).
- Lecture quiz serves the lecture's OWN MCQs (English Lec 1 = 10, Lec 3
  = 15); after submitting, the topic auto-marks complete and the next
  lecture opens. "Mark topic complete" is disabled until the quiz is
  attempted (quiz-less topics, e.g. the 100-MCQs video, stay manually
  completable).
- ASF mock cards read "Sunday 20 Dec 2026 · 50 MCQs" and
  "Sunday 27 Dec 2026 · 50 MCQs"; Mock 1 serves exactly 50 questions
  (Lectures 1–6 selection), Mock 2 serves 50 (all 9 lectures).
- English mock (Quizzes tab / Full Mock page): 50 MCQs, opens 13 Dec.
- My Results → "View report" opens the full per-question review with
  explanations + "Easy Wording:" lines; Download Result PDF works.
- Handouts tab: per-subject Complete Handout button (ASF = Q1–Q99 as
  before; English = all 6 lectures, Key Points + questions). Handout
  viewer shows Key Points BEFORE the questions for English, "Easy
  Wording:" green label + blue explanation, gold separators.
- Admin Panel → Subject Mock Tests: each row has a date input + Save
  date (PATCH) — change the English mock date and confirm the student
  view follows (opens/closes).
- Schedule page: three plan cards (English 7–13 Dec, ASF 14–27 Dec,
  Pak Study 28 Dec–4 Jan) + week cards (Week 3 shows Lectures 7–9 +
  video + 2 revision days, NOT Lectures 1–6 again).
- Full Mock Test stays EXACTLY as-is: closed, opens 31 Dec 2026, NOT
  enabled.
- Chat v2 defect fixes still live (44px header logo, pin button
  gold→plain after unpin, mute/announcement notice lines).

Cleanup after verifying: delete the test student + any test messages /
results; students back to 239; announcement OFF; no mutes; mock date
still 31 Dec 2026; Sami's 3/10 result intact.

## 4. Still BLOCKED (not in this deploy — do not invent)

- **Pak Study MCQs + handouts + mock:** no full transcripts exist.
  Needs full transcription of PakStudy01–07 first, then MCQs, handouts
  and the mock `question_ids`. The tab + schedule + mock row (NULL
  `question_ids`) exist; the mock cannot start until its questions exist.
- **Pak Study Lec 5–7 links:** NULL in the migration (editing in
  progress in the VIDEO ADJUSTING chat). Add the Drive + Wistia links
  when the edits finish (UPDATE `lectures` by topic, or re-run the
  generator after filling in `generate_schedule_migration.py`).
- **ASF topic 8, 10th question (Q100):** missing from the seed — check
  the 100-MCQs video. H9 + H10 handout PDFs need a rebuild when found.
- **Full Mock:** stays closed until the user announces/enables it after
  everything is complete.
