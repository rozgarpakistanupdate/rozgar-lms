-- Remove ALL 50 accounts created on 2026-12-04 via the public
-- register form (POST /api/auth/register) and the user's own test
-- accounts from the same day. Self sign-up was dropped by the user
-- on 2026-12-04 and was never approved; the form was live only
-- because it was never switched off. The 50 accounts (46 students
-- + 4 test accounts: testuser01, admintest01, flagtest1, rozgar)
-- appeared in the LMS between 16:47 and 20:20 PKT on 2026-12-04,
-- right after the website link was shared, and none of them has any
-- activity (no quiz attempt, no result, no progress, no chat
-- message). The user confirmed 2026-12-04 20:39 PKT: delete ALL of
-- them completely — only the 237 accounts Muse built for him plus
-- Sami (and the admin) stay, total back to 239.
--
-- Deleted by EXPLICIT username list only — never by date.
--
-- RUN ORDER: run this in the Supabase SQL Editor AFTER
-- login_logs_v1.sql and fee_empty_v1.sql (same deploy). Run ONCE.
-- The script first shows the verification counts, then a guard block
-- aborts the whole transaction (nothing is deleted) if any of the 50
-- has activity rows, if any of them is an admin, or if the count of
-- the 50 present is neither 50 (first run) nor 0 (already deleted).
-- Expected result on a first run: 50 rows deleted, students total 239
-- (289 - 50). Re-running it afterwards deletes 0 rows (the guard sees
-- 0 present and lets the no-op DELETE through).

BEGIN;

-- ============ 1. VERIFICATION (read-only — review these first) ============
-- How many of the 50 usernames are present? Expect 50 (0 if already run).
SELECT 'accounts_present' AS check, COUNT(*) AS n
FROM students
WHERE username IN (
  'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
  'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
  'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
  'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
  'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
  'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
  'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
  'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
  'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
  'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
'testuser01', 'admintest01', 'flagtest1', 'rozgar'
);

-- Activity rows belonging to any of the 50. Expect 0 in every table.
SELECT 'activity_quiz_attempts' AS check, COUNT(*) AS n
FROM quiz_attempts
WHERE student_id IN (SELECT id FROM students WHERE username IN (
  'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
  'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
  'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
  'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
  'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
  'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
  'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
  'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
  'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
  'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
'testuser01', 'admintest01', 'flagtest1', 'rozgar'
));
SELECT 'activity_results' AS check, COUNT(*) AS n
FROM results
WHERE student_id IN (SELECT id FROM students WHERE username IN (
  'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
  'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
  'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
  'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
  'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
  'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
  'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
  'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
  'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
  'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
'testuser01', 'admintest01', 'flagtest1', 'rozgar'
));
SELECT 'activity_progress' AS check, COUNT(*) AS n
FROM progress
WHERE student_id IN (SELECT id FROM students WHERE username IN (
  'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
  'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
  'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
  'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
  'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
  'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
  'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
  'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
  'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
  'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
'testuser01', 'admintest01', 'flagtest1', 'rozgar'
));
SELECT 'activity_chat_messages' AS check, COUNT(*) AS n
FROM chat_messages
WHERE student_id IN (SELECT id FROM students WHERE username IN (
  'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
  'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
  'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
  'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
  'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
  'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
  'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
  'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
  'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
  'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
'testuser01', 'admintest01', 'flagtest1', 'rozgar'
));

-- ============ 2. GUARD (aborts the transaction if anything is off) ============
-- login_logs is NOT checked here: that table is created by
-- login_logs_v1.sql in this same deploy and the feature was never live,
-- so it cannot hold rows for these accounts.
DO $$
DECLARE
  v_present int;
  v_activity int;
