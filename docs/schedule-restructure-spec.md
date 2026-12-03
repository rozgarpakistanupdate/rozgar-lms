# LMS Schedule Restructure — Implementation Spec

**Status:** SPEC + CONTENT stage (2026-12-04). No existing LMS file has been edited.
**Approved by user:** 2026-12-04 01:45 ("ye sab theek hai").
**Content files:** `seed/mcqs/` (75 English lecture MCQs, 99 reviewed ASF MCQs, 3 mock files),
`seed/handouts/english-lecture-01-handout.md`.
**Constraint:** do not edit any existing LMS file until the chat-UI v2 deploy is finished.
Then wire this spec in one pass (see §10).

---

## 1. Subject order and dates (verified weekdays, Asia/Karachi)

| # | Subject | Lectures | Dates | Mock |
|---|---|---|---|---|
| 1 | **English** | 6 lectures (1 per day) | Mon 7 Dec – Sat 12 Dec 2026 | **Sun 13 Dec 2026** — 50 MCQs |
| 2 | **ASF Act** | Lec 1–6, then Lec 7–9 + 100-MCQs video | Mon 14 – Sat 19 Dec (Lec 1–6); Mon 21 – Wed 23 Dec (Lec 7–9); Thu 24 Dec (100-MCQs video); Fri 25 – Sat 26 Dec (preparation) | **Mock 1: Sun 20 Dec 2026** — 50 MCQs (Lec 1–6). **Mock 2 (full): Sun 27 Dec 2026** — 50 MCQs (all 9 lectures) |
| 3 | **Pak Study** | 7 lectures (1 per day), separate tab | Mon 28 Dec 2026 – Sun 3 Jan 2027 | **Mon 4 Jan 2027** — 50 MCQs |

**Unchanged:** Full Mock Test opens **31 Dec 2026** (Thu) — set by the user, do not change
unless he says so. See open decision §9.1 (which subjects it covers).
**Superseded:** the old plan in `asf_plan` (ASF Act first, 7–20 Dec) and the
`subjects` seed description "ASF Act is completed first, from 7 to 20 December 2026".
**Superseded:** `schedule_weeks` seed (Weeks 3–6: English 21–27 Dec, Maths 28 Dec–3 Jan,
GK 4–10 Jan, Islamiat 11–17 Jan) — Maths / GK / Islamiat dates are NOT part of this
restructure; they stay as-is until the user sets new dates for them.

### 1.1 Lecture-to-date map

| Subject | Lecture | Date | Topic (content) |
|---|---|---|---|
| English | 1 | Mon 7 Dec | Parts of Speech — Noun, Pronoun, Adjective |
| English | 2 | Tue 8 Dec | Parts of Speech — Adverb, Preposition, Conjunction, Interjection |
| English | 3 | Wed 9 Dec | Tenses (12) + Active & Passive Voice |
| English | 4 | Thu 10 Dec | Narration — Direct & Indirect Speech |
| English | 5 | Fri 11 Dec | Sentence Structure — Phrase, Clause, Subject & Predicate, Gerund, Participle, Infinitive |
| English | 6 | Sat 12 Dec | Sentence — kinds by function/structure, Articles (a, an, the) |
| ASF Act | 1–6 | Mon 14 – Sat 19 Dec | ASF Act Lectures 1–6 (topics 0–5) |
| ASF Act | 7–9 | Mon 21 – Wed 23 Dec | ASF Act Lectures 7–9 (topics 6–8) |
| ASF Act | 100-MCQs video | Thu 24 Dec | 100-MCQs revision video (topic 9) |
| Pak Study | 1–7 | Mon 28 Dec – Sun 3 Jan | Pak Study Lectures 1–7 (topics 0–6) |

---

## 2. Unlocking rules

### 2.1 What exists now (do not break it)

- `isTopicUnlocked(student, subject, topicIdx)` (backend/server.js): topic N opens when
  topic N−1 is marked complete in `progress` (or topic N itself is complete); topic 0
  is always open. **No date check exists** — `topics.topic_date` is display-only.
- Topic completion is **manual**: the student clicks "Mark topic complete"
  (frontend `data-done`). A quiz is NOT required to mark a topic complete.
