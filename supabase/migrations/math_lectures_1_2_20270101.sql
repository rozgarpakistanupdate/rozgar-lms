-- Math Lectures 1-2 seed (2027-01-01)
-- Lecture 1: BODMAS and Number System (opens 2027-01-01, YouTube zbpljAb4WAw)
-- Lecture 2: Fractions, Decimals and Units (opens 2027-01-02, YouTube AoIwAjWUdhY)
-- Idempotent: safe to run again. Only maths topics idx 0 and 1 are touched.
-- Run in Supabase SQL editor.

BEGIN;

-- 1. Topics idx 0 and 1: titles + open dates (create if missing, else update)
INSERT INTO topics (subject_id, idx, title, topic_date) VALUES
  ('maths', 0, 'Lecture 1 — BODMAS and Number System', '2027-01-01'),
  ('maths', 1, 'Lecture 2 — Fractions, Decimals and Units', '2027-01-02')
ON CONFLICT (subject_id, idx) DO UPDATE
  SET title = EXCLUDED.title, topic_date = EXCLUDED.topic_date;

-- 2. Remove any old extra lectures on these two topics (keep idx 0 only)
DELETE FROM lectures
WHERE idx > 0
  AND topic_id IN (SELECT id FROM topics WHERE subject_id = 'maths' AND idx IN (0, 1));

