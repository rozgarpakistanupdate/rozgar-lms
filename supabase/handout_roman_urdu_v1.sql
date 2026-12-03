-- ============================================================
-- Rozgar Pakistan Update LMS — ASF Act notes: Roman Urdu (text_ru)
-- Run ONCE in the Supabase SQL Editor during the wiring stage
-- (project iswnurrwxqqloncoddry).
-- Safe to re-run: each UPDATE only fills text_ru where it is NULL,
-- so it never overwrites an existing value.
-- 30 notes: ASF topics idx 0-9 (Lectures 1-9 + 100-MCQs video),
-- 3 notes each (note idx 0-2).
-- NOTE: topic 9 note texts still carry the OLD schedule dates
-- (17/18/19/20 Dec) from the original seed — translate as written;
-- dates are corrected in the wiring stage, not here.
-- ============================================================

-- Topic 0 — Lecture 1 (MCQs Q1-Q10)
UPDATE notes SET text_ru = $q$ASF ka matlab hai Airport Security Force — ye 1976 mein Act No. 77 of 1975 ke tehet bani.$q$
WHERE idx = 0 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 0) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$Headquarters Karachi mein hai. Motto hai 'Firm and Courteous' — usool par sakht, logon se narmi se. ASF Federal Government ka idara hai jo poore Pakistan mein kaam karta hai.$q$
WHERE idx = 1 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 0) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$ASF ke maujooda DG Maj Gen Shoaib Bin Akram hain — unhon ne 13 September 2025 ko command sambhali.$q$
WHERE idx = 2 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 0) AND text_ru IS NULL;

-- Topic 1 — Lecture 2 (MCQs Q11-Q20)
UPDATE notes SET text_ru = $q$ASF ke pehle DG Group Captain Muhammad Yahya Khan the. DG ki muddat teen saal hoti hai.$q$
WHERE idx = 0 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 1) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$ASF 1983 tak Civil Aviation ke under kaam karti rahi, phir Ministry of Defence ke saath attach ho gayi.$q$
WHERE idx = 1 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 1) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$ASF ne 2,870 personnel aur 7 airports se shuruaat ki thi; ab ye Pakistan ke 42 airports ki security karti hai.$q$
WHERE idx = 2 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 1) AND text_ru IS NULL;

-- Topic 2 — Lecture 3 (MCQs Q21-Q30)
UPDATE notes SET text_ru = $q$ASF Pakistan ke 25 operational airports ki security karti hai — 12 international aur 13 domestic.$q$
WHERE idx = 0 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 2) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$AVSEC ka matlab hai Aviation Security — ye human, technical aur system security — teenon par based hai.$q$
WHERE idx = 1 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 2) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$ASF airport ki hudood ke andar baghair warrant talashi le sakti hai aur giraftar bhi kar sakti hai.$q$
WHERE idx = 2 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 2) AND text_ru IS NULL;

-- Topic 3 — Lecture 4 (MCQs Q31-Q40)
UPDATE notes SET text_ru = $q$Airport mein dakhil hone wali gaari mein driver samait sirf teen afraad ki ijazat hai.$q$
WHERE idx = 0 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 3) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$Arrival par pick-up ki VIP lanes sirf Grade 20 aur us se oopar ke officers ke liye hain.$q$
WHERE idx = 1 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 3) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$Desi ghee aur shehad saman mein le jane ki ijazat nahi — ye liquids hain aur aag pakar sakte hain.$q$
WHERE idx = 2 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 3) AND text_ru IS NULL;

-- Topic 4 — Lecture 5 (MCQs Q41-Q50)
UPDATE notes SET text_ru = $q$ASF ka koi bhi ahelkar kisi musafir ya visitor se badtameezi nahi kar sakta.$q$
WHERE idx = 0 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 4) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$ICAO Annex 17 aviation security se mutaliq hai, Annex 18 khatarnak ashya (dangerous goods) se. Act mein aakhri tarmeem December 2012 mein hui.$q$
WHERE idx = 1 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 4) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$Sadr ne 13 December 1975 ko manzoori di; Gazette mein 18 December 1975 ko shaya hua.$q$
WHERE idx = 2 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 4) AND text_ru IS NULL;

-- Topic 5 — Lecture 6 (MCQs Q51-Q70)
UPDATE notes SET text_ru = $q$ASF Act 1975 mein 3 chapters, 2 schedules aur 22 sections hain.$q$
WHERE idx = 0 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 5) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$Section 5(1) ke mutabiq ASF ki administration DG ASF ki zimmedari hai.$q$
WHERE idx = 1 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 5) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$Section 6 talashi ka ikhtiyar deta hai; baghair warrant giraftari Section 6(1)(g) mein hai.$q$
WHERE idx = 2 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 5) AND text_ru IS NULL;

-- Topic 6 — Lecture 7 (MCQs Q71-Q80)
UPDATE notes SET text_ru = $q$ASF officer ki raah mein rukawat dalne par aik saal tak qaid aur jurmana bhi ho sakta hai.$q$
WHERE idx = 0 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 6) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$Section 8 indemnity (tahaffuz) se mutaliq hai; Section 9 mein Federal Government apne ikhtiyarat delegate (sonp) karti hai.$q$
WHERE idx = 1 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 6) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$Airport parking fee na dena ASF Act ke tehet jurm NAHI hai.$q$
WHERE idx = 2 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 6) AND text_ru IS NULL;

-- Topic 7 — Lecture 8 (MCQs Q81-Q90)
UPDATE notes SET text_ru = $q$Chapter 2 ASF ki tashkil, maintenance aur administration se mutaliq hai.$q$
WHERE idx = 0 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 7) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$Section 4 ke tehet Federal Government DG appoint karti hai aur force ki taadad aur ranks tay karti hai.$q$
WHERE idx = 1 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 7) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$Section 11 ke tehet rules banane ka ikhtiyar DG ko delegate (sonp) nahi kiya ja sakta.$q$
WHERE idx = 2 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 7) AND text_ru IS NULL;

-- Topic 8 — Lecture 9 (MCQs Q91-Q100)
UPDATE notes SET text_ru = $q$Section 11: Federal Government rules banati hai. Section 12: DG regulations banata hai — Federal Government ki tehreeri manzoori se.$q$
WHERE idx = 0 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 8) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$'Cargo' wo saman hai jo jahaaz par baghair saathi ke bheja jata hai; 'mail' postal authority ki dak (postal articles) hai.$q$
WHERE idx = 1 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 8) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$ASF ke kisi ahelkar ko 90 din se zyada ki saza ho to wo khud-ba-khud naukri se nikal (dismiss) ho jata hai.$q$
WHERE idx = 2 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 8) AND text_ru IS NULL;

-- Topic 9 — 100 MCQs, Full Video (Q1-Q100)
UPDATE notes SET text_ru = $q$Ye Lectures 1–9 ki mukammal video hai — saare 100 MCQs aik hi video mein.$q$
WHERE idx = 0 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 9) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$Isay Thursday 17 December ko dekho — ASF Act ki mukammal revision ke liye.$q$
WHERE idx = 1 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 9) AND text_ru IS NULL;
UPDATE notes SET text_ru = $q$Is video ke baad: Friday 18 aur Saturday 19 December ko full revision, phir Sunday 20 December ko Mock Test 2.$q$
WHERE idx = 2 AND topic_id = (SELECT id FROM topics WHERE subject_id = 'asf' AND idx = 9) AND text_ru IS NULL;