- Lecture quiz endpoint for non-ASF subjects (`/api/quizzes/lecture`) serves **5 rotating
  questions from the weekly bank** — NOT the lecture's own MCQs.
- ASF lecture quiz (`/api/quizzes/asf-lecture`) serves the topic's own MCQs (good pattern).
- Mocks: ASF Mock 1 needs Lectures 1–6 complete, Mock 2 needs Lectures 1–9
  (`firstIncompleteTopic`); Full Mock is date-gated by `settings.mock_open_date`.
- Admins bypass all locks (existing behaviour — keep it).

### 2.2 New rules (approved)

1. **Sequential, quiz-gated:** watch lecture → handouts + quiz open → the NEXT lecture
   opens ONLY after this lecture's quiz is attempted (submitted, any score).
   - Server: `POST /api/progress` with `done=true` must be rejected (403) unless the
     student has a `quiz_attempts` row for that topic's lecture quiz
     (`lec:<subject>:<topic>` or `asflec:<topic>`). Admins bypass.
   - Frontend: the "Mark topic complete" button stays disabled with the text
     "Pehle is lecture ka quiz do" until the quiz is attempted.
   - Recommended UX (same rule, less friction): when a lecture quiz is submitted,
     auto-mark that topic complete in the same request (set `progress.done=true`).
     This makes the flow exactly "watch → quiz → next lecture opens".
2. **Date gate — nothing opens before its set time:** a lecture, its handout, its quiz
   and its mock are all closed until the lecture's `open_date` (server date, PKT).
   - Server: add the date check inside `isTopicUnlocked` (or a wrapper used by the
     video/quiz/handout endpoints): topic is locked if `today < topic.open_date`.
     Admins bypass. The lock message shows the opening date
     ("Lecture 3 opens on 9 December 2026").
   - Frontend: locked topics show the date; the video button is disabled.
3. **Mocks stay locked until the admin enables them:** a mock is open only when
   (a) its `open_date` has arrived AND (b) the student has completed the required
   lectures (same `firstIncompleteTopic` rule as now). The admin can change a mock's
   `open_date` from the Admin Panel at any time — changing the date closes/reopens it.
4. **Handouts follow the lecture lock:** a topic's handout is viewable only when the
   topic is unlocked (already the case in the frontend — keep, and add the date gate).

### 2.3 Quiz attempts

- Lecture quizzes: **1 attempt only** (existing rule — keep). A student who fails can
  re-read the handout and re-watch the lecture, but cannot retake the quiz.
- Mocks: **1 attempt by default** (`max_attempts` in `subject_mocks`; admin may set
  2–3 — existing setting, keep). Mock attempt counting already works via `quiz_attempts`.
- Weekly Quiz: unchanged (10 MCQs, locked until Topic 1 complete) unless the user says
  otherwise. It is NOT part of the new sequence.

---

## 3. Lecture player — dual link (Drive + Wistia) with auto-fallback

### 3.1 Data

Every lecture row carries **two** links (see §7):
- `drive_link` — Google Drive file, played with the Drive preview embed
  (`https://drive.google.com/file/d/<FILE_ID>/preview`).
- `wistia_link` — Wistia media page; the embed uses
  `https://fast.wistia.net/embed/iframe/<MEDIA_ID>` (NOT the share slug
  `rozgarpakistanupdate.wistia.com/s/...`).

The API returns both links (never just one) so the player can fall back without
another request.

### 3.2 Player behaviour (frontend, `openVideo()` / topic view)

1. Try the **Drive embed first** (primary). Show a "Loading lecture…" state.
2. **Failure detection** — Drive preview embeds do not reliably fire an error event,
   so use a **watchdog timer + load probe**, not `onerror` alone:
   - Start a **12-second watchdog** when the Drive iframe is created.
   - If the iframe fires `load` AND the player can confirm playback started
     (Drive preview exposes no JS API, so the practical check is: the iframe
     loaded a real document — see step 3), cancel the watchdog.
   - If the watchdog fires first (no `load`, or the iframe is still blank), switch
     to Wistia automatically and show a small note: "Drive link did not load —
     playing from Wistia".