-- 3. Lecture idx 0 on each topic (YouTube only, no Drive/Wistia)
INSERT INTO lectures (topic_id, idx, title, duration, youtube_id, drive_link, wistia_link, open_date) VALUES
  ((SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0,
   'Math Lecture 1 — BODMAS and Number System', NULL, 'zbpljAb4WAw', NULL, NULL, '2027-01-01'),
  ((SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 0,
   'Math Lecture 2 — Fractions, Decimals and Units', NULL, 'AoIwAjWUdhY', NULL, NULL, '2027-01-02')
ON CONFLICT (topic_id, idx) DO UPDATE
  SET title = EXCLUDED.title, duration = EXCLUDED.duration,
      youtube_id = EXCLUDED.youtube_id, drive_link = EXCLUDED.drive_link,
      wistia_link = EXCLUDED.wistia_link, open_date = EXCLUDED.open_date;

-- 4. Notes: replace all notes on these two topics
DELETE FROM notes
WHERE topic_id IN (SELECT id FROM topics WHERE subject_id = 'maths' AND idx IN (0, 1));


-- Notes: Lecture 1 (12 key points)
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, $q$BODMAS Order: Brackets, Of (powers), Division, Multiplication, Addition, Subtraction. Solve in this order, not left to right. Example: 8 + 4 x 3 = 8 + 12 = 20.$q$, $q$BODMAS ki tartib yaad rakhein: pehle Bracket, phir Of (power), phir Taqseem (Division), Zarb (Multiplication), Jama (Addition), Aakhir mein Tafreeq (Subtraction).$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 1, $q$Brackets: Solve the innermost bracket first: ( ) then { } then [ ]. Example: (15 - 3) / (2 + 1) = 12 / 3 = 4.$q$, $q$Bracket sab se pehle hal karein, andar wali bracket pehle. Misal: (15 - 3) / (2 + 1) = 4.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 2, $q$Signed Numbers: Same signs give plus, different signs give minus. (-6) x (-4) = +24, (-6) x (+4) = -24, -7 + 12 = 5.$q$, $q$Ek jaisay sign hon to jawab plus, mukhtalif sign hon to minus. Minus x Minus = Plus hamesha yaad rakhein.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 3, $q$Even and Odd Numbers: Even numbers end in 0, 2, 4, 6, 8 and divide exactly by 2. Odd numbers end in 1, 3, 5, 7, 9.$q$, $q$Even number 2 par poora taqseem ho jata hai (0,2,4,6,8 par khatam). Odd number 1,3,5,7,9 par khatam hota hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 4, $q$Prime and Composite: A prime number has only two factors, 1 and itself (2, 3, 5, 7, 11, 13...). 2 is the only even prime. 1 is neither prime nor composite.$q$, $q$Prime number ke sirf 2 factors hotay hain: 1 aur khud wo number. 2 wahid even prime hai. 1 na prime hai na composite.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 5, $q$Divisibility Rules: By 2 - last digit even. By 3 - sum of digits divisible by 3. By 5 - ends in 0 or 5. By 9 - sum of digits divisible by 9. By 10 - ends in 0.$q$, $q$3 se taqseem check karne ke liye digits ka majmua (sum) dekhein, agar sum 3 se taqseem ho to number bhi hoga. 9 ke liye bhi yahi rule hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 6, $q$Factors and Multiples: Factors divide a number exactly (factors of 12: 1, 2, 3, 4, 6, 12). Multiples are the times table (multiples of 7: 7, 14, 21, 28, 35, 42...).$q$, $q$Factor wo number hai jo poora taqseem kar de. Multiple pahara (table) wale numbers hain, jaise 7 ke multiples 7, 14, 21, 28...$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 7, $q$HCF (Highest Common Factor): The largest number dividing all given numbers exactly. HCF of 18 and 24 is 6. HCF of 12, 18 and 30 is 6.$q$, $q$HCF sab se bara number hai jo tamam numbers ko poora taqseem kar de. 18 aur 24 ka HCF 6 hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 8, $q$LCM (Lowest Common Multiple): The smallest number that is a multiple of all given numbers. LCM of 6 and 8 is 24. LCM of 4, 6 and 9 is 36.$q$, $q$LCM sab se chhota number hai jo tamam numbers ke pahare mein aaye. 6 aur 8 ka LCM 24 hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 9, $q$Squares and Cubes: Square = number x itself (12 squared = 144). Cube = number x itself x itself (7 cubed = 343). Learn squares 1-25 and cubes 1-10.$q$, $q$Square matlab number ko khud se zarb, cube matlab teen dafa zarb. 1 se 25 tak squares aur 1 se 10 tak cubes yaad kar lein.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 10, $q$Square Root and Cube Root: Square root of 144 is 12. Cube root of 343 is 7. Root is the reverse of square and cube.$q$, $q$Square root square ka ulta hai: 144 ka square root 12. Cube root cube ka ulta hai: 343 ka cube root 7.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 11, $q$Roman Numerals: I=1, V=5, X=10, L=50, C=100, D=500, M=1000. Smaller before bigger means subtract: IV=4, IX=9, XL=40, XLIX=49.$q$, $q$Roman numerals: I=1, V=5, X=10, L=50, C=100. Chhota number bare se pehle aaye to minus hota hai, jaise XLIX = 49.$q$);

-- Notes: Lecture 2 (12 key points)
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 0, $q$Proper, Improper and Mixed Fractions: Proper - numerator smaller than denominator (3/5). Improper - numerator bigger (7/4). Mixed - whole number with fraction (1 3/4). 7/4 = 1 3/4.$q$, $q$Proper fraction mein upar wala number chhota hota hai (3/5). Improper mein upar wala bara (7/4). Mixed mein poora number saath hota hai (1 3/4).$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, $q$Adding and Subtracting Fractions: First make denominators equal (take LCM), then add or subtract numerators. 1/2 + 1/3 = 3/6 + 2/6 = 5/6.$q$, $q$Fraction jama ya minus karne se pehle neeche wale number (denominator) barabar karein, phir upar wale jama/minus karein.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 2, $q$Multiplying Fractions: Multiply numerator by numerator and denominator by denominator, then simplify. 2/3 x 9/10 = 18/30 = 3/5.$q$, $q$Zarb mein upar ko upar se aur neeche ko neeche se zarb dein, phir chhota (simplify) kar lein.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 3, $q$Dividing Fractions: Turn the second fraction upside down (reciprocal) and multiply. 3/5 / 3/10 = 3/5 x 10/3 = 2.$q$, $q$Taqseem mein doosri fraction ko ulta karke zarb de dein. Yahi sab se aham rule hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 4, $q$Comparing Fractions: Convert to decimals or cross-multiply. 2/3=0.67, 3/5=0.60, 5/8=0.625, 7/10=0.70, so 7/10 is the largest.$q$, $q$Fraction bara chhota check karne ke liye decimal mein badal lein ya cross-multiply karein.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 5, $q$Simplifying Fractions: Divide numerator and denominator by their HCF. 18/24: HCF is 6, so 18/24 = 3/4.$q$, $q$Simplify karne ke liye upar neeche dono ko un ke HCF se taqseem karein. 18/24 = 3/4.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 6, $q$Fraction, Decimal and Percent: 3/4 = 0.75 = 75%. 2/5 = 0.40 = 40%. To make percent, multiply by 100. 35% = 0.35.$q$, $q$Fraction ko percent banane ke liye 100 se zarb dein. 2/5 = 40%, aur 35% = 0.35 hota hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 7, $q$Recurring Decimals: 1/3 = 0.333... the 3 repeats forever. 2/3 = 0.666... Such decimals are called recurring decimals.$q$, $q$1/3 = 0.333... jahan 3 baar baar aata hai, isay recurring decimal kehte hain.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 8, $q$Decimal Multiplication and Division: 0.6 x 0.5 = 0.30 (count decimal places). 4.8 / 0.8 = 6 (remove decimals from both numbers).$q$, $q$Decimal zarb mein decimal ke baad wale digits gin kar point lagayein. Taqseem mein dono numbers se decimal khatam karke hal karein.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 9, $q$Length and Weight: 1 km = 1000 m, 1 m = 100 cm, 1 kg = 1000 g. So 2.5 km = 2500 m and 3.5 kg = 3500 g.$q$, $q$1 kilometre = 1000 metre, 1 metre = 100 centimetre, 1 kilogram = 1000 gram. Bare se chhote mein jayein to zarb dein.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 10, $q$Capacity and Time: 1 litre = 1000 ml, 1 hour = 60 minutes, 1 minute = 60 seconds. So 2 litres = 2000 ml and 2.5 hours = 150 minutes.$q$, $q$1 litre = 1000 millilitre, 1 ghanta = 60 minute. 2.5 ghante = 150 minute hotay hain.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 11, $q$Dozen and Paisa: 1 dozen = 12, so 3 dozen = 36. Rs 1 = 100 paisa, so 450 paisa = Rs 4.50 and Rs 7.50 = 750 paisa.$q$, $q$1 darjan = 12, 3 darjan = 36. 1 rupay = 100 paisay, is liye 450 paisay = Rs 4.50.$q$);

