-- Pak Study L5/L6/L7 wistia_link held share IDs, not embed IDs ("Media not found")
UPDATE lectures SET wistia_link = 'https://fast.wistia.net/embed/iframe/ut1q9m1smn' WHERE title = 'Pak Study Lecture 5';
UPDATE lectures SET wistia_link = 'https://fast.wistia.net/embed/iframe/c401ootqad' WHERE title = 'Pak Study Lecture 6';
UPDATE lectures SET wistia_link = 'https://fast.wistia.net/embed/iframe/05t0a0j2ph' WHERE title = 'Pak Study Lecture 7';
SELECT title, wistia_link FROM lectures WHERE title LIKE 'Pak Study Lecture %' ORDER BY title;
