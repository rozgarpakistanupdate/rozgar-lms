-- Schedule change 2026-12-11 (user instruction):
-- English 7-12 Dec, mock 13 Dec. Pak Study 14-21 Dec (7 lectures +
-- World Map), Pak mock 22 Dec, 23-24 Dec off, English+Pak combined
-- mock 25 Dec (schedule entry). ASF Act 26-29 Dec, 3 lectures/day,
-- full video 29 Dec, Mock 1 opens 28 Dec, Mock 2 opens 30 Dec.

UPDATE subjects SET description = 'Pakistan Studies — the story of Pakistan from 1857 to today, taught lecture by lecture with a handout and a quiz with every lecture. Pak Study lectures run 14 to 21 December 2026 (including the World Map lecture), mock test on 22 December, and the English + Pak Study combined mock on 25 December.' WHERE id = 'pakstudy';
UPDATE subjects SET description = 'The complete ASF Act 1975, taught through the 100-MCQ video series of Educate Pakistan with Muhammad Nasir: 9 lectures (Q1-Q100), a handout and a quiz with every lecture, the full 100-MCQ video, and two mock tests. ASF Act runs 26 to 29 December 2026, three lectures a day, full video on 29 December.' WHERE id = 'asf';

-- Pak Study topics 14-20 Dec + World Map topic 21 Dec
UPDATE topics SET topic_date = '2026-12-14' WHERE subject_id = 'pakstudy' AND idx = 0;
UPDATE topics SET topic_date = '2026-12-15' WHERE subject_id = 'pakstudy' AND idx = 1;
UPDATE topics SET topic_date = '2026-12-16' WHERE subject_id = 'pakstudy' AND idx = 2;
UPDATE topics SET topic_date = '2026-12-17' WHERE subject_id = 'pakstudy' AND idx = 3;
UPDATE topics SET topic_date = '2026-12-18' WHERE subject_id = 'pakstudy' AND idx = 4;
UPDATE topics SET topic_date = '2026-12-19' WHERE subject_id = 'pakstudy' AND idx = 5;
UPDATE topics SET topic_date = '2026-12-20' WHERE subject_id = 'pakstudy' AND idx = 6;
INSERT INTO topics (subject_id, idx, title, topic_date)
VALUES ('pakstudy', 7, 'World Map — Full Details', '2026-12-21')
ON CONFLICT (subject_id, idx) DO UPDATE SET title = EXCLUDED.title, topic_date = EXCLUDED.topic_date;

-- Pak Study lecture dates + missing Drive/Wistia links (Lecture Links sheet)
UPDATE lectures l SET open_date = t.topic_date::date
FROM topics t WHERE l.topic_id = t.id AND t.subject_id = 'pakstudy';
UPDATE lectures l SET title = 'Pak Study Lecture 5', duration = '1:10:30',
  drive_link = 'https://drive.google.com/file/d/1fOtLY1GpUaUXF7pL5Tjubj09KUHEzAqn/preview',
  wistia_link = 'https://fast.wistia.net/embed/iframe/do1onmet57jqwb1'
FROM topics t WHERE l.topic_id = t.id AND t.subject_id = 'pakstudy' AND t.idx = 4 AND l.idx = 0;
UPDATE lectures l SET title = 'Pak Study Lecture 6', duration = '53:12',
  drive_link = 'https://drive.google.com/file/d/1y1ELCygT1pMCV3aARNV0fZnMR2tEmkwl/preview',
  wistia_link = 'https://fast.wistia.net/embed/iframe/hxle7iceirsh6wn'
FROM topics t WHERE l.topic_id = t.id AND t.subject_id = 'pakstudy' AND t.idx = 5 AND l.idx = 0;
UPDATE lectures l SET title = 'Pak Study Lecture 7', duration = '31:48',
  drive_link = 'https://drive.google.com/file/d/16INJxc1rP9kKYls0Gi76wZU3JDKtxaX3/preview',
  wistia_link = 'https://fast.wistia.net/embed/iframe/3h17g3ylkbgyhbp'
FROM topics t WHERE l.topic_id = t.id AND t.subject_id = 'pakstudy' AND t.idx = 6 AND l.idx = 0;
INSERT INTO lectures (topic_id, idx, title, duration, youtube_id, drive_link, wistia_link, open_date)
VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 0,
  'World Map — Full Details', '38:25', NULL,
  'https://drive.google.com/file/d/1M1Y97vK2KwT5Eyn-9_4DkUBP25cCYUHY/preview', NULL, '2026-12-21')
ON CONFLICT (topic_id, idx) DO UPDATE SET title = EXCLUDED.title, duration = EXCLUDED.duration,
  drive_link = EXCLUDED.drive_link, open_date = EXCLUDED.open_date;

-- ASF Act: 3 lectures a day, 26-28 Dec, full video 29 Dec
UPDATE topics SET topic_date = '2026-12-26' WHERE subject_id = 'asf' AND idx IN (0, 1, 2);
UPDATE topics SET topic_date = '2026-12-27' WHERE subject_id = 'asf' AND idx IN (3, 4, 5);
UPDATE topics SET topic_date = '2026-12-28' WHERE subject_id = 'asf' AND idx IN (6, 7, 8);
UPDATE topics SET topic_date = '2026-12-29' WHERE subject_id = 'asf' AND idx = 9;
UPDATE lectures l SET open_date = t.topic_date::date
FROM topics t WHERE l.topic_id = t.id AND t.subject_id = 'asf';
UPDATE notes SET text_en = 'After this video: ASF Act Mock Test 2 (full) on 30 December.'
WHERE topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 9)
  AND text_en LIKE 'After this video:%';