-- 5. Questions: replace lecture questions for topic_idx 0 and 1
DELETE FROM questions
WHERE subject_id = 'maths' AND kind = 'lecture' AND topic_idx IN (0, 1);


-- Questions: Lecture 1 (20 MCQs)
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 0, $q$8 + 4 x 3 = ?$q$, $q$["36", "20", "24", "12"]$q$::jsonb, 1, $q$By BODMAS, multiplication comes before addition: 4 x 3 = 12, then 8 + 12 = 20.$q$, $q$BODMAS ke mutabiq pehle zarb: 4 x 3 = 12, phir 8 + 12 = 20.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 1, $q$24 / 4 + 2 x 3 = ?$q$, $q$["10", "12", "18", "36"]$q$::jsonb, 1, $q$Division and multiplication first: 24 / 4 = 6 and 2 x 3 = 6, then 6 + 6 = 12.$q$, $q$Pehle taqseem aur zarb: 24 / 4 = 6, 2 x 3 = 6, phir 6 + 6 = 12.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 2, $q$(15 - 3) / (2 + 1) = ?$q$, $q$["6", "3", "4", "12"]$q$::jsonb, 2, $q$Brackets first: (15 - 3) = 12 and (2 + 1) = 3, then 12 / 3 = 4.$q$, $q$Pehle bracket hal karein: 12 / 3 = 4.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 3, $q$5 + 3 squared x 2 = ?$q$, $q$["64", "23", "31", "17"]$q$::jsonb, 1, $q$Power first: 3 squared = 9, then 9 x 2 = 18, then 5 + 18 = 23.$q$, $q$Pehle power: 3 ka square 9, phir 9 x 2 = 18, phir 5 + 18 = 23.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 4, $q$-7 + 12 = ?$q$, $q$["-5", "19", "5", "-19"]$q$::jsonb, 2, $q$Different signs: subtract and keep the sign of the bigger number: 12 - 7 = 5.$q$, $q$Mukhtalif sign hon to minus karein aur bare number ka sign rakhein: 12 - 7 = 5.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 5, $q$(-6) x (-4) = ?$q$, $q$["-24", "24", "-10", "10"]$q$::jsonb, 1, $q$Minus multiplied by minus gives plus: 6 x 4 = 24.$q$, $q$Minus x Minus = Plus, is liye jawab 24 hai.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 6, $q$Which of the following is an even number?$q$, $q$["47", "58", "63", "91"]$q$::jsonb, 1, $q$58 ends in 8 and divides exactly by 2, so it is even.$q$, $q$58, 8 par khatam hota hai aur 2 se poora taqseem hota hai, is liye even hai.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 7, $q$Which of the following is a prime number?$q$, $q$["21", "29", "33", "39"]$q$::jsonb, 1, $q$29 has only two factors, 1 and 29. 21, 33 and 39 are all divisible by 3.$q$, $q$29 ke sirf 2 factors hain, 1 aur 29. Baaki teeno 3 se taqseem ho jate hain.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 8, $q$Which number is neither prime nor composite?$q$, $q$["0", "1", "2", "4"]$q$::jsonb, 1, $q$1 has only one factor, so it is neither prime nor composite.$q$, $q$1 ka sirf ek factor hai, is liye wo na prime hai na composite.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 9, $q$Which number is divisible by 3?$q$, $q$["124", "135", "142", "151"]$q$::jsonb, 1, $q$Sum of digits of 135 is 1 + 3 + 5 = 9, which is divisible by 3, so 135 is divisible by 3.$q$, $q$135 ke digits ka sum 9 hai jo 3 se taqseem hota hai, is liye 135 bhi 3 se taqseem hoga.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 10, $q$Which number is divisible by 9?$q$, $q$["123", "234", "345", "456"]$q$::jsonb, 1, $q$Sum of digits of 234 is 2 + 3 + 4 = 9, divisible by 9, so 234 is divisible by 9.$q$, $q$234 ke digits ka sum 9 hai, is liye 234, 9 se poora taqseem hota hai.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 11, $q$Which of the following is a factor of 36?$q$, $q$["8", "9", "14", "15"]$q$::jsonb, 1, $q$36 / 9 = 4 exactly, so 9 is a factor of 36.$q$, $q$36 / 9 = 4 poora aata hai, is liye 9, 36 ka factor hai.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 12, $q$Which of the following is a multiple of 7?$q$, $q$["32", "42", "48", "54"]$q$::jsonb, 1, $q$7 x 6 = 42, so 42 is a multiple of 7.$q$, $q$7 x 6 = 42, is liye 42, 7 ka multiple hai.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 13, $q$HCF of 18 and 24 is:$q$, $q$["4", "6", "8", "12"]$q$::jsonb, 1, $q$Factors of 18: 1, 2, 3, 6, 9, 18. Factors of 24: 1, 2, 3, 4, 6, 8, 12, 24. Largest common factor is 6.$q$, $q$18 aur 24 ka sab se bara mushtarika factor 6 hai.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 14, $q$LCM of 6 and 8 is:$q$, $q$["12", "16", "24", "48"]$q$::jsonb, 2, $q$Multiples of 6: 6, 12, 18, 24. Multiples of 8: 8, 16, 24. Smallest common multiple is 24.$q$, $q$6 aur 8 ke paharon mein sab se pehla mushtarika number 24 hai.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 15, $q$HCF of 12, 18 and 30 is:$q$, $q$["3", "6", "9", "12"]$q$::jsonb, 1, $q$6 divides 12, 18 and 30 exactly, and no larger number divides all three.$q$, $q$6 teeno numbers ko poora taqseem karta hai aur is se bara koi number teeno ko nahi karta.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 16, $q$LCM of 4, 6 and 9 is:$q$, $q$["18", "24", "36", "72"]$q$::jsonb, 2, $q$36 is the smallest number divisible by 4, 6 and 9 all.$q$, $q$36 sab se chhota number hai jo 4, 6 aur 9 teeno se taqseem hota hai.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 17, $q$Square root of 144 is:$q$, $q$["11", "12", "14", "16"]$q$::jsonb, 1, $q$12 x 12 = 144, so the square root of 144 is 12.$q$, $q$12 x 12 = 144, is liye 144 ka square root 12 hai.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 18, $q$Cube root of 343 is:$q$, $q$["6", "7", "8", "9"]$q$::jsonb, 1, $q$7 x 7 x 7 = 343, so the cube root of 343 is 7.$q$, $q$7 x 7 x 7 = 343, is liye 343 ka cube root 7 hai.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 0), 0, 'lecture', 19, $q$Roman numeral for 49 is:$q$, $q$["IL", "XLIX", "XXXXIX", "LIX"]$q$::jsonb, 1, $q$49 = 40 + 9 = XL + IX = XLIX.$q$, $q$49 = 40 + 9, Roman mein XL + IX = XLIX.$q$);

