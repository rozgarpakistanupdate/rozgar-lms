// Rozgar Pakistan Update LMS — Community Chat moderation helpers.
//
// Pure functions (no DB, no Express) so they can be unit-tested without a
// database: link policy, word filter, mention parsing.
// Link policy (user decision, 3 Dec 2026): NO links at all except YouTube
// video links (study material). Any other URL — WhatsApp group links,
// t.me, bit.ly, any http(s) link — is rejected, and Rozgar Bot posts a
// warning in the chat.
"use strict";

// ---------- link policy ----------
var YOUTUBE_HOSTS = new Set([
  "youtube.com", "www.youtube.com", "m.youtube.com", "music.youtube.com",
  "youtu.be", "www.youtu.be",
  "youtube-nocookie.com", "www.youtube-nocookie.com",
]);

function cleanUrl(u) {
  // Strip trailing punctuation a user types after a link.
  return String(u || "").replace(/[.,;:!?)\]}'"]+$/, "");
}

// Find every URL-like token in a message: full http(s) links, www. links,
// and bare domains (whatsapp.com, t.me/xyz, bit.ly/abc, example.com/x).
function extractUrls(text) {
  var found = [];
  var t = String(text || "");
  var re = /(https?:\/\/[^\s<>"']+|www\.[^\s<>"']+|(?:^|[\s(])(?:[a-z0-9-]+\.)+(?:com|net|org|io|me|pk|ly|co|app|link|xyz|top|site|online|gg|dev|ai|so|to|is|st|cc|tv|fm|gl|club|info|biz|pro|name|mobi|asia|edu|gov)(?:\/[^\s<>"']*)?)/gi;
  var m;
  while ((m = re.exec(t)) !== null) {
    var u = cleanUrl(m[0].trim());
    if (u) found.push(u);
  }
  return found;
}