-- Subject mock open dates
UPDATE subject_mocks SET open_date = '2026-12-13' WHERE subject_id = 'english' AND title = 'English — Mock Test';
UPDATE subject_mocks SET open_date = '2026-12-22' WHERE subject_id = 'pakstudy' AND title = 'Pak Study — Mock Test';
UPDATE subject_mocks SET open_date = '2026-12-28' WHERE subject_id = 'asf' AND title = 'ASF Act — Mock Test 1';
UPDATE subject_mocks SET open_date = '2026-12-30' WHERE subject_id = 'asf' AND title = 'ASF Act — Mock Test 2 (Full)';

-- Day plan
DELETE FROM asf_plan;
INSERT INTO asf_plan (day, title, detail, sort) VALUES
('Mon 7 Dec', 'Lecture 1 — English: Parts of Speech (Noun, Pronoun, Adjective)', 'Video + handout + quiz', 0),
('Tue 8 Dec', 'Lecture 2 — English: Parts of Speech (Adverb, Preposition, Conjunction, Interjection)', 'Video + handout + quiz', 1),
('Wed 9 Dec', 'Lecture 3 — English: Tenses + Active & Passive Voice', 'Video + handout + quiz', 2),
('Thu 10 Dec', 'Lecture 4 — English: Narration', 'Video + handout + quiz', 3),
('Fri 11 Dec', 'Lecture 5 — English: Sentence Structure', 'Video + handout + quiz', 4),
('Sat 12 Dec', 'Lecture 6 — English: Sentence & Articles', 'Video + handout + quiz', 5),
('Sun 13 Dec', 'English Mock Test — 50 MCQs', '50 MCQs · 50 marks', 6),
('Mon 14 Dec', 'Lecture 1 — Pak Study', 'Video + handout + quiz', 7),
('Tue 15 Dec', 'Lecture 2 — Pak Study', 'Video + handout + quiz', 8),
('Wed 16 Dec', 'Lecture 3 — Pak Study', 'Video + handout + quiz', 9),
('Thu 17 Dec', 'Lecture 4 — Pak Study', 'Video + handout + quiz', 10),
('Fri 18 Dec', 'Lecture 5 — Pak Study', 'Video + handout + quiz', 11),
('Sat 19 Dec', 'Lecture 6 — Pak Study', 'Video + handout + quiz', 12),
('Sun 20 Dec', 'Lecture 7 — Pak Study', 'Video + handout + quiz', 13),
('Mon 21 Dec', 'Lecture 8 — Pak Study: World Map (Full Details)', 'Video + handout + quiz', 14),
('Tue 22 Dec', 'Pak Study Mock Test — 50 MCQs', '50 MCQs · 50 marks', 15),
('Wed 23 Dec', 'Chutti / Preparation — English + Pak Study revision', 'Revise handouts', 16),
('Thu 24 Dec', 'Chutti / Preparation — English + Pak Study revision', 'Revise handouts', 17),
('Fri 25 Dec', 'English + Pak Study Combined Mock Test', 'Combined test', 18),
('Sat 26 Dec', 'ASF Act Lectures 1–3 (Q1–Q30)', '3 lectures · handouts + quizzes', 19),
('Sun 27 Dec', 'ASF Act Lectures 4–6 (Q31–Q70)', '3 lectures · handouts + quizzes', 20),
('Mon 28 Dec', 'ASF Act Lectures 7–9 (Q71–Q99) + Mock Test 1 opens', '3 lectures · handouts + quizzes', 21),
('Tue 29 Dec', '100 MCQs — Full Video (Q1–Q100)', 'Full revision video', 22),
('Wed 30 Dec', 'ASF Act Mock Test 2 — Full', '50 MCQs · 50 marks', 23);

DELETE FROM schedule_weeks;
INSERT INTO schedule_weeks (week, dates, subject_id, days, sunday, sort) VALUES
('Week 1', '7 – 12 Dec 2026', 'english', '[["Mon","7 Dec"],["Tue","8 Dec"],["Wed","9 Dec"],["Thu","10 Dec"],["Fri","11 Dec"],["Sat","12 Dec"]]'::jsonb, 'Sun 13 Dec', 0),
('Week 2', '14 – 21 Dec 2026', 'pakstudy', '[["Mon","14 Dec"],["Tue","15 Dec"],["Wed","16 Dec"],["Thu","17 Dec"],["Fri","18 Dec"],["Sat","19 Dec"],["Sun","20 Dec"],["Mon","21 Dec"]]'::jsonb, 'Tue 22 Dec', 1),
('Week 3', '26 – 29 Dec 2026', 'asf', '[["Sat","26 Dec"],["Sun","27 Dec"],["Mon","28 Dec"],["Tue","29 Dec"]]'::jsonb, 'Wed 30 Dec', 2);

-- Verification:
-- SELECT subject_id, idx, title, topic_date FROM topics WHERE subject_id IN ('pakstudy','asf') ORDER BY subject_id, idx;
-- SELECT subject_id, title, open_date FROM subject_mocks ORDER BY open_date;