3. **Blank-embed check:** after `load`, try to read the iframe's content height /
   `contentDocument` in a `try/catch`. A cross-origin read throws — that is EXPECTED
   and means "loaded something"; a same-origin empty document or a `load` that never
   fires means failure. In practice: **treat `load` within 12 s as success**,
   **no `load` within 12 s as failure** → fall back. (This is the standard approach
   for Drive preview embeds; do not over-engineer it.)
4. **Manual switch:** always show a small "Having trouble? Watch on Wistia" link
   under the player so the student can switch even if Drive loads slowly but badly.
5. **Fallback is one-way per session:** once Wistia is playing, do not switch back.
6. Lectures with no links yet show the existing placeholder image (unchanged).

### 3.3 What is NOT needed

- No video download in the LMS, no DRM, no watch-time tracking (not requested).
- The "watch lecture" step does not need to be verified server-side; the quiz gate
  (§2.2 rule 1) is the enforcement point.

---

## 4. Pak Study — separate tab

- Pak Study becomes its **own subject tab** (subject id `pakstudy`), NOT a topic inside
  another subject. The student sees: English → ASF Act → Pak Study, in that order.
- `subjects` seed: add `pakstudy` (sort 2, after `asf` sort 1 — see §7.1 for the new
  sort order). Colour/icon: reuse the existing subject colour scheme (admin's choice
  at wiring time; suggest a distinct green/gold).
- 7 topics (idx 0–6), one per day 28 Dec – 3 Jan, mock Mon 4 Jan 2027.
- Same rules as English: 1 lecture/day, quiz-gated sequential unlocking, date gate,
  lecture-wise handout + one complete handout, 50-MCQ mock.
- **Blocked:** no Pak Study MCQs/handouts yet — no full transcripts exist (see §8).
  The tab, topics and dates can be wired now; the MCQs are inserted when the
  transcripts are ready.

---

## 5. Mock tests (all 50 MCQs, 50 minutes)

| Mock | Date | Questions | Source file |
|---|---|---|---|
| English Mock | Sun 13 Dec 2026 | 50 | `seed/mcqs/english-mock-13dec.json` |
| ASF Act Mock Test 1 | Sun 20 Dec 2026 | 50 (Lec 1–6) | `seed/mcqs/asf-mock-1-20dec.json` |
| ASF Act Mock Test 2 (Full) | Sun 27 Dec 2026 | 50 (all 9 lectures) | `seed/mcqs/asf-mock-2-27dec.json` |
| Pak Study Mock | Mon 4 Jan 2027 | 50 | **BLOCKED** — no Pak Study MCQs yet (§8) |

### 5.1 How mocks select their 50 questions (code change needed)

**Current behaviour (wrong for the new plan):**
- `/api/quizzes/asf-mock?n=1` serves ALL 70 questions of Lectures 1–6; `n=2` serves
  ALL 99. (`time_minutes` = question count, so 70 / 99 minutes.)
- `/api/quizzes/submock/:id` serves the FIRST `question_count` questions of the
  subject's **weekly bank** (only 10 questions exist per subject).

**New behaviour:**
- Add a `question_ids jsonb` column to `subject_mocks` (array of question UUIDs,
  in order). The wiring stage inserts the lecture questions first, then resolves
  each mock file's `source` (topic_idx + sort) to UUIDs and stores them.
- `/api/quizzes/submock/:id`: if `question_ids` is set, fetch exactly those questions
  in that order; else fall back to the current weekly-bank slice.
- `/api/quizzes/asf-mock`: replace the "all questions" query with the same
  `question_ids` selection — create `subject_mocks` rows for ASF Mock 1 and Mock 2
  (subject `asf`, open_date 2026-12-20 / 2026-12-27, question_count 50) and have the
  endpoint use them. Keep the existing completion locks (Lec 1–6 / Lec 1–9).
- `time_minutes` = 50 for all three mocks (1 minute per MCQ, matching the existing
  convention).
- Frontend: update the hardcoded ASF mock cards (app.js ~lines 851–852) which still
  say "Sunday 13 Dec 2026 · Lectures 1–6 · Q1–Q70 · 70 MCQs" and
  "Sunday 20 Dec 2026 · Full ASF Act · Q1–Q100 · 99 MCQs" → **20 Dec / 50 MCQs**
  and **27 Dec / 50 MCQs**.

