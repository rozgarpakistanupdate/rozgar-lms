// Seed the database with the exact content of the current LMS.
// Run once after creating the tables:  npm run seed
// Safe to run again — every insert uses ON CONFLICT DO NOTHING / upsert,
// so re-running never duplicates content.
//
// Content source: the live LMS (rozgar-pakistan-update-lms.html, v16) —
// subjects, topics, lectures (including the Educate Pakistan ASF Act YouTube
// videos), notes + Roman Urdu notes, weekly quiz questions, ASF lecture MCQs
// + Roman Urdu explanations, announcements, ASF study plan and schedule.
require("dotenv").config();
const fs = require("fs");
const path = require("path");
const db = require("../db");

const SUBJECT_CODES = {
  english: "ENG101",
  maths: "MTH101",
  gk: "GK101",
  islamiat: "ISL101",
  asf: "ASF101",
};

async function main() {
  const data = JSON.parse(
    fs.readFileSync(path.join(__dirname, "data.json"), "utf8")
  );

  // ---- Prep courses ----
  for (const c of data.PREP_COURSES) {
    await db.query(
      `INSERT INTO courses (id, name, description, sort)
       VALUES ($1, $2, $3, $4)
       ON CONFLICT (id) DO UPDATE SET name = EXCLUDED.name, description = EXCLUDED.description`,
      [c.id, c.name, c.desc, data.PREP_COURSES.indexOf(c)]
    );
  }

  // ---- Social links ----
  for (const s of data.SOCIALS) {
    await db.query(
      `INSERT INTO socials (label, url, sort)
       VALUES ($1, $2, $3)
       ON CONFLICT (label) DO UPDATE SET url = EXCLUDED.url`,
      [s.label, s.url, data.SOCIALS.indexOf(s)]
    );
  }

  // ---- Announcements ----
  for (const [i, a] of data.ANNOUNCEMENTS.entries()) {
    await db.query(
      `INSERT INTO announcements (tag, title, text, sort)
       VALUES ($1, $2, $3, $4)
       ON CONFLICT (title) DO NOTHING`,
      [a.when, a.title, a.text, i]
    );
  }

  // ---- ASF study plan (7-20 Dec) ----
  for (const [i, r] of data.ASF_PLAN.entries()) {
    await db.query(
      `INSERT INTO asf_plan (day, title, detail, sort)
       VALUES ($1, $2, $3, $4)
       ON CONFLICT (day) DO NOTHING`,
      [r[0], r[1], r[2], i]
    );
  }

  // ---- Schedule weeks (Week 3-6) ----
  const weekDays = [data.WEEK_DAYS, data.WEEK2_DAYS, data.WEEK3_DAYS, data.WEEK4_DAYS];
  for (const [i, w] of data.SCHEDULE.entries()) {
    await db.query(
      `INSERT INTO schedule_weeks (week, dates, subject_id, days, sunday, sort)
       VALUES ($1, $2, $3, $4::jsonb, $5, $6)
       ON CONFLICT (week) DO UPDATE SET dates = EXCLUDED.dates, subject_id = EXCLUDED.subject_id, days = EXCLUDED.days, sunday = EXCLUDED.sunday`,
      [w.week, w.dates, w.subjectId, JSON.stringify(weekDays[i] || []), data.WEEK_SUNDAYS[i] || "", i]
    );
  }

  // ---- Subjects, topics, lectures, notes, questions ----
  for (const [si, s] of data.SUBJECTS.entries()) {
    await db.query(
      `INSERT INTO subjects (id, code, name, short, description, color, soft, icon, sort)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
       ON CONFLICT (id) DO UPDATE SET code = EXCLUDED.code, name = EXCLUDED.name, short = EXCLUDED.short,
         description = EXCLUDED.description, color = EXCLUDED.color, soft = EXCLUDED.soft, icon = EXCLUDED.icon`,
      [s.id, SUBJECT_CODES[s.id] || s.id.toUpperCase(), s.name, s.short, s.desc, s.color, s.soft, s.icon, si]
    );

    for (const [ti, t] of s.topics.entries()) {
      const { rows } = await db.query(
        `INSERT INTO topics (subject_id, idx, title, topic_date)
         VALUES ($1, $2, $3, $4)
         ON CONFLICT (subject_id, idx) DO UPDATE SET title = EXCLUDED.title, topic_date = EXCLUDED.topic_date
         RETURNING id`,
        [s.id, ti, t.title, t.date || null]
      );
      const topicId = rows[0].id;

      for (const [li, lec] of t.lectures.entries()) {
        await db.query(
          `INSERT INTO lectures (topic_id, idx, title, duration, youtube_id)
           VALUES ($1, $2, $3, $4, $5)
           ON CONFLICT (topic_id, idx) DO UPDATE SET title = EXCLUDED.title, duration = EXCLUDED.duration, youtube_id = EXCLUDED.youtube_id`,
          [topicId, li, lec[0], lec[1], lec[2] || null]
        );
      }

      // Topic notes (+ Roman Urdu version from NOTE_RU)
      const ruNotes = (data.NOTE_RU[s.id] && data.NOTE_RU[s.id][ti]) || [];
      for (const [ni, note] of (t.notes || []).entries()) {
        await db.query(
          `INSERT INTO notes (topic_id, idx, text_en, text_ru)
           VALUES ($1, $2, $3, $4)
           ON CONFLICT (topic_id, idx) DO UPDATE SET text_en = EXCLUDED.text_en, text_ru = EXCLUDED.text_ru`,
          [topicId, ni, note, ruNotes[ni] || null]
        );
      }

      // ASF lecture MCQs (+ Roman Urdu explanation from MCQ_RU)
      const ruMcqs = (data.MCQ_RU[s.id] && data.MCQ_RU[s.id][ti]) || [];
      for (const [qi, m] of (t.mcqs || []).entries()) {
        await db.query(
          `INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru)
           VALUES ($1, $2, $3, 'lecture', $4, $5, $6::jsonb, $7, $8, $9)
           ON CONFLICT (subject_id, kind, topic_idx, sort) DO UPDATE SET question = EXCLUDED.question, options = EXCLUDED.options,
             answer = EXCLUDED.answer, explanation = EXCLUDED.explanation, explanation_ru = EXCLUDED.explanation_ru`,
          [s.id, topicId, ti, qi, m.q, JSON.stringify(m.opts), m.a, m.ex || null, ruMcqs[qi] ? ruMcqs[qi].replace(/<[^>]+>/g, "") : null]
        );
      }
    }

    // Weekly quiz bank: 10 questions per subject (also used for the 50-question mock test)
    for (const [qi, q] of (data.QUESTIONS[s.id] || []).entries()) {
      await db.query(
        `INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru)
         VALUES ($1, NULL, -1, 'weekly', $2, $3, $4::jsonb, $5, $6, NULL)
         ON CONFLICT (subject_id, kind, topic_idx, sort) DO UPDATE SET question = EXCLUDED.question, options = EXCLUDED.options,
           answer = EXCLUDED.answer, explanation = EXCLUDED.explanation`,
        [s.id, qi, q.q, JSON.stringify(q.opts), q.a, q.ex || null]
      );
    }
  }

  // ---- Default admin (from env; change ADMIN_USER / ADMIN_PASS in Render) ----
  const adminUser = process.env.ADMIN_USER || "admin";
  const adminPass = process.env.ADMIN_PASS || "admin123";
  const bcrypt = require("bcryptjs");
  const hash = await bcrypt.hash(adminPass, 10);
  const { rows: existing } = await db.query(
    "SELECT id FROM students WHERE lower(username) = lower($1) LIMIT 1",
    [adminUser]
  );
  if (!existing.length) {
    await db.query(
      `INSERT INTO students (name, username, email, password_hash, role, course, status, fee, joined)
       VALUES ($1, $2, $3, $4, 'admin', 'asf', 'Active', 0, CURRENT_DATE)`,
      ["Admin — Rozgar Pakistan Update", adminUser, "", hash]
    );
    console.log("Admin account created: username =", adminUser);
  } else {
    console.log("Admin account already exists:", adminUser);
  }

  console.log("Seed done.");
  process.exit(0);
}

main().catch((e) => {
  console.error("Seed failed:", e);
  process.exit(1);
});
