-- ============================================================
-- English handout notes — seed from seed/handouts/*.md
-- (one notes row per numbered section of each lecture handout).
-- Run ONCE in the Supabase SQL Editor, AFTER
-- supabase/migrations/schedule_restructure_v1.sql (it replaces the
-- English topics/lectures). Re-running deletes + re-inserts the
-- same 40 rows. The Complete Handout is built in the LMS from
-- these notes + each lecture's MCQs — it needs no extra rows.
-- The english-complete-handout.md extras (20-point revision list,
-- exam tips) are NOT in this file; they live in the .md only.
-- ============================================================
BEGIN;
DELETE FROM notes WHERE topic_id IN (SELECT id FROM topics WHERE subject_id = 'english');
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 0), 0, $q$What are Parts of Speech?: Every word in English belongs to one of eight parts of speech:
1. Noun
2. Pronoun
3. Adjective
4. Verb
5. Adverb
6. Preposition
7. Conjunction
8. Interjection
This lecture covers the first three: Noun, Pronoun and Adjective.
Lecture 2 covers Adverb, Preposition, Conjunction and Interjection.$q$, $q$Har lafz kisi na kisi part of speech mein aata hai — kul 8 hain. Is lecture mein pehle teen seekhenge: Noun, Pronoun aur Adjective.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 0), 1, $q$Noun: A noun is the name of a person, place, thing, quality or idea.
Kinds of Noun:
Kind — Meaning — Examples
Proper Noun — The special name of a particular person, place or thing. Always begins with a capital letter. — Lahore, Allama Iqbal, Sialkot, Pakistan
Common Noun — A general name for a person, place or thing of the same class. — city, boy, book, student
Collective Noun — The name of a group of persons or things taken together. — crowd, team, army, class
Material Noun — The name of a material or substance. — gold, iron, water, milk
Abstract Noun — The name of a quality, feeling or idea — something that cannot be seen or touched. — bravery, honesty, sadness, love
Cases of Noun:
Case — Meaning — Example
Nominative — The noun is the subject of the verb. — Ali went to school.
Objective — The noun is the object of the verb or preposition. — I saw Ali.
Possessive — The noun shows ownership (with 's or s'). — Ali's book.
Appositive — A noun placed beside another noun to explain it. — Allama Iqbal, the Poet of the East, was born in Sialkot.$q$, $q$Noun kisi shakhs, jagah, cheez, khoobi ya khayal ka naam hai. Proper Noun khaas naam hota hai (Lahore), Common aam naam (city), Collective group ka naam (team), Material kisi cheez ka naam (gold), Abstract khoobi ya ehsas ka naam jo dikhai nahi deta (bravery). Case batata hai ke noun sentence mein kya kaam kar raha hai — subject (Nominative), object (Objective), malkiyat (Possessive — Ali's book), ya kisi noun ki wazahat (Appositive — the Poet of the East).$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 0), 2, $q$Pronoun: A pronoun is a word used in place of a noun (to avoid repeating the noun again and again).
Kinds of Pronoun:
Kind — Meaning — Examples
Personal — Stands for a person (I, we, you, he, she, it, they). — He is a good boy.
Possessive — Shows ownership (mine, yours, his, hers, ours, theirs). — This book is mine.
Demonstrative — Points to a person or thing (this, that, these, those). — This is my book.
Interrogative — Used to ask a question (who, whom, whose, what, which). — Who is your best friend?
Relative — Joins two clauses and refers back to a noun (who, which, that). — The book which I bought yesterday is mine.
Distributive — Refers to persons or things taken one at a time (each, either, neither). — Each student has a book.
Reflexive — Ends in -self / -selves and refers back to the subject. — He hurt himself.
Indefinite — Refers to a person or thing in a general way (some, any, all, few). — Some are happy.
Key examples from the lecture:
- "This book is mine." — mine = possessive pronoun
- "Each student has a book." — each = distributive pronoun
- "The book which I bought yesterday is mine." — which = relative pronoun
- "Who is your best friend?" — who = interrogative pronoun$q$, $q$Pronoun noun ki jagah aata hai taake baar baar noun na dohraya jaye. Personal (he, she), Possessive (mine), Demonstrative (this), Interrogative (who?), Relative (which), Distributive (each), Reflexive (himself), Indefinite (some). 'mine' malkiyat batata hai, 'each' aik aik ko, 'which' do jumlon ko jorta hai, 'who' sawal poochta hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 0), 3, $q$Adjective: An adjective is a word that describes or qualifies a noun or pronoun — it tells us more about it.
Kinds of Adjective:
Kind — Meaning — Examples
Quality — Shows the quality or kind (good, bad, intelligent, beautiful). — He is an intelligent student.
Quantity — Answers "how much?" (some, much, little, enough). — She has little money in her purse.
Number — Answers "how many?" or "in what order?" (two, first, many, few). — I have few books.
Demonstrative — Points to a noun (this, that, these, those). — This book is mine.
Interrogative — Used with a noun to ask a question (which, what, whose). — Which book do you want?
Possessive — Shows ownership (my, your, his, her, our, their). — My book is on the table.
Key examples from the lecture:
- "He is an intelligent student." — intelligent = adjective of quality
- "She has little money in her purse." — little = adjective of quantity
- "I have few books." — few = adjective of number$q$, $q$Adjective noun ya pronoun ki khoobi batata hai. Quality (kaisi?), Quantity (kitna?), Number (kitne?), Demonstrative (kaun sa?), Interrogative (sawal), Possessive (kis ka?). 'intelligent' khoobi batata hai, 'little' miqdar batata hai, 'few' taadad batata hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 0), 4, $q$Quick Revision Table: Word — Part of speech — Why
Lahore — Proper Noun — Special name of a city
bravery — Abstract Noun — A quality, cannot be seen or touched
mine — Possessive Pronoun — Shows ownership, stands for a noun
each — Distributive Pronoun — Refers to students one at a time
which (in "the book which I bought") — Relative Pronoun — Joins two clauses
who (in "Who is your best friend?") — Interrogative Pronoun — Asks a question
intelligent — Adjective of Quality — Describes the student
little — Adjective of Quantity — Answers "how much money?"
the Poet of the East — Appositive Case — Explains who Allama Iqbal was$q$, $q$Revision ke liye yaad rakho — Lahore Proper Noun hai, bravery Abstract Noun, mine Possessive Pronoun, each Distributive Pronoun, intelligent Adjective of Quality, little Adjective of Quantity, aur 'the Poet of the East' Appositive Case hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 0), 5, $q$Exam Tips (from the lecture): - In the ASF / PPSC English paper, about 13 out of 20 English MCQs are from Parts of Speech — this lecture is high-weight.
- Learn the definitions with one example each — most MCQs ask "identify the part of speech of the underlined word".
- Do not confuse adjective of quantity (how much — little, much, some) with adjective of number (how many — few, many, two, first).
- Appositive case is a favourite MCQ: a phrase beside a noun that explains it ("the Poet of the East").
Handout source: English Lecture 1 video transcript. Quiz for this lecture: 10 MCQs (see seed/mcqs/english-lecture-01-quiz.json).$q$, $q$Parts of Speech se taqreeban 13 MCQs aate hain — definition ek example ke saath yaad karo. Quantity (how much — little, much) aur Number (how many — few, many) mein farq yaad rakho, aur Appositive Case sab se zyada poocha jata hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 1), 0, $q$What this lecture covers: Lecture 1 covered Noun, Pronoun and Adjective. This lecture completes the eight parts of speech with the remaining four:
1. Adverb
2. Preposition
3. Conjunction
4. Interjection$q$, $q$Lecture 1 mein Noun, Pronoun aur Adjective seekhe — ab baaki chaar parts seekhenge: Adverb, Preposition, Conjunction aur Interjection.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 1), 1, $q$Adverb: An adverb is a word that modifies a verb, an adjective or another adverb — it tells us how, when, where or how much an action is done.
She speaks slowly. — "slowly" tells us HOW she speaks.
She ran fast. — "fast" tells us HOW she ran, so it is an adverb of manner.
Kinds of Adverb:
Kind — Question it answers — Examples
Manner — How? — slowly, fast, well, carefully, bravely
Time — When? — yesterday, today, now, soon, then, already
Place — Where? — here, there, everywhere, inside, outside
Frequency — How often? — always, never, often, seldom, daily
Degree — How much? / To what extent? — very, too, quite, almost, much
Key examples from the lecture:
- "She speaks slowly." — slowly = adverb of manner (how?)
- "Yesterday we went to Lahore." — yesterday = adverb of time (when?)
- "He is very tall." — very = adverb of degree (how much tall?)
- "She ran fast." — fast = adverb of manner
Exam trick: some words are both adjective and adverb. "Fast" is an adjective in "a fast car" (describes the noun car) but an adverb in "She ran fast" (modifies the verb ran). Always check what the word is doing in the sentence, not just the word itself.$q$, $q$Adverb verb, adjective ya adverb ko modify karta hai — batata hai kaise (slowly), kab (yesterday), kahan (here), kitni baar (always), ya kitna (very). 'fast' jaisa lafz kabhi adjective hota hai (a fast car) aur kabhi adverb (She ran fast) — lafz ko nahi, us ke kaam ko dekho.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 1), 2, $q$Preposition: A preposition is a word placed before a noun or pronoun to show its relation to another word in the sentence.
The laptop is on the table. — "on" shows the relation of "the laptop" to "the table".
I will meet you after lunch. — "after" shows the time of the meeting.
Kinds of Preposition:
Kind — Tells us — Examples
Place — Where? — in, on, under, above, between, near, beside
Time — When? — at, on, in, before, after, since, for, during
Direction / Movement — Where to? — to, into, towards, from, out of, through
Agent / Instrument — By whom / with what? — by, with
Prepositions of Time — the most-tested rule:
Preposition — Use — Example
at — Clock time, festivals — at 5 o'clock, at night, at Eid
on — Day / date — on Monday, on 14 August
in — Month / year / season — in December, in 2026, in summer
Key examples from the lecture:
- "The cat is under the table." — under = preposition of place
- "I will meet you after lunch." — after = preposition of time
- "The laptop is on the table." — on = preposition of place
Exam trick: "after" can be a preposition ("after lunch") or a conjunction ("after he came"). Check whether a noun follows it (preposition) or a full clause follows it (conjunction).$q$, $q$Preposition noun ya pronoun se pehle aata hai aur us ka doosre lafz se rishta batata hai — jagah (on the table), waqt (after lunch), direction (to, into). Waqt ke liye yaad rakho — at ghari ke waqt ke liye (at 5 o'clock), on din/tareekh ke liye (on Monday), in mahine/saal ke liye (in December, in 2026). 'after' ke baad noun aaye to preposition hai (after lunch), aur poora clause aaye to conjunction (after he came).$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 1), 3, $q$Conjunction: A conjunction is a word that joins words, phrases or clauses.
He came and sat down. — "and" joins "He came" and "sat down".
Kinds of Conjunction:
Kind — Meaning — Examples
Coordinating — Joins two equal parts — and, but, or, so, for, yet
Subordinating — Joins a dependent clause to a main clause — because, if, when, although, since
Correlative — Work in pairs — either...or, neither...nor, both...and, not only...but also
Key examples from the lecture:
- "He came and sat down." — and = coordinating conjunction
- "Neither Ali nor Ahmed came." — neither...nor = correlative conjunction
- "I stayed at home because it was raining." — because = subordinating conjunction$q$, $q$Conjunction lafzon ya jumlon ko jorta hai — Coordinating barabar hisse jorta hai (and, but), Subordinating dependent clause jorta hai (because, if), Correlative jore mein aate hain (either...or, neither...nor).$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 1), 4, $q$Interjection: An interjection is a word that expresses a sudden feeling or emotion — joy, sorrow, surprise, pain. It stands alone and is usually followed by an exclamation mark.
Hurrah! We have won the match. — "Hurrah!" expresses joy.
Alas! He is dead. — "Alas!" expresses sorrow.
Oh! What a surprise! — "Oh!" expresses surprise.
Interjection — Feeling
Hurrah! — Joy
Alas! — Sorrow
Bravo! — Praise
Oh! / Ah! — Surprise
Ouch! — Pain$q$, $q$Interjection achanak ehsas batata hai — khushi (Hurrah!), gham (Alas!), tareef (Bravo!), hairani (Oh!), dard (Ouch!).$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 1), 5, $q$Quick Revision Table: Word — Part of speech — Why
slowly — Adverb of manner — Tells HOW she speaks
yesterday — Adverb of time — Tells WHEN
very — Adverb of degree — Tells HOW MUCH tall
fast (in "She ran fast") — Adverb — Modifies the verb "ran"
on (in "on the table") — Preposition — Shows relation of laptop to table
under — Preposition of place — Tells WHERE the cat is
after (in "after lunch") — Preposition of time — Tells WHEN the meeting is
and — Conjunction — Joins two parts of the sentence
neither...nor — Correlative conjunction — Works in a pair
Hurrah! — Interjection — Expresses sudden joy$q$, $q$Revision — slowly manner ka adverb hai, yesterday time ka, very degree ka; on/under preposition hain; and conjunction hai; neither...nor jore mein aata hai; Hurrah! khushi ka interjection hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 1), 6, $q$Exam Tips (from the lecture): - Most MCQs ask you to identify the part of speech of one underlined word — always read the whole sentence and ask what job the word is doing.
- Adverb questions: ask how / when / where / how much — the answer to that question is the adverb's kind.
- Do not confuse an adverb of time (yesterday, now, soon) with a preposition of time (after lunch, at night) — the adverb stands alone, the preposition comes before a noun.
- Correlative conjunctions always come in pairs — either...or, neither...nor, both...and, not only...but also.
- An interjection is the easiest mark in the paper: any sudden feeling word (Hurrah! Alas! Bravo!) is an interjection.
Handout source: English Lecture 2 video transcript. Quiz for this lecture: 10 MCQs (see seed/mcqs/english-lecture-02-quiz.json).$q$, $q$Paper mein underlined lafz ka part of speech poocha jata hai — poora jumla parho aur lafz ka kaam dekho. Adverb ke liye how/when/where/how much poochho. Correlative hamesha jore mein aate hain, aur interjection sab se asaan number hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 2), 0, $q$What is a Tense?: A tense shows the time of an action — whether it happened in the past, is happening now, or will happen in the future. English has three main tenses, and each has four forms:
Tense — Indefinite (Simple) — Continuous — Perfect — Perfect Continuous
Present — V1 / V1 + s, es — is / am / are + V-ing — has / have + V3 — has / have been + V-ing
Past — V2 — was / were + V-ing — had + V3 — had been + V-ing
Future — will / shall + V1 — will be + V-ing — will have + V3 — will have been + V-ing$q$, $q$Tense kaam ka waqt batata hai — past (guzra), present (abhi), future (aane wala). Har tense ki chaar forms hain: Indefinite, Continuous, Perfect aur Perfect Continuous.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 2), 1, $q$The Twelve Tenses — with Examples: Present Tenses:
Tense — Structure — Example
Present Indefinite — V1 / V1 + s, es — She goes to school every day.
Present Continuous — is / am / are + V-ing — They are playing cricket now.
Present Perfect — has / have + V3 — He has finished his work.
Present Perfect Continuous — has / have been + V-ing — They have been working since morning.
Past Tenses:
Tense — Structure — Example
Past Indefinite — V2 — He went to school yesterday.
Past Continuous — was / were + V-ing — I was reading a book when he came.
Past Perfect — had + V3 — He had left before I reached.
Past Perfect Continuous — had been + V-ing — She had been sleeping for two hours.
Future Tenses:
Tense — Structure — Example
Future Indefinite — will / shall + V1 — She will come tomorrow.
Future Continuous — will be + V-ing — He will be travelling at this time tomorrow.
Future Perfect — will have + V3 — By next year, I will have completed my degree.
Future Perfect Continuous — will have been + V-ing — By 2030, they will have been working here for ten years.$q$, $q$Present mein is/am/are + V-ing (Continuous), has/have + V3 (Perfect); Past mein was/were + V-ing, had + V3; Future mein will + V1, will be + V-ing, will have + V3.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 2), 2, $q$How to Identify a Tense (the exam method): In the paper, most tense questions give one sentence and ask which tense it is. Use this method:
1. Look at the helping verb first — is / am / are = Present, was / were = Past, will / shall = Future, has / have = Present Perfect, had = Past Perfect.
2. Look at the main verb's form — V-ing = Continuous, V3 = Perfect, V1 = Indefinite.
3. Check the signal words — "every day" = Present Indefinite, "now" = Present Continuous, "yesterday" = Past, "tomorrow" = Future, "since / for" = Perfect Continuous.
Signal word — Tense it points to
always, usually, every day, daily — Present Indefinite
now, at the moment, these days — Present Continuous
just, already, yet, since, for — Present / Past Perfect
yesterday, last night, ago — Past Indefinite
when, while — Past Continuous (an action in progress)
tomorrow, next week, soon — Future Indefinite
before (two past actions) — Past Perfect for the earlier action
Key rule — two past actions: when two actions happened in the past, the earlier one is Past Perfect (had + V3) and the later one is Past Indefinite (V2).
He had left before I reached. — "had left" happened first, "reached" happened second.$q$, $q$Tense pehchanna ho to pehle helping verb dekho (is = Present, was = Past, will = Future, had = Past Perfect), phir main verb ki form (V-ing = Continuous, V3 = Perfect), aur signal words (every day = Present Indefinite, yesterday = Past, tomorrow = Future). Agar past mein do kaam hue hon to pehla kaam Past Perfect (had + V3) aur doosra Past Indefinite (V2) hota hai — 'He had left before I reached' mein had left pehle hua.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 2), 3, $q$Active & Passive Voice: What is the difference?:
Voice — Who does the action? — Example
Active — The subject DOES the action — Ali wrote the letter.
Passive — The subject RECEIVES the action — The letter was written by Ali.
How to change Active into Passive:
1. The object of the active sentence becomes the subject of the passive sentence.
2. Use the verb be in the same tense as the active verb + past participle (V3) of the main verb.
3. The old subject comes after by (the "doer") — and it is often left out.
Tense — Active — Passive
Present Indefinite — Ali writes a letter. — A letter is written by Ali.
Present Continuous — Ali is writing a letter. — A letter is being written by Ali.
Present Perfect — Ali has written a letter. — A letter has been written by Ali.
Past Indefinite — Ali wrote a letter. — A letter was written by Ali.
Past Continuous — Ali was writing a letter. — A letter was being written by Ali.
Past Perfect — Ali had written a letter. — A letter had been written by Ali.
Future Indefinite — Ali will write a letter. — A letter will be written by Ali.
Future Perfect — Ali will have written a letter. — A letter will have been written by Ali.
Key examples from the lecture:
- "The letter was written by Ali." — Passive voice (the letter receives the action, the doer comes after "by").
- "Ali wrote the letter." — Active voice (Ali does the action).
- "The match is being played." — Present Continuous Passive (is + being + V3).
- "The thief was caught by the police." — Passive voice.
- "He will be punished for his mistake." — Future Indefinite Passive (will + be + V3).
Exam trick: if you see "by + doer" in a sentence, it is almost always passive. And if the subject is receiving the action instead of doing it, the sentence is passive.$q$, $q$Active mein subject kaam karta hai (Ali wrote the letter), Passive mein subject par kaam hota hai (The letter was written by Ali). Passive banane ke liye object ko subject banao, phir be + V3 lagao (is written, was written, will be written), aur purana subject 'by' ke baad likho. 'by + doer' dikhai de to sentence taqreeban hamesha passive hota hai. Aur agar subject kaam kar nahi raha, us par kaam ho raha hai, to bhi passive hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 2), 4, $q$Quick Revision Table: Sentence — Tense / Voice — Why
She goes to school every day. — Present Indefinite — Habit / daily routine, "every day"
They are playing cricket now. — Present Continuous — is/are + V-ing, "now"
He has finished his work. — Present Perfect — has + V3, action just completed
I was reading when he came. — Past Continuous — was + V-ing, action in progress
He had left before I reached. — Past Perfect — had + V3, the earlier of two past actions
They have been working since morning. — Present Perfect Continuous — have been + V-ing, "since morning"
She will come tomorrow. — Future Indefinite — will + V1, "tomorrow"
By next year, I will have completed my degree. — Future Perfect — will have + V3, completed before a future time
She had been sleeping for two hours. — Past Perfect Continuous — had been + V-ing
The letter was written by Ali. — Passive Voice — Subject receives the action, "by Ali"
Ali wrote the letter. — Active Voice — Subject does the action$q$, $q$Revision — every day = Present Indefinite, now = Present Continuous, has + V3 = Present Perfect, was + V-ing = Past Continuous, had + V3 = Past Perfect, since = Perfect Continuous, will + V1 = Future Indefinite. Passive mein subject kaam nahi karta, us par kaam hota hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 2), 5, $q$Exam Tips (from the lecture): - Identify a tense from its helping verb + main verb form — do not guess from the meaning alone.
- "Since" and "for" with a time period almost always mean a Perfect Continuous tense (has/have been + V-ing).
- In passive voice questions, the first thing to check is whether the subject is doing the action or receiving it.
- Learn the passive formula be + V3 in every tense — most passive MCQs are just this pattern with different helping verbs.
- The Past Perfect appears whenever two past actions are joined by "before" or "after" — the earlier action takes "had + V3".
Handout source: English Lecture 3 video transcript. Quiz for this lecture: 15 MCQs (see seed/mcqs/english-lecture-03-quiz.json).$q$, $q$Tense helping verb + main verb ki form se pehchano. 'Since/for' ka matlab aksar Perfect Continuous hota hai. Passive mein pehle dekho subject kaam kar raha hai ya us par kaam ho raha hai. 'Before/after' ke saath pehla past kaam hamesha had + V3 hota hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 3), 0, $q$What is Narration?: Narration means reporting what someone said. There are two ways to do it:
Form — What it is — Example
Direct Speech — The speaker's exact words, inside inverted commas — He said, "I am busy."
Indirect Speech — The same words reported in our own words, without inverted commas — He said that he was busy.
The two parts of a sentence in narration:
Part — Meaning — Example
Reporting verb — The verb that introduces the speech — said, told, asked
Reported speech — The words that were actually spoken — "I am busy."$q$, $q$Narration ka matlab hai kisi ki baat doosron ko batana. Direct mein us ke asal lafz inverted commas mein likhte hain, Indirect mein apne lafzon mein batate hain. Reporting verb (said, told, asked) aur reported speech (asal baat) do hisse hain.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 3), 1, $q$The General Rules (all types of sentences): When direct speech changes to indirect speech:
What changes — Direct — Indirect
Inverted commas — " ... " — removed, use that
Reporting verb — said — said (stays) / told (when an object follows: "said to me" → "told me")
Tense — Present → Past (one step back) — is → was, will → would, have → had
Pronouns — I, we, you, my — he, she, they, his, her
Words of nearness — this, here, now, today — that, there, then, that day
Words of time — yesterday, tomorrow, tonight — the day before, the next day, that night
Tense change table (one step back):
Direct (present) — Indirect (past)
Present Indefinite (am / is / go) — Past Indefinite (was / went)
Present Continuous (am going) — Past Continuous (was going)
Present Perfect (have finished) — Past Perfect (had finished)
Present Perfect Continuous (have been working) — Past Perfect Continuous (had been working)
Past Indefinite (saw) — Past Perfect (had seen)
will / shall — would / should
can — could
may — might
Change of time and place words:
Direct — Indirect
now — then
today — that day
tonight — that night
yesterday — the day before / the previous day
tomorrow — the next day / the following day
this — that
these — those
here — there
ago — before
last night — the previous night
Exception — no tense change: if the reported speech is a universal truth or a habitual fact, the tense does NOT change.
The teacher said, "Honesty is the best policy." → The teacher said that honesty is the best policy. (No change — it is always true.)$q$, $q$Indirect mein tense ek step peeche jata hai — Present Past ban jata hai, will would ban jata hai, can could, may might. 'Said to me' ki jagah 'told me' aata hai. Now then, today that day, yesterday the day before, tomorrow the next day ban jata hai. Agar baat hamesha sach ho (universal truth — 'Honesty is the best policy') to tense nahi badalta.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 3), 2, $q$Statements (Assertive Sentences): - Remove the inverted commas, use that as the connector.
- "Said to" changes to told (when an object is given).
Key examples from the lecture:
- He said, "I am busy." → He said that he was busy.
- She said, "I will come tomorrow." → She said that she would come the next day.
- She said, "I am going to Lahore." → She said that she was going to Lahore.
- Ali said, "I saw the film yesterday." → Ali said that he had seen the film the day before.
- He said, "I have been working since morning." → He said that he had been working since morning.
- "I shall help you," he promised. → He promised that he would help me.$q$, $q$Statement mein inverted commas hata kar 'that' lagate hain aur tense ek step peeche karte hain — 'I am busy' se 'he was busy'.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 3), 3, $q$Questions (Interrogative Sentences): - The reporting verb changes to asked / enquired.
- Yes/No questions use if / whether as the connector — no question mark, statement word order.
- Wh-questions (what, where, when, why, who) keep the wh-word as the connector — no "that", statement word order.
Key examples from the lecture:
- He said to me, "Are you coming?" → He asked me if I was coming.
- She asked, "What is your name?" → She asked what my name was.
- He asked, "Where do you live?" → He asked where I lived.
Exam trick: in indirect questions the verb comes after the subject ("what my name was", NOT "what was my name"). If the option keeps question word order, it is wrong.$q$, $q$Sawal mein reporting verb 'asked' ban jata hai. Yes/No sawal mein 'if/whether' lagta hai, wh-sawal mein wh-word rehta hai — dono mein sawal ka nishan khatam aur verb subject ke baad aata hai ('what my name was').$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 3), 4, $q$Orders & Requests (Imperative Sentences): - The reporting verb changes to ordered / requested / advised / told.
- Use to + verb (infinitive). For a negative order, use not to + verb.
Key examples from the lecture:
- He said, "Please help me." → He requested me to help him. ("Please" = request)
- The teacher said, "Do not make a noise." → The teacher ordered us not to make a noise.
Direct — Indirect
"Please help me." — He requested me to help him.
"Open the door." — He ordered me to open the door.
"Do not go there." — He told me not to go there.
"Work hard." — He advised me to work hard.$q$, $q$Order ya request mein 'to + verb' lagta hai — 'Please help me' se 'requested me to help him'. Mana karne wale order mein 'not to + verb' lagta hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 3), 5, $q$Exclamations & Prayers: - Exclamations (joy, sorrow, surprise) use exclaimed with joy / sorrow / surprise + that.
- Prayers and wishes (optative sentences, usually with "may") use prayed / wished + that + might.
Key examples from the lecture:
- He said, "Hurrah! We have won." → He exclaimed with joy that they had won.
- He said, "May you live long!" → He prayed that I might live long.
- He said, "Alas! I am ruined." → He exclaimed with sorrow that he was ruined.$q$, $q$Khushi/gham ki baat mein 'exclaimed with joy/sorrow + that' lagta hai, aur dua mein 'prayed/wished + that + might' — 'May you live long!' se 'prayed that I might live long'.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 3), 6, $q$Indirect to Direct (the reverse): To change indirect speech back to direct speech:
1. Remove that and put the reported words inside inverted commas.
2. Move the tense one step forward (past → present).
He said that he had finished his work. → He said, "I have finished my work."$q$, $q$Indirect se Direct wapas banane ke liye 'that' hatao, inverted commas lagao, aur tense ek step aage karo (past se present).$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 3), 7, $q$Quick Revision Table: Direct — Indirect — Rule used
He said, "I am busy." — He said that he was busy. — Present → Past, "that" added
She said, "I will come tomorrow." — She said that she would come the next day. — will → would, tomorrow → the next day
He said to me, "Are you coming?" — He asked me if I was coming. — Yes/No question → "if", statement order
She asked, "What is your name?" — She asked what my name was. — Wh-word kept, statement order
He said, "Please help me." — He requested me to help him. — Request → "requested + to + verb"
The teacher said, "Do not make a noise." — The teacher ordered us not to make a noise. — Negative order → "not to"
He said, "Hurrah! We have won." — He exclaimed with joy that they had won. — Joy → "exclaimed with joy"
The teacher said, "Honesty is the best policy." — The teacher said that honesty is the best policy. — Universal truth — NO tense change
Ali said, "I saw the film yesterday." — Ali said that he had seen the film the day before. — Past → Past Perfect, yesterday → the day before
He said, "May you live long!" — He prayed that I might live long. — Prayer → "prayed + might"
"I shall help you," he promised. — He promised that he would help me. — shall → would$q$, $q$Revision — 'I am busy' se 'he was busy'; 'Are you coming?' se 'if I was coming'; 'What is your name?' se 'what my name was'; 'Please help me' se 'requested me to help him'; 'Hurrah!' se 'exclaimed with joy'; universal truth mein koi change nahi.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 3), 8, $q$Exam Tips (from the lecture): - The most-tested change is tense one step back — present becomes past, past becomes past perfect.
- Never keep a question mark or question word order in indirect speech — it becomes a statement.
- "Said to" + object always becomes told ("He said to me" → "He told me").
- Tomorrow → the next day, yesterday → the day before, now → then — these three changes appear in almost every paper.
- A universal truth never changes tense — if the sentence is always true, keep it in the present.
- For exclamations, first check the feeling (joy / sorrow / surprise) — the reporting verb follows the feeling.
Handout source: English Lecture 4 video transcript. Quiz for this lecture: 15 MCQs (see seed/mcqs/english-lecture-04-quiz.json).$q$, $q$Sab se zyada tense ek step peeche wala rule poocha jata hai. Indirect mein sawal ka nishan aur sawal wali tartib kabhi nahi rehti. 'Said to me' hamesha 'told me' banta hai. Tomorrow, yesterday aur now ke badle hue lafz taqreeban har paper mein aate hain.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 4), 0, $q$The building blocks of a sentence: Every sentence has two main parts:
Part — Meaning — Example
Subject — The person or thing the sentence is about — Ali is reading a book.
Predicate — What is said about the subject (verb + object) — Ali is reading a book.
"Ali is reading a book." — Subject = Ali (the sentence is about Ali). Predicate = is reading a book.
A sentence is built from phrases and clauses. This lecture explains both — and the three verb forms that confuse students most: gerund, participle and infinitive.$q$, $q$Har jumle ke do hisse hote hain — Subject (jumla kis ke baare mein hai) aur Predicate (subject ke baare mein kya kaha gaya). Jumle phrase aur clause se bante hain.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 4), 1, $q$Phrase vs Clause vs Sentence: Unit — Has subject + verb? — Makes complete sense? — Example
Phrase — No — No — "In the morning"
Clause — Yes — Not always (depends on the type) — "who won the prize"
Sentence — Yes — Yes — "I went to school."
Phrase:
A phrase is a group of words without a subject and a verb, and it does not make complete sense on its own.
"In the morning, we go for a walk." — "In the morning" has no subject and no verb, so it is a phrase.
Key examples from the lecture:
- "In the morning, we go for a walk." — "In the morning" = phrase
- "The man sitting in the corner is my teacher." — "sitting in the corner" = present participle phrase (describes "the man")
Clause:
A clause is a group of words with a subject and a verb. It may or may not make complete sense on its own.
Type — Meaning — Example
Main (Independent) clause — Makes complete sense alone — "I was sleeping."
Subordinate (Dependent) clause — Does NOT make complete sense alone — it needs the main clause — "When he came" (in "When he came, I was sleeping.")
Kinds of subordinate clause:
Kind — Job — Example
Noun clause — Works as a noun (subject or object) — I know that he is honest. (object of "know")
Adjective clause — Describes a noun (also called a relative clause) — The boy who won the prize is my friend.
Adverb clause — Modifies a verb — tells when, where, why or on what condition — When he came, I was sleeping. (time)
Conditional clause — States a condition (begins with "if") — If you work hard, you will succeed.
Key examples from the lecture:
- "I know that he is honest." — noun clause (answers "what do I know?")
- "The boy who won the prize is my friend." — adjective clause (describes "the boy", begins with "who")
- "When he came, I was sleeping." — adverb clause of time
- "If you work hard, you will succeed." — conditional (adverb) clause$q$, $q$Phrase mein subject aur verb nahi hota aur wo poora matlab nahi deta ('In the morning'). Clause mein subject aur verb hota hai ('who won the prize'), aur Sentence poora matlab deta hai. Phrase lafzon ka group hai jis mein subject aur verb nahi hota — 'In the morning' phrase hai, aur 'sitting in the corner' participle phrase hai jo 'the man' ki wazahat karta hai. Main clause akela poora matlab deta hai ('I was sleeping'), Subordinate clause ko main clause ki zaroorat hoti hai ('When he came'). Noun clause noun ka kaam karta hai, Adjective clause noun ki wazahat karta hai, Adverb clause verb ko modify karta hai. 'I know that he is honest' mein 'that he is honest' noun clause hai (object). 'The boy who won the prize' mein 'who won the prize' adjective clause hai. 'When he came' adverb clause hai (waqt batata hai).$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 4), 2, $q$Gerund: A gerund is a verb-ing form that works as a noun. It can be the subject, the object, or the complement of a sentence.
"Swimming is a good exercise." — "Swimming" is the subject, so it is a gerund.
"Reading books increases knowledge." — "Reading" is the subject, so it is a gerund.
How to spot a gerund: ask "what is the subject/object?" — if the answer is a verb-ing word, it is a gerund.$q$, $q$Gerund verb-ing form hai jo noun ka kaam karta hai — subject ya object ban sakta hai. 'Swimming is a good exercise' mein Swimming subject hai, is liye gerund hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 4), 3, $q$Participle: A participle is a verb form used as an adjective — it describes a noun.
Type — Form — Example
Present participle — verb-ing — The crying baby was hungry.
Past participle — verb-ed / irregular form (broken, written, taken) — The broken window was repaired.
Key examples from the lecture:
- "The crying baby was hungry." — "crying" describes the baby → present participle
- "The broken window was repaired." — "broken" describes the window → past participle
- "The man sitting in the corner is my teacher." — "sitting in the corner" = present participle phrase
Gerund vs Present Participle — the most-tested difference:
Sentence — Word — Why
"Swimming is a good exercise." — Gerund — "Swimming" is the subject — it works as a noun
"The crying baby was hungry." — Present participle — "Crying" describes the baby — it works as an adjective
The rule: if the verb-ing word is doing the job of a noun (subject/object), it is a gerund. If it is doing the job of an adjective (describing a noun), it is a present participle.$q$, $q$Participle verb ki form hai jo adjective ka kaam karta hai — noun ki wazahat karta hai. 'The crying baby' mein crying participle hai. Farq yaad rakho: verb-ing noun ka kaam kare to gerund, adjective ka kaam kare to participle.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 4), 4, $q$Infinitive: An infinitive is "to" + the base form of the verb (to swim, to learn, to read). It can work as a noun, an adjective or an adverb.
"To swim is a good exercise." — "To swim" is the subject → infinitive (as a noun).
"He wants to learn English." — "to learn" is the object of "wants" → infinitive.
"She gave me a book to read." — "to read" shows the purpose of the book → infinitive.$q$, $q$Infinitive 'to + verb ki base form' hota hai (to swim, to learn) — noun, adjective ya adverb ka kaam kar sakta hai. 'To swim is a good exercise' mein To swim subject hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 4), 5, $q$Quick Revision Table: Sentence — Answer — Why
"Swimming is a good exercise." — Gerund — Verb-ing working as a noun (subject)
"To swim is a good exercise." — Infinitive — "to" + base verb, working as a noun (subject)
"The crying baby was hungry." — Present participle — Verb-ing describing the baby (adjective)
"The broken window was repaired." — Past participle — Verb-ed form describing the window
"In the morning, we go for a walk." — Phrase — No subject, no verb, incomplete sense
"The boy who won the prize is my friend." — Adjective clause — Describes "the boy", begins with "who"
"I know that he is honest." — Noun clause — Works as the object of "know"
"When he came, I was sleeping." — Adverb clause — Tells WHEN I was sleeping
"He wants to learn English." — Infinitive ("to learn") — "to" + base verb
"Reading books increases knowledge." — Gerund — Verb-ing working as a noun (subject)
"The man sitting in the corner is my teacher." — Present participle phrase — Verb-ing phrase describing "the man"
"If you work hard, you will succeed." — Conditional (adverb) clause — "If" states a condition
"She gave me a book to read." — Infinitive ("to read") — Shows the purpose of the book
"Ali is reading a book." — Subject = Ali — The sentence is about Ali$q$, $q$Revision — Swimming (subject) = Gerund; To swim = Infinitive; crying baby = Present participle; broken window = Past participle; 'In the morning' = Phrase; 'who won the prize' = Adjective clause; 'that he is honest' = Noun clause; 'When he came' = Adverb clause.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 4), 6, $q$Exam Tips (from the lecture): - A group of words with no subject and no verb is always a phrase — this is the first thing to check.
- Gerund vs participle: both are verb-ing forms. Ask "is it a noun or an adjective here?" — noun = gerund, adjective = participle.
- A clause that begins with who / which / that and describes a noun is an adjective clause.
- A clause that begins with when / where / because / if and modifies the verb is an adverb clause.
- An infinitive is easy to spot: it always begins with "to" + the base verb.
- In "to + verb" questions, check the job: subject or object = noun use; purpose ("a book to read") = adjective/adverb use — but the form is always an infinitive.
Handout source: English Lecture 5 video transcript. Quiz for this lecture: 15 MCQs (see seed/mcqs/english-lecture-05-quiz.json).$q$, $q$Pehle dekho group mein subject aur verb hai ya nahi — nahi hai to phrase. Gerund aur participle mein farq: noun ka kaam = gerund, adjective ka kaam = participle. 'Who/which/that' se shuru ho kar noun ki wazahat kare to adjective clause; 'when/because/if' se shuru ho kar verb ko modify kare to adverb clause. 'To + verb' hamesha infinitive hota hai.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 5), 0, $q$What is a Sentence?: A sentence is a group of words that expresses a complete thought (complete sense).
"The sun rises in the east." — a complete thought.
"In the morning" — NOT a sentence; it is only a phrase (no complete sense).
A sentence has two parts:
Part — Meaning — Example
Subject — The person or thing the sentence is about — Ali is reading a book.
Predicate — What is said about the subject — Ali is reading a book.$q$, $q$Sentence lafzon ka group hai jo poora matlab deta hai. 'The sun rises in the east' sentence hai, lekin 'In the morning' sirf phrase hai — poora matlab nahi deta.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 5), 1, $q$Kinds of Sentence: Kind — Purpose — Ending mark — Example
Declarative (Assertive) — States a fact or an opinion — Full stop (.) — The sun rises in the east.
Interrogative — Asks a question — Question mark (?) — Are you coming with us?
Imperative — Gives an order, command or request — Full stop (.) — Please sit down.
Exclamatory — Expresses a strong feeling (joy, sorrow, surprise) — Exclamation mark (!) — What a beautiful flower!
Optative — Expresses a wish, prayer or blessing (usually with "may") — Exclamation mark (!) — May you live long!
Key examples from the lecture:
- "The sun rises in the east." — Declarative sentence (states a fact)
- "Are you coming with us?" — Interrogative sentence (asks a question)
- "Please sit down." — Imperative sentence (a request / command)
- "What a beautiful flower!" — Exclamatory sentence (expresses wonder)
- "May you live long!" — Optative sentence (a prayer / wish)
How to identify the kind in the paper: look at the ending mark and the purpose — a question mark means interrogative, an exclamation mark means exclamatory or optative, "please" or a command means imperative, and a plain statement of fact means declarative.$q$, $q$Sentence paanch tarah ke hote hain — Declarative (haqeeqat batata hai), Interrogative (sawal poochta hai), Imperative (hukum ya guzarish), Exclamatory (shadeed ehsas), Optative (dua ya khwahish — 'May you live long!'). Pehchanne ke liye ending mark dekho: ? = sawal, ! = ehsas ya dua, . = bayan ya hukum.$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 5), 2, $q$Articles: Articles are the words a, an, the. They come before a noun.
Article — Type — Use
a — Indefinite — Before a word beginning with a consonant sound — a book, a car, a university
an — Indefinite — Before a word beginning with a vowel sound — an apple, an elephant, an honest man
the — Definite — For a specific, known or unique thing — the sun, the best boy, the Holy Quran
The rule for a / an — SOUND, not spelling:
"An" is used before a word that begins with a vowel sound, not just a vowel letter.
Word — Article — Why
apple — an apple — Begins with vowel sound "a"
elephant — an elephant — Begins with vowel sound "e"
honest man — an honest man — "Honest" begins with a silent h — the first sound is the vowel "o"
hour — an hour — Silent "h" — first sound is "o"
university — a university — Begins with the consonant sound "yoo" (not a vowel sound)
European — a European — Begins with the consonant sound "yoo"
one — a one-rupee note — Begins with the consonant sound "w"
Key examples from the lecture:
- "He is an honest man." — "honest" starts with a silent h, so the first sound is the vowel "o"
- "I saw an elephant in the zoo." — "elephant" begins with the vowel "e"
When to use "the" (definite article):
Rule — Example
Unique things (only one in the world) — the sun, the moon, the earth
Superlative degree (best, tallest, most intelligent) — Ali is the best boy in the class.
Already known / mentioned before — I saw a dog. The dog was black.
Holy books and famous buildings — the Holy Quran, the Badshahi Mosque
Rivers, seas, oceans, mountain ranges — the Ravi, the Pacific Ocean, the Himalayas
Musical instruments — He plays the guitar.
When NO article is used:
- Plural nouns in a general sense: "Dogs are faithful animals." (no article)
- Names of people, cities, countries (usually): "Ali", "Lahore", "Pakistan" (no article)
- Languages and subjects: "He speaks English." / "I like mathematics."$q$, $q$Articles teen hain — a, an, the — aur ye noun se pehle aate hain. 'A' consonant sound se pehle, 'an' vowel sound se pehle, 'the' kisi khaas ya aik hi cheez ke liye. 'An' pehle harf se nahi, pehli AWAAZ se lagta hai. 'Honest' aur 'hour' mein h silent hai, is liye an honest man, an hour. 'University' aur 'European' ki pehli awaaz 'yoo' hai (consonant), is liye a university, a European. 'He is an honest man' — honest mein h silent hai, pehli awaaz 'o' hai, is liye 'an'. 'An elephant' — elephant ki pehli awaaz 'e' hai. 'The' lagta hai — aik hi cheez ke liye (the sun), superlative ke saath (the best boy), pehle zikr ki hui cheez ke liye (the dog), muqaddas kitabon aur mashhoor imaraton ke liye, daryaon/sumundaron aur aalat-e-musiqi ke liye. Article nahi lagta — aam plural nouns (Dogs are faithful), logon/shehron/mulkon ke naam (Ali, Lahore, Pakistan), aur zuban ya subject ke naam (English, mathematics).$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 5), 3, $q$Quick Revision Table: Sentence — Answer — Why
"The sun rises in the east." — Declarative — States a fact, ends with a full stop
"Please sit down." — Imperative — A request / command
"What a beautiful flower!" — Exclamatory — Strong feeling, exclamation mark
"Are you coming with us?" — Interrogative — Asks a question, question mark
"May you live long!" — Optative — A prayer / wish with "may"
"He is ___ honest man." — an — "Honest" — silent h, first sound is the vowel "o"
"___ sun rises in the east." — the — Only one sun — unique thing
"I saw ___ elephant in the zoo." — an — "Elephant" begins with vowel sound "e"
"Ali is ___ best boy in the class." — the — "Best" is a superlative degree
A group of words that expresses a complete thought — Sentence — Definition of a sentence$q$, $q$Revision — 'The sun rises' = Declarative; 'Please sit down' = Imperative; 'What a beautiful flower!' = Exclamatory; 'Are you coming?' = Interrogative; 'May you live long!' = Optative; honest man = an; the sun = the (aik hi hai); elephant = an; best boy = the (superlative).$q$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES (
  (SELECT id FROM topics WHERE subject_id = 'english' AND idx = 5), 4, $q$Exam Tips (from the lecture): - Sentence-kind questions are the easiest marks: check the ending mark first ( ? = interrogative, ! = exclamatory or optative, . = declarative or imperative).
- "May" + wish/prayer = optative. "May you live long!" and "May Allah bless you!" are always optative.
- For articles, always listen to the first sound, not the first letter — silent "h" (honest, hour) takes "an"; "yoo" sound (university, European) takes "a".
- "The" + superlative is a fixed rule: the best, the tallest, the most intelligent — always "the".
- Unique things (sun, moon, earth, sky) always take "the" — there is only one of each.
Handout source: English Lecture 6 video transcript. Quiz for this lecture: 10 MCQs (see seed/mcqs/english-lecture-06-quiz.json).$q$, $q$Sentence ki qism ke liye pehle ending mark dekho. 'May' + dua = hamesha Optative. Article ke liye pehli awaaz suno, pehla harf nahi. Superlative ke saath hamesha 'the' lagta hai. Sun, moon, earth jaisi aik hi cheezon ke saath hamesha 'the'.$q$);
COMMIT;

-- Verify after running: SELECT count(*) FROM notes n JOIN topics t ON t.id = n.topic_id WHERE t.subject_id = 'english';  -- 40