---

## 6. Quiz / mock reports + PDF download

### 6.1 What already exists (do not rebuild)

- `POST /api/results` already stores a full per-question review in `results.answers`:
  question, options, chosen answer, correct answer, correct/incorrect,
  `explanation` + `explanation_ru`. So **every question's explanation is already
  saved with the result** — the report only has to display it.
- The student Results view already shows score/total/percentage.

### 6.2 What to add

1. **Report view:** on a result, show every question with: the question, the 4
   options, the student's chosen option (marked right/wrong), the correct answer,
   and the **explanation in English** (with the Roman Urdu explanation below it,
   smaller). Wrong answers are highlighted; correct ones are shown for revision.
2. **Download as PDF:** add a "Download PDF" button on the report. Implementation:
   open a print-friendly report page (same content, clean layout, no app chrome)
   and call `window.print()` — the student chooses "Save as PDF" in the browser.
   This needs **no server-side PDF library** and works on the student's phone.
   (If the user later wants a server-generated PDF, that is a separate job.)
3. The report is available for **lecture quizzes, weekly quizzes and mocks** alike
   (same data shape).

---

## 7. Database / seed changes

### 7.1 `subjects` (seed + live)

New sort order (subject order = the study order):
| id | sort | name |
|---|---|---|
| `english` | 0 | English |
| `asf` | 1 | ASF Act |
| `pakstudy` | 2 | Pak Study (NEW) |
| `gk` | 3 | (unchanged, dates TBD) |
| `maths` | 4 | (unchanged, dates TBD) |
| `islamiat` | 5 | (unchanged, dates TBD) |

Also update the `asf` description — it currently says "ASF Act is completed first,
from 7 to 20 December 2026". New text: "ASF Act — 9 lectures + 100-MCQs video,
14 to 24 December 2026, Mock Test 1 on 20 December, Mock Test 2 on 27 December."
Update the announcements seed ("All 5 subjects") only if the user confirms the
new subject list.

### 7.2 `lectures` table — add columns (migration, new file)

```sql
ALTER TABLE lectures
  ADD COLUMN IF NOT EXISTS drive_link TEXT,
  ADD COLUMN IF NOT EXISTS wistia_link TEXT,
  ADD COLUMN IF NOT EXISTS open_date DATE;
```

- `drive_link`: full Drive preview URL (or just the file ID — decide at wiring;
  storing the full `https://drive.google.com/file/d/<ID>/preview` URL is simplest).
- `wistia_link`: full Wistia embed URL (`https://fast.wistia.net/embed/iframe/<ID>`).
- `open_date`: the lecture's date from §1.1. NULL = no date gate (old lectures).
- The `lectures.youtube_id` column stays (ASF Act lectures keep their Educate
  Pakistan YouTube IDs as a third fallback — do not delete them).

### 7.3 `topics` table — use `topic_date` as the open date

`topics.topic_date` already exists. Set it to the lecture dates in §1.1 for
English (6 topics), ASF Act (topics 0–8 + topic 9 for the 100-MCQs video) and
Pak Study (7 new topics). The server date gate (§2.2 rule 2) reads `topic_date`
(or the lecture's `open_date` — pick ONE source at wiring; `topic_date` is
recommended because the frontend already displays it).

### 7.4 `questions` — insert from the new JSON files

- **English lecture quizzes:** 75 rows, `kind='lecture'`, `subject_id='english'`,
  `topic_idx` 0–5, `sort` 0–14, with `explanation` + `explanation_ru`.
  (Files: `seed/mcqs/english-lecture-01-quiz.json` … `-06-quiz.json`.)
- **ASF Act:** replace the 99 seed rows with the reviewed versions in
  `seed/mcqs/asf_act_review.json` (4 fixes — see the file). Keep the same
  `topic_idx`/`sort` so existing references do not break. Add topic 8 sort 9
  (the 10th question) if the 100-MCQs video provides it.