BEGIN
  SELECT COUNT(*) INTO v_present FROM students WHERE username IN (
    'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
    'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
    'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
    'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
    'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
    'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
    'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
    'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
    'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
    'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
  'testuser01', 'admintest01', 'flagtest1', 'rozgar'
  );
  IF v_present NOT IN (0, 50) THEN
    RAISE EXCEPTION 'Expected 50 accounts present (or 0 if already deleted), found % — stop and check before deleting.', v_present;
  END IF;

  IF EXISTS (
    SELECT 1 FROM students WHERE username IN (
      'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
      'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
      'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
      'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
      'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
      'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
      'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
      'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
      'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
      'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
    'testuser01', 'admintest01', 'flagtest1', 'rozgar'
    ) AND role = 'admin'
  ) THEN
    RAISE EXCEPTION 'One of the 50 usernames is an admin account — stop, do not delete.';
  END IF;

  SELECT COUNT(*) INTO v_activity FROM (
    SELECT student_id FROM quiz_attempts WHERE student_id IN (SELECT id FROM students WHERE username IN (
      'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
      'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
      'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
      'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
      'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
      'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
      'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
      'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
      'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
      'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
    'testuser01', 'admintest01', 'flagtest1', 'rozgar'
    ))
    UNION ALL
    SELECT student_id FROM results WHERE student_id IN (SELECT id FROM students WHERE username IN (
      'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
      'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
      'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
      'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
      'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
      'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
      'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
      'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
      'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
      'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
    'testuser01', 'admintest01', 'flagtest1', 'rozgar'
    ))
    UNION ALL
    SELECT student_id FROM progress WHERE student_id IN (SELECT id FROM students WHERE username IN (
      'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
      'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
      'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
      'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
      'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
      'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
      'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
      'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
      'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
      'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
    'testuser01', 'admintest01', 'flagtest1', 'rozgar'
    ))
    UNION ALL
    SELECT student_id FROM chat_messages WHERE student_id IN (SELECT id FROM students WHERE username IN (
      'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
      'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
      'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
      'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
      'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
      'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
      'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
      'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
      'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
      'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
    'testuser01', 'admintest01', 'flagtest1', 'rozgar'
    ))
    UNION ALL
    SELECT student_id FROM chat_reactions WHERE student_id IN (SELECT id FROM students WHERE username IN (
      'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
      'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
      'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
      'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
      'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
      'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
      'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
      'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
      'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
      'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
    'testuser01', 'admintest01', 'flagtest1', 'rozgar'
    ))
    UNION ALL
    SELECT student_id FROM chat_hidden WHERE student_id IN (SELECT id FROM students WHERE username IN (
      'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
      'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
      'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
      'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
      'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
      'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
      'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
      'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
      'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
      'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
    'testuser01', 'admintest01', 'flagtest1', 'rozgar'
    ))
    UNION ALL
    SELECT student_id FROM chat_mutes WHERE student_id IN (SELECT id FROM students WHERE username IN (
      'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
      'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
      'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
      'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
      'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
      'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
      'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
      'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
      'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
      'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
    'testuser01', 'admintest01', 'flagtest1', 'rozgar'
    ))
  ) s;
  IF v_activity > 0 THEN
    RAISE EXCEPTION 'These accounts have % activity rows — stop, do not delete.', v_activity;
  END IF;
END $$;

-- ============ 3. DELETE (explicit usernames only) ============
DELETE FROM students WHERE username IN (
  'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
  'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
  'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
  'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
  'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
  'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
  'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
  'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
  'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
  'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
'testuser01', 'admintest01', 'flagtest1', 'rozgar'
);

-- ============ 4. POST-DELETE CHECKS ============
-- None of the 50 may remain. Expect 0.
SELECT 'remaining_of_50' AS check, COUNT(*) AS n
FROM students
WHERE username IN (
  'Muhammadshabir', 'Mr.happy', 'Muhammadsufian3366', 'Syed_hasnain',
  'Mirani', 'alimehar7601', 'mhammad', 'asifriaz1299@gmail.com',
  'Shiphrah', 'AbdulRahman', 'mozam.ali', 'Farakh', 'Gulsherkhichi',
  'Khan', 'kuldeep.rohail', 'Ateeqanoor', 'Abbasi', 'Umna1807',
  'Sabir12', 'AzeemAnsari', 'Aziz', 'Rajput', 'Shayxn', 'Shanza',
  'hamzarafiq3131', 'Awahab', 'Kashi', 'Talha@123', 'Abdulkhan',
  'Hanan12', 'Babar_07', 'iwaleed82700', 'hussainrahi', 'Muskanyaseen',
  'Abduljaleel', 'Hasssnaaain', 'umermalikff2', 'Shaiku1',
  'Alishba.waqas', 'minhalali', 'Imhn013', 'MuhammadAhsaan0786',
  'javedalibugti', 'Aurangzeb', 'Imranhaiderathar@72', 'Samitanoli',
'testuser01', 'admintest01', 'flagtest1', 'rozgar'
);

-- Total students after the delete. Expect 239 (289 - 50).
SELECT 'total_students' AS check, COUNT(*) AS n FROM students;

COMMIT;
