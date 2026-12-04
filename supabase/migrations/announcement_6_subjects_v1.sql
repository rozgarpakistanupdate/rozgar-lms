-- "In this batch" announcement: list all 6 subjects in the new order
-- (English, ASF Act, Pak Study, GK, Maths, Islamiat). The old seed text
-- said "All 5 subjects" without Pak Study, in the old order. Run once in
-- the Supabase SQL Editor during the deploy — schema.sql only seeds fresh
-- databases, so the live row needs this UPDATE.
UPDATE announcements
SET text = $q$All 6 subjects — English, ASF Act, Pak Study, General Knowledge, Mathematics and Islamiat — with topic-wise handouts, a quiz for every lecture, weekly subject quizzes and full mock tests on the real test pattern.$q$
WHERE title = 'What you will get in this LMS';