- **Mocks:** do NOT insert mock questions as new rows — mocks reference the
  lecture questions by UUID (see §5.1). The mock JSON files' `source` fields
  give the (topic_idx, sort) to resolve.

### 7.5 `subject_mocks` — new rows

| subject_id | title | question_count | open_date | max_attempts |
|---|---|---|---|---|
| `english` | English — Mock Test | 50 | 2026-12-13 | 1 |
| `asf` | ASF Act — Mock Test 1 | 50 | 2026-12-20 | 1 |
| `asf` | ASF Act — Mock Test 2 (Full) | 50 | 2026-12-27 | 1 |
| `pakstudy` | Pak Study — Mock Test | 50 | 2027-01-04 | 1 (when MCQs exist) |

Plus the new `question_ids jsonb` column (§5.1).

### 7.6 `schedule_weeks` / `asf_plan` — replace, do not patch

- Delete the old `asf_plan` rows (Mon 7 Dec – Sun 20 Dec, ASF first) and replace
  with the new day plan from §1.1. The Schedule view reads `asf_plan` — it must
  show the new order or it will confuse students.
- `schedule_weeks`: replace Weeks 3–6 with the new weeks (English 7–12 Dec,
  ASF Act 14–27 Dec, Pak Study 28 Dec–4 Jan). Maths/GK/Islamiat weeks are
  left for the user to re-date.

### 7.7 `notes` (handouts) — seed from the handout files

- Handouts are generated from `notes` (text_en/text_ru) + the topic's MCQs.
  Seed one `notes` row per topic from the handout MD files
  (`seed/handouts/`), split into key points. English Lecture 1 is ready;
  Lectures 2–6 handouts are still to be written (see §8).
- One **complete handout per subject** = a single page/document that concatenates
  all lecture handouts of that subject (frontend: a "Complete Handout" button on
  the subject's Handouts tab; backend: reuse the same notes + MCQs, no new table).

### 7.8 `settings` — extend the admin settings endpoint

- `/api/admin/settings` already handles `mock_open_date` + `mock_max_attempts`
  (Full Mock). Extend it with per-mock `open_date` editing (the `subject_mocks`
  rows already have `open_date` — the Admin Panel needs a UI to change it).
- No new settings keys are needed for the lecture dates — those live on
  `topics.topic_date` / `lectures.open_date` and are edited from the Admin Panel's
  subject/topic editor (add date fields there if missing).

---

## 8. Blocked / waiting (do NOT guess — these need real inputs)

| Item | Blocked on | What is needed |
|---|---|---|
| **Pak Study MCQs (7 lectures × 10–15) + handouts + mock** | No full transcripts exist as files (only intro/outro scans; `ps01/ps02_transcribe_done.txt` say DONE but no `.jsonl` output exists) | Transcribe PakStudy01–07.mp4 fully (same faster-whisper pipeline as English), then write MCQs + handouts from the transcripts |
| **Pak Study lecture links** | Videos still being edited (Lec 5 in progress, Lec 6–7 remaining, checked 2026-12-04 01:41) | Final Drive links + Wistia links per lecture when editing finishes |
| **English Lec 2–6 Drive/Wistia links** | Lectures 2–6 still being edited | Final Drive links + Wistia links per lecture when editing finishes |
| **English Lec 2–6 handouts** | Transcripts exist — content work only | Write 5 handout MD files in the same pattern as Lecture 1 |
| **ASF Act handouts** | Lecture videos + MCQs exist | Draft from the lectures/MCQs (same pattern) |
| **ASF topic 8, 10th question** | Seed has 9 questions for Lecture 9 | Check the 100-MCQs video / Lecture 9 for the missing Q100 |
| **English Lec 3 topic check** | Transcript is garbled in places (small-model) | Lec 3 = Tenses + Active/Passive is confirmed by keyword counts (perfect 31, continuous 16, passive 9); the quiz was written from standard grammar + the lecture's confirmed scope. If the edited video shows a different split, adjust the quiz |

## 9. Open decisions for the user (ask him — do not decide alone)

1. **Full Mock 31 Dec — which subjects?** It currently draws 10 questions from each
   of the 5 subjects' weekly banks (50 MCQs). By 31 Dec, English + ASF Act will be
   done and Pak Study will be in progress (Maths/GK/Islamiat not started). Does the
   31 Dec Full Mock cover English + ASF Act + Pak Study only, or all 5 subjects?
2. **Mock max attempts:** default is 1. Should students get 2 attempts on the
   subject mocks (English/ASF/Pak Study)?
3. **Weekly Quiz:** keep the 10-MCQ weekly quiz per subject as-is, or drop it in
   favour of the lecture quizzes + mocks?
4. **Lecture quiz time:** currently 1 minute per MCQ (10 MCQs = 10 min). Keep?
5. **Handout language:** handouts in English only (as now), or English + Roman Urdu
   notes like the MCQ explanations?

---

## 10. Wiring steps for the next stage (after chat-UI v2 deploys)

**Step 0 — safety:** back up the live `schema.sql` seed and confirm the chat-UI v2
deploy is live (GitHub HEAD + Vercel) before touching any shared file.

**Step 1 — DB migration (new file `supabase/migrations/schedule_restructure_v1.sql`):**
lectures `drive_link` / `wistia_link` / `open_date`; `subject_mocks.question_ids jsonb`;
insert `pakstudy` subject + 7 topics; update subject sort order + `asf` description;
set `topics.topic_date` for English/ASF/Pak Study; replace `asf_plan` + `schedule_weeks`;
insert the 75 English lecture questions + the 99 reviewed ASF questions;
insert the 4 `subject_mocks` rows with resolved `question_ids`.

**Step 2 — backend (`backend/server.js`):**
(a) date gate in `isTopicUnlocked` (read `topic_date`); (b) quiz-gated progress —
`POST /api/progress` requires a lecture-quiz attempt, and auto-mark complete on
quiz submit; (c) `/api/quizzes/lecture` serves the topic's own MCQs (like
`/api/quizzes/asf-lecture`), `time_minutes` = question count; (d) mock selection —
`/api/quizzes/submock/:id` + `/api/quizzes/asf-mock` use `question_ids`;
(e) include `drive_link`/`wistia_link`/`open_date` in the subject/topics API response;
(f) extend `/api/admin/settings` for per-mock `open_date` editing.