-- Questions: Lecture 2 (20 MCQs)
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 0, $q$Which of the following is a proper fraction?$q$, $q$["5/3", "3/5", "7/4", "9/2"]$q$::jsonb, 1, $q$In a proper fraction the numerator is smaller than the denominator: 3/5.$q$, $q$Proper fraction mein upar wala number neeche wale se chhota hota hai: 3/5.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 1, $q$7/4 written as a mixed fraction is:$q$, $q$["1 1/4", "1 3/4", "2 1/4", "1 2/4"]$q$::jsonb, 1, $q$7 / 4 = 1 whole and 3 remaining, so 7/4 = 1 3/4.$q$, $q$7 ko 4 se taqseem karein to 1 poora aur 3 baqi, yani 1 3/4.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 2, $q$1/2 + 1/3 = ?$q$, $q$["2/5", "5/6", "1/6", "3/5"]$q$::jsonb, 1, $q$LCM of 2 and 3 is 6: 3/6 + 2/6 = 5/6.$q$, $q$Denominator barabar karein: 3/6 + 2/6 = 5/6.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 3, $q$3/4 - 1/6 = ?$q$, $q$["2/10", "7/12", "5/12", "1/2"]$q$::jsonb, 1, $q$LCM of 4 and 6 is 12: 9/12 - 2/12 = 7/12.$q$, $q$Denominator 12 karein: 9/12 - 2/12 = 7/12.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 4, $q$2/3 x 9/10 = ?$q$, $q$["18/13", "3/5", "11/30", "5/3"]$q$::jsonb, 1, $q$2 x 9 = 18 and 3 x 10 = 30, simplify 18/30 = 3/5.$q$, $q$Upar upar, neeche neeche zarb: 18/30, simplify karke 3/5.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 5, $q$3/5 / 3/10 = ?$q$, $q$["9/50", "1/2", "2", "3/2"]$q$::jsonb, 2, $q$Turn the second fraction upside down and multiply: 3/5 x 10/3 = 30/15 = 2.$q$, $q$Doosri fraction ulta karke zarb dein: 3/5 x 10/3 = 2.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 6, $q$Which fraction is the largest?$q$, $q$["2/3", "3/5", "5/8", "7/10"]$q$::jsonb, 3, $q$In decimals: 2/3 = 0.67, 3/5 = 0.60, 5/8 = 0.625, 7/10 = 0.70. Largest is 7/10.$q$, $q$Decimal mein 7/10 = 0.70 sab se bara hai.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 7, $q$18/24 in simplest form is:$q$, $q$["9/12", "6/8", "3/4", "2/3"]$q$::jsonb, 2, $q$Divide numerator and denominator by HCF 6: 18/24 = 3/4.$q$, $q$Upar neeche dono ko 6 se taqseem karein: 3/4.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 8, $q$0.75 written as a fraction is:$q$, $q$["3/4", "7/10", "75/10", "1/4"]$q$::jsonb, 0, $q$0.75 = 75/100 = 3/4 after simplifying.$q$, $q$0.75 = 75/100, simplify karke 3/4.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 9, $q$2/5 as a percentage is:$q$, $q$["25%", "40%", "45%", "20%"]$q$::jsonb, 1, $q$2/5 x 100 = 40, so 2/5 = 40%.$q$, $q$2/5 ko 100 se zarb dein: 40%.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 10, $q$35% written as a decimal is:$q$, $q$["3.5", "0.35", "0.035", "35.0"]$q$::jsonb, 1, $q$35% = 35/100 = 0.35.$q$, $q$35% = 35/100 = 0.35.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 11, $q$1/3 written as a decimal is:$q$, $q$["0.3", "0.33 exactly", "0.333... recurring", "3.33"]$q$::jsonb, 2, $q$1 / 3 = 0.333... where 3 repeats forever, a recurring decimal.$q$, $q$1/3 = 0.333... jahan 3 baar baar aata hai, ye recurring decimal hai.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 12, $q$0.6 x 0.5 = ?$q$, $q$["3.0", "0.30", "0.11", "1.1"]$q$::jsonb, 1, $q$6 x 5 = 30, with two decimal places in total: 0.30.$q$, $q$6 x 5 = 30, decimal ki 2 jagah gin kar jawab 0.30.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 13, $q$4.8 / 0.8 = ?$q$, $q$["0.6", "6", "60", "4"]$q$::jsonb, 1, $q$Remove decimals from both: 48 / 8 = 6.$q$, $q$Dono se decimal khatam karein: 48 / 8 = 6.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 14, $q$2.5 kilometres = ? metres$q$, $q$["250 m", "2500 m", "25 m", "25000 m"]$q$::jsonb, 1, $q$1 km = 1000 m, so 2.5 km = 2.5 x 1000 = 2500 m.$q$, $q$1 km = 1000 m, is liye 2.5 km = 2500 m.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 15, $q$3.5 kilograms = ? grams$q$, $q$["350 g", "3500 g", "35 g", "35000 g"]$q$::jsonb, 1, $q$1 kg = 1000 g, so 3.5 kg = 3500 g.$q$, $q$1 kg = 1000 g, is liye 3.5 kg = 3500 g.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 16, $q$2 litres = ? millilitres$q$, $q$["200 ml", "2000 ml", "20 ml", "20000 ml"]$q$::jsonb, 1, $q$1 litre = 1000 ml, so 2 litres = 2000 ml.$q$, $q$1 litre = 1000 ml, is liye 2 litre = 2000 ml.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 17, $q$2.5 hours = ? minutes$q$, $q$["125 minutes", "150 minutes", "250 minutes", "90 minutes"]$q$::jsonb, 1, $q$1 hour = 60 minutes, so 2.5 x 60 = 150 minutes.$q$, $q$1 ghanta = 60 minute, 2.5 x 60 = 150 minute.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 18, $q$3 dozen = ?$q$, $q$["30", "36", "24", "48"]$q$::jsonb, 1, $q$1 dozen = 12, so 3 dozen = 3 x 12 = 36.$q$, $q$1 darjan = 12, 3 darjan = 36.$q$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES (
  'maths', (SELECT id FROM topics WHERE subject_id = 'maths' AND idx = 1), 1, 'lecture', 19, $q$450 paisa = ?$q$, $q$["Rs 45", "Rs 4.50", "Rs 0.45", "Rs 450"]$q$::jsonb, 1, $q$Rs 1 = 100 paisa, so 450 paisa = 450 / 100 = Rs 4.50.$q$, $q$100 paisay = 1 rupay, is liye 450 paisay = Rs 4.50.$q$);

