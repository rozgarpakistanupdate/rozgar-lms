-- Pak Study handouts (notes) + lecture quizzes — seed v1
-- Generated from full-audio transcripts of Pak Study Lectures 1-7 + World Map.
-- Run in Supabase SQL Editor. Idempotent: deletes pakstudy notes +
-- lecture questions, then re-inserts. Students/attempts/results untouched.
BEGIN;
DELETE FROM notes WHERE topic_id IN (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx IN (0,1,2,3,4,5,6,7));
DELETE FROM questions WHERE subject_id = 'pakstudy' AND kind = 'lecture' AND topic_idx IN (0,1,2,3,4,5,6,7);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 0, $en$War of Independence - 10 May 1857:
Story of Pakistan covers 1857 to 1947 - how Pakistan came into being. After that, History of Pakistan covers 1947 to 2025 (till today).
Background:
The East India Company came in 1600. By 1806 the British had taken full control of the subcontinent: out of the princely states (total 635 / 562), about 455 states had been conquered by them. They used their government against Muslims and Hindus and made laws against their religion and customs, because of which Muslims and Hindus started the revolt.
The revolt began on 10 May 1857 at Meerut. The immediate cause was the introduction of new rifle cartridges rumoured to be greased with cow and pig fat, which offended both Hindus (cow is sacred) and Muslims (pig is forbidden). This sparked rebellion among Indian soldiers (sepoys), leading to a widespread uprising.
Major Centers of the Revolt:
No. — Center
1 — Cawnpore
2 — Delhi
3 — Jhansi
4 — Meerut
5 — Awadh
6 — Lahore
Key Figure: Mangal Pandey was the first person to rebel against the East India Company at Meerut and fired the first shot against the British forces. Rani Lakshmi Bai is linked with Jhansi. A film named Mangal Pandey has also been made on him, with Amir Khan as hero, based on this reality. Both Hindus and Muslims demanded that this cartridge be stopped, but the British did not listen, so the revolt started.$en$, $ru$Jang 10 May 1857 ko Meerut se shuru hui. Fori wajah naye kartoos thay jin par gaaye aur suar ki charbi ka shak tha - Hindu aur Musalman dono naraz ho gaye. Mangal Pandey pehle shakhs thay jinhon ne baghawat ki, aur Rani Lakshmi Bai ka taluq Jhansi se hai.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 1, $en$Reasons Behind War of Independence (1857):
Reason — Detail
1. Ban on Satti (1829) — Satti was a Hindu custom where a widow was burned alive on her husband's funeral pyre. In 1829, the British banned this practice. Many Hindus saw this as interference in their religious traditions, which created resentment against the British. A law was made that whoever practised Satti after this would be punished / put in jail.
2. Doctrine of Lapse (1848) — This policy stated that if a ruler of a princely state died without a natural male heir, the state would be annexed by the East India Company. Several states were taken over under this doctrine, angering local rulers and nobility. This became a major reason for their participation in the revolt. Example: Rani Lakshmi Bai of Jhansi - after her husband died, the British wanted to capture her state, so she fought against them like men and was martyred.
3. Macaulay Report (1835) — Macaulay visited India and told the East India Company that if they control three things, the people of India will remain slaves forever. Trick: ECL - 1. Education, 2. Culture, 3. Language.
4. Hindu Widow Remarriage Act (1856) — Passed in 1856 - Hindu widows were allowed to marry again. This increased the anger of Hindus further.
5. Shuddar and Christianity — Brahmins were the high caste and Shuddar were considered low and were oppressed. The British started preaching Christianity and gave Shuddar respect and equality, so Shuddar started accepting Christianity in large numbers. Hindus became angry that their people were being taken into another religion.
6. Brahmins and Sea Travel — Brahmins did not travel over water, as water was sacred/pure for them. When the British made a navy and made them travel over water, this also became a reason for the revolt.
Delhi and Bahadur Shah Zafar:
At that time Delhi was the capital and Bahadur Shah Zafar, the last Mughal emperor, was sitting there. He was old and only a nominal king - control was with the British. The rebels came to him and insisted again and again that they were with him and would fight the British, so he agreed and the gates of Delhi were closed.
Battle of Plassey (1757) - Mir Jafar and Robert Clive:
About a hundred years before, in the Battle of Plassey (1757), Mir Jafar, the army commander of Siraj-ud-Daulah, betrayed him - Robert Clive of the British had bought Mir Jafar by promising to make him Nawab of Bengal after victory. Siraj-ud-Daulah, Nawab of Bengal, lost the war and Mir Jafar became Nawab. In 1857 also there was a traitor, Rajab Ali, a commander of Bahadur Shah Zafar, who set fire to the gunpowder store and opened the gate of Delhi, so the British army entered and captured Bahadur Shah Zafar.$en$, $ru$Wajahen yaad rakhein: 1829 Satti par pabandi, 1848 Doctrine of Lapse (waris na ho to riyasat Company ki), 1835 Macaulay Report - trick ECL: Education, Culture, Language, aur 1856 Hindu Widow Remarriage Act.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 2, $en$After the War - 1858:
In 1858, Bahadur Shah Zafar, after defeat, was sent to Rangoon (old name of Yangon), in Myanmar (old name Burma).
Bahadur Shah Zafar died on 07 November 1862 and was buried in Rangoon.$en$, $ru$1858 mein Bahadur Shah Zafar ko Rangoon (Myanmar, purana naam Burma) bhej diya gaya. Wafat 7 November 1862 ko hui aur wahin dafan hue.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 3, $en$Dar-ul-Uloom Deoband (1866-1867):
Founded by Molvi Fazal-ur-Rehman to promote Islamic education and protect Muslim culture under British rule.$en$, $ru$Dar-ul-Uloom Deoband 1866-67 mein Molvi Fazal-ur-Rehman ne banaya - maqsad Islami taleem aur Muslim culture ki hifazat tha.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 4, $en$Urdu-Hindi Controversy (1867):
This controversy began at Banaras when Hindus demanded Hindi (Devanagari script) replace Urdu (Perso-Arabic script) as the official language. Urdu had been made the official language in 1832. This deepened communal rifts between Hindus and Muslims.$en$, $ru$1867 mein Banaras se Urdu-Hindi tanaza shuru hua. Hindu chahte thay ke Urdu ki jagah Hindi sarkari zuban ho. Urdu 1832 mein sarkari zuban bani thi. Is se Hindu-Muslim ikhtilaf aur barh gaya.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 5, $en$Viceroys of India (1858-1916):
Trick to remember the order: C M L - R D - C M H (Canning, Mayo, Lytton - Ripon, Dufferin - Curzon, Minto, Hardinge).
Viceroy — Important Point
Lord Canning (1858-1862) — First Viceroy of India.
Lord Mayo (1869-1872) — Assassinated on 8 February 1872 by Sher Ali Afridi.
Lord Lytton (1876-1880) — Vernacular Press Act, 1878.
Lord Ripon (1880-1884) — Repealed Vernacular Press Act, promoted local self-government.
Lord Dufferin (1884-1888) — Formation of Indian National Congress (1885).
Lord Curzon (1899-1905) — Partition of Bengal (1905).
Lord Minto (1905-1910) — Minto-Morley Reforms (1909).
Lord Hardinge (1910-1916) — Delhi Durbar (1911), Capital shifted from Calcutta to Delhi.$en$, $ru$Pehla Viceroy Lord Canning tha. Mayo ko 8 February 1872 ko Sher Ali Afridi ne qatal kiya. Lytton ke dor mein Vernacular Press Act (1878) aaya, Ripon ne use khatam kiya. Dufferin ke dor mein Congress (1885) bani, Curzon ne Bengal taqseem (1905) ki, Minto-Morley Reforms 1909 mein aayein aur Hardinge ke dor mein darul-hukumat Calcutta se Delhi muntaqil hua (1911).$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 6, $en$Census, Vernacular Press Act and Ilbert Bill:
Year — Event
1872 — Census in subcontinent was started.
1881 — Census in subcontinent first time was completed.
1878 — Vernacular Press Act was passed. According to this Act, all news was to be checked by Englishmen before publishing in any newspaper.
1883 — Ilbert Bill was passed (22 September).$en$, $ru$Mardum shumari 1872 mein shuru hui aur pehli dafa 1881 mein mukammal hui. 1878 ke Vernacular Press Act ke mutabiq khabar chhapne se pehle Angrezon se check karwani parti thi. Ilbert Bill 22 September 1883 ko pass hua.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 7, $en$Important Organisations (1884-1885):
Year — Organisation / Event
1884 — Anjuman Himayat-e-Islam was founded by Khalifa Qazi Hameed-ud-Din in Lahore.
1885 — Indian National Congress was founded by A.O. Hume. By profession, he was a retired Indian Civil Servant. W.C. Banerjee was the first President of Indian National Congress.
1885 — 3rd Burma War was fought.
1885 — Sindh Madrasa-tul-Islam was founded.$en$, $ru$1884 mein Lahore mein Anjuman Himayat-e-Islam bani. 1885 mein A.O. Hume ne Indian National Congress banayi, pehle President W.C. Banerjee thay. Usi saal 3rd Burma War hui aur Sindh Madrasa-tul-Islam bana.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 8, $en$Samaj Organisations and Other Movements:
Trick to remember the Samaj organisations: B - P - A - D (Brahmo, Prarthna, Arya, Desh).
Year — Organisation / Movement
1828 — Brahmo Samaj Organization was formed by Ram Mohan Roy.
1867 — Prarthna Samaj Organization was formed by Atmaram Pandurang.
1875 — Arya Samaj was formed by Lala Lajpat Ray.
1887 — Desh Samaj was formed by Agnihotri.
1819 — Faraizi Movement (Tahreek) was started by Haji Shariat-ullah in Bengal.
1882 — Punjab University was founded.
1898 — Gender Equality Act.
1894 — Nadwa-tul-Ulama. Al-Nadwa Risala was started by Maulana Shibli Naumani.$en$, $ru$Samaj wali tanzeemein trick B-P-A-D se yaad karein: Brahmo (1828), Prarthna (1867), Arya (1875), Desh (1887). Faraizi Tehreek 1819 mein Haji Shariatullah ne Bengal se shuru ki. Punjab University 1882 mein bani.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 9, $en$Sir Syed Ahmad Khan - Life and Contributions:
Point — Detail
Born — 17 October 1817, Delhi
Died — 27 March 1898, Aligarh
Father — Mir Muhammad Muttaqi
Grandfather — Mir Jawad Ali Khan (title: Jawad-ud-Daulah)
1839 — Became clerk (Naib Munshi)
Career and Services:
Year — Service
1841 — Selected as Judge
1846 — Became Chief Judge
1857 — During War of Independence, Sir Syed was at Bijnour
Book — Asar-us-Sanadid
Educational Services:
Year — Service
1859 — Established Persia School at Muradabad
1862 — Established school at Ghazipur
1863 — Founded Scientific Society (to translate English books into Urdu)
1866 — Started Aligarh Institute Gazette (Urdu and English)
Aligarh Movement:
Year — Step
1875 — Founded Muhammadan Anglo Oriental (MAO) School at Aligarh
1877 — MAO School converted into College
1920 — MAO College converted into Aligarh Muslim University
Other Achievements:
Year — Achievement
1886 — Founded Muhammadan Educational Conference
1888 — Received title of Sir from British
1888 — Formed Patriotic Society Association
1900 — Formed Urdu Defence Society
Urdu and Muslims:
1832: Urdu became official language of Subcontinent.$en$, $ru$Sir Syed 17 October 1817 ko Delhi mein paida hue, 27 March 1898 ko Aligarh mein wafat hui. Unhon ne Muradabad aur Ghazipur mein school banaye, Scientific Society (1863) aur Aligarh Institute Gazette (1866) shuru kiya. 1875 mein MAO School Aligarh banaya jo 1877 mein College aur 1920 mein Aligarh Muslim University bana.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 10, $en$Quick Revision - Important Years:
Year — Event
1819 — Faraizi Movement - Haji Shariat-ullah
1828 — Brahmo Samaj - Ram Mohan Roy
1829 — Ban on Satti
1832 — Urdu became official language
1835 — Macaulay Report (ECL)
1848 — Doctrine of Lapse
1856 — Hindu Widow Remarriage Act
10 May 1857 — War of Independence began at Meerut
1858 — Bahadur Shah Zafar sent to Rangoon; Lord Canning first Viceroy
1866-67 — Dar-ul-Uloom Deoband
1867 — Urdu-Hindi Controversy (Banaras)
1872 / 1881 — Census started / first time completed
1875 — MAO School Aligarh; Arya Samaj
1878 — Vernacular Press Act
1885 — Indian National Congress - A.O. Hume
1905 — Partition of Bengal - Lord Curzon
1909 — Minto-Morley Reforms
1911 — Delhi Durbar; capital shifted Calcutta to Delhi$en$, $ru$Ye saal wali table revision ke liye hai - paper se pehle sirf ye parh lene se Lecture 1 ke zyada tar MCQs cover ho jayenge.$ru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 0, 'lecture', 0, $q$The War of Independence began on 10 May 1857 at:$q$, $opt$["Delhi", "Meerut", "Lahore", "Jhansi"]$opt$::jsonb, 1, $ex$The revolt began on 10 May 1857 at Meerut.$ex$, $exru$Jang-e-Azadi 10 May 1857 ko Meerut se shuru hui thi.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 0, 'lecture', 1, $q$What was the immediate cause of the War of Independence 1857?$q$, $opt$["Ban on Satti", "Doctrine of Lapse", "New rifle cartridges greased with cow and pig fat", "Partition of Bengal"]$opt$::jsonb, 2, $ex$The immediate cause was the new rifle cartridges rumoured to be greased with cow and pig fat, which offended both Hindus and Muslims.$ex$, $exru$Fori wajah naye kartoos thay jin par gaaye aur suar ki charbi ka shak tha, jis se Hindu aur Musalman dono naraz hue.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 0, 'lecture', 2, $q$Who was the first person to rebel against the East India Company?$q$, $opt$["Bahadur Shah Zafar", "Sir Syed Ahmad Khan", "Mangal Pandey", "Sher Ali Afridi"]$opt$::jsonb, 2, $ex$Mangal Pandey was the first person to rebel against the East India Company and fired the first shot against the British forces.$ex$, $exru$Mangal Pandey pehle shakhs thay jinhon ne East India Company ke khilaf baghawat ki.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 0, 'lecture', 3, $q$Under the Doctrine of Lapse (1848), a princely state was annexed if its ruler died without:$q$, $opt$["A natural male heir", "A will", "An army", "A capital city"]$opt$::jsonb, 0, $ex$If a ruler died without a natural male heir, the state was annexed by the East India Company.$ex$, $exru$Agar raja baghair natural mard waris ke mar jata to riyasat East India Company mein shamil kar li jati thi.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 0, 'lecture', 4, $q$After defeat in 1858, Bahadur Shah Zafar was sent to:$q$, $opt$["Delhi", "Calcutta", "Rangoon", "Lahore"]$opt$::jsonb, 2, $ex$In 1858 Bahadur Shah Zafar was sent to Rangoon in Myanmar (old name Burma), where he died on 7 November 1862.$ex$, $exru$1858 mein Bahadur Shah Zafar ko Rangoon (Myanmar) bhej diya gaya, jahan 7 November 1862 ko un ki wafat hui.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 0, 'lecture', 5, $q$The Urdu-Hindi Controversy of 1867 began at:$q$, $opt$["Delhi", "Banaras", "Aligarh", "Lahore"]$opt$::jsonb, 1, $ex$The controversy began at Banaras, where Hindus demanded Hindi replace Urdu as the official language.$ex$, $exru$Urdu-Hindi tanaza 1867 mein Banaras se shuru hua tha.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 0, 'lecture', 6, $q$Who was the first Viceroy of India?$q$, $opt$["Lord Mayo", "Lord Curzon", "Lord Canning", "Lord Ripon"]$opt$::jsonb, 2, $ex$Lord Canning (1858-1862) was the first Viceroy of India.$ex$, $exru$Lord Canning (1858-1862) Hindustan ke pehle Viceroy thay.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 0, 'lecture', 7, $q$The Vernacular Press Act was passed in 1878 during the period of:$q$, $opt$["Lord Lytton", "Lord Dufferin", "Lord Minto", "Lord Hardinge"]$opt$::jsonb, 0, $ex$The Vernacular Press Act, 1878 came under Lord Lytton; Lord Ripon later repealed it.$ex$, $exru$Vernacular Press Act 1878 Lord Lytton ke dor mein aaya, baad mein Lord Ripon ne use khatam kiya.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 0, 'lecture', 8, $q$Indian National Congress was founded in 1885 by:$q$, $opt$["W.C. Banerjee", "A.O. Hume", "Ram Mohan Roy", "Lala Lajpat Ray"]$opt$::jsonb, 1, $ex$Indian National Congress was founded by A.O. Hume in 1885; W.C. Banerjee was its first President.$ex$, $exru$Indian National Congress 1885 mein A.O. Hume ne banayi, pehle President W.C. Banerjee thay.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 0), 0, 'lecture', 9, $q$Sir Syed Ahmad Khan founded the Muhammadan Anglo Oriental (MAO) School at Aligarh in:$q$, $opt$["1859", "1863", "1875", "1886"]$opt$::jsonb, 2, $ex$MAO School was founded at Aligarh in 1875, became a college in 1877 and Aligarh Muslim University in 1920.$ex$, $exru$MAO School 1875 mein Aligarh mein bana, 1877 mein college aur 1920 mein Aligarh Muslim University bana.$exru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 0, $en$Books of Sir Syed Ahmad Khan:
The lecture begins by continuing the books of Sir Syed Ahmad Khan:
Book — Detail
Asar-us-Sanadid — Book of Sir Syed Ahmad Khan (discussed in Lecture 1).
Risala Asbab-e-Baghawat-e-Hind — On the causes of the War of Independence 1857.
Khutbat-e-Ahmadiya — Written in reply to William Muir's book 'Life of Muhammad (SAW)'.
Tafseer-e-Quran — Sir Syed Ahmad Khan's Tafseer of the Quran.
Loyal Muhammadans — Sir Syed Ahmad Khan's writing on the loyal Muslims.$en$, $ru$Lecture Sir Syed Ahmad Khan ki kitabon se shuru hota hai: Asar-us-Sanadid, Risala Asbab-e-Baghawat-e-Hind (1857 ki wajah par), Khutbat-e-Ahmadiya (William Muir ki 'Life of Muhammad (SAW)' ke jawab mein), Tafseer-e-Quran aur Loyal Muhammadans.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 1, $en$NWFP (1901) and Russo-Japanese War (1905):
Year — Event
1901 — NWFP (now KPK) became a separate province in 1901.
1905 — Russo-Japanese War: Japan won this war and USSR was defeated.$en$, $ru$1901 mein NWFP (aaj ka KPK) alag sooba bana. 1905 ki Russo-Japanese War mein Japan jeeta aur USSR ko shikast hui.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 2, $en$Partition of Bengal (1905):
Bengal was separated into East Bengal (Muslim majority, capital: Dhaka) and West Bengal (Hindu majority, capital: Calcutta).
Swadeshi Movement was started by Hindus in 1905 in protest. Hindus boycotted trade with East Bengal while Muslims were happy with the partition.$en$, $ru$Bengal do hisson mein taqseem hua: East Bengal (Muslim aksariyat, darul-hukumat Dhaka) aur West Bengal (Hindu aksariyat, darul-hukumat Calcutta). Hinduon ne ehtijaj mein 1905 mein Swadeshi Tehreek shuru ki aur East Bengal se tijarat ka boycott kiya, jabke Musalman is taqseem se khush thay.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 3, $en$Simla Deputation (1906) and Muslim Leaders' Demands:
35 Muslim leaders met Lord Minto at Simla. Head: Sir Agha Khan III. Meeting was arranged by Archbold (Principal of M.A.O. College, Aligarh).
Muslim Leaders' Demands:
No. — Demand
1 — Separate Electorate
2 — 1/3 Representation
3 — Quota in Jobs
4 — Demand for a University
5 — Social Protection
6 — Muslim Judge in High Court$en$, $ru$1906 mein 35 Muslim rehnuma Simla mein Lord Minto se mile, sarbarah Sir Agha Khan III thay aur mulaqat Archbold (Principal MAO College Aligarh) ne karwayi. Mutalbat thay: alag intikhabat, 1/3 numaindagi, naukriyon mein quota, university, samaji tahaffuz aur High Court mein Muslim judge.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 4, $en$Political Developments - Formation of Muslim League (1906):
Idea of a separate political party was given by Nawab Salimullah Khan.
On 30 December 1906, at the Annual Session of Muhammadan Educational Conference in Dhaka, Nawab Salimullah Khan announced the formation of a political party for Muslims.$en$, $ru$Alag siyasi jamaat ka khayal Nawab Salimullah Khan ne diya. 30 December 1906 ko Dhaka mein Muhammadan Educational Conference ke salana ijlas mein unhon ne Musalmanon ki siyasi jamaat (Muslim League) ke qayaam ka elan kiya.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 5, $en$Minto-Morley Reforms (1909) and Delhi Durbar (1911):
Year — Event
1909 — Minto-Morley Reforms were introduced (Lord Minto was Viceroy 1905-1910).
1910 — George V became king after Edward VII.
12 December 1911 — Coronation / Delhi Durbar was held; the capital was shifted from Calcutta to Delhi.
1910-1916 — Lord Hardinge was Viceroy of India in this period.$en$, $ru$1909 mein Minto-Morley Reforms aayein. 1910 mein Edward VII ke baad George V badshah bane. 12 December 1911 ko Delhi Durbar (coronation) hua aur darul-hukumat Calcutta se Delhi muntaqil ho gaya. Lord Hardinge 1910 se 1916 tak Viceroy thay.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 6, $en$Cawnpore Mosque Incident (1913), M. A. Jinnah and Newspapers:
Cawnpore Mosque Incident (1913):
A mosque in Cawnpore was demolished and a road was constructed through it. Muslims protested; 133 Muslims were martyred.
M. A. Jinnah:
Joined AIML in 1913 at the suggestion of Maulana Muhammad Ali Johar.
Newspapers:
Newspaper — Detail
Comrade — English newspaper started by Maulana M. Ali Johar (1913)
Hamdard — Newspaper started in Delhi by Maulana M. Ali Johar (1913)
Al-Hilal — Newspaper started by Maulana Abul Kalam Azad (1912)
Educational Development:
Islamia College, Peshawar was formed in 1913 by Sir Abdul Qayyum.$en$, $ru$1913 mein Cawnpore ki masjid gira kar us mein se sarak banayi gayi, ehtijaj par 133 Musalman shaheed hue. Usi saal Quaid-e-Azam ne Maulana Muhammad Ali Johar ke mashware par Muslim League join ki. Akhbarat: Comrade aur Hamdard (Maulana Muhammad Ali Johar, 1913), Al-Hilal (Maulana Abul Kalam Azad, 1912). Islamia College Peshawar 1913 mein Sir Abdul Qayyum ne banaya.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 7, $en$World War I and Lucknow Pact (1916):
World War I:
Side — Countries
Central Powers (BHOG) — Bulgaria, Hungary, Ottoman Empire, Germany
Allies — Japan, USSR, USA, UK, France, Italy, Hejaz
Allies won this war and Central Powers lost. WWI ended in 1918.
Lucknow Pact (1916):
Signed between Indian National Congress (INC) and All India Muslim League (AIML). Key signatories: Bal Gangadhar Tilak (INC) and M. Ali Jinnah (AIML).
Gandhi and Jinnah met for the first time during this pact. Gandhi returned to India in 1915 after 20 years in South Africa.$en$, $ru$Pehli Aalmai Jang mein Central Powers (trick BHOG: Bulgaria, Hungary, Ottoman Empire, Germany) ke muqable mein Allies jeete aur jang 1918 mein khatam hui. 1916 mein Lucknow Pact Congress aur Muslim League ke darmiyan hua - Tilak aur Quaid-e-Azam ne dastakhat kiye. Gandhi 1915 mein 20 saal South Africa ke baad Hindustan wapas aaye.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 8, $en$Titles and Viceroy Change (1916-1920):
Point — Detail
Ambassador of Hindu-Muslim Unity — Due to Lucknow Pact (1916), Muhammad Ali Jinnah got the title of 'Ambassador of Hindu-Muslim Unity' from Sarojini Naidu.
Nightingale of India — Sarojini Naidu was called 'Nightingale of India' by Mahatma Gandhi.
Viceroy — Lord Hardinge (1910-1916) was succeeded by Lord Chelmsford as Viceroy of India (1916-1920).$en$, $ru$Lucknow Pact ki wajah se Sarojini Naidu ne Quaid-e-Azam ko 'Ambassador of Hindu-Muslim Unity' ka khitab diya. Sarojini Naidu ko Gandhi ne 'Nightingale of India' kaha. Lord Hardinge ke baad Lord Chelmsford (1916-1920) Viceroy bane.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 9, $en$Events of 1919 - Anglo-Afghan Treaty, Jallianwala Bagh and Rowlatt Act:
Year / Date — Event
1919 — Anglo-Afghan Treaty was signed between Afghanistan and British at Rawalpindi. It is also known as Rawalpindi Treaty.
13 April 1919 — Jallianwala Bagh Massacre (Amritsar Massacre) occurred. 379 people were killed and about 1200 were injured.
General Dyer — General Dyer was responsible for Jallianwala Bagh massacre.
1917 — Rowlatt Committee was formed under Sidney Rowlatt.
1919 — Rowlatt Act was passed which allowed imprisonment without trial for 2 years.
Dark Rule — Due to Rowlatt Act, M. Ali Jinnah resigned from Imperial Legislative Assembly and called it a Dark Rule.$en$, $ru$1919 mein Rawalpindi mein Anglo-Afghan Treaty hua. 13 April 1919 ko Jallianwala Bagh (Amritsar) mein 379 afrad shaheed aur taqreeban 1200 zakhmi hue, zimmedar General Dyer tha. Rowlatt Committee 1917 mein Sidney Rowlatt ke tehat bani, 1919 ke Rowlatt Act mein baghair muqadma 2 saal qaid ki ijazat thi - Quaid-e-Azam ne istefa de kar ise 'Dark Rule' kaha.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 10, $en$Montagu-Chelmsford Reforms and Khilafat Movement (1919):
Point — Detail
Dyarchy — Dyarchy System was introduced under Montagu-Chelmsford Reforms.
Voting rights — Montagu-Chelmsford Reforms of 1919 granted voting rights to all women above the age of 21.
1919 — Khilafat Movement was started by Muhammad Ali Jauhar at Bombay.
First session — First session of Khilafat Movement was held at Delhi.
1932 — Name of Hejaz was changed to Kingdom of Saudi Arabia (KSA).
Bi-Amma — Bi-Amma was the mother of Maulana Muhammad Ali Jauhar and Maulana Shaukat Ali Jauhar. Real name of Bi-Amma was Abadi Begum.$en$, $ru$Montagu-Chelmsford Reforms ke tehat Dyarchy System aaya aur 21 saal se zyada umar ki tamam khawateen ko vote ka haq mila. Khilafat Tehreek 1919 mein Muhammad Ali Jauhar ne Bombay se shuru ki, pehla ijlas Delhi mein hua. 1932 mein Hejaz ka naam Kingdom of Saudi Arabia (KSA) ho gaya. Bi-Amma (asal naam Abadi Begum) Ali Bardaran ki walida theen.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 11, $en$Quick Revision - Important Years:
Year — Event
1901 — NWFP became a separate province
1905 — Partition of Bengal; Swadeshi Movement; Russo-Japanese War - Japan won
1906 — Simla Deputation (35 leaders, Sir Agha Khan III); Muslim League announced 30 Dec, Dhaka
1909 — Minto-Morley Reforms
1911 — Delhi Durbar; capital shifted to Delhi
1912 — Al-Hilal newspaper - Maulana Abul Kalam Azad
1913 — Cawnpore Mosque Incident (133 martyred); Jinnah joined AIML; Comrade and Hamdard; Islamia College Peshawar
1915 — Gandhi returned to India after 20 years in South Africa
1916 — Lucknow Pact - Tilak and Jinnah; Lord Chelmsford became Viceroy
1918 — World War I ended - Allies won
1919 — Anglo-Afghan (Rawalpindi) Treaty; Jallianwala Bagh 13 April; Rowlatt Act; Khilafat Movement; Montagu-Chelmsford Reforms
1932 — Hejaz renamed Kingdom of Saudi Arabia (KSA)$en$, $ru$Ye saal wali table revision ke liye hai - paper se pehle sirf ye parh lene se Lecture 2 ke zyada tar MCQs cover ho jayenge.$ru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 1, 'lecture', 0, $q$NWFP became a separate province in:$q$, $opt$["1901", "1905", "1906", "1911"]$opt$::jsonb, 0, $ex$NWFP (now KPK) became a separate province in 1901.$ex$, $exru$NWFP (aaj ka KPK) 1901 mein alag sooba bana.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 1, 'lecture', 1, $q$After the Partition of Bengal (1905), the capital of East Bengal was:$q$, $opt$["Calcutta", "Dhaka", "Delhi", "Simla"]$opt$::jsonb, 1, $ex$East Bengal (Muslim majority) had its capital at Dhaka; West Bengal's capital was Calcutta.$ex$, $exru$East Bengal (Muslim aksariyat) ka darul-hukumat Dhaka tha, West Bengal ka Calcutta.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 1, 'lecture', 2, $q$How many Muslim leaders met Lord Minto in the Simla Deputation (1906)?$q$, $opt$["25", "30", "35", "40"]$opt$::jsonb, 2, $ex$35 Muslim leaders met Lord Minto at Simla, headed by Sir Agha Khan III.$ex$, $exru$Simla Deputation mein 35 Muslim rehnuma Lord Minto se mile, sarbarah Sir Agha Khan III thay.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 1, 'lecture', 3, $q$The formation of a political party for Muslims was announced on 30 December 1906 at:$q$, $opt$["Aligarh", "Simla", "Delhi", "Dhaka"]$opt$::jsonb, 3, $ex$On 30 Dec 1906 at the Muhammadan Educational Conference session in Dhaka, Nawab Salimullah Khan announced the formation of a political party for Muslims.$ex$, $exru$30 December 1906 ko Dhaka mein Nawab Salimullah Khan ne Musalmanon ki siyasi jamaat ke qayaam ka elan kiya.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 1, 'lecture', 4, $q$M. A. Jinnah joined the All India Muslim League in 1913 at the suggestion of:$q$, $opt$["Maulana Muhammad Ali Johar", "Sir Agha Khan III", "Nawab Salimullah Khan", "Maulana Abul Kalam Azad"]$opt$::jsonb, 0, $ex$Jinnah joined AIML in 1913 at the suggestion of Maulana Muhammad Ali Johar.$ex$, $exru$Quaid-e-Azam ne 1913 mein Maulana Muhammad Ali Johar ke mashware par Muslim League join ki.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 1, 'lecture', 5, $q$In the Cawnpore Mosque Incident (1913), how many Muslims were martyred?$q$, $opt$["100", "133", "379", "1200"]$opt$::jsonb, 1, $ex$133 Muslims were martyred in the Cawnpore Mosque Incident of 1913.$ex$, $exru$Cawnpore Masjid waqiye (1913) mein 133 Musalman shaheed hue.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 1, 'lecture', 6, $q$The newspaper Al-Hilal (1912) was started by:$q$, $opt$["Maulana Muhammad Ali Johar", "Sir Abdul Qayyum", "Maulana Abul Kalam Azad", "Bal Gangadhar Tilak"]$opt$::jsonb, 2, $ex$Al-Hilal was started by Maulana Abul Kalam Azad in 1912.$ex$, $exru$Al-Hilal 1912 mein Maulana Abul Kalam Azad ne shuru kiya.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 1, 'lecture', 7, $q$The Lucknow Pact (1916) was signed between INC and AIML. Its key signatories were:$q$, $opt$["Gandhi and Jinnah", "Tilak and Jinnah", "Gokhale and Agha Khan", "Tilak and Gandhi"]$opt$::jsonb, 1, $ex$Key signatories of Lucknow Pact were Bal Gangadhar Tilak (INC) and M. Ali Jinnah (AIML).$ex$, $exru$Lucknow Pact par Tilak (Congress) aur Quaid-e-Azam (Muslim League) ne dastakhat kiye.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 1, 'lecture', 8, $q$Jallianwala Bagh Massacre occurred on:$q$, $opt$["13 April 1919", "30 December 1906", "12 December 1911", "10 May 1857"]$opt$::jsonb, 0, $ex$Jallianwala Bagh Massacre occurred on 13 April 1919; 379 people were killed and about 1200 injured.$ex$, $exru$Jallianwala Bagh ka waqia 13 April 1919 ko hua; 379 afrad shaheed aur taqreeban 1200 zakhmi hue.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 1), 1, 'lecture', 9, $q$The Khilafat Movement (1919) was started by Muhammad Ali Jauhar at:$q$, $opt$["Delhi", "Dhaka", "Bombay", "Aligarh"]$opt$::jsonb, 2, $ex$Khilafat Movement was started by Muhammad Ali Jauhar at Bombay in 1919; its first session was held at Delhi.$ex$, $exru$Khilafat Tehreek 1919 mein Muhammad Ali Jauhar ne Bombay se shuru ki; pehla ijlas Delhi mein hua.$exru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 0, $en$1. Movements of 1920-1922:
Year — Event
1920 — Non-Cooperation Movement was started by Gandhi.
1920 — Due to this movement, M. Ali Jinnah resigned from Indian National Congress.
1920 — Hijrat Movement was started by Molana Abu Al Kalam Azad and Abdul Majeed Sindhi.
- — Molana Abu Al Kalam Azad was given the title 'Show Boy of Congress' by M. Ali Jinnah.
1921 — Mutiny of Moplas started in Kerala.
1921-1926 — Lord Reading served as Viceroy of India from 1921 to 1926.
1920 — Treaty of Sevres was signed by Allies of WWI.
- — Ali Brothers opposed this treaty and formed the Khilafat Delegation.
1913-1920 — Silk Letter Movement was started in 1913 by Molana Ubaid Ullah Sindhi from Afghanistan and Mehmud-ul-Hasan from Hejaz. It ended in 1920.
1922 — Chora Chori Incident occurred when protesters clashed with police during Non-Cooperation Movement.
Lecture Notes:
- M. Ali Jinnah joined Indian National Congress in 1906 on the advice of Gokhale, resigned in 1920 due to Non-Cooperation Movement, and had joined Muslim League in 1913 on the advice of Muhammad Ali Johar.
- Hijrat Movement: Molana Abu Al Kalam Azad and Abdul Majeed Sindhi gave a fatwa that India had become Dar-ul-Harb (war-affected land), so Muslims should migrate to Dar-ul-Aman, which they called Afghanistan. People sold their homes, animals and belongings and migrated; Afghanistan first allowed people in, then closed its doors, leaving many homeless. Jinnah had warned Muslims not to migrate.
- Mutiny of Moplas: in Kerala; about 8,000 Muslims were martyred in this mutiny.
- Khilafat Delegation: Ali Brothers took the delegation to London to meet British Prime Minister David Lloyd George and were arrested there; Gandhi then took command of Khilafat Movement. Their mother was Abadi Begum, whose poem said 'Bolain Amma Muhammad Ali ki, jaan beta Khilafat pe de do'.
- Silk Letter Movement: messages were written on a silk handkerchief (reshmi rumal) and sent to each other; the carrier of the silk letter was caught and the whole plan was exposed.
- Chora Chori is the name of a village. Protesters attacked the police and about 21 soldiers and one inspector were burnt alive in the police station.$en$, $ru$1920 mein Gandhi ne Non-Cooperation Movement shuru ki, jis ki wajah se M. Ali Jinnah ne Congress se resign kar diya. Hijrat Movement Molana Abu Al Kalam Azad aur Abdul Majeed Sindhi ne shuru ki; Jinnah ne Azad ko 'Show Boy of Congress' ka title diya. 1921 mein Kerala mein Moplas ki baghawat hui. Lord Reading 1921 se 1926 tak Viceroy raha. Treaty of Sevres (1920) ke khilaf Ali Brothers ne Khilafat Delegation banayi. Silk Letter Movement 1913 mein Ubaid Ullah Sindhi (Afghanistan se) aur Mehmud-ul-Hasan (Hejaz se) ne shuru ki, 1920 mein khatam hui. 1922 mein Chora Chori Incident hua.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 1, $en$2. Important Events of 1922-1923:
Year — Event
1923 — Times Magazine was published in New York by Henry Luce and Briton Hadden.
1923 — Liaqat Ali Khan joined All India Muslim League.
1922 — Allama Iqbal was given the title of 'Sir' by King George V.
1923 — Unionist Party was formed by Sir Sikandar Hayat and Choto Ram.
1923 — Treaty of Lausanne was signed in Switzerland, recognizing boundaries of modern Turkey.
1916 — Sykes-Picot Agreement was signed between UK and France.
1923 — Shudhi Movement was started by Hindus.
1923 — Sanghtan Movement was started by Hindus.
Lecture Notes:
- Sykes-Picot Agreement (1916): UK and France had already divided the areas of the Ottoman Empire between themselves.
- Shudhi Movement: 'Shudhi' means pure (pak) in Hindi. Shudhi and Sanghtan movements said the Subcontinent is only for Hindus and must be purified of non-Hindus - either become Hindu or leave India. They said 200 million Hindus cannot be slaves of 70 million Muslims.$en$, $ru$1923 mein New York se Times Magazine Henry Luce aur Briton Hadden ne nikala, Liaqat Ali Khan Muslim League mein shamil hue, Unionist Party Sir Sikandar Hayat aur Choto Ram ne banayi, aur Switzerland mein Treaty of Lausanne hui jis se modern Turkey ki boundaries tasleem hui. Allama Iqbal ko 1922 mein King George V ne 'Sir' ka title diya. Sykes-Picot Agreement 1916 mein UK aur France ke darmiyan hua. 1923 mein Hindus ne Shudhi aur Sanghtan Movements shuru ki.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 2, $en$3. End of Khilafat to Simon Commission (1924-1928):
Year — Event
1924 — Khilafat was abolished. Abdul Majeed-II was Caliph at that time.
1926-1931 — Lord Irwin was Viceroy of India from 1926 to 1931.
1927 — Delhi Muslim Proposal was given.
1927 — Simon Commission was announced. It had 7 British members.
1928 — Simon Commission came to India in 1928, opposed with 'Go Back Simon' slogans.
Lecture Notes:
- Khilafat was abolished by Mustafa Kemal Ataturk, who laid the foundation of modern Turkey.
- Delhi Muslim Proposal background: Muslims had demanded separate electorate in 1906, got it in 1909 under Minto-Morley Reforms, and Congress accepted it in Lucknow Pact 1916, when Jinnah was given the title of Hindu-Muslim unity. In Delhi Proposals, Congress asked Muslims to give up separate electorate and Jinnah gave up this demand.
- Simon Commission was strongly opposed by Hindus; some Muslim parties accepted it. Lala Lajpat Rai, who built Gulab Devi Hospital in Lahore in his mother's name, died in the lathi charge during the Simon Commission protest. Bhagat Singh belonged to Faisalabad and was hanged in Lahore Jail in 1931.$en$, $ru$1924 mein Khilafat khatam kar di gayi, us waqt Abdul Majeed-II Caliph thay. Lord Irwin 1926 se 1931 tak Viceroy raha. 1927 mein Delhi Muslim Proposal di gayi aur Simon Commission announce hua jis ke 7 British members thay. 1928 mein jab Commission India aaya to 'Go Back Simon' ke naaron se us ki mukhalfat hui.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 3, $en$4. Nehru Report and Fourteen Points (1928-1930):
Year — Event
31 October 1929 — Ghazi Alamuddin Shaheed was executed in Mianwali Jail.
1930 — Simon Commission Report was published.
- — Unionist Party was founded by Sikandar Hayat and Choto Ram.
1928 — All Parties Conference was held by Motilal Nehru.
1928 — Nehru Report was presented by Motilal Nehru, assisted by Jawahar Lal Nehru.
1929 — M. Ali Jinnah gave his Fourteen Points.
- — M. Ali Johar also helped in drafting Jinnah's Fourteen Points.
- — All India Muslim League was divided into two groups: Calcutta Muslim League (Jinnah, M. Ali Johar, Shaukat Ali) and Lahore Muslim League (Sir Shafee, Allama Iqbal).
- — Congress opposed Simon Commission while Lahore Muslim League and Unionist Party supported it.
- — Total 11 members in Simon Commission, out of which only 2 were Muslims (Sir Shafi and Syed Abdullah Haroon).
- — Muslims demanded 1/3rd seats in all legislatures.
1929 — Muhammad Ali Jinnah gave his famous Fourteen Points. Maulana Muhammad Ali Johar helped him in these points.
Lecture Notes:
- Jawahar Lal Nehru, who assisted Motilal Nehru as secretary in Nehru Report, was his son; he became the first Prime Minister of India and remained longest-serving Prime Minister.
- Muslims refused to accept Nehru Report. Jinnah said if three things are changed, we will accept it: Muslims demanded 1/3rd seats in all legislatures; provincial system instead of federal system, so Muslims could form governments in their own provinces like Bengal, Punjab and Sindh; and Punjab and Bengal should get seats according to population, for at least 10 years. These were not accepted, so Jinnah refused the report and gave his Fourteen Points.$en$, $ru$31 October 1929 ko Ghazi Alamuddin Shaheed ko Mianwali Jail mein phansi di gayi. Simon Commission ki report 1930 mein aayi. 1928 mein Motilal Nehru ne All Parties Conference ki aur Nehru Report pesh ki, jis mein Jawahar Lal Nehru ne madad ki. Is ke jawab mein 1929 mein Jinnah ne apne mashhoor Fourteen Points diye, jin mein M. Ali Johar ne madad ki. Muslim League do groups mein bat gayi: Calcutta Muslim League (Jinnah, M. Ali Johar, Shaukat Ali) aur Lahore Muslim League (Sir Shafee, Allama Iqbal). Congress ne Simon Commission ki mukhalfat ki jabke Lahore Muslim League aur Unionist Party ne support kiya. Musalmanon ne tamam legislatures mein 1/3 seats ka mutalba kiya.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 4, $en$5. Round Table Conference and Movements of 1929-1930:
Year — Event
1930 — 1st Round Table Conference was held at London.
1930 — Salt March / Dandi March was started.
1930 — Congress started Civil Disobedience Movement.
1929 — Khudai Khidmatgar Movement was started by Khan Abdul Ghaffar Khan to oppose British in India's NWFP.
- — Title of Abdul Ghaffar Khan was Frontier Gandhi.
1929 — Tehreek-e-Ahrar was started by Atta Ullah Shah Bukhari.
Lecture Notes:
- There were three Round Table Conferences: 1930, 1931 and 1932. Gandhi and Allama Iqbal did not participate in the First Round Table Conference.
- Salt March: Gandhi marched to Dandi, the place from where salt was taken out; by the time the march reached Dandi, about fifty to sixty thousand people had joined it, and people started taking out salt themselves.
- Frontier means Sarhadi - Abdul Ghaffar Khan was called Sarhadi Gandhi; he opposed the partition of the Subcontinent.
- Biography of Atta Ullah Shah Bukhari was written by Shorish Kashmiri.$en$, $ru$1930 mein pehli Round Table Conference London mein hui, Salt March / Dandi March shuru hua aur Congress ne Civil Disobedience Movement chalayi. 1929 mein Khan Abdul Ghaffar Khan ne NWFP mein Khudai Khidmatgar Movement shuru ki; un ka title Frontier Gandhi tha. Usi saal Atta Ullah Shah Bukhari ne Tehreek-e-Ahrar shuru ki.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 5, $en$6. Allahabad Address and Events of 1930-1931:
Year — Event
1931 — After First Round Table Conference, Maulana Muhammad Ali Johar died at London and was buried at Palestine.
- — Mujahid Hindi was the title of Maulana Muhammad Ali Johar.
29 Dec 1930 — Allama Iqbal delivered his address at Allahabad, known as Khutba-e-Allahabad.
1931 — Gandhi-Irwin Pact was signed between M.K. Gandhi and Lord Irwin.
1931 — Second Round Table Conference was held in which Gandhi and Allama Iqbal participated, but no solution occurred.
1931-1934 — Muhammad Ali Jinnah went to self-exile in London till 1934.
1931 — Khaksar Movement was started by Inayatullah Khan Mashriqi at Lahore.
Lecture Notes:
- Khutba-e-Allahabad: Allama Iqbal for the first time demanded a separate homeland for Muslims; the name Pakistan was proposed later, in 1933, by Ch. Rahmat Ali.
- Gandhi-Irwin Pact: Irwin asked Gandhi to end Civil Disobedience Movement and join Round Table Conference. Gandhi demanded that people who had left jobs on his call should get their jobs back, lands seized for not paying tax should be returned, and people living near the sea should be allowed to make their own salt. Irwin accepted these conditions. Gandhi also asked for Bhagat Singh to be released, but Irwin refused.
- Third Round Table Conference was held in 1932.$en$, $ru$Pehli Round Table Conference ke baad 1931 mein Maulana Muhammad Ali Johar London mein wafat pa gaye aur Palestine mein dafan hue; un ka title Mujahid Hindi tha. 29 December 1930 ko Allama Iqbal ne Allahabad mein apna mashhoor khutba diya. 1931 mein Gandhi-Irwin Pact hua, dusri Round Table Conference mein Gandhi aur Iqbal shamil hue lekin koi hal na nikla. Jinnah 1931 mein London self-exile par chale gaye aur 1934 tak wahan rahe. Khaksar Movement 1931 mein Inayatullah Khan Mashriqi ne Lahore se shuru ki.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 6, $en$7. Muslim Women and MacDonald Award (1932):
Point — Detail
Begum Shahnawaz Ara — Participated in all Round Table Conferences from All India Muslim League.
Lahore Resolution — Which lady participated in Lahore Resolution and named it as Pakistan Resolution? Ans: Begum Muhammad Ali Johar.
Original name — Original name of Begum M. Ali Johar was Amjadi Begum.
MSF — First woman Head of Muslim Student Federation (MSF) was Shaista Ikram Ullah.
APWA (1949) — Begum Ra'ana Liaqat Ali Khan formed All Pakistan Women's Association (APWA) in 1949 to help empower Pakistani women.
1932 — MacDonald Award was started by British PM Ramsay MacDonald, and he gave a separate electorate right for all peoples.
Lecture Notes:
- MacDonald Award gave separate electorate to all, including lower-caste Hindus, who were treated very badly by upper-caste Hindus. Gandhi went on hunger strike, saying Hindus were being divided; lower-caste people, under pressure, resigned from their seats.$en$, $ru$Begum Shahnawaz Ara Muslim League ki taraf se tamam Round Table Conferences mein shamil hui. Lahore Resolution ko Pakistan Resolution ka naam Begum Muhammad Ali Johar ne diya, jin ka asal naam Amjadi Begum tha. MSF ki pehli woman Head Shaista Ikram Ullah thi. Begum Ra'ana Liaqat Ali Khan ne 1949 mein APWA banayi. 1932 mein British PM Ramsay MacDonald ke MacDonald Award se tamam logon ko separate electorate ka haq mila.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 7, $en$8. 'Now or Never' and Events of 1932-1935:
Year — Event
1932 — Poona Pact was signed between Hindus.
1933 — "Now or Never" was published by Ch. Rahmat Ali and it consisted of four pages.
- — At that time, Ch. Rahmat Ali was a student at Cambridge University, England.
03 Feb 1951 — Ch. Rahmat Ali died on 03 Feb, 1951 and was buried on 20 Feb, 1951 at England.
1934 — After self-exile of M. Ali Jinnah, Muhammad Ali Jinnah became the permanent President of All India Muslim League.
1934 — Gandhi resigned from Indian National Congress.
1935 — Govt. of India Act was passed.
Lecture Notes:
- In 'Now or Never' pamphlet, the name Pakistan was proposed. Ch. Rahmat Ali was called a traitor (ghaddar) in England, died there in 1951, and nobody was ready to bring him back to his own country.$en$, $ru$1932 mein Hindus ke darmiyan Poona Pact hua. 1933 mein Ch. Rahmat Ali ne chaar safhon ka 'Now or Never' publish kiya; us waqt woh Cambridge University, England ke student thay. Un ki wafat 3 February 1951 ko hui aur 20 February 1951 ko England mein dafan hue. 1934 mein self-exile se wapas aa kar Jinnah Muslim League ke permanent President ban gaye, Gandhi ne Congress se resign kiya, aur 1935 mein Govt. of India Act pass hua.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 8, $en$9. Government of India Act 1935 - Important Decisions:
In 1935 Act, the following important decisions were adopted:
No. — Decision
(i) — Aden and Burma declared as Independent States.
(ii) — Sindh was separated from Bombay and became a separate province.
(iii) — Federal Public Service Commission was made.
(iv) — Dyarchy System was abolished.
(v) — India was divided into 11 provinces.
- Burma got independence under 1935 Act and was separated in 1937.
- Sindh became a separate province in 1936.
- There were total 321 Articles in the 1935 Act.
Lecture Notes:
- Pakistan's first constitution came in 1956, second in 1962 and third in 1973. From 1947 to 1956, for 9 years, Pakistan was run under the Government of India Act 1935.$en$, $ru$1935 Act ke aham faislay: Aden aur Burma independent states qarar diye gaye, Sindh Bombay se alag ho kar separate province bana (1936 mein), Federal Public Service Commission bani, Dyarchy System khatam hua aur India 11 provinces mein taqseem hua. Burma 1937 mein alag hua. Act mein kul 321 Articles thay.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 9, $en$10. Elections of 1937 and Congress Ministries:
In 1937, Elections were held in the Subcontinent and there were total 1585 seats in elections:
Party — Seats Won
Congress — 711 seats
AIML — 106 seats
Unionist Party — 101 seats
- Congress made government in seven provinces and one province was later added to Congress government. But in election, Congress made govt. in seven provinces.
- All India Muslim League was unable to make govt. in a single province.
- Unionist Party made govt. in one province, that was Punjab.
- In 1937, Sikandar Hayat joined AIML. (He was the founder of Unionist Party)
- Flag of UK is called Union Jack.
- From 1937 to 1939 there were the era of Congress Ministries. (Congress ministries were biased against Muslims and favored Hindus.)
Congress Ministries - Important Points:
No. — Point
1 — Vande Mataram was written by Bankim Chandra Chatterjee. (It was the national song of Hindus and against Muslims.)
2 — Prohibition of Slaughtering of cow.
3 — Wardha Scheme of Basic Education was introduced in 1937 by Dr. Zakir Hussain under the guidance of Mahatma Gandhi.
4 — Wadiya Mandar Scheme is the other name of Wardha Scheme.
Lecture Notes:
- Vande Mataram was made compulsory to listen to with respect in Congress Ministries.$en$, $ru$1937 ke elections mein kul 1585 seats thi: Congress ne 711, AIML ne 106 aur Unionist Party ne 101 seats jeeti. Congress ne saat provinces mein government banayi (baad mein ek aur province shamil hua), Muslim League kisi ek province mein bhi government na bana saki, Unionist Party ne Punjab mein government banayi. 1937 mein Sikandar Hayat AIML mein shamil ho gaye. UK ke flag ko Union Jack kehte hain. 1937 se 1939 tak Congress Ministries ka dor raha jo Musalmanon ke khilaf aur Hindus ke haq mein thi: Vande Mataram (Bankim Chandra Chatterjee), gaaye ke zibah par pabandi, aur 1937 mein Dr. Zakir Hussain ki Wardha Scheme jis ka dusra naam Wadiya Mandar Scheme hai.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 10, $en$11. World War II and Day of Deliverance (1939):
Year — Event
1939 — World War II was started. (Britain involved India in the war without consulting Congress. Congress opposed and its ministers resigned.)
Nov 1939 — Congress resigned from their ministries.
22 Dec 1939 — Quaid-e-Azam celebrated Day of Deliverance.
1938 — Pirpur Report was written by Raja Syed Mehdi on the order of Mr. Ali Jinnah.
Lecture Notes:
- Pirpur Report contains the story of oppression by Hindus and Congress on Muslims during the two years of Congress government. Day of Deliverance is also called Youm-e-Nijat.$en$, $ru$1939 mein World War II shuru hui; Britain ne Congress se mashwara kiye baghair India ko jang mein shamil kar diya, Congress ne mukhalfat ki aur November 1939 mein us ke ministers ne resign kar diya. 22 December 1939 ko Quaid-e-Azam ne Day of Deliverance manaya. Pirpur Report 1938 mein Raja Syed Mehdi ne Jinnah ke hukm par likhi thi.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 11, $en$Quick Revision - Important Years:
Year — Event
1913-1920 — Silk Letter Movement - Ubaid Ullah Sindhi and Mehmud-ul-Hasan
1916 — Sykes-Picot Agreement - UK and France
1920 — Non-Cooperation Movement - Gandhi; Jinnah resigned from Congress
1920 — Hijrat Movement; Treaty of Sevres; Khilafat Delegation
1921 — Mutiny of Moplas in Kerala; Lord Reading Viceroy (1921-1926)
1922 — Chora Chori Incident; Iqbal given title 'Sir'
1923 — Times Magazine; Liaqat Ali Khan joined AIML; Unionist Party; Shudhi and Sanghtan Movements
1924 — Khilafat abolished - Abdul Majeed-II was Caliph
1927 — Delhi Muslim Proposal; Simon Commission announced (7 British members)
1928 — Simon Commission came to India; Nehru Report
1929 — Fourteen Points; Khudai Khidmatgar; Tehreek-e-Ahrar; Ghazi Alamuddin Shaheed executed
1930 — 1st Round Table Conference, London; Salt March; Khutba-e-Allahabad (29 Dec)
1931 — Gandhi-Irwin Pact; 2nd Round Table Conference; Khaksar Movement
1932 — MacDonald Award; Poona Pact
1933 — "Now or Never" - Ch. Rahmat Ali (four pages)
1934 — Jinnah permanent President of AIML; Gandhi resigned from Congress
1935 — Govt. of India Act - 321 Articles, 11 provinces
1937 — Elections - Congress 711, AIML 106, Unionist 101 seats
1937-1939 — Congress Ministries era
1938 — Pirpur Report - Raja Syed Mehdi
1939 — World War II; Congress resigned (Nov); Day of Deliverance (22 Dec)$en$, $ru$Ye saal wali table revision ke liye hai - paper se pehle sirf ye parh lene se Lecture 3 ke zyada tar MCQs cover ho jayenge.$ru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 2, 'lecture', 0, $q$The Non-Cooperation Movement was started in 1920 by:$q$, $opt$["M. Ali Jinnah", "Gandhi", "Molana Abu Al Kalam Azad", "Lord Reading"]$opt$::jsonb, 1, $ex$In 1920, Non-Cooperation Movement was started by Gandhi. Due to this movement, M. Ali Jinnah resigned from Indian National Congress.$ex$, $exru$1920 mein Non-Cooperation Movement Gandhi ne shuru ki thi, jis ki wajah se M. Ali Jinnah ne Congress se resign kar diya.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 2, 'lecture', 1, $q$Molana Abu Al Kalam Azad was given the title 'Show Boy of Congress' by:$q$, $opt$["Gandhi", "Abdul Majeed Sindhi", "M. Ali Jinnah", "Ali Brothers"]$opt$::jsonb, 2, $ex$Molana Abu Al Kalam Azad was given the title 'Show Boy of Congress' by M. Ali Jinnah.$ex$, $exru$Molana Abu Al Kalam Azad ko 'Show Boy of Congress' ka title M. Ali Jinnah ne diya tha.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 2, 'lecture', 2, $q$In Silk Letter Movement (1913), Molana Ubaid Ullah Sindhi was from Afghanistan and Mehmud-ul-Hasan was from:$q$, $opt$["Hejaz", "Kerala", "London", "Delhi"]$opt$::jsonb, 0, $ex$Silk Letter Movement was started in 1913 by Molana Ubaid Ullah Sindhi from Afghanistan and Mehmud-ul-Hasan from Hejaz. It ended in 1920.$ex$, $exru$Silk Letter Movement 1913 mein Ubaid Ullah Sindhi ne Afghanistan se aur Mehmud-ul-Hasan ne Hejaz se shuru ki thi; 1920 mein khatam hui.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 2, 'lecture', 3, $q$Simon Commission was announced in 1927 and it had how many British members?$q$, $opt$["5", "7", "11", "2"]$opt$::jsonb, 1, $ex$In 1927, Simon Commission was announced. It had 7 British members. It came to India in 1928, opposed with 'Go Back Simon' slogans.$ex$, $exru$Simon Commission 1927 mein announce hua, is ke 7 British members thay; 1928 mein India aaya to 'Go Back Simon' ke naaron se mukhalfat hui.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 2, 'lecture', 4, $q$M. Ali Jinnah gave his Fourteen Points in 1929. Who also helped in drafting them?$q$, $opt$["Motilal Nehru", "Sir Shafee", "M. Ali Johar", "Allama Iqbal"]$opt$::jsonb, 2, $ex$In 1929, M. Ali Jinnah gave his Fourteen Points. M. Ali Johar also helped in drafting Jinnah's Fourteen Points.$ex$, $exru$1929 mein Jinnah ne Fourteen Points diye, jin ko draft karne mein M. Ali Johar ne bhi madad ki.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 2, 'lecture', 5, $q$Allama Iqbal delivered his Allahabad Address (Khutba-e-Allahabad) on:$q$, $opt$["29 Dec 1930", "23 March 1940", "16 Aug 1946", "22 Dec 1939"]$opt$::jsonb, 0, $ex$On 29 Dec 1930, Allama Iqbal delivered his address at Allahabad, known as Khutba-e-Allahabad.$ex$, $exru$29 December 1930 ko Allama Iqbal ne Allahabad mein apna khutba diya, jo Khutba-e-Allahabad kehlata hai.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 2, 'lecture', 6, $q$'Now or Never' was published in 1933 by Ch. Rahmat Ali. It consisted of:$q$, $opt$["Four pages", "Seven pages", "Fourteen pages", "Two pages"]$opt$::jsonb, 0, $ex$In 1933, 'Now or Never' was published by Ch. Rahmat Ali and it consisted of four pages. At that time he was a student at Cambridge University, England.$ex$, $exru$1933 mein Ch. Rahmat Ali ne 'Now or Never' publish kiya jo chaar safhon par mushtamil tha; us waqt woh Cambridge University ke student thay.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 2, 'lecture', 7, $q$There were total how many Articles in the Government of India Act 1935?$q$, $opt$["321", "1585", "711", "106"]$opt$::jsonb, 0, $ex$There were total 321 Articles in the 1935 Act. India was divided into 11 provinces under it.$ex$, $exru$1935 Act mein kul 321 Articles thay aur India 11 provinces mein taqseem hua.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 2, 'lecture', 8, $q$In 1937 elections there were total 1585 seats. Congress won:$q$, $opt$["106 seats", "101 seats", "711 seats", "425 seats"]$opt$::jsonb, 2, $ex$In 1937 elections, Congress won 711 seats, AIML won 106 seats and Unionist Party won 101 seats.$ex$, $exru$1937 ke elections mein Congress ne 711, AIML ne 106 aur Unionist Party ne 101 seats jeeti.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 2), 2, 'lecture', 9, $q$Quaid-e-Azam celebrated Day of Deliverance on:$q$, $opt$["14 Aug 1947", "22 Dec 1939", "29 Dec 1930", "16 Aug 1946"]$opt$::jsonb, 1, $ex$In Nov 1939, Congress resigned from their ministries. On 22 Dec 1939, Quaid-e-Azam celebrated Day of Deliverance.$ex$, $exru$November 1939 mein Congress ne ministries se resign kiya aur 22 December 1939 ko Quaid-e-Azam ne Day of Deliverance manaya.$exru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 0, $en$1. Sharif Report, August Offer and Lahore Resolution (1938-1940):
Year — Event
1938 — Sharif Report was written by Mr. Sharif.
1936-1943 — Lord Linlithgow was Viceroy of India (1936-1943) - Longest serving Viceroy of India.
1940 — August Offer (1940): Minorities given veto power in any decision.
1940 — August Offer was rejected by Congress but accepted by AIML.
1940 — 27th Session of AIML held at Minto Park (now Iqbal Park), Lahore.
23 March 1940 — Maulvi A.K. Fazal-ul-Haq proposed the resolution on 23 March 1940 - Known as Pakistan Resolution / Lahore Resolution.
- — Lahore Resolution was seconded by Ch. Khaleeq-uz-Zaman.
Supporters of the Lahore Resolution:
From — Supporter
Punjab — Sir Zafarullah Khan supported the resolution.
Sindh — Sir Abdullah Haroon
Bombay — Ibrahim Ismail Chundrigar
Balochistan — Qazi Essa
NWFP — Aurangzaib
Bengal — Maulvi A.K. Fazal-ul-Haq
Lecture Notes:
- Sharif Report was written in 1938 by Mr. Sharif (teacher said it was published in March 1939, but told students to confirm it).
- Lord Linlithgow ruled till October 1943.
- August Offer: no decision could be taken against the will of Muslims - they could veto it. It was in favour of Muslims, so AIML accepted it; it was against Congress interest, so Congress rejected it.
- Lahore Resolution was named Pakistan Resolution by Begum Muhammad Ali Johar (Amjadi Begum).
- Ibrahim Ismail Chundrigar (I.I. Chundrigar) later became Prime Minister of Pakistan.$en$, $ru$Sharif Report 1938 mein Mr. Sharif ne likhi. Lord Linlithgow 1936 se 1943 tak Viceroy raha - sab se lamba arsa rehne wala Viceroy. August Offer 1940 mein minorities ko har faislay mein veto power di gayi; Congress ne reject ki, AIML ne accept ki. 1940 mein AIML ka 27th Session Minto Park (ab Iqbal Park), Lahore mein hua jahan 23 March 1940 ko Maulvi A.K. Fazal-ul-Haq ne Pakistan Resolution / Lahore Resolution pesh ki, Ch. Khaleeq-uz-Zaman ne second kiya. Supporters: Punjab se Sir Zafarullah Khan, Sindh se Sir Abdullah Haroon, Bombay se Ibrahim Ismail Chundrigar, Balochistan se Qazi Essa, NWFP se Aurangzaib aur Bengal se Fazal-ul-Haq.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 1, $en$2. Cripps Mission to C.R. Formula (1942-1944):
Year — Event
1942 — Cripps Mission came to India under Sir Stafford Cripps.
1942 — Quit India Movement started by Gandhi.
- — Quaid-e-Azam started 'Divide and Quit India' Movement.
- — Muslim Student Federation (MSF) formed by Raja of Mehmoodabad (real name Raja M. Amir Ahmed Khan).
1943 — Balochistan Muslim League was formed by Qazi M. Essa.
1944 — C.R. Formula (Jinnah-Gandhi Talks) proposed by Raj Gopal Acharya.
Lecture Notes:
- Divide and Quit India means: first divide, then leave. Muslims feared that if the British left a united India, they would escape British slavery only to fall into Hindu slavery.
- Both Quit India Movement and Divide and Quit India Movement started in 1942.
- First woman Head of MSF was Shaista Ikram Ullah.
- Qazi M. Essa had supported the Lahore Resolution from Balochistan.
- C.R. Formula 1944: Raj Gopal Acharya brought Jinnah and Gandhi to talks. Gandhi said: drop the Pakistan demand for now, first expel the British together, then settle between ourselves. Jinnah refused, fearing Hindu slavery after the British left.$en$, $ru$1942 mein Sir Stafford Cripps ke under Cripps Mission India aaya, Gandhi ne Quit India Movement shuru ki aur Quaid-e-Azam ne 'Divide and Quit India' Movement chalayi. MSF Raja of Mehmoodabad (asal naam Raja M. Amir Ahmed Khan) ne banayi. 1943 mein Qazi M. Essa ne Balochistan Muslim League banayi. 1944 mein Raj Gopal Acharya ne C.R. Formula (Jinnah-Gandhi Talks) pesh kiya.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 2, $en$3. Lord Wavell and Events of 1944-1945:
Year — Event
1943-Feb 1947 — Lord Wavell became the Viceroy of India and ruled from 1943 to February 1947.
- — Penultimate (second last) Viceroy of India was Lord Wavell.
1944 — Liaqat-Desai Pact was signed.
1945 — Jamiat Ulema-e-Islam was formed.
1945 — Wavell Plan was introduced.
1945 — Simla Conference was held (all political parties invited).
Lecture Notes:
- Lord Wavell was the penultimate (second last) Viceroy; the last Viceroy was Lord Mountbatten (1947).
- Liaqat Ali Khan was Pakistan's first Prime Minister.
- Simla Conference seat dispute: 5 seats were for Muslims. Congress wanted 1 of them for Abul Kalam Azad (a Muslim leader in Congress). Jinnah insisted all 5 go to AIML and none to Azad/Congress. For this stubbornness Jinnah was given the title 'Ziddi'. Then it was decided to hold elections to see who gets how many seats - the 1946 elections.
- Do not confuse the Simla conferences: in 1906, 35 Muslim leaders met Lord Minto at Simla (Simla Deputation); 1945 Simla Conference; after the 1971 war, Shimla Agreement in 1972.$en$, $ru$Lord Wavell 1943 se February 1947 tak Viceroy raha - woh dusra aakhri (penultimate) Viceroy tha. 1944 mein Liaqat-Desai Pact hua. 1945 mein Jamiat Ulema-e-Islam bani, Wavell Plan aaya aur Simla Conference hui jis mein tamam political parties ko bulaya gaya.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 3, $en$4. Elections of 1946 and Cabinet Mission Plan:
In 1946, Elections were held.
Seats — AIML Won
Center — 30/30 seats
Provinces — 425/492 seats
Bengal — 113/118 seats
In 1946, Cabinet Mission Plan came to India by UK Parliament members:
No. — Member
1 — Patrick Lawrence (Head)
2 — A.V. Alexander
3 — Sir Stafford Cripps
Cabinet Mission - Three Groups of Provinces:
They divided Provinces into three groups:
Group — Provinces
Group A — UP, CP, Bihar, Orissa, Bombay, Madras
Group B — NWFP, Punjab, Sindh, Balochistan
Group C — Assam and Bengal
Lecture Notes:
- Cabinet Mission divided provinces into 3 groups: Group B was today's Pakistan (NWFP, Punjab, Sindh, Balochistan), Group C was Assam and Bengal, and the remaining provinces were in Group A.$en$, $ru$1946 ke elections mein AIML ne Center se 30/30, Provinces se 425/492 aur Bengal se 113/118 seats jeeti. 1946 mein hi Cabinet Mission Plan aaya jis ke members Patrick Lawrence (Head), A.V. Alexander aur Sir Stafford Cripps thay. Unhon ne provinces ko teen groups mein taqseem kiya: Group A (UP, CP, Bihar, Orissa, Bombay, Madras), Group B (NWFP, Punjab, Sindh, Balochistan) aur Group C (Assam aur Bengal).$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 4, $en$5. Direct Action Day and Interim Government (1946):
On 16 Aug 1946, Direct Action Day celebrated by AIML (for strikes and economic shutdown to demand separate Muslim homeland).
Members of Muslim League in Interim Govt. of 1946:
Member — Ministry
1) Liaqat Ali Khan — Finance Minister
2) Sardar Abdul Rab Nishtar — Railway Minister
3) Jogendar Nath Mendal — Law Minister
4) Ibrahim Ismail Chandrigarh — Trade Minister
5) Raja Ghazanfar Ali — Health Minister
Overall Vice President of Interim Govt. was Jawahar Lal Nehru.
Lecture Notes:
- Interim Government ministries were given before Pakistan was made, after the 1946 elections.
- Ibrahim Ismail Chundrigar also later became Prime Minister of Pakistan.
- Jawahar Lal Nehru was Motilal Nehru's son and was secretary/assistant when the Nehru Report was given; he became India's first Prime Minister.$en$, $ru$16 August 1946 ko AIML ne Direct Action Day manaya - hartaal aur economic shutdown ke zariye alag Muslim homeland ka mutalba kiya gaya. Interim Government 1946 mein Muslim League ke members: Liaqat Ali Khan (Finance), Sardar Abdul Rab Nishtar (Railway), Jogendar Nath Mendal (Law), Ibrahim Ismail Chandrigarh (Trade) aur Raja Ghazanfar Ali (Health). Interim Govt. ke overall Vice President Jawahar Lal Nehru thay.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 5, $en$6. Mountbatten and the 3rd June 1947 Plan:
Year — Event
Feb-15 Aug 1947 — Lord Mountbatten ruled from Feb 1947 to 15 Aug 1947.
- — Viscount Mountbatten of Burma.
3rd June 1947 — 3rd June 1947 Plan: Subcontinent will be divided into two parts.
1947 — Indian Independence Act was given in 1947.
Five Areas of Punjab Given to India by Sir Radcliffe:
No. — Area
1 — Pathankot - Hindu Majority
2 — Batala - Muslim Majority
3 — Gurdaspur
4 — Ferozpur
5 — Zeera
Also in Bengal - Murshidabad, Nadia.
Lecture Notes:
- Viscount Mountbatten of Burma - 'Burma' in his title is often asked in papers.
- The British divided the Subcontinent out of compulsion, because they suffered heavy loss in World War II.
- Sir Radcliffe was the head of the Boundary Commission, sent to divide the boundaries.
- Batala, Gurdaspur, Ferozpur and Zeera were Muslim-majority areas, yet Radcliffe gave them to India; Pathankot had Hindu majority.$en$, $ru$Lord Mountbatten February 1947 se 15 August 1947 tak raha; us ka title Viscount Mountbatten of Burma tha. 3 June 1947 Plan ke mutabiq Subcontinent do hisson mein taqseem hona tha aur 1947 mein Indian Independence Act diya gaya. Sir Radcliffe ne Punjab ke paanch areas India ko diye: Pathankot (Hindu Majority), Batala (Muslim Majority), Gurdaspur, Ferozpur aur Zeera. Bengal mein Murshidabad aur Nadia bhi India ko mile.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 6, $en$7. Important Dates of August 1947:
Date — Event
07 Aug 1947 — Quaid-e-Azam left Delhi for Karachi.
11 Aug 1947 — First session of Constitutional Assembly was held.
11 Aug 1947 — National Flag was approved (designed by Amir-ud-Din Kudwai).
12 Aug 1947 — First bill proposed, conferring title 'Quaid-e-Azam' on M. A. Jinnah.
14 Aug 1947 — Pakistan got independence.
15 Aug 1947 — India got independence.
Lecture Notes:
- National Flag symbols: the crescent shows progress; the star shows light and knowledge; green colour shows the Muslim majority; white colour denotes the minority (non-Muslims).
- The title 'Quaid-e-Azam' was given to M.A. Jinnah by Maulana Mazharuddin Shaheed in 1938, in the annual session of AIML held at Patna.
- Justice Abdul Rasheed, who administered the oath to Quaid-e-Azam as Governor General, was Pakistan's first Chief Justice.$en$, $ru$7 August 1947 ko Quaid-e-Azam Delhi se Karachi rawana hue. 11 August ko Constitutional Assembly ka pehla session hua aur National Flag approve hua jo Amir-ud-Din Kudwai ne design kiya tha. 12 August ko pehla bill pesh hua jis se M. A. Jinnah ko 'Quaid-e-Azam' ka title diya gaya. 14 August 1947 ko Pakistan aur 15 August 1947 ko India azaad hua.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 7, $en$8. Important Events of Partition and Boundary Commissions:
Date — Event
15 August 1947 — Quaid-e-Azam took oath as Governor General, administered by Justice Abdul Rasheed.
17 August 1947 — Radcliffe divided both countries and gave the Radcliffe Award.
- — During demarcation of Punjab and Bengal, two people were from Pakistan and two from India along with Sir Radcliffe.
Punjab Boundary Commission:
Side — Members
From Pakistan side — Justice Din Muhammad, Justice Muhammad Munir
From Indian side — Mehr Chand, Teja Singh
Bengal Boundary Commission:
Side — Members
From Pakistan side — Abu Saleh Akram, S. A. Rehman
From Indian side — C. C. Biswas, B. K. Mukherjee
Lecture Notes:
- For the boundary division, 2 members were from Pakistan and 2 from India, with Radcliffe.$en$, $ru$15 August 1947 ko Quaid-e-Azam ne Governor General ka halaf uthaya, Justice Abdul Rasheed ne halaf dilaya. 17 August 1947 ko Radcliffe Award aaya. Punjab Boundary Commission mein Pakistan se Justice Din Muhammad aur Justice Muhammad Munir, India se Mehr Chand aur Teja Singh thay. Bengal Boundary Commission mein Pakistan se Abu Saleh Akram aur S. A. Rehman, India se C. C. Biswas aur B. K. Mukherjee thay.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 8, $en$9. Boundaries and States:
Boundary / Point — Detail
Working Boundary — The boundary of Pakistan that is directly joined with IOJK is the Working Boundary.
Radcliffe Boundary Line — Boundary line from the top of Punjab to the end of Sindh is known as the Radcliffe Boundary Line.
24th Parallel Line — Boundary of Sindh passing about 23.5 degrees latitude is known as the 24th Parallel Line.
Princely States — At the time of Partition, there were a total of 635 or 562 states, out of which 13 states joined Pakistan.
Hyderabad State — Hyderabad State wanted to join Pakistan because the ruler was Muslim, though about 85% of the population was Hindu. Nizam of Hyderabad wrote a letter to the UNO to join Pakistan, but Hindu majority wanted to join India. The real name of Nizam was Mir Osman Ali Khan.
Lecture Notes:
- The border between Azad Jammu & Kashmir and Indian Occupied Jammu & Kashmir is called the LOC (Line of Control).
- Working Boundary is that part of the border where Indian Occupied Kashmir is directly joined with Pakistan, not with Azad Kashmir.$en$, $ru$Pakistan ki woh boundary jo seedha IOJK se milti hai Working Boundary kehlati hai. Punjab ke top se Sindh ke end tak ki line Radcliffe Boundary Line hai. Sindh ki takreeban 23.5 degree latitude se guzarne wali boundary 24th Parallel Line kehlati hai. Partition ke waqt kul 635 ya 562 states thi, jin mein se 13 Pakistan mein shamil hui. Hyderabad ka ruler Muslim tha is liye woh Pakistan mein shamil hona chahta tha, lekin takreeban 85% aabadi Hindu thi; Nizam (asal naam Mir Osman Ali Khan) ne UNO ko letter bhi likha.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 9, $en$10. Hyderabad, Junagadh and Kashmir States:
Hyderabad and Junagadh States:
State — Detail
Hyderabad — On 13 Sep 1948, India attacked Hyderabad. By 18 Sep 1948, the Nizam of Hyderabad fled to Karachi.
Junagadh — Junagadh State wanted to join Pakistan because its ruler Muhammad Khan was Muslim, but 80% of the population was Hindu.
Junagadh — Distance of Junagadh to Karachi is 310 km.
Kashmir State:
- Kashmir was the largest state at the time of Partition, consisting of Jammu, Kashmir, Ladakh, and Gilgit-Baltistan.
- Maharaja Hari Singh was Hindu, while about 78-80% of the population were Muslims.
- Muslims wanted to join Pakistan, while Hari Singh wanted to join India or remain independent.
Lecture Notes:
- Hyderabad had no border with Pakistan, so India attacked it easily from all sides and occupied it. 85% population was Hindu who wanted to join India; only 15% were Muslims.
- Junagadh was also far from Karachi, so India occupied it easily. Pakistan had very few resources at that time and was already facing many problems, so it could not save Hyderabad and Junagadh.
- Both Hyderabad and Junagadh had Muslim rulers but Hindu-majority populations, so both areas went to India.$en$, $ru$13 September 1948 ko India ne Hyderabad par hamla kiya aur 18 September 1948 tak Nizam Karachi bhaag gaya. Junagadh ka ruler Muhammad Khan Muslim tha is liye woh Pakistan mein shamil hona chahta tha, lekin 80% aabadi Hindu thi; Junagadh se Karachi ka fasla 310 km hai. Kashmir Partition ke waqt sab se bari state thi - Jammu, Kashmir, Ladakh aur Gilgit-Baltistan par mushtamil. Maharaja Hari Singh Hindu tha jabke takreeban 78-80% aabadi Muslim thi jo Pakistan mein shamil hona chahti thi.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 10, $en$11. Kashmir and Partition Issues:
Date — Event
26 Oct 1947 — Hari Singh and Jawaharlal Nehru signed the Instrument of Accession.
27 Oct 1947 — Nehru sent Indian army into Kashmir and occupied it.
- — At that time, Frank Messervy was the 1st Army Chief of Pakistan.
01 Jan 1948 — India took the Kashmir issue to the UN, making it an international issue.
1972 — In 1972, the Shimla Agreement was signed between Pakistan and India, and both accepted the LOC.
Lecture Notes:
- Kashmir was the largest state at the time of partition, including Jammu, Kashmir, Ladakh and Gilgit-Baltistan.
- Frank Messervy was Pakistan's first Army Chief and he was a British officer. Quaid-e-Azam told him to send the army into Kashmir, but he flatly refused.
- Mujahideen from NWFP and Gilgit-Baltistan fought in Kashmir and freed a part of it, which is today called Azad Kashmir.
- Pakistan had no constitution for 9 years; it was run under the Government of India Act 1935 until its own constitution was made in 1956.
- On 1 July 1948, State Bank of Pakistan was inaugurated by Quaid-e-Azam Muhammad Ali Jinnah.
- Under the Shimla Agreement both countries accepted each other's LOC; after it, Kashmir is no longer an international issue but an issue between the two countries themselves.
- Azad Jammu & Kashmir and Gilgit-Baltistan are still not provinces of Pakistan; they have been given a special status.$en$, $ru$26 October 1947 ko Hari Singh aur Jawaharlal Nehru ne Instrument of Accession par sign kiye aur 27 October 1947 ko Nehru ne Indian army Kashmir bhej kar qabza kar liya. Us waqt Pakistan ke pehle Army Chief Frank Messervy thay. 1 January 1948 ko India Kashmir issue UN le gaya jis se ye international issue ban gaya. 1972 mein Shimla Agreement hua aur dono ne LOC tasleem ki.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 11, $en$12. Indus Water Treaty and River Division:
Date — Event
1 April 1948 — India stopped Pakistan's water.
19 Sep 1960 — The Indus Water Treaty was signed between Pakistan and India in Karachi with the help of the World Bank.
According to this treaty:
Given to — Rivers
Pakistan — Sindh, Chenab, and Jhelum rivers were given to Pakistan
India — Ravi, Sutlej, and Beas rivers were given to India
Lecture Notes:
- Tashkent Agreement: after the 1965 war, Pakistan and India made the Tashkent Agreement on 10 January 1966. Tashkent is the capital of Uzbekistan (Central Asia). It was made with the help of USSR (today's Russia). Both agreements are asked in papers: Indus Water Treaty with the help of World Bank, Tashkent Agreement with the help of USSR.$en$, $ru$1 April 1948 ko India ne Pakistan ka paani band kar diya. 19 September 1960 ko Karachi mein World Bank ki madad se Indus Water Treaty hua: Sindh, Chenab aur Jhelum Pakistan ko, aur Ravi, Sutlej aur Beas India ko mile.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 12, $en$13. Other Events and Partition Assets:
Year — Event
05 Aug 2019 — India abolished Articles 35A and 370, declaring Indian Occupied Kashmir as part of India.
1947 — Pakistan Relief Fund was started in 1947 for migrants.
1948 — Quaid-e-Azam Relief Fund was started in 1948 for migrants.
Partition — At the time of Partition, there were a total of 16 weapon factories in the Sub-continent. Only Wah Cantt became part of Pakistan.
Partition — There were a total of 913 factories in the Sub-continent, out of which 34 became part of Pakistan.
Partition — At the time of Partition, there were total 400 crore rupees in Indian Reserve Bank, out of which 75 crore were to be given to Pakistan.
30 January 1948 — Gandhi was assassinated on 30 January 1948 by Nathuram Godse.
Lecture Notes:
- At partition, about 1 crore 25 lakh people migrated to Pakistan, while about 50 lakh people migrated from Pakistan to India, which greatly increased Pakistan's problems.
- All 16 weapon factories were in India's area; none came in Pakistan's area. In exchange, Pakistan was given 50 crore rupees, and Pakistan then built its own factories.
- India gave Pakistan only 20-25 crore rupees at first out of its 75 crore share (teacher said this is not asked in papers).
- Gandhi went on hunger strike saying Pakistan's money should be given; because of Gandhi's hunger strike, Pakistan got its money. Later Gandhi was assassinated on 30 January 1948 by Nathuram Godse.$en$, $ru$5 August 2019 ko India ne Articles 35A aur 370 khatam kar ke Indian Occupied Kashmir ko India ka hissa qarar diya. Migrants ke liye 1947 mein Pakistan Relief Fund aur 1948 mein Quaid-e-Azam Relief Fund shuru hua. Partition ke waqt Sub-continent mein 16 weapon factories thi, sirf Wah Cantt Pakistan ko mili; kul 913 factories mein se 34 Pakistan ko mili. Indian Reserve Bank mein kul 400 crore rupees thay jin mein se 75 crore Pakistan ko milne thay. Gandhi ko 30 January 1948 ko Nathuram Godse ne qatal kiya.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 13, $en$14. Pakistan in UNO and Khan Abdul Ghaffar Khan:
Point — Detail
30 September 1947 — Pakistan joined UNO on 30 September 1947, and Afghanistan was the only country that opposed.
Durand Line — Afghanistan did not accept the Durand Line, that is why Afghanistan opposed Pakistan.
1929 — Khan Abdul Ghaffar Khan was the leader of Khudai Khidmatgar Movement, started in 1929. He opposed the partition of the Sub-continent.
Original name — Original name of Abdul Ghaffar Khan was Bacha Khan.
Title — Title of Abdul Ghaffar Khan was 'Frontier Gandhi'.
Brother — Khan Abdul Jabbar Khan was the brother of Khan Abdul Ghaffar Khan.
Title — Title of Abdul Jabbar Khan was Dr. Khan Sahib.
Lecture Notes:
- Both Khan Abdul Ghaffar Khan and his brother Khan Abdul Jabbar Khan were with Congress, hoping there would be no partition and Congress would rule. When Congress accepted partition, they said Congress had betrayed them.
- They also had a demand of 'Pakhtunistan' - a separate country for Pakhtuns - but nothing like that happened.
- Later, Khan Abdul Jabbar Khan accepted partition and became Chief Minister of West Pakistan.$en$, $ru$Pakistan 30 September 1947 ko UNO mein shamil hua; sirf Afghanistan ne mukhalfat ki kyunke woh Durand Line ko tasleem nahi karta tha. Khan Abdul Ghaffar Khan Khudai Khidmatgar Movement (1929) ke leader thay aur Partition ke khilaf thay; un ka asal naam Bacha Khan aur title Frontier Gandhi tha. Un ke bhai Khan Abdul Jabbar Khan ka title Dr. Khan Sahib tha.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 14, $en$Quick Revision - Important Years:
Year — Event
1938 — Sharif Report - Mr. Sharif
1936-1943 — Lord Linlithgow - longest serving Viceroy
1940 — August Offer; Lahore Resolution (23 March) - Fazal-ul-Haq
1942 — Cripps Mission; Quit India; Divide and Quit India
1943 — Balochistan Muslim League - Qazi M. Essa
1944 — C.R. Formula - Raj Gopal Acharya; Liaqat-Desai Pact
1945 — Jamiat Ulema-e-Islam; Wavell Plan; Simla Conference
1946 — Elections - AIML 30/30, 425/492, 113/118; Cabinet Mission Plan
16 Aug 1946 — Direct Action Day
1946 — Interim Government - Liaqat Ali Khan Finance Minister
3 June 1947 — 3rd June Plan - Subcontinent divided into two parts
14 Aug 1947 — Pakistan got independence
17 Aug 1947 — Radcliffe Award
30 Sep 1947 — Pakistan joined UNO - Afghanistan opposed
26-27 Oct 1947 — Instrument of Accession; Indian army entered Kashmir
01 Jan 1948 — India took Kashmir issue to the UN
30 Jan 1948 — Gandhi assassinated by Nathuram Godse
1 April 1948 — India stopped Pakistan's water
13-18 Sep 1948 — India attacked Hyderabad; Nizam fled to Karachi
19 Sep 1960 — Indus Water Treaty, Karachi - World Bank
1972 — Shimla Agreement - both accepted the LOC
05 Aug 2019 — India abolished Articles 35A and 370$en$, $ru$Ye saal wali table revision ke liye hai - paper se pehle sirf ye parh lene se Lecture 4 ke zyada tar MCQs cover ho jayenge.$ru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 3, 'lecture', 0, $q$The Lahore Resolution / Pakistan Resolution was proposed on 23 March 1940 by:$q$, $opt$["Ch. Khaleeq-uz-Zaman", "Sir Zafarullah Khan", "Maulvi A.K. Fazal-ul-Haq", "Sir Abdullah Haroon"]$opt$::jsonb, 2, $ex$Maulvi A.K. Fazal-ul-Haq proposed the resolution on 23 March 1940, known as Pakistan Resolution / Lahore Resolution. It was seconded by Ch. Khaleeq-uz-Zaman.$ex$, $exru$23 March 1940 ko Maulvi A.K. Fazal-ul-Haq ne Lahore Resolution pesh ki, Ch. Khaleeq-uz-Zaman ne second kiya.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 3, 'lecture', 1, $q$Under the August Offer (1940), minorities were given:$q$, $opt$["Separate electorate", "Veto power in any decision", "1/3rd seats", "11 provinces"]$opt$::jsonb, 1, $ex$August Offer (1940): Minorities given veto power in any decision. It was rejected by Congress but accepted by AIML.$ex$, $exru$August Offer 1940 mein minorities ko har faislay mein veto power di gayi; Congress ne reject ki, AIML ne accept ki.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 3, 'lecture', 2, $q$Cripps Mission came to India in 1942 under:$q$, $opt$["Patrick Lawrence", "Lord Wavell", "Sir Stafford Cripps", "A.V. Alexander"]$opt$::jsonb, 2, $ex$In 1942, Cripps Mission came to India under Sir Stafford Cripps.$ex$, $exru$1942 mein Cripps Mission Sir Stafford Cripps ke under India aaya.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 3, 'lecture', 3, $q$In 1946 elections, AIML won how many seats from the Center?$q$, $opt$["113/118", "425/492", "30/30", "106/1585"]$opt$::jsonb, 2, $ex$AIML won 30/30 seats from Center, 425/492 seats from Provinces, and 113/118 seats from Bengal in 1946 elections.$ex$, $exru$1946 ke elections mein AIML ne Center se 30/30, Provinces se 425/492 aur Bengal se 113/118 seats jeeti.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 3, 'lecture', 4, $q$Direct Action Day was celebrated by AIML on:$q$, $opt$["16 Aug 1946", "23 March 1940", "14 Aug 1947", "22 Dec 1939"]$opt$::jsonb, 0, $ex$On 16 Aug 1946, Direct Action Day celebrated by AIML for strikes and economic shutdown to demand separate Muslim homeland.$ex$, $exru$16 August 1946 ko AIML ne alag Muslim homeland ke mutalbay ke liye Direct Action Day manaya.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 3, 'lecture', 5, $q$Who was the Head of the Cabinet Mission Plan (1946)?$q$, $opt$["A.V. Alexander", "Sir Stafford Cripps", "Patrick Lawrence", "Lord Mountbatten"]$opt$::jsonb, 2, $ex$Cabinet Mission members were Patrick Lawrence (Head), A.V. Alexander and Sir Stafford Cripps.$ex$, $exru$Cabinet Mission ke Head Patrick Lawrence thay; A.V. Alexander aur Sir Stafford Cripps members thay.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 3, 'lecture', 6, $q$National Flag of Pakistan was approved on 11 Aug 1947. It was designed by:$q$, $opt$["Amir-ud-Din Kudwai", "Ch. Rahmat Ali", "Raja Ghazanfar Ali", "Justice Abdul Rasheed"]$opt$::jsonb, 0, $ex$On 11 Aug 1947, National Flag was approved, designed by Amir-ud-Din Kudwai.$ex$, $exru$11 August 1947 ko National Flag approve hua jo Amir-ud-Din Kudwai ne design kiya tha.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 3, 'lecture', 7, $q$Radcliffe Award was given on:$q$, $opt$["3 June 1947", "14 Aug 1947", "17 Aug 1947", "30 Sep 1947"]$opt$::jsonb, 2, $ex$On 17 August 1947, Radcliffe divided both countries and gave the Radcliffe Award.$ex$, $exru$17 August 1947 ko Radcliffe ne dono mulkon ko taqseem kiya aur Radcliffe Award diya.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 3, 'lecture', 8, $q$Under Indus Water Treaty (19 Sep 1960), which rivers were given to Pakistan?$q$, $opt$["Ravi, Sutlej, Beas", "Sindh, Chenab, Jhelum", "Sindh, Ravi, Beas", "Chenab, Ravi, Sutlej"]$opt$::jsonb, 1, $ex$Indus Water Treaty was signed in Karachi with the help of World Bank. Sindh, Chenab and Jhelum were given to Pakistan; Ravi, Sutlej and Beas to India.$ex$, $exru$Indus Water Treaty Karachi mein World Bank ki madad se hua: Sindh, Chenab, Jhelum Pakistan ko aur Ravi, Sutlej, Beas India ko mile.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 3), 3, 'lecture', 9, $q$Pakistan joined UNO on 30 September 1947. The only country that opposed was:$q$, $opt$["India", "Afghanistan", "UK", "France"]$opt$::jsonb, 1, $ex$Pakistan joined UNO on 30 September 1947, and Afghanistan was the only country that opposed, because it did not accept the Durand Line.$ex$, $exru$Pakistan 30 September 1947 ko UNO mein shamil hua; sirf Afghanistan ne mukhalfat ki kyunke woh Durand Line tasleem nahi karta tha.$exru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 0, $en$Lecture Overview: This lecture covers Pakistan after Partition: the early years 1948-1951, the Objective Resolution, PRODA, the Liaqat-Nehru Pact, the Rawalpindi Conspiracy, SEATO, CENTO and the One Unit Scheme, the Second Constituent Assembly and Dominion Status, the Constitutions of 1956, 1962 and 1973, a comparison of the 1962 and 1973 Constitutions, and the Amendments in the 1973 Constitution.$en$, $ru$Is lecture mein Pakistan ke ibtedai saal (1948-1951), Objective Resolution, PRODA, Liaqat-Nehru Pact, Rawalpindi Conspiracy, SEATO, CENTO, One Unit Scheme, aur 1956, 1962 aur 1973 ke Aaeen aur 1973 ke Aaeen ki tarameem parhi jayengi.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 1, $en$Pakistan after Partition (1948-1949): Date / Year — Event
After Partition — Khan Abdul Jabbar Khan accepted partition and served as first CM of West Pakistan according to One Unit Scheme.
03 Jan 1948 — Currency and Notes were formed.
01 July 1948 — State Bank of Pakistan was inaugurated by Q.A.M. Ali Jinnah.
1949 — All Pakistan's Women's Association (APWA) was formed by Begum Raana Liaqat Ali Khan.
11 Sep 1948 — M. Ali Jinnah died.
11 Sep 1948 — Quaid-e-Azam died due to Tuberculosis (TB) at Ziarat.
1948 — Communist Party was formed by Sajjad Zaheer.
1954 — Communist Party was banned.
07 March 1949 — Objective Resolution was proposed by Liaqat Ali Khan.
12 March 1949 — Objective Resolution was approved.
1946 — As in 1946, Interim Govt. Liaqat Ali Khan was Finance Minister and he proposed Poor Man Budget in 1946 or 1947.
Lecture Explanation - East and West Pakistan, and Quaid-e-Azam's Last Days
The lecture explains that at that time Pakistan had two provinces: East Pakistan (today's Bangladesh) and West Pakistan (today's Pakistan), with India in between. Today's four provinces were then one province, West Pakistan. Khan Abdul Jabbar Khan and his brother Khan Abdul Ghaffar Khan were with the Congress; when the Congress accepted partition, Khan Abdul Jabbar Khan accepted partition and later became the first CM of West Pakistan under the One Unit Scheme.
Quaid-e-Azam spent the last days of his life at Ziarat (near Quetta, Balochistan) and died due to Tuberculosis (TB). He was buried in Karachi, where Mazar-e-Quaid is located. The lecture also mentions that in his last days there was no proper ambulance available for him, and the ambulance taking him to hospital broke down on the way. The lecturer gave the example of Dr. Abdul Qadeer Khan, who made Pakistan a nuclear power, saying that those who did good for Pakistan were not treated well.$en$, $ru$3 January 1948 ko currency aur notes bane, 1 July 1948 ko Quaid-e-Azam ne State Bank ka iftitah kiya. APWA 1949 mein Begum Raana Liaqat Ali Khan ne banayi. Quaid-e-Azam 11 September 1948 ko TB ki wajah se wafat pa gaye. Communist Party 1948 mein Sajjad Zaheer ne banayi aur 1954 mein us par pabandi lagi. Objective Resolution Liaqat Ali Khan ne 7 March 1949 ko pesh ki aur 12 March 1949 ko manzoor hui.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 2, $en$Objective Resolution, PRODA and Liaqat-Nehru Pact: Point — Detail
Objective Resolution — According to Objective Resolution, sovereignty belongs to Allah Almighty.
Objective Resolution Committee — Maulana Shabbir Ahmed Usmani was the leader of committee who passed the Objective Resolution.
Funeral Prayer — Maulana Allama Shabbir Ahmed Usmani led the funeral prayer of Quaid-e-Azam Muhammad Ali Jinnah.
Jan 1949 — PRODA Act was passed and it was given by Liaqat Ali Khan.
PRODA — PRODA = Public and Representative Office Disqualification Act.
First Prey of PRODA — Ayub Khoro was the first prey of this Act.
Ayub Khoro — Ayub Khoro was the CM of Sindh.
08 April 1950 — Liaqat Nehru Pact was signed in New Delhi b/w PM Liaqat Ali Khan and Jawahar Lal Nehru.
The lecture explains the background: Pakistan had no constitution of its own and the country was running under the Government of India Act 1935, so the Objective Resolution was brought. Its Urdu name is Qarardad-e-Maqasid. Do not mix it with the Pakistan Resolution / Lahore Resolution - that is a different resolution. Liaqat Ali Khan was the first Prime Minister of Pakistan; in the Interim Government of 1946 he was Finance Minister and presented the Poor Man Budget.
The lecture further explains PRODA: at that time all powers were with the Governor General and the Prime Minister had fewer powers (today the Prime Minister has more powers and the President signs). Under this Act the Governor General could disqualify anyone for 10 years at any time. Ayub Khoro was its first prey; he was CM of Sindh. The sequence of Governors General was: M. Ali Jinnah, Khawaja Nazimuddin, Sir Malik Ghulam Muhammad (who was a paralysis patient), and Sikandar Mirza as 4th Governor General. In Sikandar Mirza's period the 1956 Constitution came and the office of Governor General was converted into President; since then Pakistan has a President and a Prime Minister.
Under the Liaqat-Nehru Pact, minority people were given the right to go to their old homes, sell their properties and return to their own country with the money - for example, people who had migrated to Pakistan could go back to India, take possession of the property they had left there, sell it and bring the money back, and similarly people who had migrated from here to India could come here, sell their property and go back.$en$, $ru$Objective Resolution ke mutabiq hakmiyat Allah Taala ki hai. Is ki committee ke leader Maulana Shabbir Ahmed Usmani thay, jinhon ne Quaid-e-Azam ki namaz-e-janaza bhi parhayi. January 1949 mein PRODA Act aaya - pehla nishana Sindh ke CM Ayub Khoro bane. 8 April 1950 ko New Delhi mein Liaqat-Nehru Pact par dastakhat hue.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 3, $en$Rawalpindi Conspiracy and Liaqat Ali Khan (1951): Date / Year — Event
March 1951 — Rawalpindi Conspiracy case occurred. In which Maj. Gen. Akbar and Poet Faiz Ahmed Faiz planned to kill PM Liaqat Ali Khan, and they were arrested.
16 Oct 1951 — Liaqat Ali Khan was assassinated at Liaqat Bagh, Rawalpindi.
27 Dec 2007 — Benazir Bhutto was assassinated at Liaqat Bagh, Rawalpindi.
Assassin — Liaqat Ali Khan was assassinated by Said Akbar.
2nd Governor General — Khawaja Nazimuddin was the 2nd Governor General after M. Ali Jinnah.
After Liaqat Ali Khan — Khawaja Nazim-ud-Din became 2nd PM of Pakistan and Sir Malik Ghulam Muhammad became 3rd Governor General of Pakistan.
4th Governor General — 4th Governor General of Pakistan was Sikandar Mirza.
Liaqat Ali Khan - Title and USA Visit
Title of Liaqat Ali Khan was Quaid-e-Millat (Leader of the Nation).
The lecture explains: Maj. Gen. Akbar and poet Faiz Ahmed Faiz (whose poetry is read in schools) planned to kill PM Liaqat Ali Khan, but their plan did not succeed and they were arrested. About six months later, on 16 October 1951, Liaqat Ali Khan was shot in the chest by a man from the public gathering at Liaqat Bagh, Rawalpindi and was martyred on the spot. The assassin was also shot dead on the spot, so no evidence remained. Benazir Bhutto, assassinated at the same Liaqat Bagh on 27 Dec 2007, was Pakistan's first female Prime Minister, daughter of Zulfikar Ali Bhutto and wife of Asif Ali Zardari.
Liaqat Ali Khan visited USA in May 1951. It was the official visit of the 1st PM of Pakistan. He was accompanied by Ra'ana Liaqat Ali Khan.
The lecture explains the background with the map: between Pakistan and Afghanistan there is a small strip called the Wakhan border, above which is Tajikistan; at that time this whole region was part of the USSR. There were two superpowers, the USSR and the USA, and both invited Liaqat Ali Khan - whichever side Pakistan went to would become its friend. Liaqat Ali Khan visited the USA.$en$, $ru$March 1951 mein Rawalpindi Conspiracy case hua - Maj. Gen. Akbar aur Faiz Ahmed Faiz par Liaqat Ali Khan ko qatal karne ki sazish ka ilzam laga. 16 October 1951 ko Liaqat Ali Khan ko Liaqat Bagh Rawalpindi mein Said Akbar ne shaheed kiya; usi jagah 27 December 2007 ko Benazir Bhutto shaheed huin. Liaqat Ali Khan ka laqab Quaid-e-Millat tha aur May 1951 mein woh pehle Wazir-e-Azam ke tor par USA gaye.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 4, $en$Martial Law in Lahore, Bogra Formula, Ayub Khan and SEATO (1953-1954): Date / Year — Event
1953 — Martial Law was imposed in Lahore.
First Foreign Minister — First Foreign Minister of Pakistan was Sir Zafarullah Khan.
7th October 1953 — Constitutional Formula or Bogra Formula was proposed by PM Muhammad Ali Bogra.
1954 — Ayub Khan was appointed as Defence Minister.
1951 — Ayub Khan became the first native Commander-in-Chief of Pakistan Army, succeeding Gen. Douglas Gracey (2nd Army Chief).
Prime Ministers in order: 1st Liaqat Ali Khan, 2nd Khawaja Nazimuddin, 3rd Muhammad Ali Bogra, 4th Chaudhry Muhammad Ali. In the Bogra Formula, East Pakistan and West Pakistan were made equal - both were given equal powers, neither had more powers than the other.
Army Chiefs in order: first Commander-in-Chief was General Frank Messervy, who in 1948 refused Quaid-e-Azam's order to send the army into Kashmir, after which Pathans went and fought the Indian Army there; second was General Douglas Gracey; third was Ayub Khan, the first native Commander-in-Chief. Ayub Khan was not becoming Army Chief on merit - someone else was on merit - but Sikandar Mirza (who became Governor General and first President) recommended him and got him appointed Army Chief.
SEATO (1954)
Point — Detail
1954 — SEATO was formed (South East Asia Treaty Organization).
Sep 1954 — US, France, Britain, Australia, New Zealand, Philippines, Thailand and Pakistan formed SEATO.
Headquarters — HQ of SEATO was in Manila, Philippines.
1973 — Pakistan left SEATO in 1973.
The lecture gives the background of the 1953 Martial Law in Lahore: Sir Zafarullah Khan, Pakistan's first Foreign Minister, was a Qadiani. Qadianis are not Muslims - this is our belief in Khatm-e-Nubuwwat - and in 1974 Qadianis were declared non-Muslims (also covered later in this lecture under the 2nd Amendment).$en$, $ru$1953 mein Lahore mein Martial Law laga. Pehle Wazir-e-Kharja Sir Zafarullah Khan thay. 7 October 1953 ko Bogra Formula pesh hua. Ayub Khan 1951 mein pehle desi Commander-in-Chief bane aur 1954 mein Defence Minister. SEATO 1954 mein bani, HQ Manila mein tha aur Pakistan 1973 mein is se nikal gaya.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 5, $en$Dissolution of First Constitutional Assembly, PIA, CENTO and One Unit Scheme: Date / Year — Event
24 October 1954 — First Constitutional Assembly was dissolved by Malik Ghulam Muhammad.
Speaker — At that time, Maulvi Tamiz-ud-Din was the Speaker of Constitutional Assembly.
Speakers — Molvi Tamiz-ud-Din was the 2nd Speaker of the Constitutional Assembly. First Speaker was M. Ali Jinnah.
Supreme Court — At Supreme Court, Justice Munir Ahmed gave decision in the favour of government due to the theory of "Kelson Theory of Necessity".
1955 — In 1955, PIA was formed.
Pakistan joined SEATO in 1954 when Ghulam Muhammad was Governor General, and left SEATO in 1973. The First Constituent Assembly was made on 11 August 1947, three days before Pakistan was created, and Malik Ghulam Muhammad dissolved it on 24 October 1954. Maulvi Tamiz-ud-Din filed a case against Malik Ghulam Muhammad that he had illegally dissolved the Assembly, and he won this case in the Sindh High Court; then at the Supreme Court, Justice Munir Ahmed gave the decision in favour of the government due to the Kelson Theory of Necessity (Nazria-e-Zaroorat - the need of the time). PIA stands for Pakistan International Airlines.
CENTO - Baghdad Pact
On 24th Feb 1955, Iraq and Turkey signed a "pact of mutual cooperation" in Baghdad. Known as CENTO.
Firstly its name was Baghdad Pact, but after 1958 when Iraq left this organization, its name was changed to CENTO.
CENTO (Central Treaty Organization) — Detail
Britain joined — 5 April 1955
Pakistan joined — 23 Sept 1955
Iran joined — 3 Nov 1955
Dissolved — 1979
One Unit Scheme
Point — Detail
Announced / Passed — Announced by PM Muhammad Ali Bogra on 22 Nov 1954, passed on 5 Oct 1955.
First CM of West Pakistan — Khan Abdul Jabbar Khan (Dr. Khan Sahib).
First Governor — Mushtaq Gurmani.
Last Governor — Abdul Muttalib Malik.
Dissolved — Dissolved on 1st July 1970 - Balochistan formed as separate province.
Republican Party — Republican Party formed in 1955 by Khan Abdul Jabbar Khan.
1956 — In 1956, 2nd Constituent Assembly passed the first Constitution of Pakistan.$en$, $ru$24 October 1954 ko Malik Ghulam Muhammad ne pehli Constitutional Assembly tor di; Speaker Maulvi Tamiz-ud-Din thay. Justice Munir Ahmed ne Kelson Theory of Necessity ki bunyad par hukumat ke haq mein faisla diya. PIA 1955 mein bani. Baghdad Pact baad mein CENTO bana - Pakistan 23 September 1955 ko shamil hua. One Unit Scheme 22 November 1954 ko announce hui, 5 October 1955 ko pass hui aur 1 July 1970 ko khatam hui.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 6, $en$Second Constituent Assembly and Dominion Status: Point — Detail
2nd Constituent Assembly — 2nd Constituent Assembly created on 28th May 1955 by Governor General Malik Ghulam Muhammad.
Government of India Act 1935 — Pakistan used Government of India Act 1935 (with amendments) till 23rd March 1956.
Dominion State — Pakistan was a Dominion State from 1947 to 1956.
1947-1952 — Head of State: George VI.
1952-1956 — Head of State: Queen Elizabeth II.
Queen Elizabeth II — Queen Elizabeth II remained Queen of Britain till 8th Sept 2022.
Queen Elizabeth II — Born: 21st April 1926, became Queen on 6th Feb 1952.$en$, $ru$Doosri Constituent Assembly 28 May 1955 ko bani. Pakistan 23 March 1956 tak Government of India Act 1935 ke tehat chala aur 1947 se 1956 tak Dominion State raha. Pehle Head of State George VI thay, phir Queen Elizabeth II.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 7, $en$Constitution of 1956: Point — Detail
Passed / Promulgated — First Constitution of Pakistan was passed on 29th Feb 1956 and promulgated on 23rd March 1956 (Republic Day of Pakistan).
7th October 1958 — President Iskandar Mirza abrogated the constitution, dissolved assemblies, and declared Martial Law.
Given by — Given by Governor General Iskandar Mirza (later became President).
Prime Minister — Ch. Muhammad Ali was Prime Minister at that time.
Articles, Parts, Schedules — Constitution had 234 Articles, 13 Parts, and 6 Schedules.
Legislature — Unicameral Legislature with 300 seats.
System — Parliamentary System adopted.
National Languages — Urdu and Bengali declared national languages.
Name of Pakistan — Islamic Republic of Pakistan.
Minimum Age for President — 40 years.$en$, $ru$Pehla Aaeen 29 February 1956 ko pass aur 23 March 1956 ko nafaz hua. Is mein 234 Articles, 13 Parts aur 6 Schedules thay, ek aiwan (unicameral) 300 seats ke saath tha, nizam parliamentary tha aur Urdu aur Bengali qaumi zubanein theen. 7 October 1958 ko Iskandar Mirza ne Aaeen khatam karke Martial Law laga diya.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 8, $en$Constitution of 1962: Point — Detail
Passed / Enforced — Passed on 1st March 1962 and enforced on 8th June 1962.
Abrogated — Abrogated on 25th March 1969 by Yahya Khan (Martial Law).
Given by — Ayub Khan.
Articles, Parts, Schedules — 250 Articles, 12 Parts, 3 Schedules.
Legislature — Unicameral legislature.
Seats — 313 seats in NA (156 West Pakistan, 157 East Pakistan).
System — Presidential system with President's veto power.
National Languages — Urdu and Bengali.
Country Name — Country name initially Republic of Pakistan, later Islamic Republic of Pakistan.
Minimum Age for President — 35 years.
Amendments — Amendments passed with 2/3 majority.
Basic Democracies — Basic Democracies introduced by Ayub Khan.
Iskandar Mirza imposed Martial Law on Ayub Khan's saying; later the same Ayub Khan removed Iskandar Mirza from power. The famous poem Dastoor was written by Habib Jalib against Ayub Khan's constitution - this is asked in papers (PPSC etc.). In the 1962 Constitution the President kept veto power with himself.$en$, $ru$1962 ka Aaeen Ayub Khan ne diya - 1 March 1962 ko pass aur 8 June 1962 ko nafaz hua. Is mein 250 Articles thay, nizam presidential tha, NA ki 313 seats theen (156 Maghribi aur 157 Mashriqi Pakistan). 25 March 1969 ko Yahya Khan ne ise khatam kar diya.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 9, $en$Constitution of 1973: Point — Detail
Promulgated — Promulgated on 14th August 1973.
Given by — Zulfikar Ali Bhutto.
Suspended — Suspended on 5th July 1977 by Zia-ul-Haq (Martial Law).
Articles, Parts, Schedules — 280 Articles, 12 Parts, 5 Schedules.
Legislature — Bicameral legislature (NA and Senate).
Seats — NA initially 200 seats, now 336; Senate initially 63, now 96.
System — Parliamentary system.
National Language — Urdu.
Country Name — Islamic Republic of Pakistan.
Minimum Age for President — 45 years.
Amendments — Amendments passed with 2/3 majority.
Zia-ul-Haq suspended the 1973 Constitution on 5 July 1977 and imposed Martial Law - he did not abrogate it. The lecture tells that Bhutto used to call Zia-ul-Haq my monkey and made him Army Chief although he was not on merit; later the same Zia-ul-Haq had Bhutto hanged.
Comparison: 1962 vs 1973 Constitution
Aspect — 1962 Constitution — 1973 Constitution
System — Presidential — Parliamentary
Legislature — Unicameral — Bicameral
Articles — 250 — 280
Parts — 12 — 12
Schedules — 3 — 5
Seats (Initial) — 313 (NA only) — NA: 200, Senate: 63
President Age — 35 years — 45 years
National Languages — Urdu and Bengali — Urdu
Country Name — Republic of Pakistan, later Islamic Republic of Pakistan — Islamic Republic of Pakistan$en$, $ru$1973 ka Aaeen Zulfikar Ali Bhutto ne diya aur 14 August 1973 ko nafaz hua. Is mein 280 Articles, 12 Parts aur 5 Schedules hain, do aiwan hain (NA aur Senate), nizam parliamentary hai aur qaumi zuban Urdu hai. NA ki seats pehle 200 theen, ab 336 hain; Senate ki pehle 63, ab 96 hain.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 10, $en$Amendments in the 1973 Constitution: Amendment — Detail
1st — References to East Pakistan removed (after Bangladesh independence, 1971).
2nd (1974) — Qadianis declared non-Muslims on 7 September 1974.
3rd — Detention period increased from 1 month to 3 months.
4th — Limited High Court's powers to grant bail.
5th — High Courts of Sindh and Balochistan separated.
6th — Retirement age - High Court Judge: 62, Supreme Court Judge: 65.
7th — PM can take vote of confidence directly from people.
8th — Introduced Article 58(2)(b) - President could dissolve assemblies.
9th — Sharia Bill introduced, not passed.
10th — NA and Senate session every 130 days.
11th — Sharia Bill introduced again, not passed.
12th — Speedy Trial Courts established.
13th — Nawaz Sharif reversed President's 58(2)(b) powers.
14th — Horse-trading banned, party loyalty made binding.
15th — Sharia Bill introduced again, not passed.
16th — Quota system extended for minorities and backward areas (20 to 40 years).
17th — Restored 58(2)(b), strengthening Presidential powers.
18th (2010) — Reversed 17th, restored parliamentary supremacy, NWFP renamed KPK.
19th — Changed procedure of Judges' appointments.
20th — Caretaker govt system introduced for fair elections.
21st (2015) — Military courts established (for 2 years, expired 2017).
22nd — Changes in qualifications of ECP members.
23rd — Extended Military courts until 2019.
24th — Re-allocation of NA seats based on 2017 census.
25th (2018) — FATA merged into KPK.
26th (2019) — Increased NA seats for KPK after FATA merger.
The lecture adds: the first amendments were made in Zulfikar Ali Bhutto's period. In the 8th Amendment, clause (b) was added in Article 58(2), giving the President power to dissolve the assemblies whenever he wanted, and presidents dissolved assemblies three or four times; in the 13th Amendment Nawaz Sharif took these powers back from the President. In the 19th Amendment, for judges' appointments the Judicial Commission sends the name directly to the President. The 21st Amendment military courts were established after the APS Peshawar school attack of 16 December 2014, in which small children were martyred.$en$, $ru$Aham tarameem yaad rakhein: 2nd (1974) mein Qadiani ghair-Muslim qarar paye, 8th mein Article 58(2)(b) aaya, 13th mein Nawaz Sharif ne use khatam kiya, 18th (2010) mein parliamentary supremacy wapas aayi aur NWFP ka naam KPK hua, 21st (2015) mein military courts bane aur 25th (2018) mein FATA KPK mein shamil hua.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 11, $en$Quick Revision - Important Years: Year / Date — Event
03 Jan 1948 — Currency and Notes were formed
01 July 1948 — State Bank of Pakistan inaugurated by Q.A.M. Ali Jinnah
11 Sep 1948 — M. Ali Jinnah died due to Tuberculosis (TB)
12 March 1949 — Objective Resolution approved
08 April 1950 — Liaqat Nehru Pact signed in New Delhi
16 Oct 1951 — Liaqat Ali Khan assassinated at Liaqat Bagh, Rawalpindi
7 Oct 1953 — Bogra Formula proposed by PM Muhammad Ali Bogra
1954 — SEATO formed; HQ Manila
24 Oct 1954 — First Constitutional Assembly dissolved by Malik Ghulam Muhammad
24 Feb 1955 — Baghdad Pact signed; later CENTO
5 Oct 1955 — One Unit Scheme passed
23 March 1956 — First Constitution promulgated
8 June 1962 — 1962 Constitution enforced
14 Aug 1973 — 1973 Constitution promulgated
1974 — 2nd Amendment - Qadianis declared non-Muslims
2010 — 18th Amendment - NWFP renamed KPK
2018 — 25th Amendment - FATA merged into KPK$en$, $ru$Ye saal wali table revision ke liye hai - paper se pehle sirf ye parh lene se Lecture 5 ke zyada tar MCQs cover ho jayenge.$ru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 4, 'lecture', 0, $q$The State Bank of Pakistan was inaugurated on 01 July 1948 by:$q$, $opt$["Liaqat Ali Khan", "Q.A.M. Ali Jinnah", "Khawaja Nazimuddin", "Sikandar Mirza"]$opt$::jsonb, 1, $ex$On 01 July 1948, State Bank of Pakistan was inaugurated by Q.A.M. Ali Jinnah.$ex$, $exru$1 July 1948 ko State Bank of Pakistan ka iftitah Quaid-e-Azam Muhammad Ali Jinnah ne kiya tha.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 4, 'lecture', 1, $q$The Objective Resolution was approved on:$q$, $opt$["07 March 1949", "12 March 1949", "08 April 1950", "23 March 1956"]$opt$::jsonb, 1, $ex$Objective Resolution was proposed by Liaqat Ali Khan on 07 March 1949 and approved on 12 March 1949.$ex$, $exru$Objective Resolution 7 March 1949 ko pesh hui aur 12 March 1949 ko manzoor hui.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 4, 'lecture', 2, $q$Who was the first prey of the PRODA Act?$q$, $opt$["Ayub Khoro", "Sajjad Zaheer", "Faiz Ahmed Faiz", "Malik Ghulam Muhammad"]$opt$::jsonb, 0, $ex$Ayub Khoro, the CM of Sindh, was the first prey of the PRODA Act (Public and Representative Office Disqualification Act).$ex$, $exru$PRODA Act ka pehla nishana Sindh ke CM Ayub Khoro bane thay.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 4, 'lecture', 3, $q$Liaqat Ali Khan was assassinated on 16 Oct 1951 at Liaqat Bagh, Rawalpindi by:$q$, $opt$["Maj. Gen. Akbar", "Said Akbar", "Sher Ali Afridi", "Hashim Qureshi"]$opt$::jsonb, 1, $ex$Liaqat Ali Khan was assassinated by Said Akbar at Liaqat Bagh, Rawalpindi on 16 Oct 1951.$ex$, $exru$Liaqat Ali Khan ko 16 October 1951 ko Liaqat Bagh Rawalpindi mein Said Akbar ne shaheed kiya tha.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 4, 'lecture', 4, $q$The Constitutional Formula or Bogra Formula was proposed on 7th October 1953 by:$q$, $opt$["PM Muhammad Ali Bogra", "PM Liaqat Ali Khan", "PM Ch. Muhammad Ali", "PM Hussain Shaheed Suhrawardy"]$opt$::jsonb, 0, $ex$On 7th October 1953, Constitutional Formula or Bogra Formula was proposed by PM Muhammad Ali Bogra.$ex$, $exru$7 October 1953 ko Bogra Formula PM Muhammad Ali Bogra ne pesh kiya tha.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 4, 'lecture', 5, $q$The Headquarters (HQ) of SEATO was in:$q$, $opt$["Baghdad, Iraq", "Manila, Philippines", "Karachi, Pakistan", "Bangkok, Thailand"]$opt$::jsonb, 1, $ex$HQ of SEATO was in Manila, Philippines. Pakistan left SEATO in 1973.$ex$, $exru$SEATO ka HQ Manila, Philippines mein tha. Pakistan 1973 mein SEATO se nikal gaya.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 4, 'lecture', 6, $q$The first CM of West Pakistan under the One Unit Scheme was:$q$, $opt$["Mushtaq Gurmani", "Abdul Muttalib Malik", "Khan Abdul Jabbar Khan (Dr. Khan Sahib)", "Ayub Khoro"]$opt$::jsonb, 2, $ex$First CM of West Pakistan was Khan Abdul Jabbar Khan (Dr. Khan Sahib); first Governor was Mushtaq Gurmani.$ex$, $exru$Maghribi Pakistan ke pehle CM Khan Abdul Jabbar Khan (Dr. Khan Sahib) thay.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 4, 'lecture', 7, $q$The first Constitution of Pakistan (1956) had:$q$, $opt$["250 Articles, 12 Parts, 3 Schedules", "234 Articles, 13 Parts, 6 Schedules", "280 Articles, 12 Parts, 5 Schedules", "234 Articles, 12 Parts, 5 Schedules"]$opt$::jsonb, 1, $ex$The 1956 Constitution had 234 Articles, 13 Parts, and 6 Schedules, with a Unicameral Legislature of 300 seats.$ex$, $exru$1956 ke Aaeen mein 234 Articles, 13 Parts aur 6 Schedules thay.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 4, 'lecture', 8, $q$Under the 1962 Constitution, the National Assembly had 313 seats divided as:$q$, $opt$["200 West Pakistan, 113 East Pakistan", "156 West Pakistan, 157 East Pakistan", "162 East Pakistan, 151 West Pakistan", "157 West Pakistan, 156 East Pakistan"]$opt$::jsonb, 1, $ex$The 1962 Constitution had 313 seats in NA: 156 West Pakistan and 157 East Pakistan, under a Presidential system.$ex$, $exru$1962 ke Aaeen mein NA ki 313 seats theen: 156 Maghribi Pakistan aur 157 Mashriqi Pakistan.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 4), 4, 'lecture', 9, $q$In the 18th Amendment (2010):$q$, $opt$["FATA was merged into KPK", "Qadianis were declared non-Muslims", "NWFP was renamed KPK and parliamentary supremacy was restored", "Military courts were established"]$opt$::jsonb, 2, $ex$The 18th Amendment (2010) reversed the 17th, restored parliamentary supremacy, and NWFP was renamed KPK.$ex$, $exru$18th Amendment (2010) mein parliamentary supremacy wapas aayi aur NWFP ka naam KPK rakha gaya.$exru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 0, $en$Lecture Overview: This lecture covers the period from 1956 to 1988: Hussain Shaheed Suhrawardy, the first Martial Law, Basic Democracies and the shifting of the capital, the Indus Water Treaty, Ayub Khan's period, RCD and ECO, Operation Grand Slam and the 1965 War, Sheikh Mujibur Rahman's Six Points, the Agartala Conspiracy, the formation of PPP, the General Elections of 1970, the 1971 War and Fall of Dhaka, the Simla Agreement, the Bhutto period, the Zia-ul-Haq period, Siachen, MQM and the Ojri Camp Incident.$en$, $ru$Is lecture mein 1956 se 1988 tak ka dor hai: Suhrawardy, pehla Martial Law, Basic Democracies, darul-hukumat ki muntaqili, Indus Water Treaty, Ayub Khan ka dor, 1965 ki jang, Mujib ke Six Points, Agartala Conspiracy, PPP ki tashkeel, 1970 ke elections, 1971 ki jang aur Fall of Dhaka, Simla Agreement, Bhutto aur Zia ka dor, Siachen, MQM aur Ojri Camp waqia.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 1, $en$Suhrawardy, First Martial Law, Basic Democracies and Capital (1956-1960): Date / Year — Event
12 September 1956 — In 1956, Hussain Shaheed Suhrawardy became Prime Minister of Pakistan on 12 September 1956.
1956 — He was the first Prime Minister to visit China in 1956.
7 October 1958 — President Iskander Mirza imposed the first Martial Law.
7 October 1958 — Feroz Khan Noon was the Prime Minister at that time.
1959 — The Basic Democracies System was introduced (with about 80,000 members).
1959 / 19 September 1960 — In 1959, the capital of Pakistan was moved from Karachi to Rawalpindi (officially on 19 September 1960).
Islamabad — Islamabad was built by Doxiadis Company, a Greek company.
Hussain Shaheed Suhrawardy was the 5th Prime Minister of Pakistan (1st Liaqat Ali Khan, 2nd Khawaja Nazimuddin, 3rd Muhammad Ali Bogra, 4th Chaudhry Muhammad Ali). The 6th Prime Minister was Ibrahim Ismail Chundrigar; Chundrigar Road in Karachi is named after him. The lecture also explains the Suez Canal issue: Egypt (Misr) nationalized the Suez Canal, which connects the Mediterranean Sea and the Red Sea and made the route much shorter than going around Africa. France and Britain opposed it, saying it was an international route. PM Hussain Shaheed Suhrawardy supported Britain and France. Britain and France then fought a war with Egypt; Egypt won and the Suez Canal remained Egypt's. When Pakistan took Gwadar Port from Oman, Feroz Khan Noon was the Prime Minister. Iskandar Mirza was the first President and 4th Governor General.$en$, $ru$Hussain Shaheed Suhrawardy 12 September 1956 ko Wazir-e-Azam bane aur China jane wale pehle Wazir-e-Azam thay. 7 October 1958 ko Iskander Mirza ne pehla Martial Law lagaya, us waqt Feroz Khan Noon Wazir-e-Azam thay. 1959 mein Basic Democracies system aaya (lagbhag 80,000 members) aur darul-hukumat Karachi se Rawalpindi muntaqil hua.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 2, $en$Treaties and Laws - Indus Water Treaty, Muslim Family Law and Elections: Date / Year — Event
19 September 1960 — The Indus Water Treaty was signed between Prime Minister Jawaharlal Nehru (India) and President Ayub Khan (Pakistan) with the help of the World Bank at Karachi.
1961 — The Muslim Family Law was introduced. It made registration of marriages compulsory.
1962 — The second constitution was given.
1964-65 — Elections were held between Ayub Khan and Fatima Jinnah (the opposition leader).
Election Symbols — Ayub Khan's election symbol was Rose, and Fatima Jinnah's was Lantern.$en$, $ru$19 September 1960 ko Karachi mein Indus Water Treaty par Nehru aur Ayub Khan ne World Bank ki madad se dastakhat kiye. 1961 ke Muslim Family Law ne shadi ki registration lazmi kar di. 1964-65 ke election mein Ayub Khan ka nishan Rose (Gulab) aur Fatima Jinnah ka Lantern tha.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 3, $en$Ayub Khan's Period: Year — Event
1964 — Ayub Khan visited China.
1965 — Ayub Khan became President of Pakistan after winning elections.
1965 — The Sir Creek issue started at the 24th parallel line, also known as Rann of Kutch.
1965 — Operation Gibraltar was started by the Pakistan Army in Indian-Occupied Kashmir, but it was unsuccessful.
1967 — Islamabad became the capital of Pakistan.$en$, $ru$Ayub Khan 1964 mein China gaye aur 1965 mein election jeet kar President bane. 1965 mein Sir Creek (Rann of Kutch) ka masla shuru hua aur Operation Gibraltar nakam raha. 1967 mein Islamabad darul-hukumat bana.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 4, $en$RCD and ECO: Point — Detail
1964 — RCD (Regional Cooperation for Development) was formed in 1964.
Members — It was established between Pakistan (Ayub Khan), Turkey (Cemal Gursel), and Iran (Raza Shah Pehlvi).
1979 — RCD stopped working in 1979.
1985 — It became active again in 1985 as ECO (Economic Cooperation Organization).
ECO — ECO stands for Economic Cooperation Organization.$en$, $ru$RCD 1964 mein Pakistan, Turkey aur Iran ke darmiyan bani. 1979 mein ye band ho gayi aur 1985 mein ECO ke naam se dobara faal hui.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 5, $en$Operation Grand Slam and 1965 War: Date / Year — Event
1965 — Operation Grand Slam was started by Pakistan.
6th September 1965 — India attacked Lahore. Pakistan defended bravely; 6 September is celebrated as Defence Day.
6th to 23rd September — The war lasted from 6th to 23rd September (17 days).
10th January 1966 — The Tashkent Agreement was signed between Ayub Khan and Lal Bahadur Shastri with USSR mediation (Alexei Kosygin).$en$, $ru$1965 mein Pakistan ne Operation Grand Slam shuru kiya. 6 September 1965 ko India ne Lahore par hamla kiya - ye din Defence Day ke tor par manaya jata hai. Jang 17 din chali aur 10 January 1966 ko Tashkent Agreement hua.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 6, $en$Sheikh Mujibur Rahman's Six Points (1966): No. — Point
1 — One person, one vote system should be adopted.
2 — Federal government to have only Defence and Foreign Affairs; rest to provinces.
3 — Share in taxation of East Pakistan.
4 — Permission to have small militias in East Pakistan; Navy HQ shifted there.
5 — Currency should be usable in both East and West Pakistan.$en$, $ru$Mujib ke Six Points mein: ek shakhs ek vote, wafaqi hukumat ke paas sirf Defence aur Foreign Affairs, Mashriqi Pakistan ko taxation mein hissa, wahan chhoti militias aur Navy HQ, aur dono hisson mein chalne wali currency shamil thi.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 7, $en$Agartala Conspiracy (1968): Point — Detail
Started — Started in 1968 in Indian city Agartala by Sheikh Mujibur Rahman.
Accusation — Mujib and others were accused of conspiracy against Pakistan.
Result — Later, all were released and charges withdrawn.$en$, $ru$Agartala Conspiracy 1968 mein shuru hui - Mujib aur doosron par Pakistan ke khilaf sazish ka ilzam laga, lekin baad mein sab riha ho gaye aur ilzamat wapas le liye gaye.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 8, $en$Formation of Pakistan Peoples Party (PPP): Date / Year — Event
November 1967 — Formed in November 1967 at Lahore.
9th July 1967 — Fatima Jinnah died on 9th July 1967.
Capital — Capital of Pakistan shifted from Rawalpindi to Karachi.
2017 — PPP used Hologram Technology for the first time in 2017.$en$, $ru$PPP November 1967 mein Lahore mein bani. Fatima Jinnah 9 July 1967 ko wafat pa gayin. PPP ne 2017 mein pehli dafa Hologram Technology istemal ki.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 9, $en$Events of 1969-1970 and General Elections 1970: Date / Year — Event
1969 — 2nd Constitution was abrogated.
1970 — LFO (Legal Framework Order) was issued by General Yahya Khan to frame a new constitution.
1970 — Air Marshal Asghar Khan formed Tehreek-e-Istiqlal Party in 1970.
General Elections 1970
Point — Detail
Total Seats — 300 (East: 162, West: 138)
Awami League — Awami League (Mujib-ur-Rehman) won 160 of 162 seats.
PPP — PPP (Bhutto) won 81 seats.$en$, $ru$1969 mein doosra Aaeen khatam hua. 1970 mein Yahya Khan ne LFO jari kiya. 1970 ke elections mein kul 300 seats theen - Awami League ne Mashriq ki 162 mein se 160 aur PPP ne 81 seats jeetein.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 10, $en$1971 War, Fall of Dhaka and Simla Agreement: Date / Year — Event
26 March 1971 - 25 May 1971 — Operation Search Light was started on 26 March 1971 and ended on 25 May 1971. Bangladesh observed 26th March as its Independence Day.
Operation Search Light — Mujeeb-ur-Rehman was arrested in Operation Search Light and was released on Feb 1972.
16 Dec 1971 — Pakistani Army bowed down and Fall of Dhaka occurred.
Prisoners and Area — About 93,000 Army soldiers of Pakistan were arrested and 5000 sq. km area was taken over by India.
30 Jan 1971 — Ganga Plane was hijacked by two Kashmiri separatists Hashim Qureshi and Ashraf Qureshi.
2nd July 1972 — Simla Agreement was signed between India and Pakistan.
1971 War — USSR supported India in the 1971 war.
1971 — Hamood-ur-Rehman Commission Report was given by Hamood-ur-Rehman on the order of Z.A Bhutto.
Simla Agreement — Simla Agreement was signed between PM of India Indira Gandhi and President of Pakistan Z.A Bhutto.$en$, $ru$26 March 1971 ko Operation Search Light shuru hua. 16 December 1971 ko Fall of Dhaka hua, lagbhag 93,000 Pakistani foji qaid hue. 2 July 1972 ko Indira Gandhi aur Z.A. Bhutto ke darmiyan Simla Agreement hua.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 11, $en$Bhutto Period - Constitution, Nationalization and Faisal Mosque (1972-1976): Date / Year — Event
1973 — Attock Conspiracy occurred.
14 Aug 1973 — 3rd Constitution of Pakistan was enforced.
1973 — Tripartite Agreement was signed by Pakistan, India, and Bangladesh.
1972 — Industries were nationalized by Z.A. Bhutto.
1974 — Banks were nationalized.
1976-1986 — Faisal Mosque construction started in 1976 and ended in 1986.
Faisal Mosque — Turkish architect Vedat Dalokay built the Faisal Mosque.
Islamabad — Islamabad was designed by Doxiadis, a Greek architect.
Supreme Court Building — Supreme Court Building of Pakistan was built by Japanese architect Kenzo Tange.$en$, $ru$14 August 1973 ko teesra Aaeen nafaz hua. Bhutto ne 1972 mein industries aur 1974 mein banks nationalize kiye. Faisal Mosque 1976 se 1986 tak bani, is ke architect Turkish Vedat Dalokay thay. Islamabad Greek architect Doxiadis ne design kiya.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 12, $en$Zia-ul-Haq Period - Martial Law, Hudood Ordinance and Siachen: Date / Year — Event
5th July 1977 — Third Martial Law was imposed by Zia-ul-Haq.
Nusrat Bhutto — Nusrat Bhutto was the wife of Z.A. Bhutto.
1979 — Hudood Ordinance was introduced by Zia-ul-Haq.
1980 — The Federal Shariat Court was established by Zia-ul-Haq.
1980 — In the same year, the Zakat and Ushr Ordinance was introduced.
4th April 1979 — Zulfikar Ali Bhutto was hanged in Rawalpindi Jail.
1981 — Zia-ul-Haq introduced the Provisional Constitutional Order (PCO).
Siachen Conflict (1984)
Point — Detail
1984 — The Siachen Conflict began, also known as Operation Meghdoot.
Disputed Area — Siachen has remained a disputed area between Pakistan and India since 1949.
Control — After the 1984 Indian occupation, 75% of the area is under Indian control and 25% under Pakistan.
Highest Battlefield — The highest battlefield in the world is Siachen.$en$, $ru$5 July 1977 ko Zia-ul-Haq ne teesra Martial Law lagaya. 1979 mein Hudood Ordinance aaya aur 4 April 1979 ko Bhutto ko Rawalpindi Jail mein phansi di gayi. 1984 mein Siachen Conflict (Operation Meghdoot) shuru hua - Siachen duniya ka sab se uncha maidan-e-jang hai.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 13, $en$India Nuclear Test, MQM, Sindhi Language, Junejo and Ojri Camp (1972-1988): Date / Year — Event
18th May 1974 — India tested its nuclear bomb at Pokhran, Rajasthan, in an operation named "Smiling Buddha".
1984 — The political party MQM (Mohajir Qaumi Movement) was formed.
1997 — The name of MQM was changed to Muttahida Qaumi Movement.
7th July 1972 — Sindhi was declared the official language of the Sindh province.
1985 — Non-party elections were held, and Muhammad Khan Junejo became the Prime Minister of Pakistan.
23rd March 1985 - 29th May 1988 — Junejo ruled from 23rd March 1985 to 29th May 1988.
10th April 1988 — The Ojri Camp Incident occurred in Rawalpindi, where explosions killed and injured many people.$en$, $ru$India ne 18 May 1974 ko Pokhran mein Smiling Buddha operation ke tehat nuclear test kiya. MQM 1984 mein bani, 1997 mein naam Muttahida Qaumi Movement hua. 7 July 1972 ko Sindhi Sindh ki sarkari zuban bani. Junejo 1985 se 1988 tak Wazir-e-Azam rahe aur 10 April 1988 ko Ojri Camp waqia hua.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 14, $en$Quick Revision - Important Years: Year / Date — Event
12 Sep 1956 — Hussain Shaheed Suhrawardy became Prime Minister
7 Oct 1958 — First Martial Law imposed by Iskander Mirza
19 Sep 1960 — Indus Water Treaty signed at Karachi
1964 — RCD formed; Ayub Khan visited China
6 Sep 1965 — India attacked Lahore - Defence Day
10 Jan 1966 — Tashkent Agreement signed
1966 — Sheikh Mujibur Rahman's Six Points
Nov 1967 — PPP formed at Lahore
1970 — General Elections - Awami League 160, PPP 81 seats
16 Dec 1971 — Fall of Dhaka
2 July 1972 — Simla Agreement signed
14 Aug 1973 — 3rd Constitution enforced
18 May 1974 — India nuclear test at Pokhran - Smiling Buddha
5 July 1977 — Third Martial Law by Zia-ul-Haq
4 April 1979 — Zulfikar Ali Bhutto hanged in Rawalpindi Jail
1984 — Siachen Conflict began; MQM formed
10 April 1988 — Ojri Camp Incident, Rawalpindi$en$, $ru$Ye saal wali table revision ke liye hai - paper se pehle sirf ye parh lene se Lecture 6 ke zyada tar MCQs cover ho jayenge.$ru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 5, 'lecture', 0, $q$Hussain Shaheed Suhrawardy became Prime Minister of Pakistan on:$q$, $opt$["12 September 1956", "7 October 1958", "19 September 1960", "12 March 1949"]$opt$::jsonb, 0, $ex$Hussain Shaheed Suhrawardy became Prime Minister on 12 September 1956 and was the first Prime Minister to visit China in 1956.$ex$, $exru$Hussain Shaheed Suhrawardy 12 September 1956 ko Wazir-e-Azam bane aur China jane wale pehle Wazir-e-Azam thay.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 5, 'lecture', 1, $q$The first Martial Law in Pakistan was imposed on 7 October 1958 by:$q$, $opt$["Ayub Khan", "President Iskander Mirza", "Yahya Khan", "Zia-ul-Haq"]$opt$::jsonb, 1, $ex$On 7 October 1958, President Iskander Mirza imposed the first Martial Law; Feroz Khan Noon was Prime Minister at that time.$ex$, $exru$7 October 1958 ko President Iskander Mirza ne pehla Martial Law lagaya tha.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 5, 'lecture', 2, $q$The Indus Water Treaty was signed on 19 September 1960 at Karachi between:$q$, $opt$["Ayub Khan and Lal Bahadur Shastri", "Jawaharlal Nehru and President Ayub Khan", "Indira Gandhi and Z.A. Bhutto", "Liaqat Ali Khan and Jawahar Lal Nehru"]$opt$::jsonb, 1, $ex$The Indus Water Treaty was signed between PM Jawaharlal Nehru (India) and President Ayub Khan (Pakistan) with the help of the World Bank at Karachi.$ex$, $exru$Indus Water Treaty par Nehru aur Ayub Khan ne World Bank ki madad se Karachi mein dastakhat kiye thay.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 5, 'lecture', 3, $q$In the 1964-65 elections, Fatima Jinnah's election symbol was:$q$, $opt$["Rose", "Lantern", "Moon", "Star"]$opt$::jsonb, 1, $ex$Ayub Khan's election symbol was Rose, and Fatima Jinnah's was Lantern.$ex$, $exru$Ayub Khan ka election nishan Rose tha aur Fatima Jinnah ka Lantern.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 5, 'lecture', 4, $q$The Tashkent Agreement was signed on 10th January 1966 between Ayub Khan and:$q$, $opt$["Jawaharlal Nehru", "Indira Gandhi", "Lal Bahadur Shastri", "Alexei Kosygin"]$opt$::jsonb, 2, $ex$The Tashkent Agreement was signed between Ayub Khan and Lal Bahadur Shastri with USSR mediation (Alexei Kosygin).$ex$, $exru$Tashkent Agreement Ayub Khan aur Lal Bahadur Shastri ke darmiyan hua tha, USSR ke Alexei Kosygin ne saalisi ki thi.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 5, 'lecture', 5, $q$According to Sheikh Mujibur Rahman's Six Points (1966), the Federal government was to have only:$q$, $opt$["Defence and Foreign Affairs", "Taxation and Currency", "Defence and Taxation", "Foreign Affairs and Currency"]$opt$::jsonb, 0, $ex$Federal government to have only Defence and Foreign Affairs; rest to provinces.$ex$, $exru$Six Points ke mutabiq wafaqi hukumat ke paas sirf Defence aur Foreign Affairs hon, baqi soobon ke paas.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 5, 'lecture', 6, $q$In the General Elections of 1970, the Awami League won:$q$, $opt$["81 seats", "138 seats", "160 of 162 seats", "300 seats"]$opt$::jsonb, 2, $ex$Total seats were 300 (East: 162, West: 138). Awami League (Mujib-ur-Rehman) won 160 of 162 seats; PPP (Bhutto) won 81 seats.$ex$, $exru$1970 ke elections mein Awami League ne 162 mein se 160 seats jeetein, PPP ne 81 seats jeetein.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 5, 'lecture', 7, $q$The Fall of Dhaka occurred on:$q$, $opt$["26 March 1971", "16 Dec 1971", "2nd July 1972", "25 May 1971"]$opt$::jsonb, 1, $ex$On 16 Dec 1971, Pakistani Army bowed down and Fall of Dhaka occurred; about 93,000 Army soldiers were arrested.$ex$, $exru$16 December 1971 ko Fall of Dhaka hua aur lagbhag 93,000 Pakistani foji qaid hue.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 5, 'lecture', 8, $q$The Simla Agreement (2nd July 1972) was signed between:$q$, $opt$["Ayub Khan and Lal Bahadur Shastri", "PM Indira Gandhi and President Z.A. Bhutto", "Jawaharlal Nehru and Ayub Khan", "Yahya Khan and Indira Gandhi"]$opt$::jsonb, 1, $ex$Simla Agreement was signed between PM of India Indira Gandhi and President of Pakistan Z.A. Bhutto.$ex$, $exru$Simla Agreement Indira Gandhi aur Z.A. Bhutto ke darmiyan hua tha.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 5), 5, 'lecture', 9, $q$The Ojri Camp Incident occurred in Rawalpindi on:$q$, $opt$["10th April 1988", "5th July 1977", "18th May 1974", "4th April 1979"]$opt$::jsonb, 0, $ex$On 10th April 1988, the Ojri Camp Incident occurred in Rawalpindi, where explosions killed and injured many people.$ex$, $exru$10 April 1988 ko Rawalpindi mein Ojri Camp waqia hua, jahan dhamakon se bohat se log shaheed aur zakhmi hue.$exru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 0, $en$Geneva Accord (14 April 1988) and Muhammad Khan Junejo:
On 14 April 1988, the Geneva Accord was signed between Pakistan, Afghanistan, and the USSR.
Prime Minister Muhammad Khan Junejo joined this accord without consulting President Zia-ul-Haq. Because of this, about one and a half months later, on 29 May 1988, he was removed from the Prime Minister seat.
Earlier, in 1979, the USSR army attacked Afghanistan.$en$, $ru$14 April 1988 ko Pakistan, Afghanistan aur USSR ke darmiyan Geneva Accord hua. PM Muhammad Khan Junejo ne Zia-ul-Haq se mashwara kiye baghair is mein shamil ho kar ghalti ki, is liye dedh mahine baad 29 May 1988 ko unhein PM ki seat se hata diya gaya. Us se pehle 1979 mein USSR ki fauj ne Afghanistan par hamla kiya tha.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 1, $en$President Zia-ul-Haq - Plane Crash (17 August 1988):
On 17 August 1988, President Zia-ul-Haq died in a plane crash in Bahawalpur. The US ambassador Arnold Raphel also died in the same crash.
The Number 8 Story (Trick)
The lecture tells that Zia-ul-Haq had been told the number 8 was very heavy (unlucky) for him in 1988, and he was much afraid of an attack - on 14 August 1988, where he had come to address a function, he had the trees cut down so that nobody could hide and attack him. He was told to somehow remove the 8 from his life, but he could not.
Point — How 8 Comes
17 August — 1 + 7 = 8
August — 8th month of the year
1988 — In 19, 9 - 1 = 8, and then 88 - the number 8 was everywhere
The lecture also mentions the stories told about the crash, such as the mango crates being carried, and says a bomb was in the mango crates; the real truth is known to Allah. The US ambassador was also killed in it and nobody even asked a question.$en$, $ru$17 August 1988 ko President Zia-ul-Haq Bahawalpur mein plane crash mein wafat pa gaye, US ambassador Arnold Raphel bhi usi crash mein mare. Lecture mein number 8 wali kahani hai - 17 yani 1+7=8, August 8th mahina, aur 1988 mein bhi 8 hi 8. Aam ki petiyon mein bomb wali kahani bhi lecture mein batayi gayi hai.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 2, $en$Benazir Bhutto - First Female Prime Minister of the Muslim World (1988):
Benazir Bhutto won the 1988 elections and became the first female Prime Minister of the Muslim world. She is also the first female Prime Minister of Pakistan, and so far the only female Prime Minister in Pakistan history - after her, no woman has become Prime Minister of Pakistan.
The first female Prime Minister in the world was the Sri Lankan leader Sirimavo Bandaranaike.$en$, $ru$Benazir Bhutto ne 1988 ke elections jeete aur Muslim duniya ki pehli female Prime Minister bani. Woh Pakistan ki pehli aur ab tak ki wahid female PM hain. Poori duniya ki pehli female PM Sri Lanka ki Sirimavo Bandaranaike thi.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 3, $en$Pakistan and the Commonwealth:
Year — Event
14 August 1947 — Pakistan first joined the Commonwealth.
1972 — Pakistan left the Commonwealth because other Commonwealth countries recognized Bangladesh independence. Pakistan said: you are not supporting us, we are one Pakistan and you are supporting its separation.
1989 — Pakistan rejoined the Commonwealth.$en$, $ru$Pakistan ne pehle 14 August 1947 ko Commonwealth join kiya. 1972 mein chhor diya kyun ke baqi Commonwealth mumalik ne Bangladesh ki azadi ko tasleem kar liya tha. Phir 1989 mein dobara join kar liya.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 4, $en$Nawaz Sharif, Kakar Formula and Governments of the 1990s:
Year — Event
1990 — Muhammad Nawaz Sharif became the Prime Minister of Pakistan.
1993 — General Abdul Waheed Kakar, the Army Chief, introduced the Kakar Formula, which led to the resignation of President Ghulam Ishaq Khan and PM Nawaz Sharif. In the formula he told both: Prime Minister Sahib, you also resign and go home, and President Ghulam Ishaq Khan Sahib, you also resign and go home - he forced them and took their resignations.
1993 — Benazir Bhutto again became the Prime Minister of Pakistan.
1997 — Nawaz Sharif again became Prime Minister with a two-thirds majority.$en$, $ru$1990 mein Nawaz Sharif PM bane. 1993 mein Army Chief General Abdul Waheed Kakar ne Kakar Formula diya jis se President Ghulam Ishaq Khan aur PM Nawaz Sharif dono ko resign karna para. Phir 1993 mein Benazir dobara PM bani aur 1997 mein Nawaz Sharif two-thirds majority ke saath dobara PM bane.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 5, $en$Nuclear Tests (28 May 1998) and Lahore Declaration (11 February 1999):
On 28 May 1998, Pakistan became a nuclear power after five nuclear tests at Chagai Hills. This day is celebrated as Youm-e-Takbeer.
On 11 February 1999, the Indian PM Atal Bihari Vajpayee visited Pakistan and started a bus service from Delhi to Lahore in the name of friendship. This event is known as the Lahore Declaration.
Do not mix it up: the Lahore Resolution was on 23 March 1940, while the Lahore Declaration is 11 February 1999.$en$, $ru$28 May 1998 ko Chagai Hills mein 5 nuclear tests ke baad Pakistan nuclear power bana, is din ko Youm-e-Takbeer kehte hain. 11 February 1999 ko Indian PM Atal Bihari Vajpayee Pakistan aaye, Delhi se Lahore bus service shuru hui - ye Lahore Declaration hai. Lahore Resolution 23 March 1940 wali hai, dono ko mix na karein.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 6, $en$Kargil War (May 1999) and the Siachen Background:
In May 1999, the Kargil War began between Pakistan and India.
Siachen 1984 - The Background
Siachen is a battlefield where the cold in winter is so severe that the army vacates it and comes down. In 1984, when the Pakistan Army came down in winter and went back up when the weather became fine, the Indian Army was already present there and had occupied it. Fighting took place; Pakistan regained about 25 percent of Siachen and the rest remained with India, as told in the lecture.
Kargil - The Revenge of 1984
Pakistan took the revenge of 1984 at Kargil. In winter the Indian Army had gone down; in 1999, when the weather became fine and they came back up to Kargil, the Pakistan Army had already occupied the whole of Kargil and the Indian Army was below.
The Army Chief at that time was Pervez Musharraf, and he occupied Kargil without the permission of Nawaz Sharif - remember this point. Later Nawaz Sharif said this was wrong, do not occupy another country land, please vacate it and give it back to them; Vajpayee was his friend and would say the friendship was broken. On Nawaz Sharif saying so, Musharraf agreed and Kargil was vacated.$en$, $ru$May 1999 mein Kargil War shuru hui. Peeche Siachen 1984 wali kahani hai - sardiyon mein fauj neeche aa jati thi, Pakistan Army neeche aayi to India ne Siachen par qabza kar liya, Pakistan ko sirf takreeban 25 percent wapas mila. Kargil mein Pakistan ne usi ka badla liya - sardiyon mein Indian fauj neeche gayi, 1999 mein wapas aayi to poore Kargil par Pakistan ka qabza tha. Army Chief Musharraf ne ye qabza Nawaz Sharif ki ijazat ke baghair kiya tha, baad mein Nawaz ke kehne par Kargil khali kar diya gaya.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 7, $en$Martial Law of 12 October 1999 - General Pervez Musharraf:
After Kargil, Musharraf was fed up with Nawaz Sharif and Nawaz Sharif was also fed up with Musharraf, thinking: he occupied Kargil without asking me, what will he do next without asking?
In 1999, Pervez Musharraf had gone to Sri Lanka. Before his return, Nawaz Sharif made Ziauddin Butt the new Army Chief - remember this name. Nawaz Sharif ordered that Musharraf should not be allowed to land in Karachi. But the Corps Commander Karachi did not obey Nawaz Sharif and allowed Musharraf to land in Karachi.
When Musharraf came back, he arrested Nawaz Sharif and all his loyalists and imposed Martial Law. This was the 4th Martial Law, imposed on 12 October 1999.
Period / Year — Event
1999 to 2002 — Musharraf served as the Chief Executive of Pakistan.
2002 — After a referendum, Musharraf became the President of Pakistan.
2002 — Zafarullah Jamali became the Prime Minister of Pakistan. Zafarullah Jamali was the only Prime Minister from Balochistan - only one person from Balochistan has become Prime Minister.$en$, $ru$Kargil ke baad Musharraf aur Nawaz ek dusre se tang thay. 1999 mein Musharraf Sri Lanka gaye hue thay, Nawaz ne Ziauddin Butt ko naya Army Chief bana diya aur hukm diya ke Musharraf ko Karachi land na karne diya jaye, lekin Corps Commander Karachi ne baat na mani aur land karne diya. Musharraf ne wapas aa kar Nawaz aur un ke wafadaron ko giraftar kiya aur 12 October 1999 ko 4th Martial Law laga diya. 1999 se 2002 tak woh Chief Executive rahe, 2002 mein referendum ke baad President bane, aur Zafarullah Jamali PM bane - Balochistan se wahid PM.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 8, $en$Musharraf Era - Chief Justice, Charter of Democracy, Earthquake and 2008:
Date / Year — Event
9 March 2007 — Musharraf suspended Chief Justice Iftikhar Ahmad Chaudhry and appointed the next senior judge, Justice Javaid Iqbal.
2006 — The Charter of Democracy was signed between Benazir Bhutto and Nawaz Sharif in London. It was an agreement between Pakistan Peoples Party and Pakistan Muslim League (N) - Benazir Bhutto and Nawaz Sharif agreed on many points, and their purpose was to somehow together get rid of Musharraf.
8 October 2005 — A powerful earthquake struck Azad Jammu and Kashmir, with a magnitude of 7.6. It is a very big black day in Pakistan history, in which thousands of our Muslim brothers were martyred.
27 December 2007 — Benazir Bhutto was assassinated at Liaquat Bagh, Rawalpindi.
2008 — PPP won the elections; Asif Ali Zardari became President, and Yousaf Raza Gillani became Prime Minister of Pakistan.
2008 — Operation Sher Dil was started in Bajaur.$en$, $ru$9 March 2007 ko Musharraf ne Chief Justice Iftikhar Ahmad Chaudhry ko suspend karke Justice Javaid Iqbal ko lagaya. 2006 mein London mein Benazir aur Nawaz ke darmiyan Charter of Democracy sign hua, maqsad mil kar Musharraf se jaan chhurana tha. 8 October 2005 ko Azad Jammu and Kashmir mein 7.6 magnitude ka zalzala aaya, hazaron log shaheed hue. 27 December 2007 ko Benazir Bhutto Liaquat Bagh Rawalpindi mein shaheed hui. 2008 mein PPP elections jeeti, Zardari President aur Yousaf Raza Gillani PM bane, aur Bajaur mein Operation Sher Dil shuru hua.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 9, $en$Gilgit-Baltistan, Operations of 2009, TAPI and 2010 Floods:
In 2009, Gilgit-Baltistan was given provincial status by President Asif Ali Zardari, but the lecture says it has still not actually been received. At that time, 23 seats were allotted to Gilgit-Baltistan. The first Governor was Qamar Zaman Kaira, and the first Chief Minister was Syed Mehdi.
Operation (2009) — Where
Operation Rah-e-Raast — Started in Swat
Operation Rah-e-Nijat — Started in North Waziristan
The TAPI project (Turkmenistan, Afghanistan, Pakistan, and India pipeline) also began around this period.
In 2010, severe floods hit Pakistan - among the worst floods in Pakistan history. About one-fifth of Pakistan was submerged in the flood, as if one whole province had drowned.$en$, $ru$2009 mein President Zardari ne Gilgit-Baltistan ko provincial status diya, lekin lecture ke mutabiq abhi tak asal mein mila nahi. Us waqt 23 seats di gayi, pehle Governor Qamar Zaman Kaira aur pehle Chief Minister Syed Mehdi thay. 2009 mein Operation Rah-e-Raast Swat mein aur Operation Rah-e-Nijat North Waziristan mein shuru hua. TAPI pipeline Turkmenistan, Afghanistan, Pakistan aur India ki hai. 2010 ke sailab mein Pakistan ka takreeban panchwan hissa doob gaya tha.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 10, $en$Osama Bin Laden, U-2 Incident and Operation Zarb-e-Azb:
Date / Year — Event
2 May 2011 — Osama Bin Laden was killed in Operation Neptune Spear in Abbottabad. In Operation Neptune Spear, Black Hawk helicopters were used.
1 May 1960 — The U-2 Incident occurred when an American spy plane was shot down over USSR airspace.
2014 — Operation Zarb-e-Azb was launched by General Raheel Sharif in North Waziristan.
Azb was the name of the sword of Hazrat Muhammad (PBUH) - this is frequently asked.$en$, $ru$2 May 2011 ko Osama Bin Laden Abbottabad mein Operation Neptune Spear mein mara gaya, is operation mein Black Hawk helicopters use hue. 1 May 1960 ko U-2 Incident hua jab American jasusi jahaz USSR ki airspace mein gira diya gaya. 2014 mein General Raheel Sharif ne North Waziristan mein Operation Zarb-e-Azb launch kiya. Azb Hazrat Muhammad (PBUH) ki talwar ka naam tha.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 11, $en$Panama Papers, Disqualification, Acts, No-Confidence and 2024 Elections:
Date / Year — Event
2015 — The Panama Papers leak occurred.
28 July 2017 — Nawaz Sharif was disqualified as Prime Minister.
2017 — Operation Radd-ul-Fasaad was launched by General Qamar Javed Bajwa. Do not mix: Zarb-e-Azb was General Raheel Sharif, Radd-ul-Fasaad was General Qamar Javed Bajwa.
25 July 2018 — General Elections were held; Imran Khan and his party won and he became Prime Minister.
2010 — The Women Harassment Act was passed. The dates of these Acts are separate, not one - remember each date separately.
2018 — The Transgender Act was passed.
2016 — The Women Violence Act was passed.
10 April 2022 — A vote of no confidence was passed against Imran Khan.
8 February 2024 — General Elections were held, and Shahbaz Sharif won.
10 April - Constitution Day
10 April is also known as Constitution Day of Pakistan because the 1973 Constitution was adopted on 10 April 1973 and enforced on 14 August 1973.$en$, $ru$2015 mein Panama Papers leak hue. 28 July 2017 ko Nawaz Sharif PM ki seat se disqualify hue. 2017 mein General Qamar Javed Bajwa ne Operation Radd-ul-Fasaad launch kiya - Zarb-e-Azb Raheel Sharif wala tha, mix na karein. 25 July 2018 ko elections hue, Imran Khan jeete aur PM bane. Women Harassment Act 2010 mein, Transgender Act 2018 mein aur Women Violence Act 2016 mein pass hua - teeno ki dates alag alag hain. 10 April 2022 ko Imran Khan ke khilaf vote of no confidence pass hua. 10 April Constitution Day hai kyun ke 1973 ka Constitution 10 April 1973 ko adopt aur 14 August 1973 ko enforce hua. 8 February 2024 ko elections hue aur Shahbaz Sharif jeete.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 12, $en$CPEC and OBOR:
Year — Event
2013 — Discussions started on the CPEC (China-Pakistan Economic Corridor) project.
April 2015 — A formal agreement was signed and work began.
Investment — Under this agreement, China agreed to invest 46 billion dollars, later increased to 62 billion dollars.
Zones / Projects — There are 9 Economic Zones and 6 major projects under CPEC.
MoUs — 51 MoUs were signed.
OBOR means One Belt One Road, from China side, and CPEC is linked with it.$en$, $ru$2013 mein CPEC par discussions shuru hui, April 2015 mein formal agreement sign hua aur kaam shuru ho gaya. China ne 46 billion dollars invest karne ka kaha, baad mein ye 62 billion dollars ho gaya. CPEC mein 9 Economic Zones aur 6 major projects hain, aur 51 MoUs sign hue. OBOR ka matlab hai One Belt One Road.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 13, $en$Balakot Airstrikes (2019) and Iran Airstrikes (2024):
On 26 February 2019, Balakot airstrikes were carried out by India. Pakistan responded the next day, 27 February 2019, by shooting down an Indian aircraft and capturing Wing Commander Abhinandan - the one who was praising the tea a lot.
On 16 January 2024, Iran carried out an airstrike on Pakistan. The next day, Pakistan responded with its own airstrike on Iran. Both countries recalled their ambassadors, but after some time the matter cooled down.$en$, $ru$26 February 2019 ko India ne Balakot airstrikes ki, Pakistan ne agle din 27 February 2019 ko Indian jahaz gira kar Wing Commander Abhinandan ko pakar liya - wahi jo chai ki bohat tareef kar raha tha. 16 January 2024 ko Iran ne Pakistan par airstrike ki, agle din Pakistan ne Iran par jawab diya. Dono mulkon ne apne ambassadors wapas bula liye, lekin kuch arse baad mamla thanda ho gaya.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 14, $en$Kartarpur Corridor and SCO Meeting 2024:
The Kartarpur Corridor was inaugurated on 9 November 2019. This is the Darbar of Baba Guru Nanak, and in 2019 his 550th anniversary was celebrated, on which the Kartarpur Corridor was inaugurated.
From 15 to 18 October 2024, the SCO meeting was held in Pakistan.$en$, $ru$Kartarpur Corridor 9 November 2019 ko inaugurate hua. Ye Baba Guru Nanak ka Darbar hai aur 2019 mein un ki 550th anniversary thi, usi par corridor khola gaya. 15 se 18 October 2024 tak Pakistan mein SCO meeting hui.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 15, $en$Prime Ministers Recap - Who Served How Long:
After Musharraf, Asif Ali Zardari became President and made Yousaf Raza Gillani Prime Minister. In 2012, the Supreme Court dismissed Yousaf Raza Gillani. After him, Raja Pervaiz Ashraf became Prime Minister and remained till 2013.
In 2013, Nawaz Sharif became Prime Minister for the third time - he is the only person in Pakistan who has become Prime Minister three times, nobody else has become Prime Minister so many times. On 28 July 2017 he was removed from government, and after him Shahid Khaqan Abbasi was made Prime Minister. Then in the 2018 elections Imran Khan became Prime Minister, and on 10 April 2022 his government was also ended through a vote of no confidence.
Question — Answer
Has any Prime Minister completed 5 years? — No. There is no Prime Minister in Pakistan who completed his full 5 years of government - he is removed before that.
Who remained Prime Minister for the longest time? — Yousaf Raza Gillani.
Who became Prime Minister the most times? — Nawaz Sharif - three times.$en$, $ru$Musharraf ke baad Zardari President bane aur Yousaf Raza Gillani PM. 2012 mein Supreme Court ne Gillani ko dismiss kar diya, phir Raja Pervaiz Ashraf 2013 tak PM rahe. 2013 mein Nawaz Sharif teesri dafa PM bane - Pakistan mein sirf wohi teen dafa PM bane hain. 28 July 2017 ko unhein hata diya gaya, Shahid Khaqan Abbasi PM bane, phir 2018 mein Imran Khan PM bane aur 10 April 2022 ko vote of no confidence se un ki hukumat bhi khatam ho gayi. Koi PM 5 saal pure nahi kar saka. Sab se zyada arsa PM Yousaf Raza Gillani rahe, sab se zyada dafa Nawaz Sharif bane.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 16, $en$Quick Revision - Important Dates:
Date / Year — Event
1979 — USSR army attacked Afghanistan
14 April 1988 — Geneva Accord - Pakistan, Afghanistan, USSR
29 May 1988 — Muhammad Khan Junejo removed as PM
17 August 1988 — Zia-ul-Haq plane crash, Bahawalpur; Arnold Raphel also died
1988 — Benazir Bhutto - first female PM of Muslim world
1989 — Pakistan rejoined Commonwealth (left 1972, first joined 14 August 1947)
1993 — Kakar Formula - Ghulam Ishaq Khan and Nawaz Sharif resigned
28 May 1998 — 5 nuclear tests, Chagai Hills - Youm-e-Takbeer
11 February 1999 — Lahore Declaration - Vajpayee, Delhi-Lahore bus
May 1999 — Kargil War
12 October 1999 — 4th Martial Law - Pervez Musharraf
2002 — Musharraf President after referendum; Zafarullah Jamali PM
8 October 2005 — Earthquake Azad Jammu and Kashmir, magnitude 7.6
2006 — Charter of Democracy, London - Benazir and Nawaz
9 March 2007 — Chief Justice Iftikhar Ahmad Chaudhry suspended
27 December 2007 — Benazir Bhutto assassinated, Liaquat Bagh Rawalpindi
2008 — PPP won; Zardari President, Gillani PM; Operation Sher Dil, Bajaur
2009 — Gilgit-Baltistan provincial status, 23 seats; Rah-e-Raast Swat, Rah-e-Nijat North Waziristan
2010 — Severe floods - one-fifth of Pakistan submerged
2 May 2011 — Osama Bin Laden killed, Operation Neptune Spear, Abbottabad
2014 — Operation Zarb-e-Azb - General Raheel Sharif
April 2015 — CPEC formal agreement; 46 billion dollars, later 62 billion
2015 — Panama Papers leak
28 July 2017 — Nawaz Sharif disqualified as PM
2017 — Operation Radd-ul-Fasaad - General Qamar Javed Bajwa
25 July 2018 — Elections - Imran Khan won
26-27 February 2019 — Balakot airstrikes; Abhinandan captured
9 November 2019 — Kartarpur Corridor inaugurated; 550th anniversary of Baba Guru Nanak
10 April 2022 — Vote of no confidence against Imran Khan
16 January 2024 — Iran airstrike on Pakistan; Pakistan responded next day
8 February 2024 — Elections - Shahbaz Sharif won
15-18 October 2024 — SCO meeting in Pakistan$en$, $ru$Ye dates wali table revision ke liye hai - paper se pehle sirf ye parh lene se Lecture 7 ke zyada tar MCQs cover ho jayenge.$ru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 6, 'lecture', 0, $q$The Geneva Accord between Pakistan, Afghanistan and the USSR was signed on:$q$, $opt$["14 August 1988", "14 April 1988", "29 May 1988", "17 August 1988"]$opt$::jsonb, 1, $ex$The Geneva Accord was signed on 14 April 1988 between Pakistan, Afghanistan and the USSR.$ex$, $exru$Geneva Accord 14 April 1988 ko Pakistan, Afghanistan aur USSR ke darmiyan hua tha.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 6, 'lecture', 1, $q$President Zia-ul-Haq died in a plane crash on 17 August 1988 at:$q$, $opt$["Karachi", "Lahore", "Bahawalpur", "Rawalpindi"]$opt$::jsonb, 2, $ex$President Zia-ul-Haq died in a plane crash in Bahawalpur on 17 August 1988; US ambassador Arnold Raphel also died in the same crash.$ex$, $exru$President Zia-ul-Haq 17 August 1988 ko Bahawalpur mein plane crash mein wafat pa gaye, US ambassador Arnold Raphel bhi usi crash mein mare.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 6, 'lecture', 2, $q$Who became the first female Prime Minister of the Muslim world in 1988?$q$, $opt$["Benazir Bhutto", "Sirimavo Bandaranaike", "Fatima Jinnah", "Hina Rabbani Khar"]$opt$::jsonb, 0, $ex$Benazir Bhutto won the 1988 elections and became the first female Prime Minister of the Muslim world.$ex$, $exru$Benazir Bhutto ne 1988 ke elections jeete aur Muslim duniya ki pehli female Prime Minister bani.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 6, 'lecture', 3, $q$Pakistan rejoined the Commonwealth in:$q$, $opt$["1947", "1971", "1988", "1989"]$opt$::jsonb, 3, $ex$Pakistan left the Commonwealth in 1972 because other Commonwealth countries recognized Bangladesh independence, and rejoined in 1989.$ex$, $exru$Pakistan ne 1972 mein Commonwealth chhora kyun ke baqi mumalik ne Bangladesh ki azadi tasleem kar li thi, aur 1989 mein dobara join kiya.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 6, 'lecture', 4, $q$The Kakar Formula of 1993 was introduced by:$q$, $opt$["General Pervez Musharraf", "General Abdul Waheed Kakar", "General Raheel Sharif", "General Qamar Javed Bajwa"]$opt$::jsonb, 1, $ex$General Abdul Waheed Kakar introduced the Kakar Formula in 1993, which led to the resignation of President Ghulam Ishaq Khan and PM Nawaz Sharif.$ex$, $exru$General Abdul Waheed Kakar ne 1993 mein Kakar Formula diya jis se President Ghulam Ishaq Khan aur PM Nawaz Sharif ko resign karna para.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 6, 'lecture', 5, $q$How many nuclear tests did Pakistan conduct at Chagai Hills on 28 May 1998?$q$, $opt$["Three", "Four", "Five", "Six"]$opt$::jsonb, 2, $ex$On 28 May 1998 Pakistan became a nuclear power after five nuclear tests at Chagai Hills; the day is celebrated as Youm-e-Takbeer.$ex$, $exru$28 May 1998 ko Chagai Hills mein 5 nuclear tests ke baad Pakistan nuclear power bana, is din ko Youm-e-Takbeer kehte hain.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 6, 'lecture', 6, $q$The 11 February 1999 visit of Atal Bihari Vajpayee and the Delhi-Lahore bus service is known as:$q$, $opt$["Lahore Declaration", "Lahore Resolution", "Geneva Accord", "Charter of Democracy"]$opt$::jsonb, 0, $ex$On 11 February 1999 Indian PM Atal Bihari Vajpayee visited Pakistan and started the Delhi to Lahore bus service; this is known as the Lahore Declaration.$ex$, $exru$11 February 1999 ko Indian PM Atal Bihari Vajpayee Pakistan aaye aur Delhi se Lahore bus service shuru hui, ye Lahore Declaration hai.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 6, 'lecture', 7, $q$General Pervez Musharraf imposed Martial Law on:$q$, $opt$["12 October 1998", "12 October 2000", "12 October 2002", "12 October 1999"]$opt$::jsonb, 3, $ex$Pervez Musharraf imposed the 4th Martial Law on 12 October 1999; before that Nawaz Sharif had made Ziauddin Butt the new Army Chief.$ex$, $exru$Pervez Musharraf ne 12 October 1999 ko 4th Martial Law lagaya; us se pehle Nawaz Sharif ne Ziauddin Butt ko naya Army Chief banaya tha.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 6, 'lecture', 8, $q$How many seats were allotted to Gilgit-Baltistan in 2009?$q$, $opt$["21", "23", "25", "33"]$opt$::jsonb, 1, $ex$In 2009, 23 seats were allotted to Gilgit-Baltistan; Qamar Zaman Kaira was the first Governor and Syed Mehdi the first Chief Minister.$ex$, $exru$2009 mein Gilgit-Baltistan ko 23 seats di gayi; pehle Governor Qamar Zaman Kaira aur pehle Chief Minister Syed Mehdi thay.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 6), 6, 'lecture', 9, $q$Operation Zarb-e-Azb (2014) was launched by:$q$, $opt$["General Qamar Javed Bajwa", "General Abdul Waheed Kakar", "General Raheel Sharif", "General Pervez Musharraf"]$opt$::jsonb, 2, $ex$Operation Zarb-e-Azb was launched by General Raheel Sharif in North Waziristan in 2014; Azb was the name of the sword of Hazrat Muhammad (PBUH).$ex$, $exru$Operation Zarb-e-Azb 2014 mein General Raheel Sharif ne North Waziristan mein launch kiya; Azb Hazrat Muhammad (PBUH) ki talwar ka naam tha.$exru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 0, $en$The World Map and the 7 Continents:
The Earth is round. On the flat world map, the right side and the left side are actually connected with each other - join them and the round shape of the Earth is made.
There are 7 continents in the world. By area, their order is:
Rank by Area — Continent
1 — Asia
2 — Africa
3 — North America
4 — South America
5 — Antarctica
6 — Europe
7 — Australia - its other name is Oceania
By population, Asia is first and Africa is second, but at third place it changes: Europe comes third, then North America and South America, Australia / Oceania is sixth and Antarctica is seventh, because there is no population there.
Locations on the Map
Asia is our continent - our beloved Pakistan is in Asia. On its west side is Europe; the western culture our people are adopting is European culture, which is why it is called western. With it is Africa, far away are North America and South America, and below is Australia / Oceania.
Near Australia is New Zealand - a big island country made of two islands. In interview, if they say show New Zealand on the map, this is it. The whole Australia continent is one country, Australia, and its name is also Oceania. Its other countries are New Zealand and small island countries; the small ones will not be asked, Australia and New Zealand will be asked.$en$, $ru$Zameen gol hai, map ke right aur left side asal mein jude hue hain. Duniya mein 7 continents hain. Area ke hisab se order hai: Asia, Africa, North America, South America, Antarctica, Europe, Australia (Oceania). Population mein Asia pehla, Africa dusra, Europe teesra, Australia/Oceania chhata aur Antarctica satwan hai kyun ke wahan population nahi. Pakistan Asia mein hai, us ke west mein Europe hai. Australia ke qareeb New Zealand hai jo do islands se bana hai.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 1, $en$The 5 Oceans - Trick PAISA:
There are 5 oceans in the world. Remember them with the trick PAISA: Pacific, Atlantic, Indian, Southern, Arctic - in order of size.
Rank — Ocean — Important Point
1 — Pacific Ocean — The largest ocean of the world. It is seen on both the right side and the left side of the map because the Earth is round and both sides are connected. The upper part is North Pacific Ocean and the lower part is South Pacific Ocean.
2 — Atlantic Ocean — The second largest ocean, also called North Atlantic Ocean. It lies between Europe and North America.
3 — Indian Ocean — The third largest ocean. Our Arabian Sea is also in this ocean.
4 — Southern Ocean — The fourth largest ocean, below. The Indian Ocean and Southern Ocean meet below South Africa, where the waters of the two are of different colours and do not mix with each other, as told in the lecture.
5 — Arctic Ocean — The fifth ocean, present at the top.$en$, $ru$Duniya mein 5 oceans hain, trick PAISA yaad rakhein: Pacific, Atlantic, Indian, Southern, Arctic. Pacific sab se bara hai aur map ke dono taraf nazar aata hai kyun ke zameen gol hai. Atlantic dusra bara hai, Europe aur North America ke darmiyan. Indian teesra hai, hamara Arabian Sea isi mein hai. Southern chautha hai, Arctic panchwan aur sab se upar hai.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 2, $en$Equator, UK and Middle East - First Look:
The line already drawn across the middle of the map is the Equator. Above it is the north region, below it is the south; one side is east and the other is west. The Equator passes through 13 countries - the names of those countries should be known, especially that in South America it passes through Brazil.
With Europe, the small island country seen is the UK - its detail comes later in the Europe part.
The Middle East area includes Saudi Arabia, Oman, Qatar, Bahrain, Israel, Iraq and others; Iran does not come in it, as told in the lecture. These are also called Gulf countries - Yemen, UAE and Kuwait are also among them.$en$, $ru$Map ke darmiyan wali line Equator hai, upar north aur neeche south hai. Equator 13 mumalik se guzarta hai, South America mein Brazil se. Europe ke saath chhota island UK hai. Middle East mein Saudi Arabia, Oman, Qatar, Bahrain, Israel, Iraq, Yemen, UAE aur Kuwait aate hain, Iran is mein nahi aata, inhein Gulf countries bhi kehte hain.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 3, $en$North America - Canada, USA, Mexico, Alaska and Hawaii:
First, Greenland is an island; its other name is Kalaallit Nunaat, and the government over it is of Denmark, which is in Europe.
Rank by Area in North America — Country
1 — Canada - the biggest country of this continent by area
2 — United States of America (USA)
3 — Mexico
These are the three big countries; the rest are small countries below, which will not be asked much.
Alaska and Hawaii - Asked States of USA
Alaska is a state of the USA. On the map it looks as if it should be Canada area because it touches Canada border, but it is not Canada - it is America. America bought Alaska from Russia; earlier it was Russia territory and Russia sold it. Between Russia and Alaska is the Bering Strait. With Alaska state is the Gulf of Alaska.
Hawaii is also a state of America and an island, about 4,200 kilometres away from USA in the Pacific Ocean. America has 50 states in total; Hawaii is one of them and is asked.
Bays and Gulfs
Name — Location
Hudson Bay — With Canada - asked
Gulf of Mexico — Below, with Mexico country - asked
Gulf of California — Present there, but not asked much
Below are island countries of North America such as Cuba, Dominican Republic and Jamaica - all these are islands.$en$, $ru$Greenland ek island hai, dusra naam Kalaallit Nunaat, hukumat Denmark ki hai. North America mein area ke hisab se Canada sab se bara, phir USA, phir Mexico hai. Alaska USA ki state hai jo America ne Russia se khareedi thi, Russia aur Alaska ke darmiyan Bering Strait hai. Hawaii bhi USA ki state aur island hai, Pacific Ocean mein takreeban 4,200 kilometre door. Canada ke saath Hudson Bay aur Mexico ke saath Gulf of Mexico poochha jata hai. Cuba, Dominican Republic aur Jamaica bhi North America ke island mumalik hain.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 4, $en$Panama Canal:
Below North America is a country named Panama, and there is the Panama Canal.
The Panama Canal joins the Atlantic Ocean and the Pacific Ocean with each other, and it also separates North America above and South America below. If this canal were not there, for trade they would have to go around from below, which would cost much more - that is why this canal was made.$en$, $ru$Panama ek mulk hai jahan Panama Canal hai. Ye canal Atlantic Ocean aur Pacific Ocean ko aapas mein milati hai aur North America aur South America ko alag karti hai. Agar ye na hoti to trade ke liye neeche se ghoom kar jana parta aur kharcha bohat zyada hota.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 5, $en$South America - Brazil, Argentina, Chile:
Country — Important Point
Brazil — The biggest country of South America by population and also by area. The Amazon River is also in Brazil. The Equator passes through Brazil.
Argentina — Below Brazil, the whole pointed lower part is Argentina.
Chile — On the side, long like a chilli (mirchi) along the whole continent, is Chile country.
Colombia and Venezuela — Above Brazil - remember these two countries and their locations.
Ecuador — Also present there; no need to go in more detail.
Remember the locations of Brazil, Argentina, Venezuela and Colombia and it will be enough for South America.$en$, $ru$South America mein Brazil population aur area dono mein sab se bara hai, Amazon River bhi Brazil mein hai aur Equator bhi wahan se guzarta hai. Neeche Argentina hai, side par mirchi ki tarah lamba Chile hai. Upar Colombia aur Venezuela hain. In mumalik ki location yaad kar lein, itna kafi hai.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 6, $en$Africa - North Countries and the Equator Countries:
In Africa, the important country is Egypt, and there are a few others. The northern countries of Africa, from west to east, remember with the trick MATLE:
Letter — Country
M — Morocco
A — Algeria
T — Tunisia
L — Libya
E — Egypt
Equator in Africa - 7 Countries, Trick SGRDUKS
The Equator line passes through 7 countries of Africa. Remember them in order with the trick S G R D U K S:
Letter — Country
S — Sao Tome and Principe - an island country
G — Gabon
R — Republic of Congo
D — Democratic Republic of Congo
U — Uganda
K — Kenya
S — Somalia
Below is South Africa and Zimbabwe - remember Zimbabwe location if asked. On the right side of Africa is a big island, Madagascar. Sudan is below Egypt - see its location, its issues are going on in current affairs, so it can be asked.$en$, $ru$Africa ke northern mumalik trick MATLE se yaad karein: Morocco, Algeria, Tunisia, Libya, Egypt. Equator Africa ke 7 mumalik se guzarta hai, trick SGRDUKS: Sao Tome and Principe, Gabon, Republic of Congo, Democratic Republic of Congo, Uganda, Kenya, Somalia. Neeche South Africa aur Zimbabwe hain, right side par bara island Madagascar hai, aur Egypt ke neeche Sudan hai jis ki location current affairs ki wajah se poochhi ja sakti hai.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 7, $en$Asia - Middle East, SAARC and ASEAN:
Asia is our continent. Here is our beloved Pakistan, with it India, then Afghanistan and Iran, then Iraq, and with Saudi Arabia are Yemen, Oman, UAE, Qatar, Bahrain, Kuwait, and there are Jordan, Israel, Palestine, Lebanon, Syria and Turkey - all these are the Middle East countries.
SAARC Countries - Trick MBBSPAIN
Letter — Country
M — Maldives - islands below
B — Bhutan
B — Bangladesh
S — Sri Lanka
P — Pakistan
A — Afghanistan
I — India
N — Nepal
Pakistan is in South Asia; all the SAARC countries are in South Asia.
ASEAN - Association of South East Asian Nations
ASEAN means Association of South East Asian Nations. It has 10 members: Myanmar, Laos, Thailand, Cambodia, Vietnam, Singapore, Malaysia, Indonesia, Brunei and Philippines. These are the South East Asia countries.
Singapore location is asked - it is below Malaysia, a small country with Malaysia. The Borneo Island has three countries in it: small Brunei above, Malaysia, and the rest below is all Indonesia.$en$, $ru$Asia hamara continent hai - Pakistan, India, Afghanistan, Iran, Iraq, Saudi Arabia, Yemen, Oman, UAE, Qatar, Bahrain, Kuwait, Jordan, Israel, Palestine, Lebanon, Syria aur Turkey, ye Middle East mumalik hain. SAARC mumalik trick MBBSPAIN se yaad karein: Maldives, Bhutan, Bangladesh, Sri Lanka, Pakistan, Afghanistan, India, Nepal. ASEAN ke 10 members hain: Myanmar, Laos, Thailand, Cambodia, Vietnam, Singapore, Malaysia, Indonesia, Brunei aur Philippines - ye South East Asia hai. Borneo Island mein teen mumalik hain: Brunei, Malaysia aur Indonesia.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 8, $en$East and Central Asia - China, Russia, Caspian Sea, Wakhan Corridor:
Above us is China, above China is Mongolia, and above all is Russia, spread over the top of the world and still the biggest by area. Japan is on the side, and with Japan are North Korea and South Korea - their location is asked. There is the South China Sea and the Yellow Sea.
Caspian Sea - Trick TARIK
Above Iran is the Caspian Sea - it is the world largest lake. Five countries border it, remember with the trick TARIK:
Letter — Country
T — Turkmenistan
A — Azerbaijan
R — Russia
I — Iran
K — Kazakhstan
Central Asian Countries - Tricks KUTI and KTAP
Trick — Countries in a Line
KUTI — Kazakhstan, Uzbekistan, Turkmenistan, Iran
KTAP — Kyrgyzstan, Tajikistan, Afghanistan, Pakistan
In KTAP, the T is Tajikistan, not Turkmenistan, because it is coming in the Pakistan line. Above Pakistan there is a very narrow strip of Afghanistan - this is the Wakhan Corridor. If this narrow part of Afghanistan were not there, our border would touch directly with Tajikistan.$en$, $ru$Hamare upar China hai, China ke upar Mongolia aur sab ke upar Russia hai jo area mein sab se bara hai. Side par Japan hai aur us ke saath North Korea aur South Korea hain, South China Sea aur Yellow Sea bhi wahi hain. Iran ke upar Caspian Sea hai jo duniya ki sab se bari lake hai, us ke 5 border mumalik trick TARIK se yaad karein: Turkmenistan, Azerbaijan, Russia, Iran, Kazakhstan. Central Asia ke liye tricks KUTI (Kazakhstan, Uzbekistan, Turkmenistan, Iran) aur KTAP (Kyrgyzstan, Tajikistan, Afghanistan, Pakistan) hain. Pakistan ke upar Afghanistan ki bareek patti Wakhan Corridor hai.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 9, $en$Europe - UK and Great Britain:
In Europe, the United Kingdom (UK) is made of four countries together:
Country — Location
Scotland — The upper part of the island
England — Below Scotland
Wales — On the side below
Northern Ireland — The small upper part of the second island - part of UK
Below Northern Ireland on that island is the separate country Ireland.
When only that island is talked about in which Scotland, England and Wales come, these three countries together make Great Britain. When Northern Ireland also joins with it, then it becomes the UK (United Kingdom).$en$, $ru$UK chaar mumalik se mil kar banta hai: Scotland upar, England neeche, Wales side par aur Northern Ireland dusre island ke upar wala hissa. Northern Ireland ke neeche alag mulk Ireland hai. Scotland, England aur Wales mil kar Great Britain bante hain, aur jab Northern Ireland bhi mil jaye to UK ban jata hai.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 10, $en$Suez Canal, Strait of Gibraltar and Tariq bin Ziyad:
Above the North African countries Morocco, Algeria, Tunisia, Libya and Egypt is Spain, and with it Portugal.
Suez Canal
In Egypt is the Suez Canal, which connects the Red Sea and the Mediterranean Sea with each other. Also see the locations of the Dead Sea, Caspian Sea and Black Sea.
Strait of Gibraltar
Between Morocco below and Spain above, the Mediterranean Sea on one side and the Atlantic Ocean on the other side are joined by a strait named Gibraltar. The Strait of Gibraltar joins the Mediterranean Sea and Atlantic Ocean, and separates Europe and Africa - the land of the two is not joined at this point, water comes in between.
It is named after Hazrat Tariq bin Ziyad. He came out from Arabia, conquered the whole of Africa, and entered Europe from this point to conquer it. People said you cannot conquer it, there was a strong empire in Europe. When he entered Europe by boats at this point, he burnt his boats so that they could not go back - either they would conquer Spain / Europe, or be martyred there itself. And he conquered it. That is why its name till today is Gibraltar, after Tariq.$en$, $ru$North Africa ke upar Spain aur Portugal hain. Egypt mein Suez Canal hai jo Red Sea aur Mediterranean Sea ko milati hai. Morocco aur Spain ke darmiyan Strait of Gibraltar hai jo Mediterranean Sea aur Atlantic Ocean ko milati hai aur Europe aur Africa ko alag karti hai. Is ka naam Hazrat Tariq bin Ziyad ke naam par hai, unhon ne yahi par apni kashtiyan jalayi thi ke ya Europe fatah karein ge ya yahi shaheed ho jayen ge.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 11, $en$Europe - Northern and Main Countries, Ukraine:
At the top is Russia, which also comes in Asia and is very big. Then Finland, Sweden and Norway are there. Remember the trick NDS: Norway, Denmark, Sweden - these three countries are on the top northern side, and Finland is also there.
The main countries of Europe which are asked are France and Germany - see them for sure. Spain has been told below. The other small countries are Netherlands, Belgium, Luxembourg and Switzerland. Above are Denmark and Finland.
Also see the location of Ukraine for sure - Ukraine is most important. With the Caspian Sea is the Black Sea, and there is also the Red Sea - see the locations of these seas once for sure.$en$, $ru$Upar Russia hai jo Asia mein bhi aata hai. Finland, Sweden aur Norway hain, trick NDS yaad rakhein: Norway, Denmark, Sweden - ye top northern side par hain. Europe ke main mumalik France aur Germany hain jo poochhe jate hain, Spain neeche hai, chhote mumalik Netherlands, Belgium, Luxembourg aur Switzerland hain. Ukraine ki location lazmi dekhein, ye most important hai. Caspian Sea, Black Sea aur Red Sea ki location bhi dekh lein.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 12, $en$Australia / Oceania and Zealandia:
In the Australia continent, which is also called Oceania, there is nothing very special. This whole area is the country Australia - it is not that the whole continent is one country in name only, this whole area belongs to Australia, and this is New Zealand.
Earlier there used to be Zealandia, which was the world eighth continent. Then it all sank in water and only a little of its area remained - these two islands of New Zealand that are seen. The rest of its countries are small, like Fiji - these small countries will not be asked.$en$, $ru$Australia continent ko Oceania bhi kehte hain, ye poora area Australia mulk ka hai aur saath New Zealand hai. Pehle Zealandia hota tha jo duniya ka athwan continent tha, phir wo paani mein doob gaya aur sirf New Zealand ke do islands bach gaye. Fiji jaise chhote mumalik nahi poochhe jayen ge.$ru$);
INSERT INTO notes (topic_id, idx, text_en, text_ru) VALUES ((SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 13, $en$Quick Revision - Tricks and Important Points:
Topic — Point
Continents — 7 - by area: Asia, Africa, North America, South America, Antarctica, Europe, Australia/Oceania
Oceans — 5 - trick PAISA: Pacific, Atlantic, Indian, Southern, Arctic
Equator — Passes through 13 countries; in Africa 7 countries - trick SGRDUKS
North Africa — Trick MATLE: Morocco, Algeria, Tunisia, Libya, Egypt
Greenland — Island, other name Kalaallit Nunaat, government of Denmark
Alaska / Hawaii — USA states; Alaska bought from Russia, Bering Strait; Hawaii island 4,200 km away in Pacific
Panama Canal — Joins Atlantic and Pacific Oceans
South America — Brazil biggest by area and population, Amazon River; Chile long like a chilli
SAARC — Trick MBBSPAIN: Maldives, Bhutan, Bangladesh, Sri Lanka, Pakistan, Afghanistan, India, Nepal
ASEAN — 10 members, South East Asia; Borneo Island has Brunei, Malaysia, Indonesia
Caspian Sea — World largest lake; border trick TARIK: Turkmenistan, Azerbaijan, Russia, Iran, Kazakhstan
Central Asia — Tricks KUTI and KTAP; Wakhan Corridor is narrow strip of Afghanistan above Pakistan
UK — Scotland, England, Wales, Northern Ireland; Great Britain = Scotland, England, Wales
Suez Canal — In Egypt, joins Red Sea and Mediterranean Sea
Strait of Gibraltar — Joins Mediterranean Sea and Atlantic Ocean, separates Europe and Africa, named after Tariq bin Ziyad
North Europe — Trick NDS: Norway, Denmark, Sweden; main countries France and Germany; Ukraine location important
Zealandia — World eighth continent, sank in water, New Zealand two islands remain$en$, $ru$Ye tricks wali table revision ke liye hai - PAISA, MATLE, SGRDUKS, MBBSPAIN, TARIK, KUTI, KTAP aur NDS yaad kar lein, World Map ke zyada tar MCQs cover ho jayen ge.$ru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 7, 'lecture', 0, $q$Which is the largest continent of the world by area?$q$, $opt$["Asia", "Africa", "North America", "Europe"]$opt$::jsonb, 0, $ex$By area Asia is the largest continent, then Africa, North America, South America, Antarctica, Europe and Australia/Oceania.$ex$, $exru$Area ke hisab se Asia sab se bara continent hai, phir Africa, North America, South America, Antarctica, Europe aur Australia/Oceania.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 7, 'lecture', 1, $q$Which is the largest ocean of the world?$q$, $opt$["Atlantic Ocean", "Indian Ocean", "Pacific Ocean", "Arctic Ocean"]$opt$::jsonb, 2, $ex$The Pacific Ocean is the largest ocean; the order by size is Pacific, Atlantic, Indian, Southern, Arctic (trick PAISA).$ex$, $exru$Pacific Ocean sab se bara ocean hai; size ka order hai Pacific, Atlantic, Indian, Southern, Arctic (trick PAISA).$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 7, 'lecture', 2, $q$The Equator passes through how many countries?$q$, $opt$["7", "13", "10", "5"]$opt$::jsonb, 1, $ex$The Equator passes through 13 countries, in South America through Brazil.$ex$, $exru$Equator 13 mumalik se guzarta hai, South America mein Brazil se.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 7, 'lecture', 3, $q$Greenland island is under the government of:$q$, $opt$["Canada", "USA", "Norway", "Denmark"]$opt$::jsonb, 3, $ex$Greenland other name is Kalaallit Nunaat and the government over it is of Denmark.$ex$, $exru$Greenland ka dusra naam Kalaallit Nunaat hai aur us par hukumat Denmark ki hai.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 7, 'lecture', 4, $q$America bought Alaska from:$q$, $opt$["Canada", "Russia", "Mexico", "Denmark"]$opt$::jsonb, 1, $ex$Alaska is a USA state which America bought from Russia; between Russia and Alaska is the Bering Strait.$ex$, $exru$Alaska USA ki state hai jo America ne Russia se khareedi thi; Russia aur Alaska ke darmiyan Bering Strait hai.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 7, 'lecture', 5, $q$The Panama Canal joins which two oceans?$q$, $opt$["Atlantic and Pacific Oceans", "Red Sea and Mediterranean Sea", "Indian and Southern Oceans", "Arctic and Atlantic Oceans"]$opt$::jsonb, 0, $ex$The Panama Canal joins the Atlantic Ocean and the Pacific Ocean.$ex$, $exru$Panama Canal Atlantic Ocean aur Pacific Ocean ko aapas mein milati hai.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 7, 'lecture', 6, $q$In Africa, the Equator passes through how many countries?$q$, $opt$["5", "13", "7", "10"]$opt$::jsonb, 2, $ex$In Africa the Equator passes through 7 countries: Sao Tome and Principe, Gabon, Republic of Congo, Democratic Republic of Congo, Uganda, Kenya and Somalia (trick SGRDUKS).$ex$, $exru$Africa mein Equator 7 mumalik se guzarta hai: Sao Tome and Principe, Gabon, Republic of Congo, Democratic Republic of Congo, Uganda, Kenya aur Somalia (trick SGRDUKS).$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 7, 'lecture', 7, $q$How many members does ASEAN have?$q$, $opt$["7", "8", "5", "10"]$opt$::jsonb, 3, $ex$ASEAN (Association of South East Asian Nations) has 10 members.$ex$, $exru$ASEAN (Association of South East Asian Nations) ke 10 members hain.$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 7, 'lecture', 8, $q$Which is the largest lake of the world?$q$, $opt$["Black Sea", "Caspian Sea", "Red Sea", "Arabian Sea"]$opt$::jsonb, 1, $ex$The Caspian Sea is the world largest lake; five countries border it - Turkmenistan, Azerbaijan, Russia, Iran and Kazakhstan (trick TARIK).$ex$, $exru$Caspian Sea duniya ki sab se bari lake hai; us ke 5 border mumalik hain - Turkmenistan, Azerbaijan, Russia, Iran aur Kazakhstan (trick TARIK).$exru$);
INSERT INTO questions (subject_id, topic_id, topic_idx, kind, sort, question, options, answer, explanation, explanation_ru) VALUES ('pakstudy', (SELECT id FROM topics WHERE subject_id = 'pakstudy' AND idx = 7), 7, 'lecture', 9, $q$Which strait joins the Mediterranean Sea with the Atlantic Ocean and separates Europe from Africa?$q$, $opt$["Strait of Gibraltar", "Bering Strait", "Panama Canal", "Suez Canal"]$opt$::jsonb, 0, $ex$The Strait of Gibraltar joins the Mediterranean Sea and Atlantic Ocean, separates Europe and Africa, and is named after Tariq bin Ziyad.$ex$, $exru$Strait of Gibraltar Mediterranean Sea aur Atlantic Ocean ko milati hai, Europe aur Africa ko alag karti hai, aur is ka naam Tariq bin Ziyad ke naam par hai.$exru$);
COMMIT;

-- Verify (expected: notes > 0 per topic, 10 questions per topic_idx 0-7):
-- SELECT t.idx, count(n.id) FROM topics t LEFT JOIN notes n ON n.topic_id = t.id
--   WHERE t.subject_id='pakstudy' GROUP BY t.idx ORDER BY t.idx;
-- SELECT topic_idx, count(*) FROM questions
--   WHERE subject_id='pakstudy' AND kind='lecture' GROUP BY topic_idx ORDER BY topic_idx;