**Step 3 — frontend (`frontend/js/app.js` + `frontend/index.html` if needed):**
(a) dual-link player with the 12-second watchdog fallback (§3.2) + manual
"Wistia" switch link; (b) lecture/quiz/handout lock states show the opening date;
(c) "Mark topic complete" disabled until the quiz is done; (d) update the hardcoded
ASF mock cards (old dates 13/20 Dec, 70/99 MCQs → 20/27 Dec, 50/50);
(e) subject overview text (currently "1 quiz with every lecture + 1 weekly quiz")
and the per-subject "Share in the ASF test" line; (f) report view showing every
question + explanation, with a "Download PDF" (print) button; (g) Pak Study tab;
(h) "Complete Handout" button per subject; (i) bump the service-worker cache name
in `frontend/sw.js` (currently `rpu-lms-v5` → `rpu-lms-v6` — the chat-UI v2
defect fix already moved it to v5) so students get the
new app shell.

**Step 4 — seed the handouts:** insert `notes` rows from `seed/handouts/` as each
handout MD is finished (Lec 1 ready; Lec 2–6 + ASF + Pak Study to follow).

**Step 5 — verify live (browser task, Environment 1):** log in as admin + as a test
student; check the new order/dates; open Lecture 1 (Drive embed loads); block the
Drive embed and confirm Wistia fallback; attempt a quiz, confirm the next lecture
unlocks; confirm a future-dated lecture stays locked; attempt each mock before/after
its date; download a report PDF; confirm the Pak Study tab shows the right dates.
Clean up the test student + test results afterwards (as done for chat v1).

**Step 6 — deploy:** upload changed files to GitHub (repo `rozgar-lms`, account
`rozgarpakistanupdate`) via the browser task; Vercel auto-deploys; run the SQL
migration in Supabase; bump `sw.js` cache; verify on the user's phone.

---

## 11. Content inventory (what this stage delivered)