-- Handout PDFs (Drive)
DELETE FROM handouts WHERE subject_id='maths' AND topic_idx IN (0,1);
INSERT INTO handouts (subject_id, topic_idx, title, file_url) VALUES
 ('maths',0,'Math Lecture 1 Handout - BODMAS and Number System','https://drive.google.com/file/d/1gMM4uoapJx0i9XmxW8Yq1TJRCZaMyvTj/view'),
 ('maths',1,'Math Lecture 2 Handout - Fractions, Decimals and Units','https://drive.google.com/file/d/1-efGTExqBVdeTtdYsOkbQg-OZV3IR6gx/view');

COMMIT;

-- Verification (run after, expect: topics 2, lectures 2, notes 12 + 12, questions 20 + 20):
-- SELECT idx, title, topic_date FROM topics WHERE subject_id = 'maths' AND idx IN (0, 1) ORDER BY idx;
-- SELECT t.idx, l.title, l.youtube_id, l.open_date FROM lectures l JOIN topics t ON t.id = l.topic_id
--   WHERE t.subject_id = 'maths' AND t.idx IN (0, 1) ORDER BY t.idx, l.idx;
-- SELECT t.idx, COUNT(*) AS notes FROM notes n JOIN topics t ON t.id = n.topic_id
--   WHERE t.subject_id = 'maths' AND t.idx IN (0, 1) GROUP BY t.idx ORDER BY t.idx;
-- SELECT topic_idx, COUNT(*) AS questions FROM questions
--   WHERE subject_id = 'maths' AND kind = 'lecture' AND topic_idx IN (0, 1)
--   GROUP BY topic_idx ORDER BY topic_idx;
