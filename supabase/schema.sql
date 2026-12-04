-- ============================================================
-- Rozgar Pakistan Update LMS — Supabase (Postgres) schema
-- ============================================================
-- How to use: in the Supabase dashboard, open the SQL Editor, paste this
-- whole file and press Run. It creates the tables AND seeds all the course
-- content (subjects, topics, lectures, notes, quiz questions, schedule).
-- Safe to run twice: every seed insert is ON CONFLICT DO NOTHING / upsert.
--
-- The ADMIN account is NOT created here (passwords must be bcrypt-hashed).
-- The backend creates it on first start from the ADMIN_USER / ADMIN_PASS
-- env vars — see backend/server.js and backend/seed/seed.js.
-- ============================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ---------- Students & auth ----------
-- One row per account. role = 'student' or 'admin'. status = 'Active' /
-- 'Inactive' — turning a student Inactive stops their login immediately.
-- username and email are unique (login is case-insensitive, like the old LMS).
CREATE TABLE IF NOT EXISTS students (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name          text NOT NULL,
  username      text NOT NULL UNIQUE,
  email         text UNIQUE,
  password_hash text NOT NULL,
  -- Readable copy of the password for the admin (admin instruction,
  -- 2 Dec 2026 — same reason the old LMS saved passwords in Sheet col I).
  -- Login uses password_hash only; password_plain is returned ONLY by the
  -- admin-only /api/admin/students endpoint and never to students.
  password_plain text,
  role          text NOT NULL DEFAULT 'student' CHECK (role IN ('student','admin')),
  course        text NOT NULL DEFAULT 'asf',
  status        text NOT NULL DEFAULT 'Active' CHECK (status IN ('Active','Inactive')),
  whatsapp      text,
  notes         text,
  fee           integer DEFAULT NULL,
  pay_date      date,
  screenshot_url text,
  joined        date NOT NULL DEFAULT CURRENT_DATE,
  created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_students_username_lower ON students (lower(username));
CREATE INDEX IF NOT EXISTS idx_students_email_lower ON students (lower(email));

-- ---------- Course catalogue ----------
CREATE TABLE IF NOT EXISTS courses (
  id          text PRIMARY KEY,
  name        text NOT NULL,
  description text,
  sort        integer NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS socials (
  id    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  label text NOT NULL UNIQUE,
  url   text NOT NULL,
  sort  integer NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS announcements (
  id    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tag   text,
  title text NOT NULL UNIQUE,
  text  text,
  sort  integer NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS asf_plan (
  id     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  day    text NOT NULL UNIQUE,
  title  text NOT NULL,
  detail text,
  sort   integer NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS subjects (
  id          text PRIMARY KEY,
  code        text NOT NULL,
  name        text NOT NULL,
  short       text,
  description text,
  color       text,
  soft        text,
  icon        text,
  sort        integer NOT NULL DEFAULT 0
);
-- NOTE: subjects must be created BEFORE schedule_weeks, because
-- schedule_weeks has a foreign key REFERENCES subjects(id).
CREATE TABLE IF NOT EXISTS schedule_weeks (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  week       text NOT NULL UNIQUE,
  dates      text,
  subject_id text REFERENCES subjects(id),
  days       jsonb NOT NULL DEFAULT '[]'::jsonb,
  sunday     text,
  sort       integer NOT NULL DEFAULT 0
);

-- ---------- Topics, lectures, notes ----------
CREATE TABLE IF NOT EXISTS topics (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  subject_id text NOT NULL REFERENCES subjects(id),
  idx        integer NOT NULL,
  title      text NOT NULL,
  topic_date text,
  UNIQUE (subject_id, idx)
);
CREATE TABLE IF NOT EXISTS lectures (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  topic_id   uuid NOT NULL REFERENCES topics(id),
  idx        integer NOT NULL,
  title      text NOT NULL,
  duration   text,
  youtube_id text,
  UNIQUE (topic_id, idx)
);
CREATE TABLE IF NOT EXISTS notes (
  id      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  topic_id uuid NOT NULL REFERENCES topics(id),
  idx     integer NOT NULL,
  text_en text NOT NULL,
  text_ru text,
  UNIQUE (topic_id, idx)
);

-- ---------- Quiz questions ----------
-- kind = 'weekly' (the 10-question bank per subject, also used for the
-- 50-question mock test) or 'lecture' (ASF Act lecture MCQs, linked to a topic).
-- options is a JSON array of 4 strings; answer is the 0-based index.
-- explanation_ru is the Roman Urdu explanation (ASF MCQs only).
CREATE TABLE IF NOT EXISTS questions (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  subject_id     text NOT NULL REFERENCES subjects(id),
  topic_id       uuid REFERENCES topics(id),
  topic_idx      integer,
  kind           text NOT NULL CHECK (kind IN ('weekly','lecture')),
  sort           integer NOT NULL DEFAULT 0,
  question       text NOT NULL,
  options        jsonb NOT NULL,
  answer         integer NOT NULL CHECK (answer >= 0 AND answer < 4),
  explanation    text,
  explanation_ru text,
  UNIQUE (subject_id, kind, topic_idx, sort)
);

-- ---------- Handouts uploaded by the admin ----------
-- (Topic handouts themselves are generated from the notes/MCQs above —
-- this table is only for extra files the admin uploads.)
CREATE TABLE IF NOT EXISTS handouts (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  subject_id text NOT NULL REFERENCES subjects(id),
  topic_idx  integer,
  title      text NOT NULL,
  file_url   text,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ---------- Results, leaderboard data ----------
CREATE TABLE IF NOT EXISTS results (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id uuid NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  kind       text NOT NULL,
  subject    text,
  title      text NOT NULL,
  score      integer NOT NULL,
  total      integer NOT NULL,
  percentage integer NOT NULL,
  answers    jsonb NOT NULL DEFAULT '[]'::jsonb,
  taken_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_results_student ON results (student_id, taken_at DESC);
CREATE INDEX IF NOT EXISTS idx_results_rank ON results (percentage DESC, score DESC);

-- One attempt only per lecture quiz (the old LMS rule, now enforced in the DB).
CREATE TABLE IF NOT EXISTS quiz_attempts (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id uuid NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  quiz_key   text NOT NULL,
  score      integer NOT NULL,
  total      integer NOT NULL,
  taken_at   timestamptz NOT NULL DEFAULT now(),
  UNIQUE (student_id, quiz_key)
);

-- Topic "complete" marks — per student, so they follow the student to any device.
CREATE TABLE IF NOT EXISTS progress (
  student_id uuid NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  subject_id text NOT NULL REFERENCES subjects(id),
  topic_idx  integer NOT NULL,
  done       boolean NOT NULL DEFAULT true,
  PRIMARY KEY (student_id, subject_id, topic_idx)
);

-- ---------- Assignments ----------
CREATE TABLE IF NOT EXISTS assignments (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title      text NOT NULL,
  type       text NOT NULL DEFAULT 'Assignment',
  subject_id text REFERENCES subjects(id),
  course     text NOT NULL DEFAULT 'asf',
  detail     text,
  start_date date,
  due_date   date,
  file_url   text,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Key/value settings (admin-controlled). mock_open_date = 'YYYY-MM-DD' is the
-- date the Full Mock Test opens; no row (or an empty value) = closed.
CREATE TABLE IF NOT EXISTS settings (
  key   text PRIMARY KEY,
  value text
);

-- ---------- Per-subject mock tests (admin-created) ----------
-- One row per mock test the admin creates: which subject, how many questions
-- (taken from that subject's question bank), the date it opens, how many
-- attempts each student gets, and which students it is for (assigned_to =
-- array of student ids; empty array = every student).
CREATE TABLE IF NOT EXISTS subject_mocks (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  subject_id     text NOT NULL REFERENCES subjects(id),
  title          text NOT NULL,
  question_count integer NOT NULL DEFAULT 10,
  open_date      date,
  max_attempts   integer NOT NULL DEFAULT 1,
  assigned_to    jsonb NOT NULL DEFAULT '[]'::jsonb,
  created_at     timestamptz NOT NULL DEFAULT now()
);

-- ---------- Admin-created MCQ quizzes (Add Quiz) ----------
-- The quiz itself; its questions live in the questions table with
-- kind='lecture' and custom_quiz_id pointing here, so the normal quiz
-- engine, scoring and review work unchanged.
CREATE TABLE IF NOT EXISTS custom_quizzes (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  subject_id text NOT NULL REFERENCES subjects(id),
  title      text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE questions ADD COLUMN IF NOT EXISTS custom_quiz_id uuid REFERENCES custom_quizzes(id) ON DELETE CASCADE;

-- How many times a student has taken a mock test (Full Mock Test and
-- per-subject mocks allow up to the admin-set max attempts). One row per
-- (student, quiz); a repeat attempt updates the row and bumps the count.
ALTER TABLE quiz_attempts ADD COLUMN IF NOT EXISTS attempt_count integer NOT NULL DEFAULT 1;

-- Which quiz a result came from (used when the admin deletes a subject mock
-- or resets a mock attempt, so only that mock's results are removed).
ALTER TABLE results ADD COLUMN IF NOT EXISTS quiz_key text;

-- How the student paid the fee (JazzCash / Easypaisa / Bank transfer / Cash),
-- set by the admin; shown on the student's Account Book fee card.
ALTER TABLE students ADD COLUMN IF NOT EXISTS payment_method text;

-- ============================================================
-- SEED DATA — exact content of the live LMS (v16)
-- ============================================================

INSERT INTO courses (id, name, description, sort) VALUES ($q$asf$q$, $q$ASF Preparation$q$, $q$Airports Security Force written test — English, Mathematics, General Knowledge, Islamiat and ASF Act.$q$, 0) ON CONFLICT (id) DO NOTHING;
INSERT INTO courses (id, name, description, sort) VALUES ($q$ppsc$q$, $q$PPSC Preparation$q$, $q$Punjab Public Service Commission tests — coming soon.$q$, 1) ON CONFLICT (id) DO NOTHING;
INSERT INTO courses (id, name, description, sort) VALUES ($q$kppsc$q$, $q$KPPSC Preparation$q$, $q$Khyber Pakhtunkhwa Public Service Commission tests — coming soon.$q$, 2) ON CONFLICT (id) DO NOTHING;
INSERT INTO courses (id, name, description, sort) VALUES ($q$punjabpolice$q$, $q$Punjab Police Preparation$q$, $q$Punjab Police recruitment tests — coming soon.$q$, 3) ON CONFLICT (id) DO NOTHING;
INSERT INTO courses (id, name, description, sort) VALUES ($q$fpsc$q$, $q$FPSC Preparation$q$, $q$Federal Public Service Commission tests — coming soon.$q$, 4) ON CONFLICT (id) DO NOTHING;
INSERT INTO socials (label, url, sort) VALUES ($q$WhatsApp Channel$q$, $q$https://whatsapp.com/channel/0029Vb9YnAnI7Be6HjimDx3p$q$, 0) ON CONFLICT (label) DO NOTHING;
INSERT INTO socials (label, url, sort) VALUES ($q$Facebook$q$, $q$https://www.facebook.com/rozgarpakistanupdate$q$, 1) ON CONFLICT (label) DO NOTHING;
INSERT INTO socials (label, url, sort) VALUES ($q$Instagram$q$, $q$https://www.instagram.com/rozgarpakistanupdate$q$, 2) ON CONFLICT (label) DO NOTHING;
INSERT INTO socials (label, url, sort) VALUES ($q$TikTok$q$, $q$https://www.tiktok.com/@rozgarpakistanupdate$q$, 3) ON CONFLICT (label) DO NOTHING;
INSERT INTO announcements (tag, title, text, sort) VALUES ($q$Batch start$q$, $q$ASF preparation batch starts 7 December 2026$q$, $q$From 7 December: one video lecture every day, a handout and a quiz with every lecture, and a subject mock test every Sunday.$q$, 0) ON CONFLICT (title) DO NOTHING;
INSERT INTO announcements (tag, title, text, sort) VALUES ($q$In this batch$q$, $q$What you will get in this LMS$q$, $q$All 6 subjects — English, ASF Act, Pak Study, General Knowledge, Mathematics and Islamiat — with topic-wise handouts, a quiz for every lecture, weekly subject quizzes and full mock tests on the real test pattern.$q$, 1) ON CONFLICT (title) DO NOTHING;
INSERT INTO asf_plan (day, title, detail, sort) VALUES ($q$Mon 7 Dec$q$, $q$Lecture 1 — MCQs Q1-Q10$q$, $q$Video + handout + quiz$q$, 0) ON CONFLICT (day) DO NOTHING;
INSERT INTO asf_plan (day, title, detail, sort) VALUES ($q$Tue 8 Dec$q$, $q$Lecture 2 — MCQs Q11-Q20$q$, $q$Video + handout + quiz$q$, 1) ON CONFLICT (day) DO NOTHING;
INSERT INTO asf_plan (day, title, detail, sort) VALUES ($q$Wed 9 Dec$q$, $q$Lecture 3 — MCQs Q21-Q30$q$, $q$Video + handout + quiz$q$, 2) ON CONFLICT (day) DO NOTHING;
INSERT INTO asf_plan (day, title, detail, sort) VALUES ($q$Thu 10 Dec$q$, $q$Lecture 4 — MCQs Q31-Q40$q$, $q$Video + handout + quiz$q$, 3) ON CONFLICT (day) DO NOTHING;
INSERT INTO asf_plan (day, title, detail, sort) VALUES ($q$Fri 11 Dec$q$, $q$Lecture 5 — MCQs Q41-Q50$q$, $q$Video + handout + quiz$q$, 4) ON CONFLICT (day) DO NOTHING;
INSERT INTO asf_plan (day, title, detail, sort) VALUES ($q$Sat 12 Dec$q$, $q$Lecture 6 — MCQs Q51-Q70$q$, $q$Video + handout + quiz$q$, 5) ON CONFLICT (day) DO NOTHING;
INSERT INTO asf_plan (day, title, detail, sort) VALUES ($q$Sun 13 Dec$q$, $q$Mock Test 1 — Lectures 1-6 (Q1-Q70)$q$, $q$70 MCQs · 70 marks$q$, 6) ON CONFLICT (day) DO NOTHING;
INSERT INTO asf_plan (day, title, detail, sort) VALUES ($q$Mon 14 Dec$q$, $q$Lecture 7 — MCQs Q71-Q80$q$, $q$Video + handout + quiz$q$, 7) ON CONFLICT (day) DO NOTHING;
INSERT INTO asf_plan (day, title, detail, sort) VALUES ($q$Tue 15 Dec$q$, $q$Lecture 8 — MCQs Q81-Q90$q$, $q$Video + handout + quiz$q$, 8) ON CONFLICT (day) DO NOTHING;
INSERT INTO asf_plan (day, title, detail, sort) VALUES ($q$Wed 16 Dec$q$, $q$Lecture 9 — MCQs Q91-Q100$q$, $q$Video + handout + quiz$q$, 9) ON CONFLICT (day) DO NOTHING;
INSERT INTO asf_plan (day, title, detail, sort) VALUES ($q$Thu 17 Dec$q$, $q$100 MCQs — Full Video (Q1-Q100)$q$, $q$Full revision video$q$, 10) ON CONFLICT (day) DO NOTHING;
INSERT INTO asf_plan (day, title, detail, sort) VALUES ($q$Fri 18 Dec$q$, $q$Full Revision — ASF Act$q$, $q$Revise all handouts$q$, 11) ON CONFLICT (day) DO NOTHING;
INSERT INTO asf_plan (day, title, detail, sort) VALUES ($q$Sat 19 Dec$q$, $q$Full Revision — ASF Act$q$, $q$Revise all handouts$q$, 12) ON CONFLICT (day) DO NOTHING;
INSERT INTO asf_plan (day, title, detail, sort) VALUES ($q$Sun 20 Dec$q$, $q$Mock Test 2 — Full ASF Act (Q1-Q100)$q$, $q$99 MCQs · 99 marks$q$, 13) ON CONFLICT (day) DO NOTHING;

-- English (ENG101) --
INSERT INTO subjects (id, code, name, short, description, color, soft, icon, sort) VALUES ($q$english$q$, $q$ENG101$q$, $q$English$q$, $q$Grammar, vocabulary and sentence correction$q$, $q$English is a major part of the ASF written test. This subject covers grammar, vocabulary and sentence correction — the areas where most ASF test questions come from.$q$, $q$#0e5c3b$q$, $q$var(--green-50)$q$, $q$book$q$, 1) ON CONFLICT (id) DO NOTHING;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$english$q$, 0, $q$Parts of Speech$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$english$q$ AND idx = 0; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Noun, Pronoun & Verb — Basics$q$, $q$12 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Adjective, Adverb & Conjunction$q$, $q$11 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$Every word in a sentence belongs to one of 8 parts of speech, based on the job it does.$q$, $q$Har lafz sentence mein apne kaam ke hisaab se kisi ek part of speech mein aata hai — kul 8 hain.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$A noun names a person, place or thing; a pronoun replaces a noun; a verb shows an action or state.$q$, $q$Noun naam batata hai, Pronoun noun ki jagah aata hai, Verb kaam ya haalat batata hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$Most test questions ask you to identify the part of speech of a given word.$q$, $q$Test mein zyada tar sawal kisi lafz ka part of speech pehchanna hota hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$english$q$, 1, $q$Tenses — Present, Past, Future$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$english$q$ AND idx = 1; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Present Indefinite & Continuous$q$, $q$14 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Past & Future Tenses + Practice$q$, $q$15 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$Identify a tense from its helping verb and the form of the main verb.$q$, $q$Tense pehchanna ho to helping verb aur main verb ki form dekho.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$Present Indefinite is used for daily routines — 'He goes to school.'$q$, $q$Present Indefinite rozmarra ke kaamon ke liye hota hai — 'He goes to school.'$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$Signal words: yesterday = Past, tomorrow = Future, always / usually = Present Indefinite.$q$, $q$Yesterday = Past, tomorrow = Future, always/usually = Present Indefinite — ye signal words yaad rakho.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$english$q$, 2, $q$Synonyms & Antonyms$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$english$q$ AND idx = 2; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Most Repeated Synonyms (ASF Past Papers)$q$, $q$13 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Antonyms — Opposite Words Practice$q$, $q$10 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$Learn the words repeated in past papers first — Rapid = Fast, Ancient = Old.$q$, $q$Pehle past papers ke repeated words seekho — Rapid = Fast, Ancient = Old.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$For antonyms, first understand the meaning of the word, then choose its opposite.$q$, $q$Antonym ke liye pehle lafz ka matlab samjho, phir us ka ulta chuno.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$Make a list of 10 new words every day and revise them.$q$, $q$Roz 10 naye words ki list banao aur unhein revise karo.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$english$q$, 3, $q$Prepositions$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$english$q$ AND idx = 3; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$In, On, At — Time & Place$q$, $q$11 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Common Preposition Mistakes$q$, $q$9 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$For time: at (clock time), on (day / date), in (month / year).$q$, $q$Waqt ke liye: at (ghanta), on (din/tareekh), in (mahina/saal).$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$'Good at', 'afraid of', 'interested in' are fixed pairs — memorise them.$q$, $q$'Good at', 'afraid of', 'interested in' — ye fixed pairs hain, yaad kar lo.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$For place: 'in' is used for large areas, 'at' for an exact point.$q$, $q$Jagah ke liye: bare ilaqe ke liye 'in', exact point ke liye 'at'.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$english$q$, 4, $q$Active & Passive Voice$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$english$q$ AND idx = 4; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Passive Voice Rules$q$, $q$13 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Tense-wise Passive Practice$q$, $q$12 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$In passive voice the object becomes the subject and 'be + 3rd form' is used.$q$, $q$Passive mein object subject ban jata hai aur 'be + V3' lagta hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$Present Indefinite: is / am / are + V3. Past Indefinite: was / were + V3.$q$, $q$Present Indefinite: is/am/are + V3; Past Indefinite: was/were + V3.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$'By + doer' comes at the end, but it is often omitted.$q$, $q$'By + doer' aakhir mein aata hai, aksar chor bhi diya jata hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$english$q$, 5, $q$Narration & Sentence Correction$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$english$q$ AND idx = 5; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Direct / Indirect Speech Rules$q$, $q$14 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Common Errors — Final Practice$q$, $q$12 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$In reported speech the tense moves one step back (present becomes past).$q$, $q$Reported speech mein tense ek step peeche chala jata hai — present, past ban jata hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$'Said to' changes to 'told', and 'that' is used as the connector.$q$, $q$'Said to' ki jagah 'told' aata hai aur 'that' connector banta hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$In correction questions, check subject-verb agreement first.$q$, $q$Correction wale sawal mein sab se pehle subject-verb agreement check karo.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$english$q$, NULL, -1, 'weekly', 0, $q$Choose the synonym of 'Rapid'.$q$, $q$["Slow", "Fast", "Weak", "Late"]$q$::jsonb, 1, $q$Rapid means fast — its synonym is 'Fast'.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$english$q$, NULL, -1, 'weekly', 1, $q$Choose the antonym of 'Ancient'.$q$, $q$["Old", "Modern", "Antique", "Past"]$q$::jsonb, 1, $q$The opposite of Ancient is Modern.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$english$q$, NULL, -1, 'weekly', 2, $q$She ___ to school every day.$q$, $q$["go", "goes", "going", "gone"]$q$::jsonb, 1, $q$With 'She' (third person singular) the verb takes 's' — goes.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$english$q$, NULL, -1, 'weekly', 3, $q$What is the past tense of 'Write'?$q$, $q$["Written", "Wrote", "Writing", "Writes"]$q$::jsonb, 1, $q$Write - Wrote (past) - Written (past participle).$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$english$q$, NULL, -1, 'weekly', 4, $q$He is good ___ Mathematics.$q$, $q$["in", "on", "at", "for"]$q$::jsonb, 2, $q$'Good at' is a fixed pair — 'at' is used for skill in something.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$english$q$, NULL, -1, 'weekly', 5, $q$What is the plural of 'Child'?$q$, $q$["Childs", "Childes", "Children", "Childrens"]$q$::jsonb, 2, $q$The irregular plural of Child is 'Children'.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$english$q$, NULL, -1, 'weekly', 6, $q$He ___ in Lahore since 2019.$q$, $q$["lives", "lived", "has been living", "live"]$q$::jsonb, 2, $q$With 'since + time' the Present Perfect Continuous is used — has been living.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$english$q$, NULL, -1, 'weekly', 7, $q$Choose the passive voice of: 'She writes a letter.'$q$, $q$["A letter is written by her.", "A letter was written by her.", "A letter writes by her.", "A letter is being write by her."]$q$::jsonb, 0, $q$Present Indefinite passive: is/am/are + V3 — 'A letter is written by her.'$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$english$q$, NULL, -1, 'weekly', 8, $q$Choose the synonym of 'Begin'.$q$, $q$["End", "Start", "Stop", "Close"]$q$::jsonb, 1, $q$Begin means to start — synonym 'Start'.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$english$q$, NULL, -1, 'weekly', 9, $q$Choose the correctly spelt word.$q$, $q$["Neccessary", "Necesary", "Necessary", "Necessery"]$q$::jsonb, 2, $q$The correct spelling is N-e-c-e-s-s-a-r-y — 'Necessary'.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;

-- Mathematics (MTH101) --
INSERT INTO subjects (id, code, name, short, description, color, soft, icon, sort) VALUES ($q$maths$q$, $q$MTH101$q$, $q$Mathematics$q$, $q$Percentage, average, ratio and basic algebra$q$, $q$Mathematics questions are solved by practice, not by formulas alone. Every topic includes shortcuts and solved examples.$q$, $q$#9a720f$q$, $q$var(--gold-soft)$q$, $q$calc$q$, 3) ON CONFLICT (id) DO NOTHING;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$maths$q$, 0, $q$Percentage$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$maths$q$ AND idx = 0; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Percentage — Basic Concept$q$, $q$12 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Percentage Shortcuts & Practice$q$, $q$13 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$Percentage means 'out of every 100' — x% = x/100.$q$, $q$Percentage ka matlab hai 'har 100 mein se' — x% = x/100.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$To find the percentage of a number, multiply the number by the percentage and divide by 100.$q$, $q$Kisi number ka percentage nikalna ho to number x percentage / 100 karo.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$25% = 1/4, 50% = 1/2, 75% = 3/4 — memorising these fractions saves time.$q$, $q$25% = 1/4, 50% = 1/2, 75% = 3/4 — ye fractions yaad karne se waqt bachta hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$maths$q$, 1, $q$Ratio & Proportion$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$maths$q$ AND idx = 1; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Writing a Ratio in Simple Form$q$, $q$10 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Dividing a Total in a Ratio$q$, $q$11 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$A ratio compares two quantities — always write it in its simplest form.$q$, $q$Ratio do quantities ka muqabla hai — hamesha simplest form mein likho.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$To divide a total, first add the ratio parts, then calculate each share.$q$, $q$Total ko ratio mein baantna ho to pehle ratio parts jama karo, phir har hissa nikalo.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$Example: in the ratio 3:5, if the total is 40, the smaller share = 40 x 3/8 = 15.$q$, $q$Misal: ratio 3:5 aur total 40 ho to chhota hissa = 40 x 3/8 = 15.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$maths$q$, 2, $q$Average$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$maths$q$ AND idx = 2; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Average Formula and Examples$q$, $q$11 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Difficult Average Questions — Tricks$q$, $q$12 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$Average = sum of all numbers / total count.$q$, $q$Average = tamam numbers ka sum / kul taadad.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$If the average and count are known, sum = average x count.$q$, $q$Average aur count maloom hon to sum = average x count.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$When a new number is added, update the total sum first, then find the new average.$q$, $q$Naya number shamil ho to pehle total sum update karo, phir naya average nikalo.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$maths$q$, 3, $q$Profit & Loss$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$maths$q$ AND idx = 3; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Cost Price, Selling Price & Profit$q$, $q$12 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Profit / Loss Percentage$q$, $q$11 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$Profit = Selling Price - Cost Price. Loss = Cost Price - Selling Price.$q$, $q$Profit = Selling Price - Cost Price; Loss = Cost Price - Selling Price.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$Profit percentage is always calculated on the Cost Price.$q$, $q$Profit percentage hamesha Cost Price par nikala jata hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$Discount is always given on the Marked Price, not the Cost Price.$q$, $q$Discount hamesha Marked Price par milta hai, Cost Price par nahi.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$maths$q$, 4, $q$Simple Interest & Algebra Basics$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$maths$q$ AND idx = 4; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Simple Interest Formula (SI = PRT/100)$q$, $q$10 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Algebra — Solving Equations$q$, $q$13 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$SI = (Principal x Rate x Time) / 100 — identify all three values from the question.$q$, $q$SI = (Principal x Rate x Time) / 100 — sawal se teeno values pehchano.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$When a term moves to the other side of an equation, its sign changes.$q$, $q$Equation mein term dusri taraf jaye to us ka sign badal jata hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$x + 7 = 15, so x = 15 - 7 = 8. Always check the answer by putting it back in the equation.$q$, $q$x + 7 = 15 to x = 8 — jawab hamesha wapas rakh kar check karo.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$maths$q$, 5, $q$Number Series & Fractions$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$maths$q$ AND idx = 5; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Number Series Patterns$q$, $q$12 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Converting Fractions to Percentages$q$, $q$9 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$In a series, first check the difference, then check the multiply / divide pattern.$q$, $q$Series mein pehle difference dekho, phir multiply/divide pattern.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$2, 6, 12, 20 — the differences are 4, 6, 8, so the next difference is 10 and the next number is 30.$q$, $q$2, 6, 12, 20 — differences 4, 6, 8 hain, agla difference 10, agla number 30.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$To convert a fraction to a percentage, multiply by 100: 3/4 = 75%.$q$, $q$Fraction ko percentage banana ho to 100 se multiply karo — 3/4 = 75%.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$maths$q$, NULL, -1, 'weekly', 0, $q$What is 25% of 200?$q$, $q$["25", "40", "50", "75"]$q$::jsonb, 2, $q$200 x 25/100 = 50.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$maths$q$, NULL, -1, 'weekly', 1, $q$Find the average of 10, 20, 30 and 40.$q$, $q$["20", "22", "25", "30"]$q$::jsonb, 2, $q$Sum = 100, count = 4, average = 100 / 4 = 25.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$maths$q$, NULL, -1, 'weekly', 2, $q$If x + 7 = 15, then x = ?$q$, $q$["6", "7", "8", "9"]$q$::jsonb, 2, $q$x = 15 - 7 = 8.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$maths$q$, NULL, -1, 'weekly', 3, $q$A total of Rs. 40 is divided in the ratio 3:5. The smaller share is:$q$, $q$["Rs. 10", "Rs. 15", "Rs. 20", "Rs. 25"]$q$::jsonb, 1, $q$Sum of ratio = 8. Smaller share = 40 x 3/8 = 15.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$maths$q$, NULL, -1, 'weekly', 4, $q$Simple interest on Rs. 1000 at 10% per year for 2 years is:$q$, $q$["Rs. 100", "Rs. 150", "Rs. 200", "Rs. 210"]$q$::jsonb, 2, $q$SI = (1000 x 10 x 2) / 100 = Rs. 200.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$maths$q$, NULL, -1, 'weekly', 5, $q$Find the next number: 2, 6, 12, 20, ___$q$, $q$["24", "28", "30", "32"]$q$::jsonb, 2, $q$The differences are 4, 6, 8 — the next difference is 10, so the next number is 20 + 10 = 30.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$maths$q$, NULL, -1, 'weekly', 6, $q$What is 15% of 300?$q$, $q$["30", "35", "40", "45"]$q$::jsonb, 3, $q$300 x 15/100 = 45.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$maths$q$, NULL, -1, 'weekly', 7, $q$What is the square of 15?$q$, $q$["205", "215", "225", "250"]$q$::jsonb, 2, $q$15 x 15 = 225.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$maths$q$, NULL, -1, 'weekly', 8, $q$A shopkeeper buys an item for Rs. 800 and sells it for Rs. 1000. His profit % is:$q$, $q$["20%", "25%", "30%", "200%"]$q$::jsonb, 1, $q$Profit = 200. Profit % = 200/800 x 100 = 25%.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$maths$q$, NULL, -1, 'weekly', 9, $q$3/4 expressed as a percentage is:$q$, $q$["34%", "60%", "70%", "75%"]$q$::jsonb, 3, $q$3/4 x 100 = 75%.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;

-- General Knowledge (GK101) --
INSERT INTO subjects (id, code, name, short, description, color, soft, icon, sort) VALUES ($q$gk$q$, $q$GK101$q$, $q$General Knowledge$q$, $q$Pakistan studies, world GK and everyday science$q$, $q$Pakistan's history and geography, world capitals and everyday science — the general knowledge that is asked again and again in the ASF test. Pakistan Studies is included in this subject.$q$, $q$#7a4a12$q$, $q$var(--amber-soft)$q$, $q$globe$q$, 2) ON CONFLICT (id) DO NOTHING;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$gk$q$, 0, $q$Pakistan Movement — 1857 to 1947$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$gk$q$ AND idx = 0; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$War of Independence 1857 & Sir Syed Ahmed Khan$q$, $q$13 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Pakistan Resolution 1940 & 14 August 1947$q$, $q$12 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$The Pakistan Resolution was presented in Lahore on 23 March 1940 by A.K. Fazlul Haq.$q$, $q$Qarardad-e-Pakistan 23 March 1940 ko Lahore mein A.K. Fazlul Haq ne pesh ki.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$Pakistan came into being on 14 August 1947.$q$, $q$Pakistan 14 August 1947 ko wajood mein aaya.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$Quaid-e-Azam Muhammad Ali Jinnah was the first Governor General of Pakistan.$q$, $q$Quaid-e-Azam Pakistan ke pehle Governor General the.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$gk$q$, 1, $q$Geography of Pakistan$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$gk$q$ AND idx = 1; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Provinces, Rivers & Mountains$q$, $q$12 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Dams, Deserts & Important Places$q$, $q$11 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$Balochistan is the largest province of Pakistan by area.$q$, $q$Balochistan area ke hisaab se sab se bara sooba hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$The Indus is the longest river of Pakistan.$q$, $q$Darya-e-Sindh (Indus) Pakistan ka sab se lamba darya hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$K2 is the second highest mountain in the world and is located in the Karakoram range.$q$, $q$K2 duniya ki dusri buland tareen choti hai — Karakoram range mein hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$gk$q$, 2, $q$Constitution & Government$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$gk$q$ AND idx = 2; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Constitutions of 1956, 1962 & 1973$q$, $q$12 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Structure of Government — Basics$q$, $q$10 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$The first constitution of Pakistan was made in 1956.$q$, $q$Pakistan ka pehla aain 1956 mein bana.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$The current constitution is the Constitution of 1973.$q$, $q$Maujooda aain 1973 ka Aain hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$Pakistan is a parliamentary republic — the President is the head of state and the Prime Minister is the head of government.$q$, $q$Pakistan parliamentary republic hai — Sadr head of state, Wazir-e-Azam head of government.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$gk$q$, 3, $q$World GK — Capitals & Organizations$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$gk$q$ AND idx = 3; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Important Capitals & Currencies$q$, $q$11 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$UNO, SAARC & International Organizations$q$, $q$10 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$The headquarters of the United Nations is in New York, USA.$q$, $q$UNO ka headquarters New York, USA mein hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$The capital of Turkey is Ankara, not Istanbul.$q$, $q$Turkey ka darul-hukoomat Ankara hai, Istanbul nahi.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$The headquarters of SAARC is in Kathmandu, Nepal.$q$, $q$SAARC ka headquarters Kathmandu, Nepal mein hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$gk$q$, 4, $q$Everyday Science$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$gk$q$ AND idx = 4; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Science in Daily Life$q$, $q$12 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Human Body & Inventions$q$, $q$11 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$The chemical formula of water is H2O; nitrogen is the most abundant gas in air (78%).$q$, $q$Pani ka formula H2O hai; hawa mein sab se zyada gas nitrogen (78%) hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$The human body has 206 bones.$q$, $q$Insani jism mein 206 haddiyan hoti hain.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$The speed of light is 3 x 10^8 m/s — the fastest speed in the universe.$q$, $q$Roshni ki raftar 3 x 10^8 m/s hai — kainat ki tez tareen raftar.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$gk$q$, 5, $q$Sports, Awards & Current Affairs$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$gk$q$ AND idx = 5; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Sports of Pakistan & the National Game$q$, $q$9 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Current Affairs — Important News of the Month$q$, $q$12 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$Hockey is the national game of Pakistan.$q$, $q$Hockey Pakistan ka qaumi khel hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$Nishan-e-Haider is the highest military award of Pakistan.$q$, $q$Nishan-e-Haider Pakistan ka sab se bara foji aizaz hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$For current affairs, follow the daily headlines and the official ASF website joinasf.gov.pk.$q$, $q$Current affairs ke liye roz headlines aur joinasf.gov.pk dekho.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$gk$q$, NULL, -1, 'weekly', 0, $q$Pakistan came into being on:$q$, $q$["14 August 1947", "23 March 1940", "14 August 1948", "3 June 1947"]$q$::jsonb, 0, $q$Pakistan became independent on 14 August 1947.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$gk$q$, NULL, -1, 'weekly', 1, $q$Who was the first Governor General of Pakistan?$q$, $q$["Liaquat Ali Khan", "Muhammad Ali Jinnah", "Khawaja Nazimuddin", "Iskander Mirza"]$q$::jsonb, 1, $q$Quaid-e-Azam Muhammad Ali Jinnah was the first Governor General; Liaquat Ali Khan was the first Prime Minister.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$gk$q$, NULL, -1, 'weekly', 2, $q$The Pakistan Resolution was passed in:$q$, $q$["1930", "1935", "1940", "1946"]$q$::jsonb, 2, $q$The Pakistan Resolution was passed in Lahore on 23 March 1940.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$gk$q$, NULL, -1, 'weekly', 3, $q$Which is the largest province of Pakistan by area?$q$, $q$["Punjab", "Sindh", "Khyber Pakhtunkhwa", "Balochistan"]$q$::jsonb, 3, $q$Balochistan is the largest province by area.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$gk$q$, NULL, -1, 'weekly', 4, $q$What is the national language of Pakistan?$q$, $q$["Punjabi", "Urdu", "English", "Sindhi"]$q$::jsonb, 1, $q$Urdu is the national language of Pakistan.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$gk$q$, NULL, -1, 'weekly', 5, $q$The first constitution of Pakistan was enforced in:$q$, $q$["1949", "1956", "1962", "1973"]$q$::jsonb, 1, $q$The first constitution was enforced on 23 March 1956.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$gk$q$, NULL, -1, 'weekly', 6, $q$What is the capital of Turkey?$q$, $q$["Istanbul", "Ankara", "Izmir", "Antalya"]$q$::jsonb, 1, $q$The capital of Turkey is Ankara.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$gk$q$, NULL, -1, 'weekly', 7, $q$Which is the longest river of Pakistan?$q$, $q$["Jhelum", "Chenab", "Indus", "Ravi"]$q$::jsonb, 2, $q$The Indus is the longest river of Pakistan.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$gk$q$, NULL, -1, 'weekly', 8, $q$What is the national game of Pakistan?$q$, $q$["Cricket", "Football", "Hockey", "Squash"]$q$::jsonb, 2, $q$Hockey is the national game of Pakistan.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$gk$q$, NULL, -1, 'weekly', 9, $q$The headquarters of the United Nations is located in:$q$, $q$["Geneva", "London", "New York", "Paris"]$q$::jsonb, 2, $q$The UNO headquarters is in New York, USA.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;

-- Islamiat (ISL101) --
INSERT INTO subjects (id, code, name, short, description, color, soft, icon, sort) VALUES ($q$islamiat$q$, $q$ISL101$q$, $q$Islamiat$q$, $q$Quran, Seerat-e-Nabi (PBUH) and Islamic history$q$, $q$Quran and Sunnah, Seerat-e-Nabi (PBUH), Ghazwat and Islamic history — the questions that appear in almost every competitive test.$q$, $q$#0c4a30$q$, $q$var(--green-50)$q$, $q$moon$q$, 4) ON CONFLICT (id) DO NOTHING;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$islamiat$q$, 0, $q$Quran — Basic Information$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$islamiat$q$ AND idx = 0; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Surahs, Paras & the First Revelation$q$, $q$12 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Famous Surahs and Their Topics$q$, $q$11 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$The Holy Quran has 114 Surahs and 30 Paras.$q$, $q$Quran mein 114 Surahs aur 30 Paras hain.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$The first revelation consisted of the opening verses of Surah Al-Alaq.$q$, $q$Pehli wahi Surah Al-Alaq ki ibtedai ayaat par mushtamil thi.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$Surah Al-Baqarah is the longest Surah, with 286 verses.$q$, $q$Surah Al-Baqarah sab se lambi Surah hai — 286 ayaat.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$islamiat$q$, 1, $q$Seerat-e-Nabi (PBUH)$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$islamiat$q$ AND idx = 1; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$From Birth to the Declaration of Prophethood$q$, $q$14 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Makki and Madani Life$q$, $q$13 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$The Holy Prophet (PBUH) was born in Makkah in Aam-ul-Feel (571 AD).$q$, $q$Nabi (PBUH) ki wiladat Makkah mein Aam-ul-Feel (571 AD) mein hui.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$The Hijrat to Madina took place in 622 AD — the Islamic (Hijri) calendar starts from here.$q$, $q$Hijrat-e-Madina 622 AD mein hui — Hijri calendar yahin se shuru hota hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$The first revelation came in Ghar-e-Hira when the Prophet (PBUH) was 40 years old.$q$, $q$Pehli wahi Ghar-e-Hira mein aayi — us waqt umar 40 saal thi.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$islamiat$q$, 2, $q$Pillars of Islam & Faith$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$islamiat$q$ AND idx = 2; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$The 5 Pillars of Islam$q$, $q$10 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Iman-e-Mufassal & Iman-e-Mujmal$q$, $q$10 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$The 5 pillars of Islam: Kalima, Namaz, Roza, Zakat, Hajj.$q$, $q$Islam ke 5 arkan: Kalima, Namaz, Roza, Zakat, Hajj.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$Zakat is obligatory at the rate of 2.5% on wealth above the nisab.$q$, $q$Zakat nisab se zyada maal par 2.5% wajib hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$Hajj is obligatory once in a lifetime, only for those who can afford it.$q$, $q$Hajj zindagi mein ek dafa farz hai — sirf un par jo istita'at rakhte hon.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$islamiat$q$, 3, $q$Ghazwat & Islamic History$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$islamiat$q$ AND idx = 3; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$Ghazwa Badr, Uhud & Khandaq$q$, $q$13 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$The Era of Khulafa-e-Rashideen$q$, $q$12 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$Ghazwa-e-Badr took place in 2 Hijri — the Muslims were 313 against about 1,000.$q$, $q$Ghazwa-e-Badr 2 Hijri mein hua — Musalman 313, dushman taqreeban 1,000.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$The first Caliph was Hazrat Abu Bakr Siddique (RA).$q$, $q$Pehle Khalifa Hazrat Abu Bakr Siddique (RA) the.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$The conquest of Makkah took place in 8 Hijri.$q$, $q$Fatah-e-Makkah 8 Hijri mein hui.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$islamiat$q$, 4, $q$Prophets (AS)$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$islamiat$q$ AND idx = 4; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$From Hazrat Adam (AS) to Hazrat Nuh (AS)$q$, $q$11 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Hazrat Ibrahim (AS), Musa (AS) & Isa (AS)$q$, $q$12 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$Hazrat Nuh (AS) built the Ark on the command of Allah.$q$, $q$Hazrat Nuh (AS) ne Allah ke hukm par Kashti banayi.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$Hazrat Ibrahim (AS) is called 'Khalilullah'.$q$, $q$Hazrat Ibrahim (AS) ko 'Khalilullah' kaha jata hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$The Taurat was revealed to Hazrat Musa (AS), the Zabur to Hazrat Dawood (AS), and the Injeel to Hazrat Isa (AS).$q$, $q$Taurat Musa (AS) ko, Zabur Dawood (AS) ko, Injeel Isa (AS) ko mili.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$islamiat$q$, 5, $q$Angels, Books & the Hereafter$q$, NULL) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$islamiat$q$ AND idx = 5; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$The Major Angels and Their Duties$q$, $q$10 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 1, $q$Heavenly Books — Complete Overview$q$, $q$10 min$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$Hazrat Jibrael (AS) is responsible for bringing revelation.$q$, $q$Hazrat Jibrael (AS) wahi lane par mamur hain.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$Hazrat Mikael (AS) is associated with rain and sustenance.$q$, $q$Hazrat Mikael (AS) ka talluq barish aur rizq se hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$The four major heavenly books are Taurat, Zabur, Injeel and Quran — the Quran is the last and protected book.$q$, $q$Char bari aasmani kitabein: Taurat, Zabur, Injeel aur Quran — Quran aakhri aur mehfooz kitab hai.$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$islamiat$q$, NULL, -1, 'weekly', 0, $q$Which Surah was revealed first?$q$, $q$["Al-Fatiha", "Al-Alaq", "Al-Mulk", "Yaseen"]$q$::jsonb, 1, $q$The first revelation consisted of the opening verses of Surah Al-Alaq.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$islamiat$q$, NULL, -1, 'weekly', 1, $q$How many Surahs are there in the Holy Quran?$q$, $q$["110", "114", "116", "120"]$q$::jsonb, 1, $q$The Holy Quran has 114 Surahs.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$islamiat$q$, NULL, -1, 'weekly', 2, $q$Who was the first Caliph of Islam?$q$, $q$["Hazrat Umar (RA)", "Hazrat Abu Bakr (RA)", "Hazrat Usman (RA)", "Hazrat Ali (RA)"]$q$::jsonb, 1, $q$The first Caliph was Hazrat Abu Bakr Siddique (RA).$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$islamiat$q$, NULL, -1, 'weekly', 3, $q$The Battle of Badr was fought in:$q$, $q$["1 Hijri", "2 Hijri", "3 Hijri", "5 Hijri"]$q$::jsonb, 1, $q$Ghazwa-e-Badr took place in 2 Hijri (624 AD).$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$islamiat$q$, NULL, -1, 'weekly', 4, $q$How many pillars (Arkan) of Islam are there?$q$, $q$["4", "5", "6", "7"]$q$::jsonb, 1, $q$Islam has 5 pillars: Kalima, Namaz, Roza, Zakat, Hajj.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$islamiat$q$, NULL, -1, 'weekly', 5, $q$Which is the longest Surah of the Holy Quran?$q$, $q$["Al-Imran", "An-Nisa", "Al-Baqarah", "Al-Maidah"]$q$::jsonb, 2, $q$Surah Al-Baqarah is the longest Surah — 286 verses.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$islamiat$q$, NULL, -1, 'weekly', 6, $q$Which Prophet (AS) built the Ark?$q$, $q$["Hazrat Ibrahim (AS)", "Hazrat Nuh (AS)", "Hazrat Musa (AS)", "Hazrat Yusuf (AS)"]$q$::jsonb, 1, $q$Hazrat Nuh (AS) built the Ark on the command of Allah.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$islamiat$q$, NULL, -1, 'weekly', 7, $q$What is the rate of Zakat on cash, gold and silver?$q$, $q$["2%", "2.5%", "5%", "10%"]$q$::jsonb, 1, $q$The rate of Zakat is 2.5% (one-fortieth part).$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$islamiat$q$, NULL, -1, 'weekly', 8, $q$Which was the first mosque built in Islam?$q$, $q$["Masjid-e-Nabawi", "Masjid-e-Quba", "Masjid-e-Aqsa", "Masjid-e-Haram"]$q$::jsonb, 1, $q$Masjid-e-Quba is the first mosque of Islam, built near Madina.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$islamiat$q$, NULL, -1, 'weekly', 9, $q$In which city was the Holy Prophet (PBUH) born?$q$, $q$["Madina", "Taif", "Makkah", "Jerusalem"]$q$::jsonb, 2, $q$The Holy Prophet (PBUH) was born in Makkah.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;

-- ASF Act (ASF101) --
INSERT INTO subjects (id, code, name, short, description, color, soft, icon, sort) VALUES ($q$asf$q$, $q$ASF101$q$, $q$ASF Act$q$, $q$ASF Act 1975 - complete 100 MCQs video series$q$, $q$The complete ASF Act 1975, taught through the 100-MCQ video series of Educate Pakistan with Muhammad Nasir: 9 lectures (Q1-Q100), a handout and a quiz with every lecture, the full 100-MCQ video, and two Sunday mock tests. ASF Act is completed first, from 7 to 20 December 2026.$q$, $q$#0a3524$q$, $q$var(--green-100)$q$, $q$shield$q$, 0) ON CONFLICT (id) DO NOTHING;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$asf$q$, 0, $q$Lecture 1 - MCQs Q1-Q10$q$, $q$Monday, 7 December 2026$q$) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$asf$q$ AND idx = 0; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$ASF Act 1975 MCQs - Lecture 1 (Q1-Q10) with Explanations$q$, $q$9:31$q$, $q$znftVADXyX0$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$ASF = Airport Security Force, established in 1976 under Act No. LXXVII of 1975.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$Headquarters: Karachi. Motto: 'Firm and Courteous'. ASF is a Federal Government agency working across Pakistan.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$Current DG ASF: Maj Gen Shoaib Bin Akram (assumed command 13 September 2025).$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 0, 'lecture', 0, $q$ASF stands for?$q$, $q$["Airport Security Force", "Airports Security Force", "Aviation Security Force", "Air Safety Force"]$q$::jsonb, 0, $q$A = Airport, S = Security, F = Force. ASF stands for Airport Security Force.$q$, $q$ASF ka full form Airport Security Force hai — airport ki hifazat karne wali force.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 0, 'lecture', 1, $q$Airport Security Force (ASF) was established in?$q$, $q$["1975", "1976", "1983", "2013"]$q$::jsonb, 1, $q$The law (the ASF Act) was made in 1975, but the department was established and started working in 1976.$q$, $q$Qanoon 1975 mein bana, lekin ASF ne kaam 1976 mein shuru kiya — is liye establishment 1976 hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 0, 'lecture', 2, $q$ASF was established in 1976 under which Act?$q$, $q$["Act No. LXXVII of 1975", "Act No. V of 1881", "Act No. X of 1983", "Act No. XII of 2013"]$q$::jsonb, 0, $q$LXXVII = 77 (L=50, X=10, X=10, V=5, II=2). ASF was established under Act No. LXXVII of 1975.$q$, $q$LXXVII Roman number hai, matlab 77 — ASF Act No. 77 of 1975 ke tehet bani.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 0, 'lecture', 3, $q$Initially, when ASF started working, under which directorate did it work?$q$, $q$["10th Directorate of the Department of Civil Aviation", "Ministry of Defence", "Pakistan Civil Aviation Authority", "Ministry of Aviation"]$q$::jsonb, 0, $q$When ASF was first formed, it worked under the 10th Directorate of the Department of Civil Aviation.$q$, $q$Shuru mein ASF Civil Aviation ke 10th Directorate ke under kaam karti thi.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 0, 'lecture', 4, $q$Where is the headquarters of the Airport Security Force located?$q$, $q$["Islamabad", "Lahore", "Karachi", "Peshawar"]$q$::jsonb, 2, $q$Headquarters ASF is at B-280, Old Area, Karachi.$q$, $q$ASF ka headquarters Karachi mein hai — B-280, Old Area.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 0, 'lecture', 5, $q$What is the motto of the Airport Security Force?$q$, $q$["Firm and Courteous", "Serve and Protect", "Duty First", "Alert and Brave"]$q$::jsonb, 0, $q$'Firm' means staying strong on principles and upholding the law; 'Courteous' means polite and well-mannered, because ASF deals with the public.$q$, $q$Motto ka matlab: usool par sakht (Firm) aur logon se narmi se pesh aana (Courteous).$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 0, 'lecture', 6, $q$The jurisdiction of the Airport Security Force is...$q$, $q$["Only Karachi", "Federal Territory only", "The whole of Pakistan", "Armed Forces installations only"]$q$::jsonb, 2, $q$ASF provides security for all airports across Pakistan. The Federal Territory has the Federal Police, and every armed force has its own police.$q$, $q$ASF ka daira-e-ikhtiyar poora Pakistan hai — har airport is ke under aata hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 0, 'lecture', 7, $q$What is the special jurisdiction of the Airport Security Force?$q$, $q$["Airports only", "Airport buildings only", "Aircraft on the ground or in the air only", "All of these"]$q$::jsonb, 3, $q$ASF secures airports, airport buildings and aircraft, whether on the ground or in the air; its personnel also travel inside the aircraft.$q$, $q$Airport, airport buildings aur jahaaz — zameen par ho ya hawa mein — sab ASF ki special jurisdiction hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 0, 'lecture', 8, $q$The Airport Security Force is a ___ agency.$q$, $q$["Provincial", "Military", "Autonomous", "Federal Government"]$q$::jsonb, 3, $q$ASF is not a provincial agency, not military and not an autonomous body - it is a Federal Government institution.$q$, $q$ASF Federal Government ka idara hai — na provincial, na military, na autonomous.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 0, 'lecture', 9, $q$Who is the current Director General (DG) of ASF?$q$, $q$["Maj Gen Shoaib Bin Akram", "Group Captain Muhammad Yahya Khan", "Brig (Retd) Salman Khaliq Qureshi", "None of these"]$q$::jsonb, 0, $q$Maj Gen Shoaib Bin Akram is the current DG ASF; he assumed command on 13 September 2025. (Group Captain Muhammad Yahya Khan was the first DG.)$q$, $q$Maj Gen Shoaib Bin Akram current DG hain — 13 September 2025 ko command sambhali.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$asf$q$, 1, $q$Lecture 2 - MCQs Q11-Q20$q$, $q$Tuesday, 8 December 2026$q$) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$asf$q$ AND idx = 1; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$ASF Act 1975 MCQs - Lecture 2 (Q11-Q20) with Explanations$q$, $q$9:30$q$, $q$kq7cl3mB_b8$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$First DG: Group Captain Muhammad Yahya Khan. The DG's term is three years.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$ASF worked under Civil Aviation until 1983, then under the Ministry of Defence.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$ASF started with 2,870 personnel and 7 airports; it now secures 42 airports of Pakistan.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 1, 'lecture', 0, $q$Who was the first DG of the ASF?$q$, $q$["Group Captain Muhammad Yahya Khan", "Maj Gen Shoaib Bin Akram", "Brig (Retd) Salman Khaliq Qureshi", "None of these"]$q$::jsonb, 0, $q$Group Captain Muhammad Yahya Khan was the first Director General of the Airport Security Force.$q$, $q$Group Captain Muhammad Yahya Khan ASF ke sab se pehle DG the.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 1, 'lecture', 1, $q$What is the term of the DG ASF?$q$, $q$["Two years", "Three years", "Four years", "Five years"]$q$::jsonb, 1, $q$The DG ASF is appointed for a term of three years.$q$, $q$DG ASF ki muddat (term) teen saal hoti hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 1, 'lecture', 2, $q$Which of the following is NOT a subsidiary of the Airport Security Force?$q$, $q$["Running schools and colleges", "Running medical centres", "Land and housing work", "None of these are subsidiaries of ASF"]$q$::jsonb, 3, $q$ASF's only job is to provide security for airports; it has no other business, so none of these are its subsidiaries.$q$, $q$Schools, medical centres ya housing — ye ASF ka kaam nahi; ASF sirf airport security karti hai, is liye koi subsidiary nahi.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 1, 'lecture', 3, $q$How many personnel does the Airport Security Force have (round figure)?$q$, $q$["8,945", "14,560", "2,870", "42,000"]$q$::jsonb, 1, $q$ASF is a 14,560 personnel organisation (round figure), as stated in the lecture.$q$, $q$ASF ki kul taadad taqreeban 14,560 personnel hai (round figure).$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 1, 'lecture', 4, $q$The Airport Security Force is authorised to work...$q$, $q$["Within the limits of the airport", "Outside the limits of the airport", "In the whole city", "Only on the runways"]$q$::jsonb, 0, $q$All ASF powers and jurisdiction apply within the airport premises and boundary; as soon as personnel step outside the gate, those powers end.$q$, $q$ASF ke ikhtiyarat sirf airport ki hudood ke andar hain — gate se bahar ye ikhtiyar khatam ho jate hain.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 1, 'lecture', 5, $q$When was ASF separated from the Department of Civil Aviation and attached to the Ministry of Defence?$q$, $q$["1976", "1983", "2013", "2025"]$q$::jsonb, 1, $q$ASF worked under Civil Aviation until 1983, then it came under the Ministry of Defence.$q$, $q$1983 tak Civil Aviation ke under rahi, phir Ministry of Defence ke saath attach ho gayi.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 1, 'lecture', 6, $q$When did the Airport Security Force start working under the Ministry of Aviation?$q$, $q$["1983", "2001", "2013", "2025"]$q$::jsonb, 2, $q$ASF started working under the Ministry of Aviation in 2013. In 2025 the Aviation Division was merged into the Ministry of Defence, under which ASF continues to work.$q$, $q$2013 mein ASF Ministry of Aviation ke under aayi.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 1, 'lecture', 7, $q$ASF started its journey in 1976 with how many personnel?$q$, $q$["2,870", "8,945", "14,560", "25,000"]$q$::jsonb, 0, $q$ASF started in 1976 with an initial strength of 2,870 personnel.$q$, $q$1976 mein ASF ne sirf 2,870 personnel se shuruaat ki thi.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 1, 'lecture', 8, $q$Initially, ASF was mandated to provide security to how many major airports of Pakistan?$q$, $q$["Seven", "Twelve", "Twenty-five", "Forty-two"]$q$::jsonb, 0, $q$Initially ASF was mandated to provide security to seven major airports of Pakistan.$q$, $q$Shuru mein ASF ko sirf 7 bare airports ki security mili thi.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 1, 'lecture', 9, $q$Subsequently, ASF was mandated to provide security to how many airports of Pakistan?$q$, $q$["25", "42", "80", "158"]$q$::jsonb, 1, $q$ASF is now mandated to secure 42 airports, with 8,945 security personnel.$q$, $q$Ab ASF ko kul 42 airports ki security ki zimmedari hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$asf$q$, 2, $q$Lecture 3 - MCQs Q21-Q30$q$, $q$Wednesday, 9 December 2026$q$) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$asf$q$ AND idx = 2; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$ASF Act 1975 MCQs - Lecture 3 (Q21-Q30) with Explanations$q$, $q$9:36$q$, $q$rePXHpbYyc8$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$ASF secures 25 operational airports - 12 international and 13 domestic.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$AVSEC means Aviation Security, based on human, technical and system security.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$ASF can search and arrest without a warrant within airport limits.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 2, 'lecture', 0, $q$Which of the following are legal functions and authorities of ASF under the ASF Act 1975?$q$, $q$["Airport security and system security", "Aircraft security and passenger security", "Maintenance of law and order and VIP security within the airport", "All of these are legal functions"]$q$::jsonb, 3, $q$Airport security, system security, aircraft security, passenger security, maintenance of law and order and VIP security within the airport are all legal functions of ASF under the 1975 Act.$q$, $q$Airport, aircraft aur passenger security, law &amp; order aur VIP security — ye sab ASF ke qanooni functions hain.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 2, 'lecture', 1, $q$How many operational airports in Pakistan is ASF securing?$q$, $q$["12", "13", "25", "42"]$q$::jsonb, 2, $q$There are 25 operational airports (12 international + 13 domestic). Operational means airports from where flying is taking place.$q$, $q$Pakistan mein 25 operational airports hain — jin se flights chalti hain.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 2, 'lecture', 2, $q$How many international airports are secured by ASF?$q$, $q$["10", "12", "13", "25"]$q$::jsonb, 1, $q$ASF secures 12 international airports of Pakistan.$q$, $q$25 mein se 12 international airports hain.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 2, 'lecture', 3, $q$How many domestic airports are secured by ASF?$q$, $q$["12", "13", "15", "29"]$q$::jsonb, 1, $q$ASF secures 13 domestic airports of Pakistan.$q$, $q$25 mein se 13 domestic (andaroon-e-mulk) airports hain.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 2, 'lecture', 4, $q$What does 'AVSEC' stand for?$q$, $q$["Aviation Security", "Airport Validity Security", "Action Security", "Aviation Section"]$q$::jsonb, 0, $q$AV = Aviation, SEC = Security. AVSEC stands for Aviation Security.$q$, $q$AVSEC ka matlab hai Aviation Security — hawai security ka nizam.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 2, 'lecture', 5, $q$Aviation Security is based on...$q$, $q$["Human security", "Technical security", "System security", "All of the above"]$q$::jsonb, 3, $q$Aviation Security is based on human, technical and system security - all three are used.$q$, $q$Aviation security teen cheezon par hai: human, technical aur system security.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 2, 'lecture', 6, $q$ASF has the authority to search a person's baggage, search any person, or arrest someone - with what authority?$q$, $q$["With a warrant", "Without a warrant", "With the consent of the DG", "With the consent of the Civil Aviation Authority"]$q$::jsonb, 1, $q$Every ASF personnel can search a person on doubt, without any warrant or permission; if illegal items are found, they can also arrest without a warrant.$q$, $q$Shak ki bina par ASF baghair warrant talashi aur giraftari kar sakti hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 2, 'lecture', 7, $q$The authority of ASF is the same as the police station in-charge (SHO) under...?$q$, $q$["The Police Act of 1881 (Act No. 5) and the CrPC (Act No. 5)", "The Pakistan Army Act 1952", "The ASF Act only", "The Customs Act 1969"]$q$::jsonb, 0, $q$The Police Act of 1881 (Act No. 5) and the Criminal Procedure Code (Act No. 5) give ASF personnel the same powers as an SHO.$q$, $q$ASF ko SHO jaisi powers Police Act 1881 aur CrPC (Act No. 5) se milti hain.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 2, 'lecture', 8, $q$ASF exercises its duty within...$q$, $q$["Aerodromes", "Terminal buildings", "Runways", "All of the above"]$q$::jsonb, 3, $q$Aerodromes (airfields), terminal buildings such as Jinnah International Karachi and Allama Iqbal Lahore, and runways are all ASF's responsibility, with posts and patrolling.$q$, $q$Aerodrome, terminal building aur runway — teeno jagah ASF ki duty hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 2, 'lecture', 9, $q$When was Jinnah International Airport attacked by terrorists?$q$, $q$["8 June 2014", "25 April 1987", "12 March 1988", "16 December 2014"]$q$::jsonb, 0, $q$Jinnah International Airport Karachi was attacked by terrorists on 8 June 2014.$q$, $q$Jinnah International Airport Karachi par hamla 8 June 2014 ko hua tha.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$asf$q$, 3, $q$Lecture 4 - MCQs Q31-Q40$q$, $q$Thursday, 10 December 2026$q$) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$asf$q$ AND idx = 3; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$ASF Act 1975 MCQs - Lecture 4 (Q31-Q40) with Explanations$q$, $q$7:55$q$, $q$KxXErMcC-c8$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$Only three persons, including the driver, are allowed in a vehicle entering the airport.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$VIP lanes at arrival pick-up are for officers of Grade 20 and above.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$Desi ghee and honey are not allowed in baggage - they are liquids and flammable.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 3, 'lecture', 0, $q$Who is the current Deputy Director of ASF?$q$, $q$["Brig (Retd) Salman Khaliq Qureshi", "Group Captain Muhammad Yahya Khan", "Maj Gen Shoaib Bin Akram", "None of these"]$q$::jsonb, 0, $q$Brig (Retd) Salman Khaliq Qureshi is the Deputy Director ASF, as stated in the lecture (November 2026).$q$, $q$Brig (Retd) Salman Khaliq Qureshi current Deputy Director ASF hain.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 3, 'lecture', 1, $q$Miscreants started firing at Jacobabad Airport. When did they attack Jacobabad Airport?$q$, $q$["25 April 1987", "12 March 1988", "8 June 2014", "5 May 1990"]$q$::jsonb, 0, $q$Jacobabad Airport was attacked on 25 April 1987.$q$, $q$Jacobabad Airport par hamla 25 April 1987 ko hua.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 3, 'lecture', 2, $q$On 12 March 1988, which Airbus was attacked by Afghan citizens cultivated by KHAD?$q$, $q$["PIA Airbus A300", "Airblue Airbus A320", "Shaheen Air Boeing 737", "SereneAir Airbus A330"]$q$::jsonb, 0, $q$A PIA (Pakistan International Airlines) Airbus A300 was attacked on 12 March 1988 by Afghan citizens cultivated by KHAD.$q$, $q$12 March 1988 ko PIA ke Airbus A300 par hamla hua tha.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 3, 'lecture', 3, $q$Why are there long queues of vehicles at airport entry check-points?$q$, $q$["Lack of staff", "Due to multiple flight operations", "Bad weather", "Road construction"]$q$::jsonb, 1, $q$Multiple flights arrive and depart at the same time, so many passengers and the people seeing them off or receiving them cause long queues.$q$, $q$Ek hi waqt mein kai flights aati jati hain, is liye entry par lambi queues lagti hain.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 3, 'lecture', 4, $q$Sometimes visitors are not allowed to enter the airport. Whose instructions are these?$q$, $q$["DG ASF instructions", "Government of Pakistan (GOP) instructions", "Civil Aviation instructions", "Airline instructions"]$q$::jsonb, 1, $q$ASF works on behalf of the Government of Pakistan, so these are the Government of Pakistan's instructions.$q$, $q$Visitors ko rokna Government of Pakistan ki instructions par hota hai — ASF GOP ki taraf se kaam karti hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 3, 'lecture', 5, $q$How many persons, including the driver, are allowed in a vehicle at the airport?$q$, $q$["Two", "Three", "Four", "Five"]$q$::jsonb, 1, $q$Per the ASF Act, three persons including the driver can enter the airport in a vehicle.$q$, $q$Gaari mein driver samait sirf teen afrad airport ke andar ja sakte hain.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 3, 'lecture', 6, $q$Officers allowed in arrival pick-up VIP lanes must be of grade...$q$, $q$["Grade 17", "Grade 18", "Grade 19", "Grade 20"]$q$::jsonb, 3, $q$Officers of Grade 20 are counted as VIPs, and their vehicles can use the VIP lanes.$q$, $q$VIP lane sirf Grade 20 ya us se upar ke officers ke liye hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 3, 'lecture', 7, $q$Why are we asked to show our tickets at departure entries?$q$, $q$["Departure is a restricted zone, passengers only", "To identify the right passenger", "Both of the above", "For revenue checking"]$q$::jsonb, 2, $q$The departure area is a restricted zone that only ticketed passengers can enter, and it must be identified whether the person entering is actually a passenger.$q$, $q$Departure restricted zone hai — sirf asal passenger andar ja sakta hai, is liye ticket check hota hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 3, 'lecture', 8, $q$Why are there long queues at departure counters?$q$, $q$["Many flight operations are going on, with many passengers inside", "More passengers are also arriving at the same time", "Both of the above", "Staff shortage"]$q$::jsonb, 2, $q$A number of flight operations are going on and more passengers keep arriving, which causes the rush at departure counters.$q$, $q$Kai flight operations aur musafiron ki aamad ki wajah se departure counters par rush hota hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 3, 'lecture', 9, $q$Why are desi ghee and honey not allowed in checked-in or hand-carry bags?$q$, $q$["They are too heavy", "They are liquids and they are flammable", "They are costly items", "They are food items"]$q$::jsonb, 1, $q$Desi ghee and honey are liquids that are flammable, and no flammable liquid is allowed on the plane.$q$, $q$Desi ghee aur shehed liquid hain aur aag pakad sakte hain — is liye jahaaz mein le jana mana hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$asf$q$, 4, $q$Lecture 5 - MCQs Q41-Q50$q$, $q$Friday, 11 December 2026$q$) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$asf$q$ AND idx = 4; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$ASF Act 1975 MCQs - Lecture 5 (Q41-Q50) with Explanations$q$, $q$9:31$q$, $q$E4v1-q-CBrc$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$No ASF personnel is allowed to be rude to any passenger or visitor.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$ICAO Annex 17 = aviation security; Annex 18 = dangerous goods. The Act was last amended in December 2012.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$Presidential assent: 13 December 1975; Gazette publication: 18 December 1975.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 4, 'lecture', 0, $q$Why is security personnel behaviour rude at the airport?$q$, $q$["No personnel is allowed to be rude to passengers, as per Government of Pakistan instructions", "Rudeness is allowed by the ASF Act", "There is no definition of rude behaviour", "All of the above are correct"]$q$::jsonb, 0, $q$No law permits any ASF personnel to be rude to anyone; the ASF Act does not allow rudeness to any passenger or visitor.$q$, $q$Kisi bhi ASF ahalkar ko passenger ya visitor se badtameezi ki ijazat nahi — qanoon is ki ijazat nahi deta.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 4, 'lecture', 1, $q$Why is the airport entry pass procedure lengthy?$q$, $q$["Rush of passengers", "Lack of staff", "A number of steps involved, for security purposes", "Government of Pakistan instructions"]$q$::jsonb, 2, $q$The real reason is that many steps are involved for security purposes - not rush, not lack of staff, and there are no such GOP instructions.$q$, $q$Entry pass ka procedure lamba is liye hai ke security ke kai steps hote hain.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 4, 'lecture', 2, $q$Why does airport security staff carry weapons at airport buildings or installations?$q$, $q$["For duty security", "For unforeseen situations", "For the security of passengers", "All of these"]$q$::jsonb, 3, $q$ASF has to secure the airport's assets and all the people present there, so weapons are carried for duty security, unforeseen situations and passenger security.$q$, $q$Duty security, ghair mutawaqqa surat-e-haal aur passengers ki hifazat — teeno ke liye asleha rakha jata hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 4, 'lecture', 3, $q$Why are body searches carried out even after removal of metallic things, belts and shoes?$q$, $q$["To check the passenger again", "To detect non-metallic contraband", "On the DG's orders", "For practice"]$q$::jsonb, 1, $q$Body searches look for non-metallic contraband - items that are not authorised to be carried onto an aircraft.$q$, $q$Metal cheezein nikalne ke baad bhi talashi is liye hoti hai ke non-metallic mamnooa cheezein pakri ja saken.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 4, 'lecture', 4, $q$Why is luggage opened manually after proper scanning?$q$, $q$["For re-checking", "There is a threat", "Luggage was not cleared by the X-ray scan", "The passenger requested it"]$q$::jsonb, 2, $q$When the X-ray scan could not clear the luggage properly, it is checked manually.$q$, $q$Jab X-ray scan se samaan clear na ho to usay haath se khol kar check kiya jata hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 4, 'lecture', 5, $q$Why are passengers refused certain articles at the checkpoint?$q$, $q$["To remove dangerous goods", "To collect airport tax", "To reduce baggage weight", "For airline revenue"]$q$::jsonb, 0, $q$Passengers are stopped from carrying certain items in order to remove dangerous goods.$q$, $q$Kuch cheezein is liye roki jati hain taake dangerous goods jahaaz tak na pahunchen.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 4, 'lecture', 6, $q$Annex 18 of ICAO deals with...$q$, $q$["Costly items", "Dangerous goods", "Custom-free goods", "All of the above"]$q$::jsonb, 1, $q$ICAO is the International Civil Aviation Organization. Annex 17 deals with aviation security; Annex 18 deals with the safe transport of dangerous goods by air.$q$, $q$ICAO Annex 17 = aviation security, Annex 18 = dangerous goods ki safe transport.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 4, 'lecture', 7, $q$Why are duct tape and packing tape not allowed in hand baggage?$q$, $q$["It can be used for an unlawful act", "It is a security concern", "It is a precaution for the safety of the passenger and the aircraft", "All of the above"]$q$::jsonb, 3, $q$Duct and packing tape can be used for an unlawful act; as a security concern and a precaution, it is not allowed in hand carry.$q$, $q$Duct tape ghair qanooni kaam mein istemal ho sakti hai — security ki wajah se hand baggage mein mana hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 4, 'lecture', 8, $q$When was the ASF Act 1975 last amended?$q$, $q$["December 2010", "December 2012", "December 2015", "December 2020"]$q$::jsonb, 1, $q$The ASF Act 1975 was last amended in December 2012.$q$, $q$ASF Act 1975 mein aakhri tarmeem December 2012 mein hui.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 4, 'lecture', 9, $q$When did the ASF Act 1975 receive the assent of the President?$q$, $q$["13 December 1975", "18 December 1975", "25 December 1975", "1 January 1976"]$q$::jsonb, 0, $q$The President of Pakistan signed (gave assent to) the Act on 13 December 1975. It was then published in the Official Gazette on 18 December 1975.$q$, $q$President ne Act par 13 December 1975 ko dastakhat (assent) kiye.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$asf$q$, 5, $q$Lecture 6 - MCQs Q51-Q70$q$, $q$Saturday, 12 December 2026$q$) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$asf$q$ AND idx = 5; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$ASF Act 1975 MCQs - Lecture 6 (Q51-Q70) with Explanations$q$, $q$14:46$q$, $q$0HevMBHiz1U$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$The ASF Act 1975 has 3 chapters, 2 schedules and 22 sections.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$Section 5(1): the administration of ASF is the responsibility of the DG ASF.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$Section 6 gives the power of search; arrest without warrant is Section 6(1)(g).$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 0, $q$The ASF Act 1975 was published in the Official Gazette of Pakistan on which date?$q$, $q$["13 December 1975", "18 December 1975", "25 December 1975", "1 January 1976"]$q$::jsonb, 1, $q$The President gave assent on 13 December 1975; after that, the Act was published in the Official Gazette of Pakistan on 18 December 1975.$q$, $q$Assent 13 December ko mili, Gazette mein Act 18 December 1975 ko publish hua.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 1, $q$How many chapters does the ASF Act 1975 consist of?$q$, $q$["Two", "Three", "Four", "Five"]$q$::jsonb, 1, $q$The Act has three chapters: Chapter 1 - Preliminary Provisions; Chapter 2 - Constitution and Administration of ASF; Chapter 3 - Miscellaneous Provisions. It also has two schedules.$q$, $q$Act ke teen chapters hain: Preliminary, Constitution &amp; Administration, aur Miscellaneous.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 2, $q$How many schedules does the ASF Act 1975 consist of?$q$, $q$["One", "Two", "Three", "Four"]$q$::jsonb, 1, $q$The ASF Act 1975 has two schedules.$q$, $q$ASF Act ke saath do schedules hain.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 3, $q$The ASF Act 1975 consists of how many sections?$q$, $q$["18 sections", "20 sections", "22 sections", "25 sections"]$q$::jsonb, 2, $q$The ASF Act 1975 consists of 22 sections.$q$, $q$Poore Act mein kul 22 sections hain.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 4, $q$The First Schedule of the ASF Act 1975 deals with what?$q$, $q$["Certificate of appointment", "The form of affirmation", "Rules of the force", "List of airports"]$q$::jsonb, 1, $q$The First Schedule deals with the form of affirmation. The Second Schedule deals with the certificate of appointment as an ASF officer or member.$q$, $q$First Schedule mein affirmation (halaf) ka form hai; Second Schedule mein appointment certificate hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 5, $q$How many sections does Chapter One of the ASF Act consist of?$q$, $q$["Two", "Three", "Four", "Five"]$q$::jsonb, 0, $q$Chapter One (Preliminary Provisions) of the ASF Act consists of two sections.$q$, $q$Chapter One (Preliminary) mein sirf do sections hain.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 6, $q$Section One of the ASF Act 1975 is further categorised into how many subsections?$q$, $q$["Two", "Three", "Four", "Six"]$q$::jsonb, 2, $q$Section One of the ASF Act 1975 has four subsections.$q$, $q$Section One ko mazeed chaar subsections mein taqseem kiya gaya hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 7, $q$According to the ASF Act 1975, it extends to...$q$, $q$["All aerodromes and airports, and all other Civil Aviation stations, centres and offices in Pakistan", "Only international airports", "Only Karachi airport", "Only the federal capital"]$q$::jsonb, 0, $q$The Act extends to all aerodromes and airports, and all other Civil Aviation stations, centres and offices in Pakistan.$q$, $q$Act ka itlaq Pakistan ke tamam aerodromes, airports aur Civil Aviation stations par hota hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 8, $q$The ASF Act 1975 shall apply to...$q$, $q$["Only the officers of the force", "Only the members of the force", "All members and officers of the force, wherever they may be", "Only the Director General"]$q$::jsonb, 2, $q$The Act applies to all members and officers of the Airport Security Force, wherever they may be, and they must act accordingly.$q$, $q$Act har ASF member aur officer par lagu hota hai, wo jahan bhi ho.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 9, $q$According to the ASF Act 1975, what does 'rules' mean?$q$, $q$["Rules made under the Act", "Rules of the Civil Aviation Authority", "Rules of the Pakistan Army", "International aviation rules"]$q$::jsonb, 0, $q$'Rules' means the rules made under the ASF Act 1975.$q$, $q$Act mein 'rules' se murad wohi rules hain jo isi Act ke tehet banaye gaye hon.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 10, $q$According to the ASF Act, the purposes of civil aviation include purposes connected with aviation, EXCEPT...$q$, $q$["Passenger aviation", "Cargo aviation", "Defence by air", "Airport operations"]$q$::jsonb, 2, $q$Civil aviation has nothing to do with defence by air; it covers everything else connected with aviation.$q$, $q$Civil aviation mein passenger aur cargo sab aata hai — lekin 'defence by air' is mein shamil nahi.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 11, $q$According to the ASF Act 1975, 'DG' (Director General) means...$q$, $q$["Director of Guards", "The commander in charge of the force", "Deputy Governor", "Director General of Civil Aviation"]$q$::jsonb, 1, $q$The person in charge of the force - the commander in charge - is called the DG.$q$, $q$DG se murad force ka commander in charge hai — poori force ka sarbarah.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 12, $q$According to the ASF Act 1975, 'force' means...$q$, $q$["Pakistan Army", "Airport Security Force", "Police Force", "Civil Aviation Force"]$q$::jsonb, 1, $q$In the ASF Act 1975, 'force' means the Airport Security Force.$q$, $q$Act mein jab 'force' likha ho to us se murad Airport Security Force hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 13, $q$According to the ASF Act 1975, 'airside' means...$q$, $q$["The city side of the airport", "The area where aircraft move, whether flying or moving on the ground", "The airport parking area", "The terminal shopping area"]$q$::jsonb, 1, $q$Wherever airplanes or any flying machines move is called airside; entry there is restricted for those not on duty.$q$, $q$Airside wo ilaqa hai jahan jahaaz harkat karte hain — wahan baghair duty koi nahi ja sakta.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 14, $q$Chapter II of the ASF Act 1975 deals with...$q$, $q$["The power to constitute the force", "The constitution of the force", "The administration of the force", "All of the above"]$q$::jsonb, 3, $q$Chapter II deals with the power to constitute the force, the constitution of the force and the administration of the force.$q$, $q$Chapter II force ke qaim karne, us ki constitution aur administration — teeno se mutaliq hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 15, $q$What is the primary purpose of the ASF Act 1975?$q$, $q$["To run the airports of Pakistan", "To establish the Airport Security Force", "To collect airport tax", "To train pilots"]$q$::jsonb, 1, $q$Whenever a force is formed, a law is created for it first. The primary purpose of the Act was to establish the ASF and ensure airport security.$q$, $q$Act ka bunyadi maqsad ASF ko qaim karna aur airport security ko qanooni bunyad dena tha.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 16, $q$Under the ASF Act 1975, which authority is authorised to create rules for the operation of ASF?$q$, $q$["The Director General ASF", "The Federal Government of Pakistan", "The Civil Aviation Authority", "The Provincial Government"]$q$::jsonb, 1, $q$The Federal Government of Pakistan decides how ASF will operate and makes its rules.$q$, $q$ASF ke operation ke rules banane ka ikhtiyar Federal Government ke paas hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 17, $q$Under Section 5(1) of the ASF Act 1975, who is responsible for the administration of ASF?$q$, $q$["Director General of the ASF", "Ministry of Defence", "Civil Aviation Authority", "Prime Minister"]$q$::jsonb, 0, $q$Section 5(1) makes the DG ASF responsible for the administration of the force. Under Section 5(2), the functions of ASF are carried out under the supervision of the Federal Government.$q$, $q$Section 5(1) ke tehet ASF ki administration ki zimmedari DG ASF par hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 18, $q$Under which section of the ASF Act 1975 does an ASF official get the authority to search baggage, cargo or a person's body at the airport?$q$, $q$["Section 5", "Section 6", "Section 8", "Section 11"]$q$::jsonb, 1, $q$Section 6 authorises an ASF official to search any person's baggage or body within the vicinity of the airport. The power to arrest without a warrant is given in Section 6(1)(g).$q$, $q$Section 6 talashi ka ikhtiyar deta hai; baghair warrant giraftari Section 6(1)(g) mein hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 5, 'lecture', 19, $q$Under Section 7(1) of the ASF Act 1975, who appoints the Directors, Deputy Directors, Assistant Directors and Deputy Assistant Directors of ASF?$q$, $q$["The Director General ASF", "The Civil Aviation Authority", "The Federal Government of Pakistan", "The Ministry of Aviation"]$q$::jsonb, 2, $q$Under Section 7(1), the Directors, Deputy Directors, Assistant Directors and Deputy Assistant Directors of ASF are appointed by the Federal Government of Pakistan.$q$, $q$Directors aur Deputy Directors ki taqarruri Section 7(1) ke tehet Federal Government karti hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$asf$q$, 6, $q$Lecture 7 - MCQs Q71-Q80$q$, $q$Monday, 14 December 2026$q$) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$asf$q$ AND idx = 6; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$ASF Act 1975 MCQs - Lecture 7 (Q71-Q80) with Explanations$q$, $q$14:15$q$, $q$itD8pwWuD4A$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$Obstructing an ASF officer: imprisonment up to one year, and a fine can also be imposed.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$Section 8 = indemnity; Section 9 = delegation of powers by the Federal Government.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$Failing to pay the airport parking fee is NOT an offence under the ASF Act.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 6, 'lecture', 0, $q$According to the ASF Act 1975, what is the maximum penalty for obstructing an ASF officer in the execution of duty?$q$, $q$["Only a fine", "Imprisonment up to three months", "Imprisonment up to one year, and a fine can also be imposed", "Death penalty"]$q$::jsonb, 2, $q$If a person obstructs an ASF official performing duty within ASF premises, the punishment is imprisonment up to one year, and a fine can also be imposed.$q$, $q$ASF officer ko duty se rokne ki saza ek saal tak qaid hai, jurmana bhi ho sakta hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 6, 'lecture', 1, $q$According to the ASF Act 1975, what is the duty of an ASF official? (Choose the closest answer.)$q$, $q$["Protecting aircraft in flight only", "Ensuring the safety of airport staff", "Enforcing airport parking rules", "Monitoring passenger comfort"]$q$::jsonb, 1, $q$This is the closest answer among the options: ASF's duty is the security of every person, every piece of equipment, every aircraft and the boundary inside the airport.$q$, $q$ASF ki duty airport ke andar har shakhs, har cheez aur boundary ki hifazat hai — airport staff ki safety wala option sab se qareeb hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 6, 'lecture', 2, $q$The ASF Act 1975 grants ASF officers special powers. What is the special power under Section 8 of the ASF Act 1975?$q$, $q$["Indemnity", "Search ticket", "Charge fees for airport services", "Power line schedule"]$q$::jsonb, 0, $q$Section 8 gives indemnity - protection for acts done in good faith. Remember: Section 6 = powers and duties, Section 7 = liability, Section 8 = indemnity, Section 9 = delegation of powers by the Federal Government.$q$, $q$Section 8 indemnity hai — nek niyyati se kiye gaye kaam par legal protection. Yaad rakho: 6 = powers, 8 = indemnity, 9 = delegation.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 6, 'lecture', 3, $q$According to the ASF Act 1975, what is ASF's responsibility regarding the security of airside areas?$q$, $q$["To keep airside areas open for everyone", "To ensure airside areas are secure and free from unauthorised access", "To park aircraft in airside areas", "To sell tickets for airside areas"]$q$::jsonb, 1, $q$The airport and its airside area must be secure from any unauthorised access - this is ASF's duty under the 1975 Act.$q$, $q$Airside ko secure rakhna aur ghair-mutaliq logon ko rokna ASF ki zimmedari hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 6, 'lecture', 4, $q$Who is responsible under the ASF Act for the operational procedures of ASF?$q$, $q$["The DG ASF (Director General)", "The Federal Government", "The Civil Aviation Authority", "The Station Commander"]$q$::jsonb, 0, $q$The DG ASF plans and runs the operations. Note: Section 11 deals with rules; Section 12 deals with regulations.$q$, $q$Operations ki planning aur chalana DG ASF ki zimmedari hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 6, 'lecture', 5, $q$Under the ASF Act 1975, which of the following is NOT an offence?$q$, $q$["Unauthorised entry into a restricted area", "Disrupting an ASF officer during a search", "Carrying prohibited items onto an aircraft", "Failing to pay the airport parking fee"]$q$::jsonb, 3, $q$Unauthorised entry, disrupting a search and carrying prohibited items are all offences. The parking fee is handled by separate contractors - the ASF Act has no instructions about it.$q$, $q$Parking fee na dena ASF Act ke tehet jurm nahi — ye contractors ka maamla hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 6, 'lecture', 6, $q$Under the ASF Act, what confinement can be awarded to an ASF officer/member as a departmental punishment for negligence or breach of discipline?$q$, $q$["Up to one month", "Up to three months", "Up to six months", "Up to one year"]$q$::jsonb, 2, $q$If an ASF official is negligent in duty or breaks discipline, they can be confined (imprisoned) for up to six months.$q$, $q$Ghaflat ya discipline ki khilaf warzi par ASF member ko 6 maah tak confinement ho sakti hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 6, 'lecture', 7, $q$Which of the following is NOT a duty of the ASF according to its Act?$q$, $q$["Conducting surveillance of airport activities", "Interrogating passengers", "Protecting aircraft on the ground", "Assisting airlines with check-in procedures"]$q$::jsonb, 3, $q$Surveillance, interrogation and protecting aircraft on the ground are ASF duties. Assisting airlines with check-in procedures is not ASF's duty.$q$, $q$Airlines ke check-in mein madad karna ASF ki duty nahi hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 6, 'lecture', 8, $q$The ASF Act 1975 provides a legal framework for which of the following?$q$, $q$["Passenger security screening at the airport", "Civil aviation operations", "Immigration and customs procedures", "Managing airport revenue"]$q$::jsonb, 0, $q$The Act provides the legal framework for passenger security screening. Immigration, customs and airport revenue are not ASF's duties.$q$, $q$Act passenger security screening ka qanooni framework deta hai — immigration, customs aur revenue ASF ka kaam nahi.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 6, 'lecture', 9, $q$Under the ASF Act 1975, which of the following are ASF officers authorised to use while performing their duties?$q$, $q$["Drones", "Tasers", "Explosives", "Firearms"]$q$::jsonb, 3, $q$ASF officers are authorised to use firearms while performing their duties.$q$, $q$Duty ke dauran ASF officers ko firearms (asleha) istemal karne ki ijazat hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$asf$q$, 7, $q$Lecture 8 - MCQs Q81-Q90$q$, $q$Tuesday, 15 December 2026$q$) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$asf$q$ AND idx = 7; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$ASF Act 1975 MCQs - Lecture 8 (Q81-Q90) with Explanations$q$, $q$9:47$q$, $q$F3E3SuedzoU$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$Chapter 2 covers the constitution, maintenance and administration of ASF.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$The Federal Government appoints the DG under Section 4, and defines the numbers and ranks of the force.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$The rule-making power under Section 11 cannot be delegated to the DG.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 7, 'lecture', 0, $q$Who constitutes, maintains and regulates the Airport Security Force - which chapter of the ASF Act 1975 covers this?$q$, $q$["Chapter 1", "Chapter 2", "Chapter 3", "The First Schedule"]$q$::jsonb, 1, $q$Chapter 2 covers how ASF is constituted and set up, its organisational structure, how its functions operate, and its administrative arrangements and hierarchy.$q$, $q$Chapter 2 ASF ke qaim hone, us ki saakht aur administration ko cover karta hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 7, 'lecture', 1, $q$According to the ASF Act 1975, who has the power to appoint the Director General of ASF?$q$, $q$["The Federal Government, under Section 4", "The DG himself", "The Civil Aviation Authority, under Section 6", "The Prime Minister, under Section 11"]$q$::jsonb, 0, $q$ASF is an institution of the Federal Government, so the Federal Government appoints its head, the DG, under Section 4 of the Act.$q$, $q$DG ki taqarruri Section 4 ke tehet Federal Government karti hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 7, 'lecture', 2, $q$Under Section 9, the Federal Government may delegate its powers to the Director General - EXCEPT the power given in which section?$q$, $q$["Section 4", "Section 6", "Section 11 - the power to make rules", "Section 12"]$q$::jsonb, 2, $q$Delegation of powers is covered by Section 9, but the power to make rules under Section 11 cannot be delegated - rules are made by the Federal Government only.$q$, $q$Section 9 se powers delegate ho sakte hain — lekin Section 11 ka rule-making power delegate nahi ho sakta.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 7, 'lecture', 3, $q$According to Section 6 of the Act, which of the following matches the legal mandate of ASF regarding cargo and mail?$q$, $q$["Ensuring security scanning and preventing sabotage or hijacking attempts", "Delivering mail to passengers", "Selling cargo space to airlines", "Checking passenger tickets"]$q$::jsonb, 0, $q$All cargo and mail being transported are scanned by ASF under Section 6(1), to prevent sabotage (an attack using material placed inside) and hijacking.$q$, $q$Section 6(1) ke tehet cargo aur mail ki scanning hoti hai taake sabotage ya hijacking na ho.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 7, 'lecture', 4, $q$Who is legally responsible under the ASF Act 1975 for defining the numbers and ranks of officers in the force structure?$q$, $q$["The Director General ASF", "The Federal Government, under Section 4", "The Civil Aviation Authority", "The airlines"]$q$::jsonb, 1, $q$How many officers and members will serve in the force is defined by the Federal Government; recruitment follows the rules given by the Federal Government (Section 4).$q$, $q$Force mein kitne officers/members honge aur un ke ranks — ye Section 4 ke tehet Federal Government tay karti hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 7, 'lecture', 5, $q$Under Section 7 of the ASF Act, if an officer or member is found guilty of cowardice or desertion, what is the departmental penalty?$q$, $q$["A fine only", "Close arrest / confinement for six months - Section 7(3)", "Dismissal only", "Imprisonment for one year"]$q$::jsonb, 1, $q$Cowardice means getting scared on duty or running away. The departmental penalty under Section 7(3) is close arrest or confinement for six months.$q$, $q$Duty se darna ya bhagna (cowardice/desertion) par Section 7(3) mein 6 maah close arrest ki saza hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 7, 'lecture', 6, $q$Under which section can an ASF officer search a person, without a warrant, where there is a threat to aviation safety?$q$, $q$["Section 5", "Section 6", "Section 9", "Section 12"]$q$::jsonb, 1, $q$The power to search and arrest without a warrant is in Section 6 (arrest without warrant: Section 6(1)(g)). The search itself is conducted following the Code of Criminal Procedure, 1898.$q$, $q$Baghair warrant talashi aur giraftari ka ikhtiyar Section 6 mein hai — giraftari Section 6(1)(g).$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 7, 'lecture', 7, $q$If an ASF officer arrests someone, what must they do with the arrested person immediately?$q$, $q$["Release them after a warning", "Hand them over to the officer in charge of the police station, along with a formal report", "Keep them in ASF custody for one week", "Hand them over to the airline"]$q$::jsonb, 1, $q$After arresting a person, the ASF officer hands them over to the officer in charge of the nearest police station, along with a formal report.$q$, $q$Giraftari ke baad shakhs ko foran qareebi police station ke in-charge ke hawale karna hota hai, report ke saath.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 7, 'lecture', 8, $q$If an ASF member deserts the force or tries to run away from official security duty, how will ASF catch them?$q$, $q$["ASF will catch them alone", "With the help of civil authorities and the local police", "Only through the Pakistan Army", "Through the passengers"]$q$::jsonb, 1, $q$ASF catches a deserter with the help of civil authorities and the local police; the nearest police station helps catch them and bring them back.$q$, $q$Bhagora member ko pakadne mein civil authorities aur local police ASF ki madad karte hain.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 7, 'lecture', 9, $q$Which section of the Act provides indemnity to an ASF member? What does indemnity mean?$q$, $q$["Section 6", "Section 7", "Section 8", "Section 9"]$q$::jsonb, 2, $q$Indemnity is provided by Section 8. It means: you acted in good faith, with good intentions, and used force only when necessary - so you cannot be punished or tried for that act.$q$, $q$Indemnity Section 8 mein hai — nek niyyati se, zarurat par istemal ki gayi taqat par saza nahi hoti.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$asf$q$, 8, $q$Lecture 9 - MCQs Q91-Q100$q$, $q$Wednesday, 16 December 2026$q$) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$asf$q$ AND idx = 8; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$ASF Act 1975 MCQs - Lecture 9 (Q91-Q100) with Explanations$q$, $q$9:17$q$, $q$JmjceVDTaGU$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$Section 11: the Federal Government makes rules. Section 12: the DG frames regulations, with written approval of the Federal Government.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$'Cargo' = property transported on an aircraft, unaccompanied; 'mail' = postal articles of a postal authority.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$An ASF official sentenced to more than 90 days is automatically dismissed from service.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 8, 'lecture', 0, $q$Under which section of the ASF Act 1975 does the Federal Government make rules by notification in the Official Gazette?$q$, $q$["Section 9", "Section 10", "Section 11", "Section 12"]$q$::jsonb, 2, $q$Under Section 11, the Federal Government makes rules for ASF by notification in the Official Gazette. Section 12 is about regulations framed by the DG.$q$, $q$Section 11 ke tehet Federal Government Gazette notification se rules banati hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 8, 'lecture', 1, $q$According to Section 12 of the ASF Act 1975, the Director General may frame regulations for the force provided with...$q$, $q$["Written approval of the Federal Government", "Approval of the Civil Aviation Authority", "Approval of the airlines", "No approval at all"]$q$::jsonb, 0, $q$The DG frames regulations (for example uniform style, daily drills, shift timings) under Section 12, but only with the written approval of the Federal Government. The DG cannot make rules - rules are the Federal Government's power.$q$, $q$DG Section 12 mein regulations bana sakta hai — lekin Federal Government ki written approval lazmi hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 8, 'lecture', 2, $q$What is the legal definition of 'cargo' according to the ASF Act?$q$, $q$["Luggage carried by a passenger", "Mail items", "Any property that is being transported on an aircraft (unaccompanied)", "Fuel of the aircraft"]$q$::jsonb, 2, $q$Cargo means property being transported on an aircraft unaccompanied. Luggage the passenger carries is not cargo, and mail is not cargo. It is defined under Section 2 of the Act.$q$, $q$Cargo wo property hai jo jahaaz par baghair saathi (unaccompanied) bheji jaye — passenger ka luggage cargo nahi.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 8, 'lecture', 3, $q$If any ASF official is convicted of a crime by a court and sentenced to more than 90 days, what is the administrative outcome?$q$, $q$["A fine", "A warning", "They will be automatically dismissed from service", "They will be transferred"]$q$::jsonb, 2, $q$An ASF official sentenced by a court to more than 90 days is automatically dismissed and removed from the job.$q$, $q$Court se 90 din se zyada saza milne par ASF official khud-ba-khud naukri se dismiss ho jata hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 8, 'lecture', 4, $q$Who has the authority to designate any area within an airport as a restricted area?$q$, $q$["The airline manager", "The Federal Government and the Director General of ASF", "The passengers", "The local police only"]$q$::jsonb, 1, $q$The Federal Government and the DG ASF can designate an area of the airport as a restricted area, where entry is controlled. Section 6 deals with this.$q$, $q$Kisi ilaqe ko restricted area qarar dene ka ikhtiyar Federal Government aur DG ASF ke paas hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 8, 'lecture', 5, $q$What is the definition of the term 'mail' according to the ASF Act 1975?$q$, $q$["Email messages", "Postal articles/items being sent by a postal authority", "Cargo parcels", "Letters carried by passengers"]$q$::jsonb, 1, $q$'Mail' means postal items or articles tendered by postal authorities.$q$, $q$Mail se murad postal authority ke zariye bheji gayi dak (postal articles) hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 8, 'lecture', 6, $q$When can an ASF official use arms and ammunition, and on whose authority?$q$, $q$["On the SHO's authority", "The DG ASF authorises them; they act under the procedures laid down by the DG", "On the airline captain's authority", "On the CAA director's authority"]$q$::jsonb, 1, $q$In an emergency at the airport, the DG ASF authorises the use of arms and ammunition, and how they are to be used is defined by the DG.$q$, $q$Emergency mein asleha istemal ki ijazat DG ASF deta hai aur tareeqa bhi wohi tay karta hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 8, 'lecture', 7, $q$Under the provisions of the Act, which of the following is considered an act of unlawful interference?$q$, $q$["A passenger arriving late", "Attempting to introduce a weapon or explosive into an aircraft or facility", "Lost baggage", "Overbooking of a flight"]$q$::jsonb, 1, $q$Bringing a weapon or an explosive into an aircraft or facility is unlawful interference, and ASF is mandated to stop it at all costs.$q$, $q$Jahaaz ya facility mein hathiyar ya dhamaka khez cheez le jane ki koshish unlawful interference hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
  INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, tid, 8, 'lecture', 8, $q$If a civilian bypasses the security gates and reaches the airport apron (where aircraft are parked) without an official security pass, under which section are ASF officers empowered to stop and arrest them?$q$, $q$["Section 6(1)(g) - arrest without warrant", "Section 9", "Section 11", "Section 12"]$q$::jsonb, 0, $q$The power to search and arrest without a warrant is given in Section 6 - arrest without a warrant is Section 6(1)(g) of the ASF Act 1975.$q$, $q$Apron tak baghair pass pahunchnay walay ko Section 6(1)(g) ke tehet baghair warrant giraftar kiya ja sakta hai.$q$) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
END $$;
DO $$
DECLARE tid uuid;
BEGIN
  INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ($q$asf$q$, 9, $q$100 MCQs - Full Video (Q1-Q100)$q$, $q$Thursday, 17 December 2026$q$) ON CONFLICT (subject_id, idx) DO NOTHING RETURNING id INTO tid;
  IF tid IS NULL THEN SELECT id INTO tid FROM topics WHERE subject_id = $q$asf$q$ AND idx = 9; END IF;
  INSERT INTO lectures (topic_id, idx, title, duration, youtube_id) VALUES (tid, 0, $q$ASF Act 1975 - Complete 100 MCQs with Explanations (Full Video)$q$, $q$1:34:39$q$, $q$pHuQXA54tag$q$) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 0, $q$This is the full compilation of Lectures 1-9 - all 100 MCQs in one video.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 1, $q$Watch it on Thursday 17 December as a complete revision of the ASF Act.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
  INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (tid, 2, $q$After this video: full revision on Friday 18 and Saturday 19 December, then Mock Test 2 on Sunday 20 December.$q$, NULL) ON CONFLICT (topic_id, idx) DO NOTHING;
END $$;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, NULL, -1, 'weekly', 0, $q$ASF stands for?$q$, $q$["Airport Security Force", "Airports Security Force", "Aviation Security Force", "Air Safety Force"]$q$::jsonb, 0, $q$A = Airport, S = Security, F = Force. ASF stands for Airport Security Force.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, NULL, -1, 'weekly', 1, $q$ASF was established in 1976 under which Act?$q$, $q$["Act No. LXXVII of 1975", "Act No. V of 1881", "Act No. X of 1983", "Act No. XII of 2013"]$q$::jsonb, 0, $q$LXXVII = 77 (L=50, X=10, X=10, V=5, II=2). ASF was established under Act No. LXXVII of 1975.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, NULL, -1, 'weekly', 2, $q$When did the ASF Act 1975 receive the assent of the President?$q$, $q$["13 December 1975", "18 December 1975", "25 December 1975", "1 January 1976"]$q$::jsonb, 0, $q$The President of Pakistan signed (gave assent to) the Act on 13 December 1975. It was then published in the Official Gazette on 18 December 1975.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, NULL, -1, 'weekly', 3, $q$The ASF Act 1975 was published in the Official Gazette of Pakistan on which date?$q$, $q$["13 December 1975", "18 December 1975", "25 December 1975", "1 January 1976"]$q$::jsonb, 1, $q$The President gave assent on 13 December 1975; after that, the Act was published in the Official Gazette of Pakistan on 18 December 1975.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, NULL, -1, 'weekly', 4, $q$The ASF Act 1975 consists of how many sections?$q$, $q$["18 sections", "20 sections", "22 sections", "25 sections"]$q$::jsonb, 2, $q$The ASF Act 1975 consists of 22 sections.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, NULL, -1, 'weekly', 5, $q$How many chapters does the ASF Act 1975 consist of?$q$, $q$["Two", "Three", "Four", "Five"]$q$::jsonb, 1, $q$The Act has three chapters: Chapter 1 - Preliminary Provisions; Chapter 2 - Constitution and Administration of ASF; Chapter 3 - Miscellaneous Provisions. It also has two schedules.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, NULL, -1, 'weekly', 6, $q$Under Section 5(1) of the ASF Act 1975, who is responsible for the administration of ASF?$q$, $q$["Director General of the ASF", "Ministry of Defence", "Civil Aviation Authority", "Prime Minister"]$q$::jsonb, 0, $q$Section 5(1) makes the DG ASF responsible for the administration of the force. Under Section 5(2), the functions of ASF are carried out under the supervision of the Federal Government.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, NULL, -1, 'weekly', 7, $q$Under which section of the ASF Act 1975 does an ASF official get the authority to search baggage, cargo or a person's body at the airport?$q$, $q$["Section 5", "Section 6", "Section 8", "Section 11"]$q$::jsonb, 1, $q$Section 6 authorises an ASF official to search any person's baggage or body within the vicinity of the airport. The power to arrest without a warrant is given in Section 6(1)(g).$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, NULL, -1, 'weekly', 8, $q$The ASF Act 1975 grants ASF officers special powers. What is the special power under Section 8 of the ASF Act 1975?$q$, $q$["Indemnity", "Search ticket", "Charge fees for airport services", "Power line schedule"]$q$::jsonb, 0, $q$Section 8 gives indemnity - protection for acts done in good faith. Remember: Section 6 = powers and duties, Section 7 = liability, Section 8 = indemnity, Section 9 = delegation of powers by the Federal Government.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ($q$asf$q$, NULL, -1, 'weekly', 9, $q$According to Section 12 of the ASF Act 1975, the Director General may frame regulations for the force provided with...$q$, $q$["Written approval of the Federal Government", "Approval of the Civil Aviation Authority", "Approval of the airlines", "No approval at all"]$q$::jsonb, 0, $q$The DG frames regulations (for example uniform style, daily drills, shift timings) under Section 12, but only with the written approval of the Federal Government. The DG cannot make rules - rules are the Federal Government's power.$q$, NULL) ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;

-- Schedule weeks (after subjects exist) --
INSERT INTO schedule_weeks (week, dates, subject_id, days, sunday, sort) VALUES ($q$Week 3$q$, $q$21 – 27 Dec 2026$q$, $q$english$q$, $q$[["Mon", "21 Dec"], ["Tue", "22 Dec"], ["Wed", "23 Dec"], ["Thu", "24 Dec"], ["Fri", "25 Dec"], ["Sat", "26 Dec"]]$q$::jsonb, $q$Sun 27 Dec$q$, 0) ON CONFLICT (week) DO NOTHING;
INSERT INTO schedule_weeks (week, dates, subject_id, days, sunday, sort) VALUES ($q$Week 4$q$, $q$28 Dec 2026 – 3 Jan 2027$q$, $q$maths$q$, $q$[["Mon", "28 Dec"], ["Tue", "29 Dec"], ["Wed", "30 Dec"], ["Thu", "31 Dec"], ["Fri", "1 Jan"], ["Sat", "2 Jan"]]$q$::jsonb, $q$Sun 3 Jan$q$, 1) ON CONFLICT (week) DO NOTHING;
INSERT INTO schedule_weeks (week, dates, subject_id, days, sunday, sort) VALUES ($q$Week 5$q$, $q$4 – 10 Jan 2027$q$, $q$gk$q$, $q$[["Mon", "4 Jan"], ["Tue", "5 Jan"], ["Wed", "6 Jan"], ["Thu", "7 Jan"], ["Fri", "8 Jan"], ["Sat", "9 Jan"]]$q$::jsonb, $q$Sun 10 Jan$q$, 2) ON CONFLICT (week) DO NOTHING;
INSERT INTO schedule_weeks (week, dates, subject_id, days, sunday, sort) VALUES ($q$Week 6$q$, $q$11 – 17 Jan 2027$q$, $q$islamiat$q$, $q$[["Mon", "11 Jan"], ["Tue", "12 Jan"], ["Wed", "13 Jan"], ["Thu", "14 Jan"], ["Fri", "15 Jan"], ["Sat", "16 Jan"]]$q$::jsonb, $q$Sun 17 Jan$q$, 3) ON CONFLICT (week) DO NOTHING;

-- NOTE: the admin account is created by the backend on first start from the
-- ADMIN_USER / ADMIN_PASS environment variables (bcrypt-hashed). It is
-- intentionally NOT seeded here in plain SQL.
-- Default admin username is "admin" — change ADMIN_USER / ADMIN_PASS in
-- Render before the first deploy.

-- ============================================================
-- Community Chat (v1, 3 Dec 2026) — same tables as
-- supabase/chat_migration.sql (run that file on the LIVE database;
-- this section keeps a fresh schema.sql setup complete).
-- ============================================================
CREATE TABLE IF NOT EXISTS chat_messages (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id  uuid REFERENCES students(id) ON DELETE SET NULL,
  sender_type text NOT NULL DEFAULT 'student' CHECK (sender_type IN ('student','admin','bot')),
  display_id  text NOT NULL,
  body        text NOT NULL DEFAULT '',
  kind        text NOT NULL DEFAULT 'text' CHECK (kind IN ('text','photo','voice','sticker')),
  media_data  text,
  reply_to_id uuid REFERENCES chat_messages(id) ON DELETE SET NULL,
  created_at  timestamptz NOT NULL DEFAULT now(),
  edited_at   timestamptz,
  deleted_at  timestamptz
);
CREATE INDEX IF NOT EXISTS idx_chat_messages_created ON chat_messages (created_at DESC, id DESC);
CREATE INDEX IF NOT EXISTS idx_chat_messages_student ON chat_messages (student_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_chat_messages_reply ON chat_messages (reply_to_id);
CREATE TABLE IF NOT EXISTS chat_reactions (
  message_id uuid NOT NULL REFERENCES chat_messages(id) ON DELETE CASCADE,
  student_id uuid NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  emoji      text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (message_id, student_id, emoji)
);
CREATE INDEX IF NOT EXISTS idx_chat_reactions_message ON chat_reactions (message_id);
CREATE TABLE IF NOT EXISTS chat_pins (
  message_id uuid PRIMARY KEY REFERENCES chat_messages(id) ON DELETE CASCADE,
  pinned_by  uuid REFERENCES students(id) ON DELETE SET NULL,
  pinned_at  timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS chat_mutes (
  student_id  uuid PRIMARY KEY REFERENCES students(id) ON DELETE CASCADE,
  muted_until timestamptz NOT NULL,
  reason      text,
  muted_by    uuid REFERENCES students(id) ON DELETE SET NULL,
  created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS chat_settings (
  id                integer PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  announcement_only boolean NOT NULL DEFAULT false,
  slow_mode_seconds integer NOT NULL DEFAULT 30,
  updated_at        timestamptz NOT NULL DEFAULT now()
);
INSERT INTO chat_settings (id, announcement_only, slow_mode_seconds)
VALUES (1, false, 30)
ON CONFLICT (id) DO NOTHING;

-- ============================================================
-- Community Chat v2 (4 Dec 2026) — "Delete for me".
-- Same table as supabase/chat_migration_v2.sql (run that file on the
-- LIVE database; this keeps a fresh schema.sql setup complete).
-- ============================================================
CREATE TABLE IF NOT EXISTS chat_hidden (
  message_id uuid NOT NULL REFERENCES chat_messages(id) ON DELETE CASCADE,
  student_id uuid NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (message_id, student_id)
);
CREATE INDEX IF NOT EXISTS idx_chat_hidden_student ON chat_hidden (student_id);

-- ============================================================
-- Login logs (4 Dec 2026) — who logged in, when, from which device.
-- Same table as supabase/migrations/login_logs_v1.sql (run that file
-- on the LIVE database; this keeps a fresh schema.sql setup complete).
-- device is a short human label parsed from the User-Agent header
-- (e.g. "Android / Chrome Mobile") — never the raw User-Agent string,
-- never an IP address. A deleted student's rows vanish via CASCADE.
-- ============================================================
CREATE TABLE IF NOT EXISTS login_logs (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id   uuid NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  logged_in_at timestamptz NOT NULL DEFAULT now(),
  device       text NOT NULL DEFAULT 'Unknown device'
);
CREATE INDEX IF NOT EXISTS idx_login_logs_student ON login_logs (student_id, logged_in_at DESC);