| File | Content |
|---|---|
| `seed/mcqs/english-lecture-01-quiz.json` | English Lec 1 quiz — 10 MCQs |
| `seed/mcqs/english-lecture-02-quiz.json` | English Lec 2 quiz — 10 MCQs |
| `seed/mcqs/english-lecture-03-quiz.json` | English Lec 3 quiz — 15 MCQs |
| `seed/mcqs/english-lecture-04-quiz.json` | English Lec 4 quiz — 15 MCQs |
| `seed/mcqs/english-lecture-05-quiz.json` | English Lec 5 quiz — 15 MCQs |
| `seed/mcqs/english-lecture-06-quiz.json` | English Lec 6 quiz — 10 MCQs |
| `seed/mcqs/english-mock-13dec.json` | English Mock (13 Dec) — 50 MCQs |
| `seed/mcqs/asf-mock-1-20dec.json` | ASF Mock 1 (20 Dec) — 50 MCQs |
| `seed/mcqs/asf-mock-2-27dec.json` | ASF Mock 2 (27 Dec) — 50 MCQs |
| `seed/mcqs/asf_act_review.json` | All 99 ASF MCQs reviewed — 95 kept, 4 fixed |
| `seed/mcqs/README.md` | Index + blocked list |
| `seed/handouts/english-lecture-01-handout.md` | English Lec 1 handout |
| `docs/schedule-restructure-spec.md` | This file |

**Not done in this stage (by design):** no edits to any existing LMS file; no deploy;
no Pak Study MCQs (blocked on transcripts); English Lec 2–6 + ASF handouts still to
be written; no lecture links yet (videos still being edited).

---

## 12. Handout style (user correction, 4 Dec 2026)

Handouts are **bilingual** — every point in English, followed by its Roman Urdu
explanation, so every student understands easily:

- English content stays as the main text. Directly under each definition, table,
  key example and exam tip there is a line starting **"Roman Urdu mein:"** that
  explains the same point simply in Roman Urdu. Each Roman Urdu line is
  self-contained — a student reading only that line understands the point.
- The old English subject notes already had this pattern (`text_en` + `text_ru`);
  the ASF Act notes had `text_ru = NULL` — filled by
  `supabase/handout_roman_urdu_v1.sql` (30 notes, topics 0–9) during wiring.
- The 7 English handout files (`seed/handouts/english-lecture-01..06-handout.md`,
  `english-complete-handout.md`) now carry 68 "Roman Urdu mein:" lines
  (Lec 1: 9, Lec 2: 10, Lec 3: 9, Lec 4: 10, Lec 5: 10, Lec 6: 9,
  Complete: 11 — the 20-point revision list has one Roman Urdu line per 5 points).

**Colored headings (rendering change, wiring stage — reconciled to the
approved handout pattern, 4 Dec 2026):** headings render in different
colors in the LMS handout view, exactly like the approved branded handout
PDFs (English Lecture 1 v4 + ASF Handout 1 in the new pattern). The `.md`
files do not carry colors — the handout renderer applies the palette via
CSS (`frontend/css/style.css`, `.handout-doc` rules):

- Topic / question names — dark green `#0a3524` (`.hq`, section `h4`s).
  Black is the equivalent approved choice (used for Q headings in the PDF).
- The "Easy Wording:" label — dark green `#0a3524`, **bold, on its own
  line**; the explanation below it in **blue `#1a4f9c`, regular**, on a
  light-blue fill `#eef4fb` (`.hru` / `.ru`). Label and explanation are in
  DIFFERENT colors so they are easily viewable. (The label was "Roman Urdu
  mein:" / "Roman Urdu:" before the v4 pattern — the text is now
  "Easy Wording:" everywhere: LMS viewer, handout PDFs, quiz result
  screens and result PDFs. ASF handouts keep their original wording
  exactly as the shared PDF — this label change is English handouts only.)
- Gold separator rules `#e3c766` between handout items (`.hd-item` bottom
  border), plus extra space between topics so each topic's end is clear.
- One blank line gap BEFORE every Easy Wording block (English finishes,
  one line gap, then Easy Wording on the next line).

Wiring: the handout renderer must map `#` / `##` / `###` to these colors, and the
seed step must store the Roman Urdu lines (notes `text_ru` / handout body) — see §10.
