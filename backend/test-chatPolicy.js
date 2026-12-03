// Unit tests for backend/chatPolicy.js — run: node test-chatPolicy.js
"use strict";
const assert = require("assert");
const p = require("./chatPolicy");

// --- link policy ---
// YouTube links allowed (all forms)
assert.deepStrictEqual(p.checkLinks("Dekho ye video https://www.youtube.com/watch?v=abc123").blocked, []);
assert.deepStrictEqual(p.checkLinks("Short: https://youtu.be/abc123").blocked, []);
assert.deepStrictEqual(p.checkLinks("youtube.com/watch?v=abc123 dekh lo").blocked, []);
assert.deepStrictEqual(p.checkLinks("https://m.youtube.com/watch?v=abc123").blocked, []);
assert.deepStrictEqual(p.checkLinks("https://www.youtube.com/shorts/xyz").blocked, []);
// WhatsApp / Telegram / shorteners / any other link blocked
assert.deepStrictEqual(p.checkLinks("Join karo https://chat.whatsapp.com/AbCdEf123").blocked, ["https://chat.whatsapp.com/AbCdEf123"]);
assert.deepStrictEqual(p.checkLinks("Group: whatsapp.com/channel/0029Vb9").blocked, ["whatsapp.com/channel/0029Vb9"]);
assert.deepStrictEqual(p.checkLinks("t.me/rozgarjobs join karo").blocked, ["t.me/rozgarjobs"]);
assert.deepStrictEqual(p.checkLinks("Link: https://bit.ly/3abcXYZ").blocked, ["https://bit.ly/3abcXYZ"]);
assert.deepStrictEqual(p.checkLinks("Site dekho https://example.com/page").blocked, ["https://example.com/page"]);
assert.deepStrictEqual(p.checkLinks("www.google.com par search karo").blocked, ["www.google.com"]);
// Mixed: one YouTube + one blocked -> only the blocked one is reported
assert.deepStrictEqual(p.checkLinks("YT https://youtu.be/abc aur group https://chat.whatsapp.com/X").blocked, ["https://chat.whatsapp.com/X"]);
// Plain text with no links passes
assert.deepStrictEqual(p.checkLinks("Assalam o Alaikum, kal test hai").blocked, []);
// Trailing punctuation is stripped, link still caught
assert.deepStrictEqual(p.checkLinks("Join: https://chat.whatsapp.com/AbC.").blocked, ["https://chat.whatsapp.com/AbC"]);
// isYouTubeUrl direct checks
assert.strictEqual(p.isYouTubeUrl("https://www.youtube.com/watch?v=x"), true);
assert.strictEqual(p.isYouTubeUrl("youtu.be/x"), true);
assert.strictEqual(p.isYouTubeUrl("https://youtube-nocookie.com/embed/x"), true);
assert.strictEqual(p.isYouTubeUrl("https://fakeyoutube.com/watch"), false);
assert.strictEqual(p.isYouTubeUrl("https://youtube.com.evil.com/x"), false);

// --- word filter ---
assert.strictEqual(p.containsBadWord("Ye lecture bohat acha hai"), false);
assert.strictEqual(p.containsBadWord("Assalam o Alaikum sab ko"), false);
assert.strictEqual(p.containsBadWord("wo chutiya hai"), true);
assert.strictEqual(p.containsBadWord("CHUTIYA"), true);
assert.strictEqual(p.containsBadWord("ye gandu banda hai"), true);
assert.strictEqual(p.containsBadWord("fuck this"), true);
assert.strictEqual(p.containsBadWord("what the shit"), true);
assert.strictEqual(p.containsBadWord("harami"), true);
assert.strictEqual(p.containsBadWord("ye class bohat achi hai"), false); // "class" must NOT trip "ass"
assert.strictEqual(p.containsBadWord("discussion ka time hai"), false);
assert.strictEqual(p.containsBadWord("wo behenchod hai"), true);
assert.strictEqual(p.containsBadWord("یہ چوتیا ہے"), true);
assert.strictEqual(p.containsBadWord("یہ حرامی ہے"), true);
assert.strictEqual(p.containsBadWord("یہ لیکچر اچھا ہے"), false);

// --- mentions ---
assert.deepStrictEqual(p.parseMentions("@admin please help"), ["admin"]);
assert.deepStrictEqual(p.parseMentions("Hi @muqaddas aur @nauman, test kab hai?"), ["muqaddas", "nauman"]);
assert.deepStrictEqual(p.parseMentions("@Admin @ADMIN same"), ["admin"]);
assert.deepStrictEqual(p.parseMentions("koi mention nahi"), []);
assert.deepStrictEqual(p.parseMentions("email test@example.com hai"), []); // email is not a mention
assert.deepStrictEqual(p.parseMentions("Hi @muqaddas. Test kab hai?"), ["muqaddas"]); // trailing dot is not part of the name
assert.deepStrictEqual(p.parseMentions("(@nauman) suno"), ["nauman"]);

// --- stickers ---
assert.strictEqual(p.STICKERS.length, 12);
assert.strictEqual(p.REACTION_EMOJIS.length, 10);
assert.strictEqual(p.STICKER_IDS["sticker-png-trophy"], true);
assert.strictEqual(p.STICKER_IDS["sticker-laugh"], true);

console.log("chatPolicy: all tests passed");