function isYouTubeUrl(u) {
  var s = String(u || "").trim();
  if (!s) return false;
  try {
    var parsed = new URL(/^https?:\/\//i.test(s) ? s : "https://" + s);
    return YOUTUBE_HOSTS.has(parsed.hostname.toLowerCase());
  } catch (e) {
    return false;
  }
}

// Returns { blocked: [urls] } — every URL in the text that is NOT a
// YouTube link. Empty `blocked` means the text passes the link policy.
function checkLinks(text) {
  var urls = extractUrls(text);
  var blocked = urls.filter(function (u) { return !isYouTubeUrl(u); });
  return { urls: urls, blocked: blocked };
}

// ---------- word filter ----------
// Urdu (Roman + Urdu script) and English abusive words. Latin words match
// on word boundaries so "class" never trips "ass" and "shitty" is covered
// by its own entry. Urdu-script words match with Unicode letter boundaries.
var BAD_WORDS = [
  // English
  "fuck", "fucking", "fucker", "motherfucker", "shit", "shitty", "bitch",
  "bastard", "asshole", "dick", "pussy", "whore", "slut", "cunt", "wanker",
  // Urdu — Roman
  "chutiya", "chutiye", "bhenchod", "behenchod", "madarchod", "gandu",
  "gaandu", "harami", "kanjar", "randi", "lund", "choot", "gand", "gaand",
  "bhosdi", "bhosdike", "kameena", "kamina", "kutta", "kutti", "lanti",
  "beghairat", "bayghairat", "chut", "chinal",
  // Urdu — Urdu script
  "چوتیا", "بہن چود", "مادرچود", "گانڈو", "حرامی", "کنجر", "رنڈی", "لنڈ",
  "چوت", "گانڈ", "بھوسڑی", "کمینہ", "کتا", "لعنتی", "بےغیرت",
];

function wordRegex(w) {
  var e = w.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  if (/^[\x00-\x7F]+$/.test(w)) return new RegExp("\\b" + e + "\\b", "i");
  return new RegExp("(^|[^\\p{L}\\p{N}])" + e + "($|[^\\p{L}\\p{N}])", "iu");
}
var BAD_WORD_RES = BAD_WORDS.map(wordRegex);

function containsBadWord(text) {
  var t = String(text || "");
  if (!t) return false;
  for (var i = 0; i < BAD_WORD_RES.length; i++) {
    if (BAD_WORD_RES[i].test(t)) return true;
  }
  return false;
}

// ---------- mentions ----------
// @admin and @username — usernames are the students' IDs (lowercase, no
// spaces). Returns unique lowercased usernames in order of appearance.
function parseMentions(text) {
  var out = [];
  var seen = {};
  // The @ must start a token (start of text, whitespace or "(") — an
  // email address like test@example.com is NOT a mention.
  var re = /(?:^|[\s(])@([A-Za-z0-9._-]{2,30})/g;
  var m;
  while ((m = re.exec(String(text || ""))) !== null) {
    var u = m[1].replace(/[.-]+$/, "").toLowerCase();
    if (u.length < 2) continue;
    if (!seen[u]) { seen[u] = true; out.push(u); }
  }
  return out;
}

// ---------- stickers ----------
// The sticker picker shows these 12 stickers: 8 large emoji + 4 PNG
// images in frontend/assets/stickers/. `body` of a sticker message is the
// sticker id; the frontend renders it.
var STICKERS = [
  { id: "sticker-laugh", emoji: "\uD83D\uDE02", label: "Laugh" },
  { id: "sticker-party", emoji: "\uD83C\uDF89", label: "Party" },
  { id: "sticker-clap", emoji: "\uD83D\uDC4F", label: "Clap" },
  { id: "sticker-fire", emoji: "\uD83D\uDD25", label: "Fire" },
  { id: "sticker-100", emoji: "\uD83D\uDCAF", label: "100" },
  { id: "sticker-books", emoji: "\uD83D\uDCDA", label: "Books" },
  { id: "sticker-pencil", emoji: "\u270F\uFE0F", label: "Pencil" },
  { id: "sticker-trophy", emoji: "\uD83C\uDFC6", label: "Trophy" },
  { id: "sticker-png-trophy", img: "assets/stickers/trophy.png", label: "Trophy" },
  { id: "sticker-png-books", img: "assets/stickers/books.png", label: "Books" },
  { id: "sticker-png-thumbsup", img: "assets/stickers/thumbs-up.png", label: "Thumbs up" },
  { id: "sticker-png-cap", img: "assets/stickers/graduation-cap.png", label: "Graduation cap" },
];
var STICKER_IDS = {};
STICKERS.forEach(function (s) { STICKER_IDS[s.id] = true; });

var REACTION_EMOJIS = ["\uD83D\uDC4D", "\u2764\uFE0F", "\uD83D\uDE02", "\uD83D\uDE4F", "\uD83D\uDE2E", "\uD83D\uDE22", "\uD83D\uDD25", "\uD83D\uDC4F", "\uD83C\uDF89", "\uD83D\uDCAF"];
var EMOJI_KEYBOARD = [
  "\uD83D\uDE00", "\uD83D\uDE01", "\uD83D\uDE02", "\uD83D\uDE03", "\uD83D\uDE04", "\uD83D\uDE05", "\uD83D\uDE06", "\uD83D\uDE09",
  "\uD83D\uDE0A", "\uD83D\uDE0D", "\uD83D\uDE0E", "\uD83D\uDE10", "\uD83D\uDE12", "\uD83D\uDE14", "\uD83D\uDE15", "\uD83D\uDE18",
  "\uD83D\uDE1C", "\uD83D\uDE1E", "\uD83D\uDE22", "\uD83D\uDE2D", "\uD83D\uDE2E", "\uD83D\uDE30", "\uD83D\uDE33", "\uD83D\uDE34",
  "\uD83D\uDE4F", "\uD83D\uDC4D", "\uD83D\uDC4E", "\uD83D\uDC4F", "\uD83D\uDCAA", "\u270C\uFE0F", "\u2764\uFE0F", "\uD83D\uDC94",
  "\uD83D\uDD25", "\u2B50", "\uD83C\uDF89", "\uD83C\uDF8A", "\uD83D\uDCAF", "\u2705", "\uD83D\uDCD6", "\uD83D\uDCDD",
  "\u270F\uFE0F", "\uD83D\uDCA1", "\uD83D\uDE80", "\uD83C\uDFC6", "\uD83C\uDF93", "\uD83C\uDFEB", "\uD83C\uDDE6\uD83C\uDDF8", "\uD83C\uDDF5\uD83C\uDDF0",
];

module.exports = {
  extractUrls: extractUrls,
  isYouTubeUrl: isYouTubeUrl,
  checkLinks: checkLinks,
  containsBadWord: containsBadWord,
  parseMentions: parseMentions,
  STICKERS: STICKERS,
  STICKER_IDS: STICKER_IDS,
  REACTION_EMOJIS: REACTION_EMOJIS,
  EMOJI_KEYBOARD: EMOJI_KEYBOARD,
  BOT_WARNING: "Links share karna allowed nahi hai — sirf YouTube video ka link share kar sakte hain. WhatsApp group ka link bhi nahi.",
};
