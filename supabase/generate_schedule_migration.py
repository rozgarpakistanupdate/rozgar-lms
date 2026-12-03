#!/usr/bin/env python3
"""Generate the LMS schedule-restructure SQL files from the content sources.

Reads the approved content (seed/mcqs/*.json, seed/handouts/*.md) plus the
verified lecture links below, and writes:
  - supabase/migrations/schedule_restructure_v1.sql
  - supabase/seed_english_handouts_v1.sql

Run from the repo root:  python3 supabase/generate_schedule_migration.py
Then read the generated files before running them anywhere. NOTHING in this
script touches a database, GitHub or Vercel.

Lecture links verified 2026-12-03/04 (Drive file IDs from the Drive swap +
Pak Study uploads; Wistia media IDs resolved via the Wistia oEmbed endpoint
and cross-checked against the known PS03 id z3b3002jay):
  English Lec 1-6 Drive: 17_j7fWJj-rLKVOAEVoh_gToDSRJ27Jxs,
    1zN18z-Q7xrw8MpPtRROWanv38sk6PLk2, 1kztXfoqMELtCTHHZa7O9wApzVFrptLk0,
    15G_RFbsB0JGDX5Tg6enyy6q1LJVpe7vf, 1UrOYli9NPAdX0WXyzhR-PFcxB9DzWukW,
    1Gpqh0dRqTXLcPqAS0bWOPEuHwcWSxS6D
  English Lec 1-6 Wistia media: f8s3imud2d, bq77uu6lzx, 4u2h541ex9,
    kp5rt2qoo9, pjnemgbowq, tusga5j6f5
  Pak Study Lec 1-4 Drive: 1INxaLXx8RcgtzR-Z7U4UA4sS7cvXumqh,
    1b1DeXNjTr-rCpYbaucNGgG9teRhwQsYS, 1ipRVJ23Hz51YRDybfv4HhpF6SlopD0Lu,
    1urgyTrbgQm46f7NmDKt1MsDRYuXLJKKZ
  Pak Study Lec 1-4 Wistia media: guuna2z5s5, yk9q2varda, z3b3002jay, 8etlvbhauy
  Pak Study Lec 5-7: still being edited — links are NULL on purpose.
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# ---------------------------------------------------------------- data ---

ENGLISH_TOPICS = [
    # (idx, title, date, lecture title, duration, drive id, wistia media id)
    (0, "Parts of Speech \u2014 Noun, Pronoun, Adjective",
     "2026-12-07", "English Lecture 1 - Parts of Speech", "1:12:14",
     "17_j7fWJj-rLKVOAEVoh_gToDSRJ27Jxs", "f8s3imud2d"),
    (1, "Parts of Speech \u2014 Adverb, Preposition, Conjunction, Interjection",
     "2026-12-08", "English Lecture 2 - Adverb", "1:00:11",
     "1zN18z-Q7xrw8MpPtRROWanv38sk6PLk2", "bq77uu6lzx"),
    (2, "Tenses (12) + Active & Passive Voice",
     "2026-12-09", "English Lecture 3 - Tenses", "1:05:29",
     "1kztXfoqMELtCTHHZa7O9wApzVFrptLk0", "4u2h541ex9"),
    (3, "Narration \u2014 Direct & Indirect Speech",
     "2026-12-10", "English Lecture 4 - Narration", "45:17",
     "15G_RFbsB0JGDX5Tg6enyy6q1LJVpe7vf", "kp5rt2qoo9"),
    (4, "Sentence Structure \u2014 Phrase, Clause, Subject & Predicate, Gerund, Participle, Infinitive",
     "2026-12-11", "English Lecture 5 - Gerund", "38:37",
     "1UrOYli9NPAdX0WXyzhR-PFcxB9DzWukW", "pjnemgbowq"),
    (5, "Sentence \u2014 Kinds by Function & Structure, Articles (a, an, the)",
     "2026-12-12", "English Lecture 6 - Sentences", "42:41",
     "1Gpqh0dRqTXLcPqAS0bWOPEuHwcWSxS6D", "tusga5j6f5"),
]

ASF_DATES = ["2026-12-14", "2026-12-15", "2026-12-16", "2026-12-17",
             "2026-12-18", "2026-12-19", "2026-12-21", "2026-12-22",
             "2026-12-23", "2026-12-24"]

PAKSTUDY = [
    # (idx, title, date, lecture title, duration, drive id, wistia media id)
    (0, "Pak Study Lecture 1", "2026-12-28", "Pak Study Lecture 1", "52:09",
     "1INxaLXx8RcgtzR-Z7U4UA4sS7cvXumqh", "guuna2z5s5"),
    (1, "Pak Study Lecture 2", "2026-12-29", "Pak Study Lecture 2", "56:21",
     "1b1DeXNjTr-rCpYbaucNGgG9teRhwQsYS", "yk9q2varda"),
    (2, "Pak Study Lecture 3", "2026-12-30", "Pak Study Lecture 3", "55:03",
     "1ipRVJ23Hz51YRDybfv4HhpF6SlopD0Lu", "z3b3002jay"),
    (3, "Pak Study Lecture 4", "2026-12-31", "Pak Study Lecture 4", "51:44",
     "1urgyTrbgQm46f7NmDKt1MsDRYuXLJKKZ", "8etlvbhauy"),
    (4, "Pak Study Lecture 5", "2027-01-01", "Pak Study Lecture 5", None, None, None),
    (5, "Pak Study Lecture 6", "2027-01-02", "Pak Study Lecture 6", None, None, None),
    (6, "Pak Study Lecture 7", "2027-01-03", "Pak Study Lecture 7", None, None, None),
]

ASF_PLAN = [
    ("Mon 7 Dec", "Lecture 1 \u2014 English: Parts of Speech (Noun, Pronoun, Adjective)", "Video + handout + quiz"),
    ("Tue 8 Dec", "Lecture 2 \u2014 English: Parts of Speech (Adverb, Preposition, Conjunction, Interjection)", "Video + handout + quiz"),
    ("Wed 9 Dec", "Lecture 3 \u2014 English: Tenses + Active & Passive Voice", "Video + handout + quiz"),
    ("Thu 10 Dec", "Lecture 4 \u2014 English: Narration", "Video + handout + quiz"),
    ("Fri 11 Dec", "Lecture 5 \u2014 English: Sentence Structure", "Video + handout + quiz"),
    ("Sat 12 Dec", "Lecture 6 \u2014 English: Sentence & Articles", "Video + handout + quiz"),
    ("Sun 13 Dec", "English Mock Test \u2014 50 MCQs", "50 MCQs \u00b7 50 marks"),
    ("Mon 14 Dec", "Lecture 1 \u2014 ASF Act (MCQs Q1-Q10)", "Video + handout + quiz"),
    ("Tue 15 Dec", "Lecture 2 \u2014 ASF Act (MCQs Q11-Q20)", "Video + handout + quiz"),
    ("Wed 16 Dec", "Lecture 3 \u2014 ASF Act (MCQs Q21-Q30)", "Video + handout + quiz"),
    ("Thu 17 Dec", "Lecture 4 \u2014 ASF Act (MCQs Q31-Q40)", "Video + handout + quiz"),
    ("Fri 18 Dec", "Lecture 5 \u2014 ASF Act (MCQs Q41-Q50)", "Video + handout + quiz"),
    ("Sat 19 Dec", "Lecture 6 \u2014 ASF Act (MCQs Q51-Q70)", "Video + handout + quiz"),
    ("Sun 20 Dec", "ASF Act Mock Test 1 \u2014 Lectures 1-6", "50 MCQs \u00b7 50 marks"),
    ("Mon 21 Dec", "Lecture 7 \u2014 ASF Act (MCQs Q71-Q80)", "Video + handout + quiz"),
    ("Tue 22 Dec", "Lecture 8 \u2014 ASF Act (MCQs Q81-Q90)", "Video + handout + quiz"),
    ("Wed 23 Dec", "Lecture 9 \u2014 ASF Act (MCQs Q91-Q100)", "Video + handout + quiz"),
    ("Thu 24 Dec", "100 MCQs \u2014 Full Video (Q1-Q100)", "Full revision video"),
    ("Fri 25 Dec", "Preparation \u2014 ASF Act revision", "Revise all handouts"),
    ("Sat 26 Dec", "Preparation \u2014 ASF Act revision", "Revise all handouts"),
    ("Sun 27 Dec", "ASF Act Mock Test 2 \u2014 Full (Q1-Q100)", "50 MCQs \u00b7 50 marks"),
    ("Mon 28 Dec", "Lecture 1 \u2014 Pak Study", "Video + handout + quiz"),
    ("Tue 29 Dec", "Lecture 2 \u2014 Pak Study", "Video + handout + quiz"),
    ("Wed 30 Dec", "Lecture 3 \u2014 Pak Study", "Video + handout + quiz"),
    ("Thu 31 Dec", "Lecture 4 \u2014 Pak Study", "Video + handout + quiz"),
    ("Fri 1 Jan", "Lecture 5 \u2014 Pak Study", "Video + handout + quiz"),
    ("Sat 2 Jan", "Lecture 6 \u2014 Pak Study", "Video + handout + quiz"),
    ("Sun 3 Jan", "Lecture 7 \u2014 Pak Study", "Video + handout + quiz"),
    ("Mon 4 Jan", "Pak Study Mock Test \u2014 50 MCQs", "50 MCQs \u00b7 50 marks"),
]

SCHEDULE_WEEKS = [
    ("Week 1", "7 \u2013 12 Dec 2026", "english",
     [["Mon", "7 Dec"], ["Tue", "8 Dec"], ["Wed", "9 Dec"], ["Thu", "10 Dec"],
      ["Fri", "11 Dec"], ["Sat", "12 Dec"]], "Sun 13 Dec", 0),
    ("Week 2", "14 \u2013 20 Dec 2026", "asf",
     [["Mon", "14 Dec"], ["Tue", "15 Dec"], ["Wed", "16 Dec"], ["Thu", "17 Dec"],
      ["Fri", "18 Dec"], ["Sat", "19 Dec"]], "Sun 20 Dec", 1),
    ("Week 3", "21 \u2013 27 Dec 2026", "asf",
     [["Mon", "21 Dec"], ["Tue", "22 Dec"], ["Wed", "23 Dec"], ["Thu", "24 Dec"],
      ["Fri", "25 Dec"], ["Sat", "26 Dec"]], "Sun 27 Dec", 2),
    ("Week 4", "28 Dec 2026 \u2013 3 Jan 2027", "pakstudy",
     [["Mon", "28 Dec"], ["Tue", "29 Dec"], ["Wed", "30 Dec"], ["Thu", "31 Dec"],
      ["Fri", "1 Jan"], ["Sat", "2 Jan"], ["Sun", "3 Jan"]], "Mon 4 Jan", 3),
]

MOCKS = [
    # (key, subject, title, open_date, mock json file)
    ("english-mock", "english", "English \u2014 Mock Test", "2026-12-13",
     "seed/mcqs/english-mock-13dec.json"),
    ("asf-mock-1", "asf", "ASF Act \u2014 Mock Test 1", "2026-12-20",
     "seed/mcqs/asf-mock-1-20dec.json"),
    ("asf-mock-2", "asf", "ASF Act \u2014 Mock Test 2 (Full)", "2026-12-27",
     "seed/mcqs/asf-mock-2-27dec.json"),
]


def q(text):
    """Dollar-quote a literal ($q$...$q$); the content never contains $q$."""
    assert "$q$" not in text, "dollar-quote collision in: " + text[:60]
    return "$q$" + text + "$q$"


def lit(value):
    """A SQL literal for a string / None / int."""
    if value is None:
        return "NULL"
    if isinstance(value, int):
        return str(value)
    return q(str(value))


def drive_preview(file_id):
    return "https://drive.google.com/file/d/%s/preview" % file_id if file_id else None


def wistia_embed(media_id):
    return "https://fast.wistia.net/embed/iframe/%s" % media_id if media_id else None


# ------------------------------------------------------- handout parsing ---

def clean_md_line(line):
    line = line.strip()
    line = re.sub(r"\*\*([^*]+)\*\*", r"\1", line)   # **bold**
    line = re.sub(r"\*([^*]+)\*", r"\1", line)       # *italic*
    line = line.replace("`", "")
    return line.strip()


def parse_handout(path):
    """Split one lecture handout .md into numbered sections.

    Returns [(heading, text_en, text_ru_or_None)] — one notes row per
    numbered '## N. ...' section. The 'Roman Urdu mein:' lines of a section
    become its text_ru; everything else (with tables flattened to
    'a — b — c' lines) becomes text_en.
    """
    text = path.read_text(encoding="utf-8")
    lines = text.splitlines()
    sections = []
    current = None
    for raw in lines:
        m = re.match(r"^## (\d+)\.\s+(.*)$", raw)
        if m:
            if current:
                sections.append(current)
            current = {"heading": clean_md_line(m.group(2)), "en": [], "ru": []}
            continue
        if re.match(r"^##?\s", raw):
            # File title / subtitle / un-numbered heading: not a section.
            continue
        if current is None:
            continue
        line = raw.strip()
        if not line or line == "---":
            continue
        if line.startswith("### "):
            current["en"].append(clean_md_line(line[4:]) + ":")
            continue
        if line.startswith("|"):
            cells = [clean_md_line(c) for c in line.strip("|").split("|")]
            if all(set(c) <= set("-: ") for c in cells):
                continue  # table separator row
            current["en"].append(" \u2014 ".join(c for c in cells if c))
            continue
        if line.startswith("> "):
            line = line[2:]
        ru = re.match(r"^\*\*Roman Urdu mein:\*\*\s*(.*)$", line)
        if ru:
            current["ru"].append(clean_md_line(ru.group(1)))
            continue
        if line.startswith("**Lecture date:**") or line.startswith("**Subject:**") \
                or line.startswith("**Source:**"):
            continue
        current["en"].append(clean_md_line(line))
    if current:
        sections.append(current)
    out = []
    for s in sections:
        en = (s["heading"] + ": " + "\n".join(s["en"])).strip()
        ru = " ".join(s["ru"]).strip() or None
        out.append((s["heading"], en, ru))
    return out


# ------------------------------------------------------------- migration ---

def build_migration():
    L = []
    a = L.append
    a("-- ============================================================")
    a("-- LMS schedule restructure v1 — English first, then ASF Act,")
    a("-- then Pak Study (approved by the user 2026-12-04).")
    a("-- Run ONCE in the Supabase SQL Editor, AFTER the chat-UI v2 deploy")
    a("-- is live. Safe to re-run: every statement is idempotent except")
    a("-- the subject_mocks delete+insert (re-running it drops attempts")
    a("-- for these 4 new mocks only — they have no attempts yet).")
    a("-- Also run supabase/handout_roman_urdu_v1.sql once (ASF notes")
    a("-- text_ru) and supabase/seed_english_handouts_v1.sql once")
    a("-- (English handout notes) — see docs/DEPLOY-CHECKLIST.md.")
    a("-- Full Mock Test (31 Dec 2026) is NOT touched by this file.")
    a("-- ============================================================")
    a("BEGIN;")
    a("")
    a("-- 1. New columns: dual lecture links + mock question selection.")
    a("ALTER TABLE lectures ADD COLUMN IF NOT EXISTS drive_link TEXT,")
    a("  ADD COLUMN IF NOT EXISTS wistia_link TEXT,")
    a("  ADD COLUMN IF NOT EXISTS open_date DATE;")
    a("ALTER TABLE subject_mocks ADD COLUMN IF NOT EXISTS question_ids jsonb;")
    a("")
    a("-- 2. Subject order: English 0, ASF Act 1, Pak Study 2 (NEW), GK 3,")
    a("--    Maths 4, Islamiat 5. (Matches SUBJECT_ORDER in server.js/app.js.)")
    a("UPDATE subjects SET sort = 0 WHERE id = 'english';")
    a("UPDATE subjects SET sort = 1 WHERE id = 'asf';")
    a("INSERT INTO subjects (id, code, name, short, description, color, soft, icon, sort) VALUES (")
    a("  'pakstudy', 'PAK201', 'Pak Study',")
    a("  'Pakistan Studies \u2014 history, constitution and current affairs',")
    a("  'Pakistan Studies \u2014 the story of Pakistan from 1857 to today, taught lecture by lecture with a handout and a quiz with every lecture, and a mock test on 4 January 2027.',")
    a("  '#0b6e4f', 'var(--green-50)', 'globe', 2")
    a(") ON CONFLICT (id) DO UPDATE SET sort = EXCLUDED.sort, name = EXCLUDED.name,")
    a("  short = EXCLUDED.short, description = EXCLUDED.description,")
    a("  color = EXCLUDED.color, soft = EXCLUDED.soft, icon = EXCLUDED.icon;")
    a("UPDATE subjects SET sort = 3 WHERE id = 'gk';")
    a("UPDATE subjects SET sort = 4 WHERE id = 'maths';")
    a("UPDATE subjects SET sort = 5 WHERE id = 'islamiat';")
    a("UPDATE subjects SET description = 'The complete ASF Act 1975, taught through the 100-MCQ video series of Educate Pakistan with Muhammad Nasir: 9 lectures (Q1-Q100), a handout and a quiz with every lecture, the full 100-MCQ video, and two mock tests. ASF Act \u2014 9 lectures + 100-MCQs video, 14 to 24 December 2026, Mock Test 1 on 20 December, Mock Test 2 on 27 December.' WHERE id = 'asf';")
    a("")
    a("-- 3. English topics: new titles (spec section 1.1) + ISO open dates.")
    a("--    topic_date is now YYYY-MM-DD — the backend date gate reads it,")
    a("--    and the frontend formats it for display.")
    for idx, title, date, *_ in ENGLISH_TOPICS:
        a("UPDATE topics SET title = %s, topic_date = '%s' WHERE subject_id = 'english' AND idx = %d;"
          % (q(title), date, idx))
    a("")
    a("--    ASF Act topics: dates move to the new schedule (14-24 Dec).")
    for idx, date in enumerate(ASF_DATES):
        a("UPDATE topics SET topic_date = '%s' WHERE subject_id = 'asf' AND idx = %d;"
          % (date, idx))
    a("")
    a("--    Pak Study topics (new subject, 7 lectures, 28 Dec - 3 Jan).")
    for idx, title, date, *_ in PAKSTUDY:
        a("INSERT INTO topics (subject_id, idx, title, topic_date) VALUES ('pakstudy', %d, %s, '%s')"
          " ON CONFLICT (subject_id, idx) DO UPDATE SET title = EXCLUDED.title, topic_date = EXCLUDED.topic_date;"
          % (idx, q(title), date))
    a("")
    a("-- 4. ASF topic 9 (100-MCQs video) notes: old dates 17/18/19/20 Dec")
    a("--    were from the superseded plan — correct to 24/25/26/27 Dec.")
    a("UPDATE notes SET text_en = 'Watch it on Thursday 24 December as a complete revision of the ASF Act.'")
    a("  WHERE topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 9) AND idx = 1")
    a("  AND text_en = 'Watch it on Thursday 17 December as a complete revision of the ASF Act.';")
    a("UPDATE notes SET text_en = 'After this video: full revision on Friday 25 and Saturday 26 December, then Mock Test 2 on Sunday 27 December.'")
    a("  WHERE topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 9) AND idx = 2")
    a("  AND text_en = 'After this video: full revision on Friday 18 and Saturday 19 December, then Mock Test 2 on Sunday 20 December.';")
    a("")
    a("-- 5. English lectures: replace the 2 old placeholder lectures per")
    a("--    topic with the 1 edited lecture (Drive + Wistia links).")
    a("DELETE FROM lectures WHERE topic_id IN (SELECT id FROM topics WHERE subject_id = 'english');")
    for idx, _t, date, lec_title, dur, drive, wistia in ENGLISH_TOPICS:
        a("INSERT INTO lectures (topic_id, idx, title, duration, youtube_id, drive_link, wistia_link, open_date) VALUES (")
        a("  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = %d), 0, %s, '%s', NULL, %s, %s, '%s');"
          % (idx, q(lec_title), dur, lit(drive_preview(drive)), lit(wistia_embed(wistia)), date))
    a("")
    a("--    Pak Study lectures: 1-4 have Drive + Wistia links; 5-7 are still")
    a("--    being edited, so their links are NULL on purpose — the player")
    a("--    shows the placeholder until the links are added.")
    for idx, _t, date, lec_title, dur, drive, wistia in PAKSTUDY:
        a("INSERT INTO lectures (topic_id, idx, title, duration, youtube_id, drive_link, wistia_link, open_date) VALUES (")
        a("  (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = %d), 0, %s, %s, NULL, %s, %s, '%s')"
          " ON CONFLICT (topic_id, idx) DO UPDATE SET title = EXCLUDED.title, duration = EXCLUDED.duration,"
          " drive_link = EXCLUDED.drive_link, wistia_link = EXCLUDED.wistia_link, open_date = EXCLUDED.open_date;"
          % (idx, q(lec_title), lit(dur), lit(drive_preview(drive)), lit(wistia_embed(wistia)), date))
    a("")
    a("-- 6. English lecture questions: 75 rows (10/10/15/15/15/10).")
    n_eng = 0
    for n in range(1, 7):
        data = json.loads((ROOT / ("seed/mcqs/english-lecture-%02d-quiz.json" % n)).read_text(encoding="utf-8"))
        assert data["topic_idx"] == n - 1, "topic_idx mismatch in lecture %d" % n
        for item in data["questions"]:
            a("INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (")
            a("  'english', (SELECT id FROM topics WHERE subject_id = 'english' AND idx = %d), %d, 'lecture', %d, %s, %s::jsonb, %d, %s, %s)"
              " ON CONFLICT (subject_id, kind, topic_idx, sort) DO NOTHING;"
              % (item.get("topic_idx", n - 1), item.get("topic_idx", n - 1), item["sort"],
                 q(item["question"]), q(json.dumps(item["options"], ensure_ascii=False)),
                 item["answer"], lit(item.get("explanation")), lit(item.get("explanation_ru"))))
            n_eng += 1
    a("--    (English questions inserted above: %d.)" % n_eng)
    a("")
    a("-- 7. ASF Act questions: replace the 99 seed rows with the reviewed")
    a("--    versions (95 kept, 4 fixed — see seed/mcqs/asf_act_review.json).")
    a("--    Topic 8 still has only 9 questions; the 10th (Q100) is missing")
    a("--    from the seed — add it when the 100-MCQs video is checked.")
    review = json.loads((ROOT / "seed/mcqs/asf_act_review.json").read_text(encoding="utf-8"))
    n_asf = 0
    for item in review["questions"]:
        a("INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (")
        a("  'asf', (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = %d), %d, 'lecture', %d, %s, %s::jsonb, %d, %s, %s)"
          " ON CONFLICT (subject_id, kind, topic_idx, sort) DO UPDATE SET"
          " question = EXCLUDED.question, options = EXCLUDED.options, answer = EXCLUDED.answer,"
          " explanation = EXCLUDED.explanation, explanation_ru = EXCLUDED.explanation_ru,"
          " topic_id = EXCLUDED.topic_id;"
          % (item["topic_idx"], item["topic_idx"], item["sort"],
             q(item["question"]), q(json.dumps(item["options"], ensure_ascii=False)),
             item["answer"], lit(item.get("explanation")), lit(item.get("explanation_ru"))))
        n_asf += 1
    a("--    (ASF questions inserted/updated above: %d.)" % n_asf)
    a("")
    a("-- 8. Day plan: replace the old ASF-first plan with the new order.")
    a("DELETE FROM asf_plan;")
    for i, (day, title, detail) in enumerate(ASF_PLAN):
        a("INSERT INTO asf_plan (day, title, detail, sort) VALUES (%s, %s, %s, %d);"
          % (q(day), q(title), q(detail), i))
    a("")
    a("-- 9. Weeks: replace Weeks 3-6 (old English/Maths/GK/Islamiat dates).")
    a("--    Maths / GK / Islamiat have no new dates yet — the user re-dates")
    a("--    them later; their week rows are removed until then.")
    a("DELETE FROM schedule_weeks;")
    for week, dates, subj, days, sunday, sort in SCHEDULE_WEEKS:
        a("INSERT INTO schedule_weeks (week, dates, subject_id, days, sunday, sort) VALUES (%s, %s, '%s', %s::jsonb, %s, %d);"
          % (q(week), q(dates), subj, q(json.dumps(days, ensure_ascii=False)), q(sunday), sort))
    a("")
    a("-- 10. Subject mock tests (50 MCQs each) with their exact question")
    a("--     selections, resolved to question UUIDs in file order.")
    a("CREATE TEMP TABLE tmp_mock_sel (mock_key text, ord int, topic_idx int, sort int) ON COMMIT DROP;")
    for key, subj, _title, _date, fname in MOCKS:
        data = json.loads((ROOT / fname).read_text(encoding="utf-8"))
        assert data["subject"] == subj, "subject mismatch in " + fname
        assert len(data["questions"]) == 50, "mock must have 50 questions: " + fname
        for i, item in enumerate(data["questions"]):
            src = item["source"]
            a("INSERT INTO tmp_mock_sel VALUES ('%s', %d, %d, %d);"
              % (key, i, src["topic_idx"], src["sort"]))
    a("DELETE FROM subject_mocks WHERE title IN ('English \u2014 Mock Test', 'ASF Act \u2014 Mock Test 1', 'ASF Act \u2014 Mock Test 2 (Full)', 'Pak Study \u2014 Mock Test');")
    for key, subj, title, date, _fname in MOCKS:
        a("INSERT INTO subject_mocks (subject_id, title, question_count, open_date, max_attempts, assigned_to, question_ids)")
        a("  SELECT '%s', %s, 50, '%s'::date, 1, '[]'::jsonb,"
          " (SELECT jsonb_agg(q.id ORDER BY s.ord) FROM tmp_mock_sel s"
          "  JOIN questions q ON q.subject_id = '%s' AND q.kind = 'lecture'"
          "   AND q.topic_idx = s.topic_idx AND q.sort = s.sort"
          "  WHERE s.mock_key = '%s');"
          % (subj, q(title), date, subj, key))
    a("--    Pak Study mock: no MCQs exist yet (blocked on transcripts), so")
    a("--    question_ids stays NULL until the MCQs are inserted. The row")
    a("--    exists so the admin can change its date; the mock cannot start")
    a("--    until its questions exist.")
    a("INSERT INTO subject_mocks (subject_id, title, question_count, open_date, max_attempts, assigned_to, question_ids)")
    a("  VALUES ('pakstudy', 'Pak Study \u2014 Mock Test', 50, '2027-01-04'::date, 1, '[]'::jsonb, NULL);")
    a("")
    a("COMMIT;")
    a("")
    a("-- Verify after running (expected counts):")
    a("--   SELECT count(*) FROM questions WHERE subject_id='english' AND kind='lecture';  -- 75")
    a("--   SELECT count(*) FROM questions WHERE subject_id='asf' AND kind='lecture';      -- 99")
    a("--   SELECT title, question_count, open_date, jsonb_array_length(question_ids) FROM subject_mocks ORDER BY open_date;")
    a("--     (English 13 Dec 50, ASF Mock 1 20 Dec 50, ASF Mock 2 27 Dec 50, Pak Study 4 Jan NULL)")
    a("--   SELECT subject_id, idx, topic_date FROM topics WHERE subject_id IN ('english','asf','pakstudy') ORDER BY subject_id, idx;")
    return "\n".join(L) + "\n", n_eng, n_asf


# ------------------------------------------------------------ notes file ---

def build_notes_sql():
    L = []
    a = L.append
    a("-- ============================================================")
    a("-- English handout notes — seed from seed/handouts/*.md")
    a("-- (one notes row per numbered section of each lecture handout).")
    a("-- Run ONCE in the Supabase SQL Editor, AFTER")
    a("-- supabase/migrations/schedule_restructure_v1.sql (it replaces the")
    a("-- English topics/lectures). Re-running deletes + re-inserts the")
    a("-- same 40 rows. The Complete Handout is built in the LMS from")
    a("-- these notes + each lecture's MCQs — it needs no extra rows.")
    a("-- The english-complete-handout.md extras (20-point revision list,")
    a("-- exam tips) are NOT in this file; they live in the .md only.")
    a("-- ============================================================")
    a("BEGIN;")
    a("DELETE FROM notes WHERE topic_id IN (SELECT id FROM topics WHERE subject_id = 'english');")
    total = 0
    for n in range(1, 7):
        sections = parse_handout(ROOT / ("seed/handouts/english-lecture-%02d-handout.md" % n))
        for idx, (_heading, en, ru) in enumerate(sections):
            a("INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (")
            a("  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = %d), %d, %s, %s);"
              % (n - 1, idx, q(en), lit(ru)))
            total += 1
    a("COMMIT;")
    a("")
    a("-- Verify after running: SELECT count(*) FROM notes n JOIN topics t ON t.id = n.topic_id WHERE t.subject_id = 'english';  -- %d" % total)
    return "\n".join(L) + "\n", total


def main():
    migration, n_eng, n_asf = build_migration()
    out = ROOT / "supabase/migrations/schedule_restructure_v1.sql"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(migration, encoding="utf-8")
    notes_sql, n_notes = build_notes_sql()
    out2 = ROOT / "supabase/seed_english_handouts_v1.sql"
    out2.write_text(notes_sql, encoding="utf-8")
    print("wrote %s (%d English questions, %d ASF questions)" % (out, n_eng, n_asf))
    print("wrote %s (%d notes)" % (out2, n_notes))


if __name__ == "__main__":
    main()
