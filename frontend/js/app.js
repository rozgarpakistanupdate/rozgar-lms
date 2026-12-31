/* ============================================================================
   Rozgar Pakistan Update LMS — frontend app (GitHub / Vercel version)
   Same look and content as the live LMS (v16), but every login and every
   piece of data goes through the backend API — nothing is stored in
   localStorage except the login token. That is what fixes the old problem:
   in the Netlify version accounts lived in the browser, so a student could
   only log in on the device where the admin created the account. Here the
   accounts live in Postgres (Supabase), so login works from any device.
   ============================================================================ */
(function () {
  "use strict";

  var API = (window.RPU_CONFIG && window.RPU_CONFIG.API_BASE_URL) || "";
  API = API.replace(/\/+$/, "");
  var TOKEN_KEY = "rpu_lms_token_v1";

  function $(id) { return document.getElementById(id); }
  function esc(s) {
    return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c];
    });
  }
  // Turn http(s) URLs in already-escaped text into clickable links.
  // Call it on esc()'d text, never on raw input.
  function linkify(escaped) {
    return String(escaped || "").replace(/https?:\/\/[^\s<>"']+/g, function (u) {
      return '<a href="' + u + '" target="_blank" rel="noopener">' + u + "</a>";
    });
  }
  function toast(msg) {
    var t = $("toast");
    t.textContent = msg;
    t.classList.add("show");
    clearTimeout(toast._t);
    toast._t = setTimeout(function () { t.classList.remove("show"); }, 3200);
  }
  function fmtTime(sec) {
    sec = Math.max(0, Math.floor(sec));
    var m = Math.floor(sec / 60), s = sec % 60;
    return (m < 10 ? "0" + m : m) + ":" + (s < 10 ? "0" + s : s);
  }

  /* ---------------- API client ---------------- */
  function getToken() { try { return localStorage.getItem(TOKEN_KEY) || ""; } catch (e) { return ""; } }
  function setToken(t) { try { if (t) localStorage.setItem(TOKEN_KEY, t); else localStorage.removeItem(TOKEN_KEY); } catch (e) {} }

  function api(path, opts) {
    opts = opts || {};
    var headers = { "Content-Type": "application/json" };
    var token = getToken();
    if (token) headers.Authorization = "Bearer " + token;
    // Slow mobile networks + cold backend made login fail with raw
    // "Failed to fetch" (2026-12-22). Retry network errors twice
    // before giving up, with a clear message for the student.
    function attempt(triesLeft) {
      return fetch(API + path, {
        method: opts.method || "GET",
        headers: headers,
        body: opts.body ? JSON.stringify(opts.body) : undefined,
      }).catch(function (e) {
        if (triesLeft > 0) {
          return new Promise(function (res) { setTimeout(res, 1500); }).then(function () { return attempt(triesLeft - 1); });
        }
        throw new Error("Internet slow hai ya connection ruk gaya. Thodi dair baad dobara try karein.");
      });
    }
    return attempt(2).then(function (r) {
      return r.json().catch(function () { return {}; }).then(function (j) {
        if (!r.ok) {
          var err = new Error((j && j.error) || ("Request failed (" + r.status + ")"));
          err.status = r.status;
          throw err;
        }
        return j;
      });
    });
  }

  function apiOrNull(path) {
    return api(path).catch(function () { return null; });
  }

  /* ---------------- session / cached data ---------------- */
  var session = null;          // logged-in user (from /api/me)
  var subjects = [];           // subject list
  var subjectCache = {};       // subject detail by id
  var courses = [];
  var socials = [];
  var announcements = [];
  var scheduleData = null;
  var progress = {};           // "subjectId-topicIdx" -> true
  var attempts = {};           // quiz_key -> {score, total}
  var myResults = [];
  var currentView = "dashboard";
  var currentSubject = null;
  var lastSubject = null; // subject id of the subject view currently shown
  var lastCourse = null; // course id of the course view currently shown
  var subjectTab = "overview";
  var navStack = [];
  var quizReturn = null; // where a quiz should return to when left/finished

  // Subject display order everywhere: 1. English, 2. Pak Study,
  // 3. ASF Act, 4. General Knowledge, 5. Mathematics, 6. Islamiat.
  // (Schedule restructure, Dec 2026 — English first, then ASF Act,
  // then Pak Study.)
  var SUBJECT_ORDER = ["english", "pakstudy", "asf", "gk", "maths", "islamiat"];
  function orderedSubjects(list) {
    var order = {};
    SUBJECT_ORDER.forEach(function (id, i) { order[id] = i; });
    return (list || []).slice().sort(function (a, b) {
      return (order[a.id] == null ? 99 : order[a.id]) - (order[b.id] == null ? 99 : order[b.id]);
    }).map(function (s) {
      // API counts arrive as strings (Postgres COUNT) — coerce once here so
      // "+" adds numbers instead of concatenating ("0106666" bug).
      s.topic_count = Number(s.topic_count) || 0;
      s.lecture_count = Number(s.lecture_count) || 0;
      s.mcq_count = Number(s.mcq_count) || 0;
      return s;
    });
  }
  // Sequential topic locking: topic N opens only when topic N-1 is marked
  // complete, or when the topic itself is already complete. Topic 0 is
  // always open. (The backend enforces the same rule.)
  function isTopicUnlocked(subjectId, topicIdx) {
    if (+topicIdx <= 0) return true;
    return !!progress[subjectId + "-" + (+topicIdx)] || !!progress[subjectId + "-" + (+topicIdx - 1)];
  }
  // Today's date in Pakistan time (the server runs on UTC; the schedule is
  // in PKT). Topics open only on their set date — nothing opens early.
  function todayPKT() {
    return new Date(Date.now() + 5 * 60 * 60 * 1000).toISOString().slice(0, 10);
  }
  // A topic's open date as YYYY-MM-DD. topics.topic_date holds ISO dates
  // after the schedule migration; older display strings ("Monday,
  // 7 December 2026") return null, so the gate only applies post-migration.
  function topicDateISO(s, i) {
    var t = s.topics && s.topics[i];
    if (!t || !t.topic_date) return null;
    var d = String(t.topic_date).split("T")[0];
    return /^\d{4}-\d{2}-\d{2}$/.test(d) ? d : null;
  }
  function isTopicDateLocked(s, i) {
    if (session && session.role === "admin") return false;
    var d = topicDateISO(s, i);
    return d ? d > todayPKT() : false;
  }
  // Full lock check for the UI: sequence AND date. (The backend is the
  // authority — this only mirrors what it enforces.)
  function isTopicOpen(s, i) {
    // Admin previews every topic/lecture (sequence + date bypass) so
    // new lectures like World Map can be checked before their date.
    if (session && session.role === "admin") return true;
    return isTopicUnlocked(s.id, i) && !isTopicDateLocked(s, i);
  }
  // Has this topic's lecture quiz been attempted? (Attempts are keyed
  // lec:<subject>:<topic>:<lecture> or asflec:<topic>.)
  function hasTopicQuizAttempt(subjectId, topicIdx) {
    var prefix = subjectId === "asf" ? "asflec:" + topicIdx : "lec:" + subjectId + ":" + topicIdx + ":";
    return Object.keys(attempts).some(function (k) { return k.indexOf(prefix) === 0; });
  }
  // Can this topic be marked complete? A topic with a lecture quiz needs
  // the quiz attempted first — the quiz is what opens the next lecture.
  // Topics with no quiz (e.g. the 100-MCQs video) stay manually completable.
  function canMarkComplete(s, i) {
    if (session && session.role === "admin") return true;
    var t = s.topics && s.topics[i];
    if (!t || !t.mcq_count) return true;
    return hasTopicQuizAttempt(s.id, i);
  }
  var LOCK_MSG = "Pehle upar wale lectures dekhein";
  // Lock message with numbering (and the previous lecture's date when the
  // subject has one, e.g. ASF Act: "…pehle Lecture 1 (Mon 7 Dec) complete karo").
  function lockText(s, i) {
    var prev = s.topics && s.topics[i - 1];
    var prevName = (s.id === "asf" ? "Lecture " + i : "Topic " + i);
    var dateBit = prev && prev.topic_date ? " (" + shortDate(prev.topic_date) + ")" : "";
    return LOCK_MSG + " — pehle " + prevName + dateBit + " complete karo";
  }
  // The right lock message for a topic: the opening date when date-locked,
  // otherwise the sequence message.
  function topicLockText(s, i) {
    if (isTopicDateLocked(s, i)) {
      var n = s.id === "asf" ? "Lecture " + (i + 1) : "Topic " + (i + 1);
      return n + " opens on " + fmtDate(topicDateISO(s, i));
    }
    return lockText(s, i);
  }
  // A subject's handouts stay locked while none of its lectures has a video
  // (English / GK / Maths / Islamiat have no video URL yet). ASF Act has
  // videos, so its handouts stay open. A lecture counts as having a video
  // when it has a YouTube, Drive or Wistia link.
  function subjectHasVideo(s) {
    if (!s || !s.topics) return false;
    return s.topics.some(function (t) {
      return (t.lectures || []).some(function (l) { return !!(l.youtube_id || l.drive_link || l.wistia_link); });
    });
  }
  var HANDOUT_LOCK_MSG = "Lectures upload hone ke baad handouts khulenge";

  // Password policy (mirrors the backend — new passwords only, existing
  // accounts are never changed): 8+ characters, one capital letter, one
  // number, one special character (for example @).
  function passwordIssues(pw) {
    var issues = [];
    if (!pw || pw.length < 8) issues.push("at least 8 characters");
    if (!/[A-Z]/.test(pw || "")) issues.push("one capital letter (A-Z)");
    if (!/[0-9]/.test(pw || "")) issues.push("one number (0-9)");
    if (!/[^A-Za-z0-9]/.test(pw || "")) issues.push("one special character (for example @)");
    return issues;
  }
  function passwordError(pw) {
    var issues = passwordIssues(pw);
    if (!issues.length) return null;
    return "Password must have " + issues.join(", ") + ".";
  }

  function courseName(id) {
    var c = courses.filter(function (x) { return x.id === id; })[0];
    return c ? c.name : "ASF Preparation";
  }

  // Per-subject progress: the subject list from /api/subjects has no
  // .topics array (only topic_count), so count done topics against
  // topic_count there — otherwise the card always shows 0% while the
  // subject detail (which loads full topics) shows the real figure.
  function subjectProgress(s) {
    var total = s.topics ? s.topics.length : (s.topic_count || 0);
    var done = 0;
    for (var i = 0; i < total; i++) if (progress[s.id + "-" + i]) done++;
    return total ? Math.round((done / total) * 100) : 0;
  }

  function totalLectures() {
    return subjects.reduce(function (n, s) {
      return n + (s.lecture_count || 0);
    }, 0);
  }

  /* ---------------- login ---------------- */
  function showError(el, msg) {
    if (!el) return;
    if (msg) { el.textContent = msg; el.classList.remove("hidden"); }
    else { el.textContent = ""; el.classList.add("hidden"); }
  }

  function bindEye(btnId, inputId) {
    var b = $(btnId), inp = $(inputId);
    if (!b || !inp) return;
    b.addEventListener("click", function () {
      inp.type = inp.type === "password" ? "text" : "password";
    });
  }
  bindEye("loginEye", "loginPassword");

  $("loginForm").addEventListener("submit", function (e) {
    e.preventDefault();
    var id = $("loginEmail").value.trim();
    var pw = $("loginPassword").value;
    if (!id || !pw) { showError($("loginError"), "Enter your email/username and password."); return; }
    if (!API) { showError($("loginError"), "Backend is not set up yet — set the API URL in js/config.js (see README)."); return; }
    showError($("loginError"), null);
    api("/api/auth/login", { method: "POST", body: { identifier: id, password: pw } })
      .then(function (j) {
        setToken(j.token);
        session = j.user;
        enterApp();
      })
      .catch(function (err) { showError($("loginError"), err.message); });
  });

  $("logoutBtn").addEventListener("click", function () {
    setToken("");
    session = null;
    resetSessionCaches();
    resetViewState();
    $("appView").classList.add("hidden");
    $("loginView").classList.remove("hidden");
    $("loginPassword").value = "";
  });

  /* ---------------- boot ---------------- */
  function loadSocials() {
    apiOrNull("/api/socials").then(function (rows) {
      socials = rows || [];
      var box = $("loginSocial");
      if (box) {
        box.innerHTML = socials.map(function (s) {
          return '<a href="' + esc(s.url) + '" target="_blank" rel="noopener">' + esc(s.label) + "</a>";
        }).join("");
      }
    });
  }

  function enterApp() {
    // A new login in this tab must never see the previous user's data:
    // attempts, results and schedule are cached per login, so clear them
    // before any view loads (they refetch lazily with the new token).
    // Also drop the previous user's view at once — the old content stays
    // visible behind the new dashboard until the data fetch finishes.
    resetSessionCaches();
    resetViewState();
    $("loginView").classList.add("hidden");
    $("appView").classList.remove("hidden");
    $("userName").textContent = session.name;
    $("userRole").textContent = session.role === "admin" ? "Admin" : "Student";
    $("userAvatar").textContent = (session.name || "S").trim().charAt(0).toUpperCase();
    if (session.role === "admin") { $("navAdmin").classList.remove("hidden"); $("navLeaderboard").classList.remove("hidden"); }
    else { $("navAdmin").classList.add("hidden"); $("navLeaderboard").classList.add("hidden"); }
    // Load only what the dashboard needs first (subjects, courses,
    // announcements, progress) so the app opens fast. Schedule, results and
    // attempts load lazily the first time a view needs them — see
    // ensureSchedule / ensureAttempts / ensureResults below.
    Promise.all([
      apiOrNull("/api/subjects").then(function (r) { subjects = orderedSubjects(r || []); }),
      apiOrNull("/api/courses").then(function (r) { courses = r || []; }),
      apiOrNull("/api/announcements").then(function (r) { announcements = r || []; }),
      apiOrNull("/api/progress").then(function (r) {
        progress = {};
        (r || []).forEach(function (p) { if (p.done) progress[p.subject_id + "-" + p.topic_idx] = true; });
      }),
    ]).then(function () { showView("dashboard"); });
  }

  // Lazy loaders — fetch once, cache, refresh on demand.
  var scheduleLoaded = false, attemptsLoaded = false, resultsLoaded = false;
  // Set when the schedule's subject-detail prefetch fails, so a failed
  // load renders with what it has instead of retrying forever.
  var scheduleDetailFailed = false;
  // Per-student caches. They must be cleared whenever the logged-in user
  // changes (login or logout in the same tab) — otherwise the next user
  // sees the previous user's attempts, results and schedule (e.g. quizzes
  // already marked "Attempted"). The next ensure* call refetches them.
  // Chat restriction state is per-user too: a mute value or announcement
  // setting left over from another user's session in this tab must never
  // leak into the next user's composer (the admin's own composer was
  // disabled by a muted student's stale muted_until). Subject mocks and
  // subject details are also per-user / refetched lazily, so clear them.
  function resetSessionCaches() {
    scheduleLoaded = attemptsLoaded = resultsLoaded = false;
    scheduleData = null;
    scheduleDetailFailed = false;
    attempts = {};
    myResults = [];
    stopChatPoll();
    chatMsgMap = {};
    chatMsgs = [];
    chatOldest = null;
    chatHasMore = false;
    chatReplyTo = null;
    chatEditId = null;
    chatSearchQ = "";
    chatSearching = false;
    chatOverlayMode = "";
    chatOverlayItems = [];
    chatMutedUntil = null;
    chatSettings = { announcement_only: false, slow_mode_seconds: 30 };
    subjectMocksCache = null;
    subjectCache = {};
  }

  // View state reset: a same-tab login must never show the previous user's
  // view (e.g. a student must never see the Admin Panel left over from an
  // admin session in this tab). Drop the current view, the back stack and
  // the rendered content before the new user's dashboard loads.
  function resetViewState() {
    currentView = "dashboard";
    navStack = [];
    lastSubject = null;
    lastCourse = null;
    subjectTab = "overview";
    var content = $("content");
    if (content) content.innerHTML = "";
    // The view heading lives outside #content (topbar #pageTitle) and was
    // left showing the previous user's view (e.g. "Admin Panel") until the
    // next showView() ran after the data fetch — a student briefly saw an
    // admin heading over an empty page. Reset it synchronously here, so the
    // first thing a freshly logged-in user sees is "Dashboard".
    var title = $("pageTitle");
    if (title) title.textContent = "Dashboard";
  }
  function ensureSchedule() {
    if (scheduleLoaded) return Promise.resolve(scheduleData);
    return apiOrNull("/api/schedule").then(function (r) { scheduleData = r; scheduleLoaded = true; return r; });
  }
  function ensureAttempts() {
    if (attemptsLoaded) return Promise.resolve(attempts);
    return apiOrNull("/api/attempts").then(function (r) {
      attempts = {};
      (r || []).forEach(function (a) { attempts[a.quiz_key] = a; });
      attemptsLoaded = true;
      return attempts;
    });
  }
  function ensureResults() {
    if (resultsLoaded) return Promise.resolve(myResults);
    return apiOrNull("/api/results/mine").then(function (r) { myResults = r || []; resultsLoaded = true; return myResults; });
  }
  function refreshAttempts() { attemptsLoaded = false; return ensureAttempts(); }
  function refreshResults() { resultsLoaded = false; return ensureResults(); }
  function refreshProgress() {
    return apiOrNull("/api/progress").then(function (r) {
      if (!r) return progress;
      progress = {};
      r.forEach(function (p) { if (p.done) progress[p.subject_id + "-" + p.topic_idx] = true; });
      return progress;
    });
  }
  function gradeFor(pct) {
    if (pct >= 90) return "A+";
    if (pct >= 80) return "A";
    if (pct >= 70) return "B";
    if (pct >= 60) return "C";
    if (pct >= 50) return "D";
    return "F";
  }
  // Old lecture-quiz results were saved without the lecture number
  // ("English — Lecture Quiz"). Recover it from quiz_key so My Results and
  // the admin Results list read "English — Lecture Quiz 1".
  function resultDisplayTitle(r) {
    var title = String((r && (r.title || r.test)) || "Quiz");
    var key = String((r && r.quiz_key) || "");
    var m = key.match(/^lec:[^:]+:(\d+):\d+$/) || key.match(/^asflec:(\d+)$/);
    if (m && !/Lecture Quiz\s+\d+\s*$/i.test(title)) title += " " + (+m[1] + 1);
    return title;
  }
  // Collapsed-by-default admin section with an arrow: long lists stay shut
  // until the admin clicks the heading, so the panel does not scroll forever.
  function adminCollapseHTML(title, meta, bodyHTML) {
    return '<details class="card admin-collapse"><summary><span class="admin-collapse-title">' + title + '</span>' +
      (meta ? '<span class="admin-collapse-meta">' + meta + '</span>' : '') +
      '<span class="admin-collapse-arrow" aria-hidden="true">▾</span></summary>' +
      '<div class="admin-collapse-body">' + bodyHTML + '</div></details>';
  }

  function boot() {
    loadSocials();
    if (!API || API.indexOf("YOUR-BACKEND") >= 0) {
      $("backendNote").innerHTML = "Backend not connected yet — set the API URL in <b>js/config.js</b> (see README step 3).";
      return;
    }
    var token = getToken();
    if (!token) return; // stay on the login page
    // A slow or failed session check must NOT log the student out: only a
    // 401/403 (bad or expired token) clears the token. A network error or a
    // cold-start timeout keeps the token and offers a retry, so a student
    // who opened the LMS once stays logged in across refreshes and reopens.
    $("backendNote").textContent = "Checking your session…";
    function trySession(retryLeft) {
      api("/api/me")
        .then(function (u) { $("backendNote").textContent = ""; session = u; enterApp(); })
        .catch(function (err) {
          if (err && (err.status === 401 || err.status === 403)) {
            setToken("");
            $("backendNote").textContent = "";
            return;
          }
          if (retryLeft > 0) {
            setTimeout(function () { trySession(retryLeft - 1); }, 1500);
          } else {
            $("backendNote").innerHTML = "Connection is slow right now — your login is saved. <a href=\"#\" id=\"retrySession\">Tap here to try again</a>.";
            var b = $("retrySession");
            if (b) b.addEventListener("click", function (e) { e.preventDefault(); $("backendNote").textContent = "Checking your session…"; trySession(1); });
          }
        });
    }
    trySession(1);
  }

  /* ---------------- navigation ---------------- */
  var TITLES = { dashboard: "Dashboard", subjects: "My Courses", course: "ASF Preparation", subject: "Course", schedule: "Lecture Schedule", assignments: "Assignments & Tasks", handouts: "Handouts / Downloads", mock: "Full Mock Test", results: "My Results", leaderboard: "Leaderboard", chat: "Community Chat", fee: "Account Book — Fee & Admission", help: "Instructions", contact: "Contact Admin", admin: "Admin Panel", quiz: "Quiz" };

  $("sideNav").addEventListener("click", function (e) {
    var b = e.target.closest("button[data-nav]");
    if (!b) return;
    showView(b.getAttribute("data-nav"));
    closeSidebarMobile();
  });
  $("menuBtn").addEventListener("click", function () {
    $("sidebar").classList.add("open");
    $("scrim").classList.add("show");
  });
  function closeSidebarMobile() {
    $("sidebar").classList.remove("open");
    $("scrim").classList.remove("show");
  }
  $("scrim").addEventListener("click", closeSidebarMobile);

  function backBarHTML() {
    return navStack.length
      ? '<button class="back-link" id="backBtn">&larr; Back</button>'
      : "";
  }
  function bindBackBar() {
    var b = $("backBtn");
    if (b) b.addEventListener("click", function () { goBack(); });
  }
  function goBack() {
    var prev = navStack.pop();
    if (prev) showView(prev.view, prev.arg, true);
    else showView("dashboard", null, true);
  }

  function showView(view, arg, fromBack) {
    // Admin-only views can never render for a non-admin — even from a
    // stale back-stack entry left over from another user's session.
    if ((view === "admin" || view === "leaderboard") && (!session || session.role !== "admin")) view = "dashboard";
    // Leaving the chat stops its 5-second refresh.
    if (view !== "chat") stopChatPoll();
    // The quiz is transient: leaving it never pushes it onto the back stack,
    // so Back from the view a quiz returns to never lands on an empty quiz.
    if (!fromBack && currentView !== view && currentView !== "quiz") {
      navStack.push({ view: currentView, arg: currentView === "subject" ? lastSubject : (currentView === "course" ? lastCourse : null) });
      if (navStack.length > 8) navStack.shift();
    }
    currentView = view;
    if (view === "subject") lastSubject = arg;
    if (view === "course") lastCourse = arg;
    var content = $("content");
    document.querySelectorAll("#sideNav button").forEach(function (b) {
      b.classList.toggle("active", b.getAttribute("data-nav") === view || ((view === "subject" || view === "course") && b.getAttribute("data-nav") === "subjects"));
    });
    var render = {
      dashboard: renderDashboard,
      subjects: renderCourses,
      course: function () { renderCourse(arg); },
      subject: function () { renderSubject(arg); },
      schedule: renderSchedule,
      assignments: renderAssignments,
      handouts: renderHandouts,
      mock: renderMockIntro,
      results: renderResults,
      chat: renderChat,
      fee: renderFee,
      help: renderHelp,
      contact: renderContact,
      admin: renderAdmin,
      leaderboard: renderLeaderboard,
    }[view];
    $("pageTitle").textContent = TITLES[view] || "Dashboard";
    if (render) render();
    else content.innerHTML = "";
    window.scrollTo(0, 0);
  }

  // Loading skeleton (3 shimmering rows) shown while a view fetches its data.
  function skeletonHTML(rows) {
    var h = "";
    for (var i = 0; i < (rows || 3); i++) h += '<div class="skel" style="height:64px; margin-bottom:0.7rem;"></div>';
    return h;
  }

  function getSubject(id) {
    return subjects.filter(function (s) { return s.id === id; })[0];
  }
  function loadSubjectDetail(id) {
    if (subjectCache[id]) return Promise.resolve(subjectCache[id]);
    return api("/api/subjects/" + id).then(function (s) {
      subjectCache[id] = s;
      return s;
    });
  }

  /* ==================== DASHBOARD ==================== */
  function renderDashboard() {
    var enrolled = (session && session.course) || "asf";
    var html = backBarHTML();
    html += '<div class="dash-hero"><img src="assets/hero.jpg" alt="ASF personnel on duty at an airport" /><div class="dash-hero-in">' +
      '<img src="assets/logo.png" alt="Rozgar Pakistan Update logo" width="54" height="54" style="border-radius:50%; flex:none;" />' +
      '<div style="flex:1; min-width:200px;"><b>ASF Preparation</b><span class="sub">Airports Security Force (ASF) — written test preparation · Batch 2026</span></div><span class="chip gold">Enrolled</span></div></div>';
    html += '<div class="card info-strip">' +
      '<div class="cell"><span>Student</span><b>' + esc(session.name) + "</b></div>" +
      '<div class="cell"><span>Program</span><b>' + esc(courseName(enrolled)) + "</b></div>" +
      '<div class="cell"><span>Batch</span><b>Batch 2026</b></div>' +
      '<div class="cell"><span>Account Status</span><b style="color:var(--green-text);">Active</b></div>' +
      "</div>";
    html += '<div class="section-title"><h3>Enrolled Course</h3></div>';
    html += '<div class="course-grid">' + courses.filter(function (c) { return c.id === enrolled; }).map(function (c) {
      return '<button class="card course-card" data-open-course="' + c.id + '"><h4>' + c.name + "</h4><p>" + c.description + '</p><span class="chip">Enrolled</span> <span class="chip gold">Open course</span></button>';
    }).join("") + "</div>";
    html += '<div class="section-title" style="margin-top:1.4rem;"><h3>Announcements</h3></div>';
    html += '<div class="card announce">' + announcements.map(function (a) {
      return '<div class="item"><span class="when">' + esc(a.tag || "") + "</span><b>" + esc(a.title) + "</b>" + announcementBody(a) + "</div>";
    }).join("") + "</div>";
    $("content").innerHTML = html;
    bindBackBar();
    document.querySelectorAll("[data-open-course]").forEach(function (b) {
      b.addEventListener("click", function () { showView("course", b.getAttribute("data-open-course")); });
    });
  }

  // The "What you will get in this LMS" announcement lists the subjects —
  // render them as a numbered list (in subject order), then the rest of
  // the text as a normal paragraph. Other announcements stay as-is.
  // The text says "All 6 subjects" now; older rows still say "All 5".
  function announcementBody(a) {
    var text = a.text || "";
    var m = text.match(/^All [56] subjects\s*[—-]\s*(.+?)\s*[—-]\s*(.+)$/);
    if (!m) return "<p>" + esc(text) + "</p>";
    var names = m[1].split(/,\s*|\s+and\s+/).map(function (x) { return x.trim(); }).filter(Boolean);
    var byName = {};
    SUBJECT_ORDER.forEach(function (id) {
      var s = getSubject(id);
      if (s) byName[s.name.toLowerCase()] = s.name;
    });
    var ordered = SUBJECT_ORDER.map(function (id) {
      var s = getSubject(id);
      return s ? s.name : null;
    }).filter(function (n) { return n && names.some(function (x) { return x.toLowerCase() === n.toLowerCase(); }); });
    if (!ordered.length) ordered = names;
    return '<ol class="steps-num" style="margin:0.5rem 0 0.4rem;">' + ordered.map(function (n) {
      return "<li>" + esc(n) + "</li>";
    }).join("") + "</ol><p>" + esc(m[2]) + "</p>";
  }

  /* ==================== MY COURSES ==================== */
  function renderCourses() {
    var enrolled = (session && session.course) || "asf";
    var html = backBarHTML() + '<div class="section-title"><h3>My Courses</h3></div>' +
      '<p style="color:var(--muted); margin-top:-0.4rem; max-width:70ch;">The course you are enrolled in is open. Other preparation courses stay locked until the admin enrols you in them.</p>' +
      '<div class="course-grid">' + courses.map(function (c) {
        if (c.id === enrolled) return '<button class="card course-card" data-open-course="' + c.id + '"><h4>' + c.name + "</h4><p>" + c.description + '</p><span class="chip">Enrolled</span> <span class="chip gold">Open course &rarr;</span></button>';
        return '<div class="card course-card locked"><span class="lock-ic">&#128274;</span><h4>' + c.name + "</h4><p>" + c.description + '</p><span class="chip red">Locked</span></div>';
      }).join("") + "</div>";
    $("content").innerHTML = html;
    bindBackBar();
    document.querySelectorAll("[data-open-course]").forEach(function (b) {
      b.addEventListener("click", function () { showView("course", b.getAttribute("data-open-course")); });
    });
    document.querySelectorAll(".course-card.locked").forEach(function (el) {
      el.addEventListener("click", function () { toast("This course is locked. Contact the admin for admission to this course."); });
    });
  }

  /* ==================== COURSE VIEW (ASF Preparation) ==================== */
  function renderCourse(courseId) {
    var c = courses.filter(function (x) { return x.id === courseId; })[0] || courses[0];
    if (!c) {
      $("content").innerHTML = backBarHTML() + '<div class="card empty"><p>No course found.</p></div>';
      bindBackBar();
      return;
    }
    var subs = orderedSubjects(subjects);
    var totalTopics = 0, totalLecs = 0, doneTopics = 0;
    subs.forEach(function (s) {
      totalTopics += s.topic_count || 0;
      totalLecs += s.lecture_count || 0;
      for (var i = 0; i < (s.topic_count || 0); i++) if (progress[s.id + "-" + i]) doneTopics++;
    });
    var overall = totalTopics ? Math.round((doneTopics / totalTopics) * 100) : 0;
    // First subject that is not finished yet = where the student continues.
    var nextIdx = -1;
    subs.forEach(function (s, i) { if (nextIdx < 0 && subjectProgress(s) < 100) nextIdx = i; });
    if (nextIdx < 0 && subs.length) nextIdx = 0;
    var html = backBarHTML() +
      '<div class="course-hero card"><img src="assets/hero.jpg" alt="" /><div class="course-hero-in">' +
      '<img src="assets/logo.png" alt="Rozgar Pakistan Update logo" width="60" height="60" style="border-radius:50%; flex:none;" />' +
      '<div style="flex:1; min-width:220px;"><b>' + esc(c.name) + '</b><span class="sub">' + esc(c.description) + '</span></div>' +
      '<span class="chip gold">Enrolled</span></div></div>' +
      '<div class="card" style="padding:1.1rem 1.25rem; margin-bottom:1.2rem;"><div style="display:flex; justify-content:space-between; font-size:0.88rem; font-weight:700; margin-bottom:0.4rem;"><span>Your overall progress</span><span>' + doneTopics + " of " + totalTopics + " topics · " + overall + '%</span></div><div class="progress gold"><i style="width:' + overall + '%"></i></div></div>' +
      '<div class="section-title"><h3>Subjects — study in this order</h3><span class="chip">' + totalLecs + ' video lectures</span></div>' +
      '<div class="subject-grid">' + subs.map(function (s, i) { return subjectCard(s, i, i === nextIdx); }).join("") + "</div>" +
      '<p style="color:var(--muted); font-size:0.9rem; margin-top:1rem;">English first — then ASF Act, Pak Study, General Knowledge, Mathematics and Islamiat. Inside a subject, finish one topic before the next one opens.</p>';
    $("content").innerHTML = html;
    bindBackBar();
    bindSubjectCards();
  }

  var ICONS = {
    book: "&#128214;", calc: "&#128290;", globe: "&#127760;", moon: "&#127769;", shield: "&#128737;",
    play: "&#9654;", lock: "&#128274;",
  };

  function subjectCard(s, idx, isNext) {
    var p = subjectProgress(s);
    var lecs = s.lecture_count || 0;
    var handouts = s.topic_count || 0;
    var quizzes = (s.mcq_count && s.id === "asf") ? s.topic_count : lecs;
    var num = (idx == null ? "" : ("0" + (idx + 1)).slice(-2));
    // Top visual: ASF Act uses the real ASF photo; other subjects use a
    // clean designed tile (gradient + big icon) — never a stretched photo.
    var visual = s.id === "asf"
      ? '<span class="sc-img"><img src="assets/asf.jpg" alt="ASF personnel on duty" /></span>'
      : '<span class="sc-tile" style="background:linear-gradient(135deg, ' + s.color + ", " + s.soft + ');"><span class="sc-tile-ic">' + (ICONS[s.icon] || ICONS.book) + "</span></span>";
    return '<button class="card subject-card' + (s.id === "asf" ? " featured" : "") + '" data-subject="' + s.id + '">' + visual +
      '<span class="sc-top"><span class="ic" style="background:' + s.soft + "; color:" + s.color + ';">' + (ICONS[s.icon] || ICONS.book) + "</span>" +
      (num ? '<span class="ord-num">' + num + "</span>" : "") +
      (isNext ? '<span class="chip gold">Continue here</span>' : (p === 100 ? '<span class="chip">Complete ✓</span>' : '<span class="chip">' + s.topic_count + " topics</span>")) + "</span>" +
      "<h4>" + s.name + "</h4><p>" + s.short + "</p>" +
      '<div class="sc-stats"><span><b>' + lecs + "</b> lectures</span><span><b>" + handouts + "</b> handouts</span><span><b>" + quizzes + "</b> quizzes</span></div>" +
      '<div class="progress"><i style="width:' + p + '%"></i></div>' +
      '<div class="meta"><span>' + s.topic_count + " topics</span><span>" + p + "% complete</span></div></button>";
  }

  function bindSubjectCards() {
    document.querySelectorAll("[data-subject]").forEach(function (el) {
      el.addEventListener("click", function () {
        subjectTab = "overview";
        showView("subject", el.getAttribute("data-subject"));
      });
    });
  }

  // Subject overview banner: real ASF photo for ASF Act, a clean designed
  // gradient tile (big icon + name) for the other subjects.
  function subjectBanner(s) {
    if (s.id === "asf") {
      return '<div class="subject-banner"><img src="assets/asf.jpg" alt="ASF personnel on duty at an airport" /></div>';
    }
    return '<div class="subject-banner"><div class="sc-tile" style="background:linear-gradient(120deg, ' + s.color + ", " + s.soft + ');"><span class="sc-tile-ic">' + (ICONS[s.icon] || ICONS.book) + '</span><span><b>' + s.name + "</b><span>" + s.short + "</span></span></div></div>";
  }

  /* ==================== SUBJECT DETAIL ==================== */
  function renderSubject(id) {
    var content = $("content");
    content.innerHTML = backBarHTML() + '<div class="card" style="padding:1.2rem;">' + skeletonHTML(4) + "</div>";
    bindBackBar();
    Promise.all([loadSubjectDetail(id), ensureAttempts()]).then(function (res) {
      var s = res[0];
      // The admin previews any single handout at any time — students stay
      // locked until the topic's date (same rule as the lectures).
      var isAdmin = session && session.role === "admin";
      currentSubject = id;
      $("pageTitle").textContent = s.name;
      var p = subjectProgress(s);
      var lecCount = s.topics.reduce(function (n, t) { return n + t.lectures.length; }, 0);
      var html = '<button class="back-link" id="backCourses">&larr; Back</button>';
      html += subjectBanner(s);
      html += '<div class="subject-head"><span class="ic" style="background:' + s.soft + "; color:" + s.color + ';">' + (ICONS[s.icon] || ICONS.book) + "</span><div style='flex:1; min-width:230px;'><h3>" + s.name + "</h3><p>" + s.description + "</p></div></div>";
      html += '<div style="display:flex; justify-content:space-between; font-size:0.85rem; font-weight:700; margin-bottom:0.35rem;"><span>Course Progress</span><span>' + p + '% complete</span></div><div class="progress" style="margin-bottom:1.2rem;"><i style="width:' + p + '%"></i></div>';
      html += '<div class="course-tabs" role="tablist">' +
        '<button data-tab="overview" class="' + (subjectTab === "overview" ? "active" : "") + '">Overview</button>' +
        '<button data-tab="lectures" class="' + (subjectTab === "lectures" ? "active" : "") + '">Video Lectures</button>' +
        '<button data-tab="handouts" class="' + (subjectTab === "handouts" ? "active" : "") + '">Handouts</button>' +
        '<button data-tab="quizzes" class="' + (subjectTab === "quizzes" ? "active" : "") + '">Quizzes</button></div>';

      // Overview tab
      html += '<div id="tab-overview" class="' + (subjectTab === "overview" ? "" : "hidden") + '"><div class="stat-grid four" style="margin-bottom:1rem;">' +
        '<div class="card stat"><span>Topics</span><b>' + s.topics.length + "</b></div>" +
        '<div class="card stat"><span>Video Lectures</span><b>' + lecCount + "</b></div>" +
        '<div class="card stat"><span>Handouts</span><b>' + s.topics.length + "</b></div>" +
        '<div class="card stat"><span>Lecture Quizzes</span><b>' + (s.id === "asf" ? s.topics.filter(function (t) { return t.mcq_count > 0; }).length : lecCount) + "</b></div>" +
        '</div><div class="card" style="padding:1.25rem 1.3rem; margin-bottom:1rem;"><h4 style="margin:0 0 0.5rem;">Overview — ' + s.name + '</h4><p style="margin:0 0 0.8rem; color:var(--ink-2);">' + s.description + '</p><table class="pattern-table"><tr><td>Topics</td><td>' + s.topics.length + "</td></tr><tr><td>Video lectures</td><td>" + lecCount + "</td></tr><tr><td>Share in the ASF test</td><td>10 MCQs · 10 marks</td></tr><tr><td>Quizzes</td><td>1 quiz with every lecture + 1 weekly quiz of 10 MCQs + 1 subject mock test (50 MCQs)</td></tr></table></div><div class=\"card\" style=\"padding:1.25rem 1.3rem;\"><h4 style=\"margin:0 0 0.5rem;\">How to study this subject</h4><ol class=\"steps-num\"><li>Watch the lecture of the topic in the Video Lectures tab.</li><li>Read the topic handout in the Handouts tab and revise the key points.</li><li>Attempt the quiz of that lecture in the Quizzes tab.</li><li>Mark the topic complete.</li><li>At the end of the week, attempt the Weekly Quiz of this subject.</li></ol></div>";
      if (s.id === "asf" && scheduleData) html += asfOverviewExtra();
      html += "</div>";

      // Handouts tab — one handout per topic, in the same order as the lectures.
      // Handouts of a subject with no uploaded lecture video stay locked
      // until the lectures are uploaded; otherwise the sequential topic lock applies.
      var hasVideo = subjectHasVideo(s);
      html += '<div id="tab-handouts" class="' + (subjectTab === "handouts" ? "" : "hidden") + '">' + (hasVideo ? "" : '<div class="card" style="padding:0.9rem 1.1rem; margin-bottom:0.9rem; background:var(--amber-soft); border-color:var(--amber);"><b>&#128274; Handouts locked</b><p style="margin:0.3rem 0 0; color:var(--ink-2); font-size:0.92rem;">' + HANDOUT_LOCK_MSG + ' — is subject ki videos upload hote hi handouts khul jayenge.</p></div>') + '<div class="card">' + s.topics.map(function (t, i) {
        var unlocked = hasVideo && (isAdmin || isTopicOpen(s, i));
        return '<div class="handout-row"><span class="fi">PDF</span><div style="flex:1; min-width:200px;"><b>Handout ' + (i + 1) + " — " + esc(t.title) + "</b><span>" + s.name + (t.mcq_count > 0 ? " · " + t.mcq_count + " questions — question, answer & detail" : " · Topic notes · " + t.notes.length + " key points") + (t.topic_date ? " · " + dispDate(t.topic_date) : "") + (unlocked ? "" : " · &#128274; " + (!hasVideo ? HANDOUT_LOCK_MSG : topicLockText(s, i))) + '</span></div>' + (unlocked ? '<button class="btn small ghost" data-handout="' + i + '">View handout</button>' : '<button class="btn small" disabled>Locked</button>') + "</div>";
      }).join("") + completeHandoutRow(s) + '</div><p style="color:var(--muted); font-size:0.88rem;">Handouts open as a proper PDF-style document with the Rozgar Pakistan Update logo — view it here or download the PDF. Handouts follow the lectures: as new lectures are added, their handouts appear here in the same order. The Complete Handout at the end has all ' + s.topics.length + ' lectures of ' + s.name + ' in one document.</p></div>';

      // Quizzes tab — the Weekly Quiz stays locked until Topic 1 of this
      // subject is marked complete (admins bypass the lock).
      var wkLocked = !(session && session.role === "admin") && !progress[s.id + "-0"];
      html += '<div id="tab-quizzes" class="' + (subjectTab === "quizzes" ? "" : "hidden") + '"><div class="card" style="padding:1.1rem 1.25rem; margin-bottom:1rem;"><b>One quiz for every lecture. One attempt only.</b></div>' +
        (s.id === "asf" ? asfQuizRows(s) : s.topics.map(function (t, ti) {
          var unlocked = isTopicOpen(s, ti);
          return t.lectures.map(function (l, li) {
            var n = s.topics.slice(0, ti).reduce(function (a, x) { return a + x.lectures.length; }, 0) + li + 1;
            var att = attempts["lec:" + s.id + ":" + ti + ":" + li];
            var qn = t.mcq_count > 0 ? t.mcq_count : 5;
            return '<div class="card quiz-row"><div style="flex:1; min-width:200px;"><b>Lecture ' + n + " Quiz — " + esc(t.title) + "</b><span>Lecture: " + esc(l.title) + " · " + qn + " MCQs · " + qn + " marks" + (unlocked ? "" : " · &#128274; " + topicLockText(s, ti)) + "</span></div>" + (att ? '<span class="chip">Attempted ✓ · Score ' + att.score + "/" + att.total + '</span><button class="btn small" disabled>Attempted</button>' : (unlocked ? '<button class="btn small" data-lecquiz="' + ti + ":" + li + '" data-qfrom="quizzes">Start Quiz</button>' : '<button class="btn small" disabled>Locked</button>')) + "</div>";
          }).join("");
        }).join("")) +
        '<div class="card quiz-row" style="border-color:var(--gold);"><div style="flex:1; min-width:200px;"><b>' + s.name + ' — Weekly Quiz</b><span>All topics of this subject · 10 MCQs · 10 marks' + (wkLocked ? " · &#128274; Pehle Topic 1 complete karo — phir Weekly Quiz khulega" : "") + '</span></div>' + (wkLocked ? '<button class="btn small" disabled>Locked</button>' : '<button class="btn small gold" data-weekly="1">Start Weekly Quiz</button>') + '</div>' +
        '<div id="customQuizRows"></div><div id="subjectMockRows"></div></div>';

      // Lectures tab
      html += '<div id="tab-lectures" class="' + (subjectTab === "lectures" ? "" : "hidden") + '">';
      if (s.id === "asf") { html += asfLectureRows(s); }
      else s.topics.forEach(function (t, i) {
        var done = !!progress[s.id + "-" + i];
        var unlocked = isTopicOpen(s, i);
        html += '<div class="card topic' + (done ? " done" : "") + (unlocked ? "" : " locked") + '" data-topic="' + i + '">' +
          '<button class="topic-head" data-toggle="' + i + '"><span class="topic-num">' + (done ? "✓" : (unlocked ? (i + 1) : "🔒")) + "</span><b>Topic " + (i + 1) + ": " + esc(t.title) + '</b><span class="chip">' + t.lectures.length + ' lectures</span>' + (unlocked ? "" : '<span class="chip red">Locked</span>') + '<span class="chev">▾</span></button>' +
          '<div class="topic-body">';
        if (!unlocked) {
          html += '<p class="lock-note">&#128274; ' + topicLockText(s, i) + ' — phir ye topic khulega.</p>';
        } else {
        if (t.topic_date) html += '<p class="topic-date">Scheduled: ' + dispDate(t.topic_date) + "</p>";
        t.lectures.forEach(function (lec, li) {
          if (lec.youtube_id && s.id === "maths") {
            // Math lectures play on YouTube itself (user instruction 2027-01-01)
            html += '<div class="lecture"><button class="thumb" aria-label="Video lecture: ' + esc(lec.title) + '"><img src="assets/asf.jpg" alt="" /><span class="play"><span>&#9654;</span></span></button><div><b>Lecture ' + (li + 1) + ": " + esc(lec.title) + '</b><span>Video lecture · YouTube par chalegi · Rozgar Pakistan Update</span></div>' +
              '<a class="btn small gold" href="https://youtu.be/' + esc(lec.youtube_id) + '" target="_blank" rel="noopener">&#9654; Watch on YouTube</a>' +
              '<button class="btn small ghost" data-lecquiz="' + i + ":" + li + '" data-qfrom="lectures">Quiz</button></div>';
          } else if (lec.youtube_id) {
            html += '<div class="yt-box"><div class="yt-frame"><div class="yt-protected" data-yt-protected="' + esc(lec.youtube_id) + '" data-yt-title="' + esc(lec.title) + '"></div></div>' +
              '<div class="yt-meta"><b style="font-size:0.95rem;">Lecture ' + (li + 1) + ": " + esc(lec.title) + '</b><span>Duration ' + lec.duration + '</span><span>Video by Educate Pakistan with Muhammad Nasir</span><button class="btn small ghost" data-lecquiz="' + i + ":" + li + '" data-qfrom="lectures">Quiz</button></div></div>';
          } else if (lec.drive_link || lec.wistia_link) {
            // Dual-link lecture (Drive + Wistia) — plays inside the LMS
            // with automatic Wistia fallback when Drive is slow.
            html += '<div class="lecture" data-vid="' + i + ":" + li + '"><button class="thumb" aria-label="Video lecture: ' + esc(lec.title) + '"><img src="assets/asf.jpg" alt="" /><span class="play"><span>&#9654;</span></span></button><div><b>Lecture ' + (li + 1) + ": " + esc(lec.title) + "</b><span>Video lecture · " + lec.duration + " · Rozgar Pakistan Update</span></div>" +
              '<button class="btn small gold" data-vid-btn="' + i + ":" + li + '">▶ Watch Lecture</button>' +
              '<button class="btn small ghost" data-lecquiz="' + i + ":" + li + '" data-qfrom="lectures">Quiz</button></div>';
          } else {
            html += '<div class="lecture" data-lecture="' + esc(lec.title) + '"><button class="thumb" aria-label="Video lecture: ' + esc(lec.title) + '"><img src="assets/asf.jpg" alt="" /><span class="play"><span>&#9654;</span></span></button><div><b>Lecture ' + (li + 1) + ": " + esc(lec.title) + "</b><span>Video lecture · " + lec.duration + "</span></div>" +
              '<button class="btn small ghost" data-lecquiz="' + i + ":" + li + '" data-qfrom="lectures">Quiz</button></div>';
          }
        });
        html += '<details class="notes notes-collapse"><summary><span>Topic Notes — key points</span><span class="notes-count">' + t.notes.length + ' points</span><span class="notes-arrow" aria-hidden="true">▾</span></summary><ul>' + t.notes.map(function (n) { return noteHTML(n); }).join("") + "</ul></details>";
        html += '<div class="topic-actions">' + (done ? '<button class="btn small ghost" data-undone="' + i + '">Remove complete mark</button>' : (canMarkComplete(s, i) ? '<button class="btn small" data-done="' + i + '">Mark topic complete</button>' : '<span class="lock-note">Pehle is lecture ka quiz do — phir topic complete hoga.</span>')) + "</div>";
        }
        html += "</div></div>";
      });
      html += "</div>";

      destroyProtectedPlayers();
      content.innerHTML = html;
      content.querySelectorAll("[data-yt-protected]").forEach(function (el) {
        initProtectedYouTube(el, el.getAttribute("data-yt-protected"), el.getAttribute("data-yt-title"));
      });
      content.querySelectorAll("[data-tab]").forEach(function (tb) {
        tb.addEventListener("click", function () { subjectTab = tb.getAttribute("data-tab"); renderSubject(s.id); });
      });
      content.querySelectorAll("[data-handout]").forEach(function (hb) {
        hb.addEventListener("click", function () { openHandout(s, parseInt(hb.getAttribute("data-handout"), 10)); });
      });
      content.querySelectorAll("[data-lecquiz]").forEach(function (qb) {
        qb.addEventListener("click", function (e) {
          // The button sits inside the lecture row (which opens the video) —
          // stop the click from opening the video as well.
          e.stopPropagation();
          var p = qb.getAttribute("data-lecquiz").split(":");
          startLectureQuiz(s.id, parseInt(p[0], 10), parseInt(p[1], 10), qb.getAttribute("data-qfrom") || "quizzes");
        });
      });
      var wkBtn = content.querySelector("[data-weekly]");
      if (wkBtn) wkBtn.addEventListener("click", function () { startQuiz(s.id); });
      content.querySelectorAll("[data-asfquiz]").forEach(function (qb) {
        qb.addEventListener("click", function () { startAsfLectureQuiz(parseInt(qb.getAttribute("data-asfquiz"), 10), qb.getAttribute("data-qfrom") || "quizzes"); });
      });
      content.querySelectorAll("[data-asfmock]").forEach(function (mb) {
        mb.addEventListener("click", function () { startAsfMock(parseInt(mb.getAttribute("data-asfmock"), 10)); });
      });
      $("backCourses").addEventListener("click", function () { if (navStack.length) goBack(); else showView("subjects"); });
      content.querySelectorAll("[data-toggle]").forEach(function (btn) {
        btn.addEventListener("click", function () {
          var card = btn.closest(".topic");
          var wasOpen = card.classList.contains("open");
          content.querySelectorAll(".topic").forEach(function (c) { c.classList.remove("open"); });
          if (!wasOpen) card.classList.add("open");
        });
      });
      content.querySelectorAll("[data-lecture]").forEach(function (el) {
        el.addEventListener("click", function () { openVideo(el.getAttribute("data-lecture"), null); });
      });
      // Dual-link lectures (Drive + Wistia): the whole row opens the player.
      content.querySelectorAll("[data-vid]").forEach(function (el) {
        el.addEventListener("click", function (e) {
          // The Quiz button inside the row has its own handler (which stops
          // propagation) — a click on it must not open the video too.
          if (e.target.closest("[data-lecquiz]")) return;
          var p = el.getAttribute("data-vid").split(":");
          var lec = s.topics[+p[0]].lectures[+p[1]];
          openVideoDual(lec.title, lec);
        });
      });
      content.querySelectorAll("[data-embed]").forEach(function (el) {
        el.addEventListener("click", function () { openVideo(el.getAttribute("data-title"), el.getAttribute("data-embed")); });
      });
      content.querySelectorAll("[data-done]").forEach(function (btn) {
        btn.addEventListener("click", function () {
          var ti = btn.getAttribute("data-done");
          setProgress(s.id, ti, true, function () { toast("Topic marked complete. Well done!"); renderSubject(s.id); });
        });
      });
      content.querySelectorAll("[data-undone]").forEach(function (btn) {
        btn.addEventListener("click", function () {
          setProgress(s.id, btn.getAttribute("data-undone"), false, function () { renderSubject(s.id); });
        });
      });
      bindCompleteHandout();
      loadSubjectExtras(s);
      var first = content.querySelector(".topic");
      if (first) first.classList.add("open");
    }).catch(function (err) {
      content.innerHTML = backBarHTML() + '<div class="card empty"><p>Could not load this course: ' + esc(err.message) + "</p></div>";
      bindBackBar();
    });
  }

  function setProgress(subjectId, topicIdx, done, cb) {
    api("/api/progress", { method: "POST", body: { subject: subjectId, topic: +topicIdx, done: done } })
      .then(function () {
        if (done) progress[subjectId + "-" + topicIdx] = true;
        else delete progress[subjectId + "-" + topicIdx];
        if (cb) cb();
      })
      .catch(function (err) { toast(err.message); });
  }

  /* ---------- Protected YouTube player ----------
     YouTube lectures (ASF Act) play only inside the LMS:
     - YouTube's own controls are OFF (controls:0, fs:0, disablekb:1), so
       there is no title/channel/share/"Watch on YouTube" link to click,
       no fullscreen/PiP escape and no download button.
     - A transparent shield covers the whole frame; clicking it only
       toggles play/pause through the LMS controls.
     - Right-click is blocked on the player.
     - A moving watermark with the logged-in username (never an email)
       traces screen recordings back to the student.
     This is a deterrent + leak-tracing layer, not DRM: a screen
     recording cannot be stopped by any website. */
  var ytApiPromise = null;
  var protectedPlayers = [];
  function loadYouTubeApi() {
    if (window.YT && window.YT.Player) return Promise.resolve(window.YT);
    if (ytApiPromise) return ytApiPromise;
    ytApiPromise = new Promise(function (resolve, reject) {
      var prev = window.onYouTubeIframeAPIReady;
      window.onYouTubeIframeAPIReady = function () {
        if (prev) prev();
        resolve(window.YT);
      };
      var tag = document.createElement("script");
      tag.src = "https://www.youtube.com/iframe_api";
      tag.onerror = function () { ytApiPromise = null; reject(new Error("YouTube player could not load.")); };
      document.head.appendChild(tag);
      setTimeout(function () {
        if (!(window.YT && window.YT.Player)) { ytApiPromise = null; reject(new Error("YouTube player could not load.")); }
      }, 15000);
    });
    return ytApiPromise;
  }
  function watermarkIdentity() {
    // Username only — never show the admin's or anyone's email address.
    return (session && (session.username || session.name)) || "Rozgar Pakistan Update";
  }
  function destroyProtectedPlayers() {
    protectedPlayers.forEach(function (rec) {
      if (rec.timer) clearInterval(rec.timer);
      try { if (rec.player && rec.player.destroy) rec.player.destroy(); } catch (e) {}
    });
    protectedPlayers = [];
  }
  function initProtectedYouTube(container, videoId, title) {
    if (!container || !videoId) return;
    var identity = esc(watermarkIdentity());
    container.innerHTML =
      '<div class="yt-api"></div>' +
      '<div class="yt-watermark-big" aria-hidden="true">' + identity + '</div>' +
      '<div class="yt-watermark-pill" aria-hidden="true">' + identity + '</div>' +
      '<button type="button" class="yt-shield" aria-label="Play or pause ' + esc(title || "lecture") + '"></button>' +
      '<div class="yt-center-play" aria-hidden="true">&#9654;</div>' +
      '<div class="yt-controls">' +
        '<button type="button" class="yt-play" aria-label="Play or pause">&#9654;</button>' +
        '<input type="range" class="yt-seek" min="0" max="1000" value="0" aria-label="Seek" />' +
        '<span class="yt-time">0:00 / 0:00</span>' +
        '<button type="button" class="yt-mute" aria-label="Mute or unmute">&#128266;</button>' +
        '<input type="range" class="yt-volume" min="0" max="100" value="100" aria-label="Volume" />' +
      '</div>';
    container.addEventListener("contextmenu", function (e) { e.preventDefault(); });
    var rec = { player: null, timer: null, seeking: false, ready: false };
    protectedPlayers.push(rec);
    var shield = container.querySelector(".yt-shield");
    var centerPlay = container.querySelector(".yt-center-play");
    var playBtn = container.querySelector(".yt-play");
    var seek = container.querySelector(".yt-seek");
    var timeEl = container.querySelector(".yt-time");
    var muteBtn = container.querySelector(".yt-mute");
    var volume = container.querySelector(".yt-volume");
    function isPlaying() {
      return rec.ready && rec.player.getPlayerState && rec.player.getPlayerState() === 1;
    }
    function toggle() {
      if (!rec.ready) return;
      if (isPlaying()) rec.player.pauseVideo(); else rec.player.playVideo();
    }
    shield.addEventListener("click", toggle);
    playBtn.addEventListener("click", function (e) { e.stopPropagation(); toggle(); });
    muteBtn.addEventListener("click", function (e) {
      e.stopPropagation();
      if (!rec.ready) return;
      if (rec.player.isMuted()) { rec.player.unMute(); muteBtn.innerHTML = "&#128266;"; }
      else { rec.player.mute(); muteBtn.innerHTML = "&#128263;"; }
    });
    volume.addEventListener("input", function () {
      if (!rec.ready) return;
      rec.player.setVolume(+volume.value);
      if (+volume.value > 0 && rec.player.isMuted()) { rec.player.unMute(); muteBtn.innerHTML = "&#128266;"; }
    });
    seek.addEventListener("pointerdown", function () { rec.seeking = true; rec.wasPlaying = isPlaying(); });
    seek.addEventListener("input", function () {
      rec.seeking = true;
      if (rec.ready && rec.player.getDuration) {
        var d = rec.player.getDuration() || 0;
        timeEl.textContent = fmtTime(d * (+seek.value) / 1000) + " / " + fmtTime(d);
      }
    });
    seek.addEventListener("change", function () {
      if (rec.ready && rec.player.getDuration) {
        rec.player.seekTo((rec.player.getDuration() || 0) * (+seek.value) / 1000, true);
      }
      rec.seeking = false;
      if (rec.wasPlaying && rec.ready) rec.player.playVideo();
    });
    container.querySelector(".yt-controls").addEventListener("click", function (e) { e.stopPropagation(); });
    loadYouTubeApi().then(function (YT) {
      if (!document.body.contains(container)) return;
      rec.player = new YT.Player(container.querySelector(".yt-api"), {
        host: "https://www.youtube-nocookie.com",
        videoId: videoId,
        playerVars: {
          controls: 0, rel: 0, modestbranding: 1, playsinline: 1,
          fs: 0, disablekb: 1, iv_load_policy: 3, cc_load_policy: 0,
          enablejsapi: 1, origin: window.location.origin
        },
        events: {
          onReady: function (e) {
            rec.ready = true;
            var frame = e.target.getIframe && e.target.getIframe();
            if (frame) {
              frame.removeAttribute("allowfullscreen");
              frame.setAttribute("allow", "autoplay; encrypted-media");
              frame.setAttribute("title", title || "Lecture");
            }
            rec.timer = setInterval(function () {
              if (!rec.ready || rec.seeking || !rec.player.getDuration) return;
              var d = rec.player.getDuration() || 0;
              var t = rec.player.getCurrentTime ? rec.player.getCurrentTime() : 0;
              if (d > 0) seek.value = Math.round(t / d * 1000);
              timeEl.textContent = fmtTime(t) + " / " + fmtTime(d);
            }, 500);
          },
          onStateChange: function (e) {
            var playing = e.data === 1;
            playBtn.innerHTML = playing ? "&#10074;&#10074;" : "&#9654;";
            centerPlay.classList.toggle("hidden", playing);
          }
        }
      });
    }).catch(function () {
      centerPlay.innerHTML = "!";
      timeEl.textContent = "Video load nahi hui — internet check karke dobara kholein.";
    });
  }

  // Video player modal. Lectures that have a YouTube video play INLINE in
  // the LMS (embedded player). Lectures with no video URL yet show a clear
  // message instead of the old "Unlisted on YouTube" dialog.
  function openVideo(title, youtubeId) {
    // The title element lives in .modal-body, NOT inside .player: the old
    // markup had it inside .player, and player.innerHTML below destroyed it
    // on the first open — so every later lecture click threw a TypeError
    // and the modal never opened (Lecture 2/3 "flash blue and disappear").
    var titleEl = $("modalLectureTitle");
    if (titleEl) titleEl.textContent = title;
    var player = document.querySelector("#videoModal .player");
    var watchLink = $("modalWatchLink");
    var fsHide = $("modalFullscreen");
    if (fsHide) fsHide.classList.add("hidden");
    var note = $("modalLectureText");
    if (youtubeId) {
      destroyProtectedPlayers();
      player.innerHTML = '<div class="yt-protected"></div>';
      initProtectedYouTube(player.querySelector(".yt-protected"), youtubeId, title);
      note.textContent = "Playing inside the LMS.";
      watchLink.textContent = "";
      watchLink.href = "#";
      watchLink.onclick = null;
      watchLink.classList.add("hidden");
    } else {
      player.innerHTML = '<img src="assets/asf.jpg" alt="" /><div class="center"><div class="big-play">&#9654;</div><b>' + esc(title) + '</b></div>';
      note.textContent = "Is lecture ki video abhi LMS mein add nahi hui. Admin jald add karenge — tab tak handout aur notes se tayyari karein.";
      watchLink.onclick = null;
      watchLink.classList.add("hidden");
    }
    $("videoModal").classList.remove("hidden");
    document.body.classList.add("modal-open");
  }
  // Dual-link player (Dec 2026): English and Pak Study lectures have a
  // Drive link AND a Wistia link. Drive plays first; if the Drive iframe
  // has not loaded within 12 seconds, the player switches to Wistia
  // automatically. The "Watch on Wistia" link under the player switches
  // manually at any time. Playback stays inside the LMS.
  var videoWatchdog = null;
  function openVideoDual(title, lec) {
    destroyProtectedPlayers();
    var titleEl = $("modalLectureTitle");
    if (titleEl) titleEl.textContent = title;
    var player = document.querySelector("#videoModal .player");
    var watchLink = $("modalWatchLink");
    var note = $("modalLectureText");
    // No lecture download (2026-12-17): lectures play only inside the
    // LMS. A top cover blocks Drive/Wistia pop-out/share controls and a
    // moving username watermark traces screen recordings.
    function protectedOverlay() {
      var identity = esc(watermarkIdentity());
      return '<div class="lec-top-cover" aria-hidden="true"><img src="assets/logo.png" alt="" /><span>Rozgar Pakistan Update</span></div>' +
        '<div class="yt-watermark-pill lec-watermark-pill" aria-hidden="true">' + identity + '</div>';
    }
    if (videoWatchdog) { clearTimeout(videoWatchdog); videoWatchdog = null; }
    function playWistia(reason) {
      if (!lec.wistia_link) return false;
      player.innerHTML = '<iframe src="' + esc(lec.wistia_link) + '?autoplay=1" title="' + esc(title) + '" allow="autoplay; encrypted-media; fullscreen" allowfullscreen style="position:absolute;inset:0;width:100%;height:100%;border:0;"></iframe>' + protectedOverlay();
      note.textContent = (reason === "auto" ? "Drive link slow tha — Wistia se chal raha hai. " : "Wistia se chal raha hai. ") + "Speed aur seek ke liye video par tap karein, neeche options aayenge.";
      watchLink.onclick = null;
      watchLink.classList.add("hidden");
      return true;
    }
    function playDrive() {
      player.innerHTML = '<iframe src="' + esc(lec.drive_link) + '" title="' + esc(title) + '" allow="autoplay; encrypted-media; fullscreen" allowfullscreen style="position:absolute;inset:0;width:100%;height:100%;border:0;"></iframe>' + protectedOverlay();
      note.textContent = "Playing inside the LMS (Google Drive). Speed, forward aur seek ke liye video par tap karein, neeche options aayenge.";
      if (lec.wistia_link) {
        watchLink.textContent = "Having trouble? Watch on Wistia";
        watchLink.href = "#";
        watchLink.classList.remove("hidden");
        watchLink.onclick = function (e) {
          e.preventDefault();
          if (videoWatchdog) { clearTimeout(videoWatchdog); videoWatchdog = null; }
          playWistia("manual");
        };
      } else {
        watchLink.onclick = null;
        watchLink.classList.add("hidden");
      }
      videoWatchdog = setTimeout(function () {
        // Drive iframe never fired load in 12s — fall back to Wistia.
        if (!$("videoModal").classList.contains("hidden")) playWistia("auto");
      }, 12000);
      var frame = player.querySelector("iframe");
      if (frame) frame.addEventListener("load", function () {
        if (videoWatchdog) { clearTimeout(videoWatchdog); videoWatchdog = null; }
      });
    }
    var fsBtn = $("modalFullscreen");
    if (fsBtn) {
      fsBtn.classList.remove("hidden");
      fsBtn.onclick = function () {
        var el = document.querySelector("#videoModal .player");
        if (el && el.requestFullscreen) el.requestFullscreen();
        else if (el && el.webkitRequestFullscreen) el.webkitRequestFullscreen();
      };
    }
    if (lec.drive_link) playDrive();
    else if (lec.wistia_link) playWistia("manual");
    else openVideo(title, null);
    $("videoModal").classList.remove("hidden");
    document.body.classList.add("modal-open");
  }
  function closeVideo() {
    // Clear the player so an embedded video stops playing.
    destroyProtectedPlayers();
    if (videoWatchdog) { clearTimeout(videoWatchdog); videoWatchdog = null; }
    var wl = $("modalWatchLink");
    if (wl) wl.onclick = null;
    var fsb = $("modalFullscreen");
    if (fsb) { fsb.onclick = null; fsb.classList.add("hidden"); }
    var player = document.querySelector("#videoModal .player");
    if (player) player.innerHTML = "";
    $("videoModal").classList.add("hidden");
    document.body.classList.remove("modal-open");
  }
  document.querySelector("#videoModal .player").addEventListener("contextmenu", function (e) { e.preventDefault(); });
  $("modalClose").addEventListener("click", closeVideo);
  $("videoModal").addEventListener("click", function (e) {
    if (e.target === $("videoModal")) closeVideo();
  });

  /* ---------- ASF Act special rows ---------- */
  // "2026-12-07" -> "Mon 7 Dec"; old display strings pass through.
  function shortDate(d) {
    if (!d) return "";
    var iso = String(d).split("T")[0];
    if (/^\d{4}-\d{2}-\d{2}$/.test(iso)) {
      var p = iso.split("-");
      var days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
      var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
      var wd = days[new Date(+p[0], +p[1] - 1, +p[2]).getDay()];
      return wd + " " + (+p[2]) + " " + months[+p[1] - 1];
    }
    var p2 = String(d).replace(",", "").split(" ");
    return p2[0] ? p2[0].slice(0, 3) + " " + (p2[1] || "") + " " + (p2[2] || "").slice(0, 3) : "";
  }
  // Display a topic date: ISO dates as "7 Dec 2026", old display strings as-is.
  function dispDate(d) {
    if (!d) return "";
    var iso = String(d).split("T")[0];
    return /^\d{4}-\d{2}-\d{2}$/.test(iso) ? fmtDate(iso) : d;
  }
  // "Monday, 7 December 2026" -> "2026-12-07" (null when unparsable).
  // Used to split the day-plan rows by subject date range.
  function planDayISO(dayStr) {
    var d = new Date(dayStr);
    if (isNaN(d)) return null;
    return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0");
  }
  // Month/day of a schedule day string ("Mon 7 Dec" / "7 Dec" -> "12-07").
  // Schedule days carry no year, and new Date() would guess the current
  // year — wrong for January days of a week that spans New Year
  // (e.g. "Fri 1 Jan" of the Pak Study week is 2027, not 2026).
  var MONTHS_SHORT = { Jan: 1, Feb: 2, Mar: 3, Apr: 4, May: 5, Jun: 6, Jul: 7, Aug: 8, Sep: 9, Oct: 10, Nov: 11, Dec: 12 };
  function dayMD(dayStr) {
    var m = String(dayStr || "").match(/(\d{1,2})\s+([A-Za-z]+)/);
    if (!m) return null;
    var mon = MONTHS_SHORT[m[2].slice(0, 3)];
    if (!mon) return null;
    return String(mon).padStart(2, "0") + "-" + String(+m[1]).padStart(2, "0");
  }
  // A topic's open date as MM-DD ("2026-12-07..." -> "12-07").
  function topicMD(s, i) {
    var d = topicDateISO(s, i);
    return d ? d.slice(5) : null;
  }
  // Is MM-DD inside the [fromMD, toMD] range? Ranges that cross New Year
  // (12-28 .. 01-04) match either side of the year boundary.
  function mdInRange(md, fromMD, toMD) {
    if (!md || !fromMD || !toMD) return false;
    if (fromMD <= toMD) return md >= fromMD && md <= toMD;
    return md >= fromMD || md <= toMD;
  }
  function asfLectureRows(s) {
    var html = '<p style="color:var(--muted); margin:0 0 1rem; max-width:72ch;">Three lectures a day, 26 – 29 December 2026. Click any lecture to watch the video right here inside the LMS. Every lecture also has its own handout and quiz: use the Handout and Lecture Quiz buttons under the lecture, or open the Handouts and Quizzes tabs above. Topics open one by one — complete a topic to unlock the next one.</p>';
    s.topics.forEach(function (t, i) {
      var lec = t.lectures[0];
      var done = !!progress[s.id + "-" + i];
      var unlocked = isTopicOpen(s, i);
      html += '<div class="card lec-row' + (unlocked ? "" : " locked") + '">' +
        '<button class="lec-open" ' + (unlocked ? 'data-embed="' + lec.youtube_id + '" data-title="' + esc(t.title) + '" aria-label="Watch ' + esc(t.title) + ' inside the LMS"' : "disabled") + '>' +
        '<span class="lec-date">' + shortDate(t.topic_date) + "</span>" +
        '<span class="lec-main"><b>' + esc(t.title) + "</b><span>" + esc(lec.title) + " · Duration " + lec.duration + " · Educate Pakistan with Muhammad Nasir</span></span>" +
        '<span class="chip gold">' + (t.mcq_count > 0 ? "Video + handout + quiz" : "Full revision video") + "</span>" +
        (done ? '<span class="chip">Complete ✓</span>' : "") +
        (unlocked ? '<span class="btn gold">▶ Watch Lecture</span>' : '<span class="chip red">&#128274; Locked</span>') +
        "</button>" +
        '<div class="lec-actions">' +
        (unlocked ? '<button class="btn small ghost" data-handout="' + i + '">Handout</button>' : '<span class="lock-note">&#128274; ' + topicLockText(s, i) + '</span>') +
        (unlocked && t.mcq_count > 0 ? (attempts["asflec:" + i] ? '<span class="chip">Quiz attempted ✓ · ' + attempts["asflec:" + i].score + "/" + attempts["asflec:" + i].total + '</span>' : '<button class="btn small ghost" data-asfquiz="' + i + '" data-qfrom="lectures">Lecture Quiz</button>') : "") +
        (unlocked ? (done ? '<button class="btn small ghost" data-undone="' + i + '">Remove complete mark</button>' : (canMarkComplete(s, i) ? '<button class="btn small" data-done="' + i + '">Mark topic complete</button>' : '<span class="lock-note">Pehle is lecture ka quiz do — phir topic complete hoga.</span>')) : "") +
        "</div></div>";
    });
    return html;
  }
  function asfOverviewExtra() {
    // The day plan covers all three subjects — show only the ASF Act
    // range (26 – 30 December 2026) on this card.
    var rows = (scheduleData.asf_plan || []).filter(function (r) {
      return mdInRange(dayMD(r.day), "12-26", "12-30");
    }).map(function (r) {
      return "<tr><td>" + esc(r.day) + "</td><td><b>" + esc(r.title) + '</b></td><td style="text-align:right;"><span class="chip gold">' + esc(r.detail) + "</span></td></tr>";
    }).join("");
    return '<div class="card" style="padding:1.25rem 1.3rem; margin-top:1rem;"><h4 style="margin:0 0 0.5rem;">Study Plan — ASF Act (26 – 30 December 2026)</h4>' +
      '<p style="margin:0 0 0.9rem; color:var(--ink-2);">ASF Act starts after English and Pak Study. Watch three lectures a day (26–28 December), then the full 100-MCQs video on 29 December. Mock Test 1 opens on 28 December (Lectures 1–6), and Mock Test 2 on 30 December (the full ASF Act).</p>' +
      '<div class="table-wrap"><table class="sched-table">' + rows + "</table></div></div>";
  }
  function asfQuizRows(s) {
    var html = "";
    s.topics.forEach(function (t, ti) {
      if (!t.mcq_count) return;
      var att = attempts["asflec:" + ti];
      var unlocked = isTopicOpen(s, ti);
      html += '<div class="card quiz-row"><div style="flex:1; min-width:200px;"><b>Lecture ' + (ti + 1) + " Quiz — " + esc(t.title) + "</b><span>From this lecture's video · " + t.mcq_count + " MCQs · " + t.mcq_count + " marks" + (t.topic_date ? " · " + dispDate(t.topic_date) : "") + (unlocked ? "" : " · &#128274; " + topicLockText(s, ti)) + "</span></div>" +
        (att ? '<span class="chip">Attempted ✓ · Score ' + att.score + "/" + att.total + '</span><button class="btn small" disabled>Attempted</button>' : (unlocked ? '<button class="btn small" data-asfquiz="' + ti + '" data-qfrom="quizzes">Start Quiz</button>' : '<button class="btn small" disabled>Locked</button>')) + "</div>";
    });
    // ASF mock tests stay locked behind lecture completion — Mock 1 needs
    // Lectures 1–6 marked complete, Mock 2 needs Lectures 1–9. The first
    // still-missing lecture is named in the lock message. Admins bypass.
    function asfMockLocked(n) {
      if (session && session.role === "admin") return null;
      var last = n === 1 ? 5 : 8;
      for (var i = 0; i <= last; i++) if (!progress["asf-" + i]) return i;
      return null;
    }
    var m1 = asfMockLocked(1), m2 = asfMockLocked(2);
    html += '<div class="card quiz-row" style="border-color:var(--gold);"><div style="flex:1; min-width:200px;"><b>ASF Act — Mock Test 1</b><span>Opens 28 Dec 2026 · Lectures 1–6 · 50 MCQs · 50 marks' + (m1 !== null ? " · &#128274; Pehle Lecture " + (m1 + 1) + " complete karo" : "") + '</span></div>' + (m1 !== null ? '<button class="btn small" disabled>Locked</button>' : '<button class="btn small gold" data-asfmock="1">Start Mock Test 1</button>') + '</div>';
    html += '<div class="card quiz-row" style="border-color:var(--gold);"><div style="flex:1; min-width:200px;"><b>ASF Act — Mock Test 2</b><span>Opens 30 Dec 2026 · Full ASF Act · 50 MCQs · 50 marks' + (m2 !== null ? " · &#128274; Pehle Lecture " + (m2 + 1) + " complete karo" : "") + '</span></div>' + (m2 !== null ? '<button class="btn small" disabled>Locked</button>' : '<button class="btn small gold" data-asfmock="2">Start Mock Test 2</button>') + '</div>';
    return html;
  }
  function completeHandoutRow(s) {
    if (s.id === "asf") {
      return '<div class="handout-row"><span class="fi">PDF</span><div style="flex:1; min-width:200px;"><b>Complete Handout — ASF Act (Q1–Q99)</b><span>All 9 lectures in one document · Video: Educate Pakistan with Muhammad Nasir</span></div><button class="btn small gold" data-completehandout="asf">View handout</button></div>';
    }
    var total = s.topics.reduce(function (n, t) { return n + (t.mcq_count || 0); }, 0);
    return '<div class="handout-row"><span class="fi">PDF</span><div style="flex:1; min-width:200px;"><b>Complete Handout — ' + esc(s.name) + " (All " + s.topics.length + ' Lectures)</b><span>All ' + s.topics.length + " lectures in one document" + (total ? " · " + total + " MCQs" : "") + '</span></div><button class="btn small gold" data-completehandout="' + s.id + '">View handout</button></div>';
  }
  function bindCompleteHandout() {
    document.querySelectorAll("[data-completehandout]").forEach(function (b) {
      b.addEventListener("click", function () { openCompleteHandout(b.getAttribute("data-completehandout")); });
    });
  }

  // Where a quiz returns to: the tab it was started from — a quiz opened
  // from the Video Lectures tab returns to the lectures tab; one opened
  // from the Quizzes list returns to the quizzes list.
  function quizReturnFor(subjectId, fromTab) {
    var tab = fromTab === "lectures" ? "lectures" : "quizzes";
    return { view: "subject", arg: subjectId, tab: tab, label: tab === "lectures" ? "Back to Lectures" : "Back to Quizzes" };
  }

  // Per-subject mock tests visible to this student (cached; refresh after a
  // mock is submitted so the attempts count is current).
  var subjectMocksCache = null;
  // Deterministic mock order (same rule as the API): open date first, then
  // subject order, then title — so the list never shuffles after an admin
  // date change.
  function sortSubjectMocks(list) {
    var order = {};
    SUBJECT_ORDER.forEach(function (id, i) { order[id] = i; });
    return (list || []).slice().sort(function (a, b) {
      var da = a.open_date ? String(a.open_date).split("T")[0] : "";
      var db = b.open_date ? String(b.open_date).split("T")[0] : "";
      if (da !== db) return !da ? 1 : (!db ? -1 : (da < db ? -1 : 1));
      var oa = order[a.subject_id] == null ? 99 : order[a.subject_id];
      var ob = order[b.subject_id] == null ? 99 : order[b.subject_id];
      if (oa !== ob) return oa - ob;
      return String(a.title || "").localeCompare(String(b.title || ""));
    });
  }
  function ensureSubjectMocks(refresh) {
    if (subjectMocksCache && !refresh) return Promise.resolve(subjectMocksCache);
    return apiOrNull("/api/subject-mocks").then(function (list) {
      subjectMocksCache = sortSubjectMocks(list);
      return subjectMocksCache;
    });
  }

  // Admin-created quizzes + per-subject mock tests, shown inside the
  // subject's Quizzes tab (loaded after the tab renders).
  function loadSubjectExtras(s) {
    var cqBox = $("customQuizRows"), smBox = $("subjectMockRows");
    if (!cqBox && !smBox) return;
    if (cqBox) {
      apiOrNull("/api/quizzes/custom-list?subject=" + s.id).then(function (list) {
        if (!$("customQuizRows")) return;
        var rows = (list || []).map(function (q) {
          var att = q.attempted;
          return '<div class="card quiz-row" style="border-color:var(--green-700);"><div style="flex:1; min-width:200px;"><b>' + esc(q.title) + '</b><span>Admin quiz · ' + q.question_count + ' MCQs · ' + q.question_count + ' marks</span></div>' + (att ? '<span class="chip">Attempted ✓ · Score ' + att.score + "/" + att.total + '</span><button class="btn small" disabled>Attempted</button>' : '<button class="btn small" data-customquiz="' + q.id + '">Start Quiz</button>') + "</div>";
        }).join("");
        $("customQuizRows").innerHTML = rows;
        $("customQuizRows").querySelectorAll("[data-customquiz]").forEach(function (b) {
          b.addEventListener("click", function () { startCustomQuiz(s.id, b.getAttribute("data-customquiz")); });
        });
      });
    }
    if (smBox) {
      ensureSubjectMocks().then(function (list) {
        if (!$("subjectMockRows")) return;
        // The two ASF system mocks have their own cards (asfQuizRows) —
        // skip them here so they are not listed twice.
        var mine = (list || []).filter(function (m) {
          return m.subject_id === s.id && m.title !== "ASF Act — Mock Test 1" && m.title !== "ASF Act — Mock Test 2 (Full)";
        });
        var rows = mine.map(function (m) {
          var state = m.attempts_used >= m.max_attempts
            ? '<span class="chip">Attempted ✓ · ' + m.attempts_used + "/" + m.max_attempts + ' attempts used</span><button class="btn small" disabled>Done</button>'
            : (!m.is_open
              ? '<span class="chip">Opens ' + fmtDate(m.open_date) + '</span><button class="btn small" disabled>Closed</button>'
              : '<button class="btn small gold" data-submock="' + m.id + '">Start Mock Test</button>');
          var usedLine = m.attempts_used >= m.max_attempts
            ? "All " + m.max_attempts + " attempt" + (m.max_attempts > 1 ? "s" : "") + " used"
            : (m.attempts_used ? m.attempts_used + " of " + m.max_attempts + " attempts used" : "Not attempted yet");
          return '<div class="card quiz-row" style="border-color:var(--gold);"><div style="flex:1; min-width:200px;"><b>' + esc(m.title) + '</b><span>' + m.question_count + ' MCQs · Attempts allowed: ' + m.max_attempts + '</span><span> · ' + (m.open_date ? "Opens " + fmtDate(m.open_date) : "Open now") + " · " + usedLine + "</span></div>" + state + "</div>";
        }).join("");
        $("subjectMockRows").innerHTML = rows ? '<div class="section-title" style="margin-top:1rem;"><h3>Subject Mock Tests</h3></div>' + rows : "";
        $("subjectMockRows").querySelectorAll("[data-submock]").forEach(function (b) {
          b.addEventListener("click", function () { startSubjectMock(b.getAttribute("data-submock")); });
        });
      });
    }
  }

  /* ==================== LECTURE SCHEDULE ==================== */
  function renderSchedule() {
    if (!scheduleData) {
      $("content").innerHTML = backBarHTML() + '<div class="card" style="padding:1.2rem;">' + skeletonHTML(4) + "</div>";
      bindBackBar();
      ensureSchedule().then(function () { if (currentView === "schedule") renderSchedule(); });
      return;
    }
    // Week rows match days to topics, so the subject details must be
    // loaded BEFORE the cards render — otherwise every day falls back to
    // a "Revision day" row (showing the plan's lecture title) and the
    // subtitle counts "0 lectures this week + 6 revision days".
    var missingDetail = (scheduleData.weeks || []).filter(function (w) { return !subjectCache[w.subject_id]; });
    if (missingDetail.length && !scheduleDetailFailed) {
      $("content").innerHTML = backBarHTML() + '<div class="card" style="padding:1.2rem;">' + skeletonHTML(4) + "</div>";
      bindBackBar();
      Promise.all(missingDetail.map(function (w) { return loadSubjectDetail(w.subject_id); })).then(function () {
        if (currentView === "schedule") renderSchedule();
      }).catch(function () {
        // If the details fail to load, render with what we have instead
        // of spinning on the skeleton forever.
        scheduleDetailFailed = true;
        if (currentView === "schedule") renderSchedule();
      });
      return;
    }
    var html = backBarHTML() + '<div class="card" style="display:flex; align-items:center; gap:1.1rem; flex-wrap:wrap; padding:1.15rem 1.3rem; margin-bottom:1.1rem; background:linear-gradient(120deg, var(--green-50), var(--surface) 60%);">' +
      '<img src="assets/logo.png" alt="Rozgar Pakistan Update logo" width="64" height="64" style="border-radius:50%;" />' +
      '<div style="flex:1; min-width:230px;"><h3 style="margin:0 0 0.2rem; font-size:1.3rem;">Lecture Schedule</h3><p style="margin:0; color:var(--muted); max-width:66ch;">English first (7–13 December, mock on 13th), then Pak Study (14–21 December including the World Map lecture, mock on 22nd), two days off, English + Pak Study combined mock on 25 December, then ASF Act (26–29 December, three lectures a day).</p></div>' +
      '<span class="chip gold">Starts Monday, 7 December 2026</span></div>' +
      '<div style="display:flex; gap:0.5rem; flex-wrap:wrap; margin-bottom:1.1rem;"><span class="chip gold">English 7–13 Dec</span><span class="chip">Pak Study 14–22 Dec</span><span class="chip gold">Combined mock 25 Dec</span><span class="chip">ASF Act 26–30 Dec</span></div>';
    // The day plan covers all three subjects — one card per subject,
    // split by date range.
    function planCard(chip, title, sub, from, to) {
      var rows = (scheduleData.asf_plan || []).filter(function (r) {
        return mdInRange(dayMD(r.day), from.slice(5), to.slice(5));
      }).map(function (r) {
        return "<tr><td>" + esc(r.day) + "</td><td><b>" + esc(r.title) + '</b></td><td style="text-align:right;"><span class="chip gold">' + esc(r.detail) + "</span></td></tr>";
      }).join("");
      if (!rows) return "";
      return '<div class="card" style="margin-bottom:1rem; overflow:hidden;"><div class="week-head dark"><span class="chip gold">' + chip + '</span><div style="flex:1;"><h4>' + title + "</h4><p>" + sub + '</p></div></div><div class="table-wrap"><table class="sched-table">' + rows + "</table></div></div>";
    }
    html += planCard("Part 1", "English — 7 – 13 December 2026", "6 lectures + mock test on 13 December · Videos: Rozgar Pakistan Update", "2026-12-07", "2026-12-13");
    html += planCard("Part 2", "Pak Study — 14 – 25 December 2026", "7 lectures + World Map lecture · mock 22 December · 23–24 Dec off · English + Pak Study combined mock 25 December", "2026-12-14", "2026-12-25");
    html += planCard("Part 3", "ASF Act — 26 – 30 December 2026", "3 lectures a day (26–28 Dec) + 100 MCQs full video 29 Dec + Mock Test 2 on 30 Dec · Videos: Educate Pakistan with Muhammad Nasir", "2026-12-26", "2026-12-30");
    html += '<div class="card" style="padding:1.1rem 1.25rem;"><b>After all subjects:</b> <span style="color:var(--muted);">Full revision of all subjects and full mock tests (50 MCQs, 30 minutes) until the ASF test.</span></div>';
    $("content").innerHTML = html;
    bindBackBar();
    // Load full topic lists for the week rows if not cached yet.
    (scheduleData.weeks || []).forEach(function (w) {
      if (!subjectCache[w.subject_id]) {
        loadSubjectDetail(w.subject_id).then(function () {
          if (currentView === "schedule") renderSchedule();
        });
      }
    });
  }

  /* ==================== ASSIGNMENTS & TASKS ==================== */
  function renderAssignments() {
    var content = $("content");
    content.innerHTML = backBarHTML() + '<div class="card empty"><p>Loading assignments…</p></div>';
    bindBackBar();
    apiOrNull("/api/assignments").then(function (list) {
      list = list || [];
      if (!list.length) {
        content.innerHTML = backBarHTML() + '<div class="section-title"><h3>Assignments &amp; Tasks</h3></div>' +
          '<div class="card empty"><h3 style="margin:0 0 0.4rem; color:var(--ink);">No assignments yet</h3><p style="margin:0;">Assignments and tasks given by the admin will appear here.</p></div>';
        bindBackBar();
        return;
      }
      content.innerHTML = backBarHTML() + '<div class="section-title"><h3>Assignments &amp; Tasks</h3><span class="chip">' + list.length + " assignment" + (list.length > 1 ? "s" : "") + "</span></div>" +
        list.map(function (a) {
          // Build the meta line from already-escaped parts joined by real
          // <br> tags. (The old code ran esc() over the whole string, so the
          // <br> tags showed up as literal text and values were double-escaped.)
          var subj = getSubject(a.subject_id);
          var meta = [];
          if (a.type) meta.push(esc(a.type));
          meta.push(esc(subj ? subj.name : (a.subject_id || "General")));
          if (a.created_at) meta.push(new Date(a.created_at).toLocaleDateString());
          var lines = [];
          if (a.start_date) lines.push("Start: " + fmtDate(a.start_date));
          if (a.due_date) lines.push("Due: " + fmtDate(a.due_date));
          if (a.detail) lines.push(linkify(esc(a.detail)));
          if (a.file_url) {
            lines.push(a.file_url.indexOf("data:") === 0
              ? "File: uploaded file"
              : 'File: <a href="' + esc(a.file_url) + '" target="_blank" rel="noopener">' + esc(a.file_url) + "</a>");
          }
          return '<div class="card quiz-row"><span class="fi" style="width:40px; height:40px; border-radius:9px; background:var(--green-50); color:var(--green-text); display:flex; align-items:center; justify-content:center; font-weight:800; font-size:0.68rem; flex:none;">TASK</span><div style="flex:1; min-width:200px;"><b>' + esc(a.title) + "</b><span>" + meta.join(" · ") + (lines.length ? "<br>" + lines.join("<br>") : "") + "</span></div>" + (a.file_url ? '<a class="btn small gold" href="' + esc(a.file_url) + '" target="_blank" rel="noopener">Open</a>' : "") + "</div>";
        }).join("");
      bindBackBar();
    });
  }

  /* ==================== HANDOUTS / DOWNLOADS ==================== */
  function renderHandouts() {
    var content = $("content");
    var subs = orderedSubjects(subjects);
    var html = backBarHTML() + '<div class="section-title"><h3>Handouts / Downloads</h3></div>';
    html += '<div class="subj-boxes">' + subs.map(function (s) {
      return '<button class="card subj-box" data-hsubj="' + s.id + '"><span class="ic" style="background:' + s.soft + "; color:" + s.color + ';">' + (ICONS[s.icon] || ICONS.book) + "</span><span><b>" + s.name + "</b><span class=\"sub\">" + (s.topic_count || 0) + " handouts</span></span></button>";
    }).join("") + "</div>";
    html += '<p style="color:var(--muted); font-size:0.9rem; margin:0 0 1rem;">Handouts follow the lectures — one handout per topic, in the same order. Tap a subject, then a handout to view it or download the PDF.</p>';
    html += '<div id="handoutList"></div>';
    content.innerHTML = html;
    bindBackBar();
    var listBox = $("handoutList");
    function showSubjectHandouts(sid) {
      listBox.innerHTML = '<div class="card" style="padding:1.2rem;">' + skeletonHTML(3) + "</div>";
      loadSubjectDetail(sid).then(function (s) {
        // Topic handouts render immediately from the cached subject detail
        // (no full content is fetched for the list — content loads only
        // when a handout is opened). Admin-uploaded handouts are slotted
        // in under their own topic when they arrive. A subject with no
        // uploaded lecture video keeps its handouts locked.
        var hasVideo = subjectHasVideo(s);
        var isAdmin = session && session.role === "admin";
        var rows = s.topics.map(function (t, i) {
          // The admin previews any single handout at any time; students
          // stay locked until the topic opens.
          var unlocked = hasVideo && (isAdmin || isTopicOpen(s, i));
          return '<div class="handout-row"><span class="fi">PDF</span><div style="flex:1; min-width:200px;"><b>Handout ' + (i + 1) + " — " + esc(t.title) + "</b><span>" + s.name + " · Topic " + (i + 1) + " of " + s.topics.length + (t.mcq_count > 0 ? " · " + t.mcq_count + " questions — question, answer & detail" : " · Topic notes · " + t.notes.length + " key points") + (t.topic_date ? " · " + dispDate(t.topic_date) : "") + (unlocked ? "" : " · &#128274; " + (!hasVideo ? HANDOUT_LOCK_MSG : topicLockText(s, i))) + '</span></div>' + (unlocked ? '<button class="btn small ghost" data-handout="' + i + '">View handout</button>' : '<button class="btn small" disabled>Locked</button>') + "</div>";
        });
        listBox.innerHTML = (hasVideo ? "" : '<div class="card" style="padding:0.9rem 1.1rem; margin-bottom:0.9rem; background:var(--amber-soft); border-color:var(--amber);"><b>&#128274; Handouts locked</b><p style="margin:0.3rem 0 0; color:var(--ink-2); font-size:0.92rem;">' + HANDOUT_LOCK_MSG + ' — is subject ki videos upload hote hi handouts khul jayenge.</p></div>') + '<div class="card">' + rows.join("") + "</div>";
        bindHandoutRows();
        apiOrNull("/api/handouts?subject=" + sid).then(function (up) {
          var allRows = rows.slice();
          var withTopic = (up || []).filter(function (h) { return h.topic_idx != null; }).sort(function (a, b) { return a.topic_idx - b.topic_idx; });
          withTopic.forEach(function (h) {
            var row = '<div class="handout-row"><span class="fi">PDF</span><div style="flex:1; min-width:200px;"><b>' + esc(h.title) + '</b><span>Added by admin · Handout ' + (h.topic_idx + 1) + (hasVideo ? "" : " · &#128274; " + HANDOUT_LOCK_MSG) + "</span></div>" + (hasVideo ? (h.file_url ? '<a class="btn small gold" href="' + esc(h.file_url) + '" target="_blank" rel="noopener">Open</a>' : '<span class="chip">New</span>') : '<button class="btn small" disabled>Locked</button>') + "</div>";
            allRows.splice(Math.min(h.topic_idx + 1, allRows.length), 0, row);
          });
          var extra = (up || []).filter(function (h) { return h.topic_idx == null; }).map(function (h) {
            return '<div class="handout-row"><span class="fi">PDF</span><div style="flex:1; min-width:200px;"><b>' + esc(h.title) + '</b><span>Added by admin' + (hasVideo ? "" : " · &#128274; " + HANDOUT_LOCK_MSG) + "</span></div>" + (hasVideo ? (h.file_url ? '<a class="btn small gold" href="' + esc(h.file_url) + '" target="_blank" rel="noopener">Open</a>' : '<span class="chip">New</span>') : '<button class="btn small" disabled>Locked</button>') + "</div>";
          }).join("");
          listBox.innerHTML = (hasVideo ? "" : '<div class="card" style="padding:0.9rem 1.1rem; margin-bottom:0.9rem; background:var(--amber-soft); border-color:var(--amber);"><b>&#128274; Handouts locked</b><p style="margin:0.3rem 0 0; color:var(--ink-2); font-size:0.92rem;">' + HANDOUT_LOCK_MSG + ' — is subject ki videos upload hote hi handouts khul jayenge.</p></div>') + '<div class="card">' + allRows.join("") + extra + "</div>";
          bindHandoutRows();
        });
        function bindHandoutRows() {
          listBox.querySelectorAll("[data-handout]").forEach(function (hb) {
            hb.addEventListener("click", function () { openHandout(s, parseInt(hb.getAttribute("data-handout"), 10)); });
          });
        }
      });
    }
    content.querySelectorAll("[data-hsubj]").forEach(function (b) {
      b.addEventListener("click", function () {
        content.querySelectorAll("[data-hsubj]").forEach(function (x) { x.classList.remove("active"); });
        b.classList.add("active");
        showSubjectHandouts(b.getAttribute("data-hsubj"));
      });
    });
    if (subs.length) {
      var firstBox = content.querySelector("[data-hsubj='" + subs[0].id + "']");
      if (firstBox) firstBox.classList.add("active");
      showSubjectHandouts(subs[0].id);
    }
  }

  /* ==================== HANDOUT VIEWER + PDF ==================== */
  var currentHandout = null;
  function closeHandout() {
    $("handoutModal").classList.add("hidden");
    document.body.classList.remove("modal-open");
  }
  $("handoutClose").addEventListener("click", closeHandout);
  $("handoutModal").addEventListener("click", function (e) { if (e.target === $("handoutModal")) closeHandout(); });
  $("handoutPdfBtn").addEventListener("click", function () {
    if (!currentHandout) return;
    if (currentHandout.complete) downloadCompleteHandoutPdf(currentHandout.subject);
    else downloadHandoutPdf(currentHandout.subject, currentHandout.idx);
  });

  function boldLead(text) {
    var plain = String(text).replace(/<[^>]+>/g, "");
    var cut = -1;
    var dash = plain.indexOf(" — ");
    var colon = plain.indexOf(": ");
    if (dash > 0 && dash < 46) cut = dash;
    else if (colon > 0 && colon < 46) cut = colon + 1;
    if (cut > 0) return "<b>" + esc(plain.slice(0, cut)) + "</b>" + esc(plain.slice(cut));
    var words = plain.split(" ");
    if (words.length > 4) return "<b>" + esc(words.slice(0, 4).join(" ")) + "</b> " + esc(words.slice(4).join(" "));
    return "<b>" + esc(plain) + "</b>";
  }
  // One handout/topic note as a list item: English text with its line
  // breaks kept, then the "Easy Wording:" (Roman Urdu) explanation in blue.
  function noteHTML(n) {
    var html = boldLead(n.text_en).split("\n").join("<br>");
    if (n.text_ru) html += '<br><span class="ru"><b>Easy Wording:</b> ' + esc(n.text_ru) + "</span>";
    return "<li>" + html + "</li>";
  }

  // Topic MCQs (with answers) for a handout — fetched from the API on demand.
  function fetchTopicMcqs(subjectId, topicIdx) {
    return api("/api/quizzes/asf-lecture?topic=" + topicIdx).then(function (j) {
      return j.questions || [];
    }).catch(function () { return []; });
  }
  // The API returns questions without answers; handouts need answers, so the
  // backend exposes the full topic MCQ set (with answers) for handout/PDF use.
  function fetchTopicMcqsFull(subjectId, topicIdx) {
    return api("/api/handouts/topic?subject=" + subjectId + "&topic=" + topicIdx)
      .then(function (j) { return j.mcqs || []; })
      .catch(function () { return []; });
  }

  function openHandout(s, idx) {
    var t = s.topics[idx];
    currentHandout = { subject: s, idx: idx };
    var doc = $("handoutDoc");
    function render(mcqs) {
      var videoLine = s.id === "asf" ? "Video: Educate Pakistan with Muhammad Nasir" : "Video: Rozgar Pakistan Update";
      var html = '<div class="wm"><img src="assets/logo.png" alt="" style="width:230px; height:230px; border-radius:50%;" /></div>' +
        '<div class="hd-head"><img src="assets/logo.png" alt="Rozgar Pakistan Update logo" width="54" height="54" style="border-radius:50%;" /><div><b>Rozgar Pakistan Update</b><span>ASF Preparation · Official Handout</span></div></div>' +
        '<div class="hd-title">Handout ' + (idx + 1) + " — " + esc(t.title) + "</div>" +
        '<p class="hd-meta">' + s.name + (t.topic_date ? " · " + dispDate(t.topic_date) : "") + (mcqs.length ? " · " + mcqs.length + " MCQs" : "") + " · " + videoLine + "</p>";
      // Key Points first (non-ASF topics have notes AND questions; ASF
      // handouts stay exactly as they are — questions only).
      if (s.id !== "asf" && t.notes && t.notes.length) {
        html += '<h4 style="margin:0 0 0.5rem; color:#0a3524; position:relative;">Key Points</h4><ul>' +
          t.notes.map(function (n) { return noteHTML(n); }).join("") + "</ul>";
      }
      if (mcqs.length) {
        if (s.id !== "asf") html += '<h4 style="margin:1rem 0 0.5rem; color:#0a3524; position:relative;">Questions, Answers and Details</h4>';
        html += mcqs.map(function (m, i) {
          return '<div class="hd-item"><p class="hq">Q' + (i + 1) + ". " + esc(m.question) + '</p><p class="ha">Answer: ' + esc(m.options[m.answer]) + "</p><p class=\"he\">" + esc(m.explanation || "") + "</p>" +
            (m.explanation_ru ? '<p class="hru"><b>Easy Wording:</b> ' + esc(m.explanation_ru) + "</p>" : "") + "</div>";
        }).join("");
      }
      html += '<p class="hd-foot">Rozgar Pakistan Update — Daily Jobs Update · This handout is for enrolled students of the ASF Preparation course only.</p>';
      doc.innerHTML = html;
      $("handoutModal").classList.remove("hidden");
      document.body.classList.add("modal-open");
      doc.scrollTop = 0;
    }
    if (t.mcq_count > 0) {
      doc.innerHTML = "<p style='padding:1.5rem;'>Loading handout…</p>";
      $("handoutModal").classList.remove("hidden");
      document.body.classList.add("modal-open");
      fetchTopicMcqsFull(s.id, idx).then(render);
    } else {
      render([]);
    }
  }

  // Complete handout of one subject — every lecture's Key Points +
  // questions in one document. ASF Act keeps its exact existing
  // title/content (Q1–Q99, 9 lectures); other subjects get the same
  // layout with their own lectures.
  function openCompleteHandout(sid) {
    var s = subjectCache[sid];
    if (!s) { toast("Open the " + ((getSubject(sid) || {}).name || "subject") + " course first."); return; }
    var isAsf = s.id === "asf";
    currentHandout = { subject: s, complete: true };
    var doc = $("handoutDoc");
    doc.innerHTML = "<p style='padding:1.5rem;'>Loading complete handout…</p>";
    $("handoutModal").classList.remove("hidden");
    document.body.classList.add("modal-open");
    Promise.all(s.topics.map(function (t, i) {
      return t.mcq_count > 0
        ? fetchTopicMcqsFull(s.id, i).then(function (mcqs) { return { topic: t, mcqs: mcqs }; })
        : Promise.resolve({ topic: t, mcqs: [] });
    })).then(function (parts) {
      if (isAsf) parts = parts.filter(function (p) { return p.mcqs.length > 0; });
      var total = parts.reduce(function (n, p) { return n + p.mcqs.length; }, 0);
      var html = '<div class="wm"><img src="assets/logo.png" alt="" style="width:230px; height:230px; border-radius:50%;" /></div>' +
        '<div class="hd-head"><img src="assets/logo.png" alt="Rozgar Pakistan Update logo" width="54" height="54" style="border-radius:50%;" /><div><b>Rozgar Pakistan Update</b><span>ASF Preparation · Official Handout</span></div></div>' +
        '<div class="hd-title">Complete Handout — ' + esc(s.name) + (isAsf ? " (Q1–Q99)" : " (All " + s.topics.length + " Lectures)") + "</div>" +
        '<p class="hd-meta">' + s.name + " · All " + s.topics.length + " lectures" + (total ? " · " + total + " questions" : "") + " · Video: " + (isAsf ? "Educate Pakistan with Muhammad Nasir" : "Rozgar Pakistan Update") + "</p>";
      parts.forEach(function (part) {
        html += '<h4 style="margin:1rem 0 0.5rem; color:#0a3524; position:relative;">' + esc(part.topic.title) + "</h4>";
        if (!isAsf && part.topic.notes && part.topic.notes.length) {
          html += "<ul>" + part.topic.notes.map(function (n) { return noteHTML(n); }).join("") + "</ul>";
        }
        html += part.mcqs.map(function (m, i) {
          return '<div class="hd-item"><p class="hq">Q' + (i + 1) + ". " + esc(m.question) + '</p><p class="ha">Answer: ' + esc(m.options[m.answer]) + "</p><p class=\"he\">" + esc(m.explanation || "") + "</p>" +
            (m.explanation_ru ? '<p class="hru"><b>Easy Wording:</b> ' + esc(m.explanation_ru) + "</p>" : "") + "</div>";
        }).join("");
      });
      html += '<p class="hd-foot">Rozgar Pakistan Update — Daily Jobs Update · This handout is for enrolled students of the ASF Preparation course only.</p>';
      doc.innerHTML = html;
      doc.scrollTop = 0;
    });
  }

  /* ---------- hand-rolled branded PDF (same as the live LMS) ---------- */
  function buildStyledPdf(blocks) {
    var M = 48, CW = 595 - M * 2;
    var GREEN = [0.04, 0.35, 0.23];
    function clean(t) { return String(t).replace(/[^\x20-\x7E]+/g, "-"); }
    function wrapText(t, size, width) {
      var max = Math.max(12, Math.floor((width || CW) / (size * 0.5)));
      var out = [], words = clean(t).split(" "), cur = "";
      words.forEach(function (w) {
        if (w.length > max) { if (cur) { out.push(cur); cur = ""; } while (w.length > max) { out.push(w.slice(0, max)); w = w.slice(max); } cur = w; return; }
        if ((cur + " " + w).trim().length > max) { out.push(cur); cur = w; } else cur = cur ? cur + " " + w : w;
      });
      if (cur) out.push(cur);
      return out.length ? out : [""];
    }
    var pages = [], stream = "", y = 0;
    function header() {
      stream += "0.04 0.21 0.14 rg 0 784 595 58 re f\n";
      stream += "0.72 0.54 0.11 rg 0 780 595 4 re f\n";
      stream += "BT /F2 15 Tf 1 1 1 rg " + M + " 816 Td (ROZGAR PAKISTAN UPDATE) Tj ET\n";
      stream += "BT /F1 8.5 Tf 0.85 0.92 0.87 rg " + M + " 800 Td (LEARNING MANAGEMENT SYSTEM - DAILY JOBS UPDATE) Tj ET\n";
      stream += "BT /F1 8 Tf 0.45 0.45 0.45 rg " + M + " 32 Td (Rozgar Pakistan Update - for enrolled students of the ASF Preparation course only.) Tj ET\n";
      y = 746;
    }
    function newPage() { if (stream) pages.push(stream); stream = ""; header(); }
    header();
    blocks.forEach(function (b) {
      if (b.rule) { if (y < 96) newPage(); stream += "0.72 0.54 0.11 rg " + M + " " + Math.round(y - 7) + " " + CW + " 1.4 re f\n"; y -= 15; return; }
      var size = b.s || 10.5;
      var inset = b.box ? 12 : 0;
      var lines = wrapText(b.t, size, CW - inset * 2);
      var lh = size * 1.5;
      var need = lines.length * lh + (b.gap ? 9 : 0) + (b.box ? 16 : 0);
      if (y - need < 58) newPage();
      if (b.box) stream += "0.04 0.35 0.23 RG 1.2 w " + M + " " + Math.round(y - need + 6) + " " + CW + " " + Math.round(need - 2) + " re S\n";
      var x = M + inset;
      if (b.box) y -= 4;
      lines.forEach(function (ln) {
        y -= lh;
        var c = b.c || [0.1, 0.14, 0.12];
        stream += "BT /" + (b.b ? "F2" : "F1") + " " + size + " Tf " + c[0] + " " + c[1] + " " + c[2] + " rg " + x + " " + Math.round(y) + " Td (" + ln.replace(/\\/g, "\\\\").replace(/\(/g, "\\(").replace(/\)/g, "\\)") + ") Tj ET\n";
      });
      if (b.gap) y -= 9;
      if (b.box) y -= 6;
    });
    pages.push(stream);
    var pageTotal = pages.length;
    pages = pages.map(function (st, pi) {
      return st + "BT /F1 8 Tf 0.45 0.45 0.45 rg 492 32 Td (Page " + (pi + 1) + " of " + pageTotal + ") Tj ET\n";
    });
    var pdf = "%PDF-1.4\n";
    var offsets = [];
    function addObj(num, body) { offsets[num] = pdf.length; pdf += num + " 0 obj\n" + body + "\nendobj\n"; }
    addObj(1, "<< /Type /Catalog /Pages 2 0 R >>");
    var kids = pages.map(function (_, pi) { return (6 + pi * 2) + " 0 R"; }).join(" ");
    addObj(2, "<< /Type /Pages /Kids [" + kids + "] /Count " + pages.length + " >>");
    addObj(3, "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>");
    addObj(4, "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>");
    pages.forEach(function (st, pi) {
      var cid = 5 + pi * 2;
      addObj(cid, "<< /Length " + st.length + " >>\nstream\n" + st + "endstream");
      addObj(cid + 1, "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents " + cid + " 0 R >>");
    });
    var maxObj = 4 + pages.length * 2;
    var xrefPos = pdf.length;
    pdf += "xref\n0 " + (maxObj + 1) + "\n0000000000 65535 f \n";
    for (var oi = 1; oi <= maxObj; oi++) { var off = offsets[oi] || 0; pdf += ("0000000000" + off).slice(-10) + " 00000 n \n"; }
    pdf += "trailer\n<< /Size " + (maxObj + 1) + " /Root 1 0 R >>\nstartxref\n" + xrefPos + "\n%%EOF";
    return new Blob([pdf], { type: "application/pdf" });
  }
  function savePdfBlob(blob, filename) {
    var url = URL.createObjectURL(blob);
    var a = document.createElement("a");
    a.href = url; a.download = filename;
    document.body.appendChild(a); a.click(); document.body.removeChild(a);
    setTimeout(function () { URL.revokeObjectURL(url); }, 800);
  }
  function downloadHandoutPdf(s, idx) {
    var t = s.topics[idx];
    var isAsf = s.id === "asf";
    var GREEN = [0.04, 0.35, 0.23], GOLD = [0.6, 0.45, 0.05], MUT = [0.4, 0.45, 0.42];
    function finish(mcqs) {
      var blocks;
      if (t.mcq_count > 0) {
        blocks = [
          { t: "OFFICIAL HANDOUT", b: true, s: 10, c: GOLD },
          { t: "Handout " + (idx + 1) + " - " + t.title, b: true, s: 15, c: GREEN, box: true },
          { t: s.name + " - ASF Preparation" + (t.topic_date ? " - " + dispDate(t.topic_date) : ""), s: 10.5, c: MUT },
          { t: isAsf ? "Video lecture: Educate Pakistan with Muhammad Nasir (YouTube)" : "Video lecture: Rozgar Pakistan Update (Drive / Wistia)", s: 10.5, c: MUT },
          { rule: true },
        ];
        // Key Points first (non-ASF only — ASF handouts stay questions-only).
        if (!isAsf && t.notes && t.notes.length) {
          blocks.push({ t: "Key Points", b: true, s: 12.5, c: GREEN, gap: true });
          t.notes.forEach(function (n, i) {
            blocks.push({ t: (i + 1) + ". " + String(n.text_en || "").split("\n")[0], b: true, s: 10.5 });
            String(n.text_en || "").split("\n").slice(1).filter(function (l) { return l.trim(); }).forEach(function (ln) {
              blocks.push({ t: ln, s: 10.5 });
            });
            if (n.text_ru) blocks.push({ t: "Easy Wording: " + n.text_ru, s: 10, c: [0.1, 0.38, 0.22], gap: true });
          });
          blocks.push({ rule: true });
        }
        blocks.push({ t: "Questions, Answers and Details", b: true, s: 12.5, c: GREEN, gap: true });
        mcqs.forEach(function (m, i) {
          blocks.push({ t: "Q" + (i + 1) + ". " + m.question, b: true, s: 11, c: [0.08, 0.13, 0.1] });
          blocks.push({ t: "Answer: " + m.options[m.answer], b: true, s: 10.5, c: GREEN });
          blocks.push({ t: m.explanation || "", s: 10.5, gap: !m.explanation_ru });
          if (m.explanation_ru) blocks.push({ t: "Easy Wording: " + m.explanation_ru, s: 10, c: [0.1, 0.38, 0.22], gap: true });
        });
        blocks.push({ rule: true });
        blocks.push({ t: "Watch the lecture, read this handout carefully, then attempt the lecture quiz in the LMS.", s: 9.5, c: MUT });
      } else {
        blocks = [
          { t: "OFFICIAL HANDOUT", b: true, s: 10, c: GOLD },
          { t: "Handout " + (idx + 1) + " - " + t.title, b: true, s: 15, c: GREEN, box: true },
          { t: s.name + " - Topic " + (idx + 1) + " of " + s.topics.length + " - ASF Preparation", s: 10.5, c: MUT },
          { rule: true },
          { t: "Key Points", b: true, s: 12.5, c: GREEN, gap: true },
        ];
        t.notes.forEach(function (n, i) {
          blocks.push({ t: (i + 1) + ". " + String(n.text_en || "").split("\n")[0], b: true, s: 10.5 });
          String(n.text_en || "").split("\n").slice(1).filter(function (l) { return l.trim(); }).forEach(function (ln) {
            blocks.push({ t: ln, s: 10.5 });
          });
          if (n.text_ru) blocks.push({ t: "Easy Wording: " + n.text_ru, s: 10, c: [0.1, 0.38, 0.22], gap: i === t.notes.length - 1 });
        });
        blocks.push({ t: "Lectures in this topic", b: true, s: 12.5, c: GREEN, gap: true });
        t.lectures.forEach(function (l, i) { blocks.push({ t: "Lecture " + (i + 1) + ": " + l.title + " (" + l.duration + ")", s: 10.5 }); });
        blocks.push({ rule: true });
        blocks.push({ t: "Watch the lectures of this topic, read this handout carefully, then attempt the lecture quiz in the LMS.", s: 9.5, c: MUT });
      }
      savePdfBlob(buildStyledPdf(blocks), s.name.replace(/[^a-z0-9]+/gi, "-") + "-Handout-" + (idx + 1) + ".pdf");
      toast("Handout PDF downloaded: " + t.title);
    }
    if (t.mcq_count > 0) fetchTopicMcqsFull(s.id, idx).then(finish);
    else finish([]);
  }
  // Complete handout PDF of one subject — ASF Act keeps its exact existing
  // title/filename (Q1–Q99); other subjects get the same layout.
  function downloadCompleteHandoutPdf(s) {
    var isAsf = s.id === "asf";
    var GREEN = [0.04, 0.35, 0.23], GOLD = [0.6, 0.45, 0.05], MUT = [0.4, 0.45, 0.42];
    var blocks = [
      { t: "OFFICIAL HANDOUT", b: true, s: 10, c: GOLD },
      { t: isAsf ? "Complete Handout - ASF Act (Q1-Q99)" : "Complete Handout - " + s.name + " (All " + s.topics.length + " Lectures)", b: true, s: 15, c: GREEN, box: true },
      { t: isAsf ? "ASF Act - All 9 lectures - ASF Preparation" : s.name + " - All " + s.topics.length + " lectures - ASF Preparation", s: 10.5, c: MUT },
      { t: isAsf ? "Video lectures: Educate Pakistan with Muhammad Nasir (YouTube)" : "Video lectures: Rozgar Pakistan Update (Drive / Wistia)", s: 10.5, c: MUT },
      { rule: true },
      { t: "Questions, Answers and Details", b: true, s: 12.5, c: GREEN, gap: true },
    ];
    var topics = s.topics;
    Promise.all(topics.map(function (t, i) {
      return t.mcq_count > 0 ? fetchTopicMcqsFull(s.id, i) : Promise.resolve([]);
    })).then(function (all) {
      all.forEach(function (mcqs, ti) {
        if (isAsf && !mcqs.length) return;
        blocks.push({ t: topics[ti].title, b: true, s: 12, c: GREEN, gap: true });
        if (!isAsf && topics[ti].notes && topics[ti].notes.length) {
          topics[ti].notes.forEach(function (n, ni) {
            blocks.push({ t: (ni + 1) + ". " + String(n.text_en || "").split("\n")[0], b: true, s: 10.5 });
            String(n.text_en || "").split("\n").slice(1).filter(function (l) { return l.trim(); }).forEach(function (ln) {
              blocks.push({ t: ln, s: 10.5 });
            });
            if (n.text_ru) blocks.push({ t: "Easy Wording: " + n.text_ru, s: 10, c: [0.1, 0.38, 0.22], gap: true });
          });
        }
        mcqs.forEach(function (m, i) {
          blocks.push({ t: "Q" + (i + 1) + ". " + m.question, b: true, s: 11, c: [0.08, 0.13, 0.1] });
          blocks.push({ t: "Answer: " + m.options[m.answer], b: true, s: 10.5, c: GREEN });
          blocks.push({ t: m.explanation || "", s: 10.5, gap: !m.explanation_ru });
          if (m.explanation_ru) blocks.push({ t: "Easy Wording: " + m.explanation_ru, s: 10, c: [0.1, 0.38, 0.22], gap: true });
        });
      });
      blocks.push({ rule: true });
      blocks.push({ t: isAsf ? "Watch all 9 lectures, read this complete handout carefully, then attempt the ASF Act mock tests in the LMS." : "Watch all " + s.topics.length + " lectures, read this complete handout carefully, then attempt the " + s.name + " mock test in the LMS.", s: 9.5, c: MUT });
      savePdfBlob(buildStyledPdf(blocks), isAsf ? "ASF-Act-Complete-Handout-Lectures-1-9.pdf" : s.name.replace(/[^a-z0-9]+/gi, "-") + "-Complete-Handout.pdf");
      toast(isAsf ? "Complete handout PDF downloaded — all 9 lectures, Q1–Q99." : "Complete handout PDF downloaded — all " + s.topics.length + " lectures of " + s.name + ".");
    });
  }

  /* ==================== MOCK TEST INTRO ==================== */
  // "2026-12-20" -> "20 Dec 2026"
  function fmtDate(iso) {
    if (!iso) return "";
    // Postgres `date` columns arrive as full ISO timestamps
    // ("2026-12-03T00:00:00.000Z") — strip the time part first, otherwise
    // the day parses as NaN ("NaN Dec 2026", seen live 2 Dec 2026).
    var p = String(iso).split("T")[0].split("-");
    if (p.length !== 3) return iso;
    var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    var day = parseInt(p[2], 10), mon = parseInt(p[1], 10);
    if (isNaN(day) || isNaN(mon) || !months[mon - 1]) return iso;
    return day + " " + months[mon - 1] + " " + p[0];
  }
  function renderMockIntro() {
    var content = $("content");
    content.innerHTML = backBarHTML() + '<div class="card" style="padding:1.2rem;">' + skeletonHTML(3) + "</div>";
    bindBackBar();
    Promise.all([apiOrNull("/api/settings/mock"), ensureAttempts()]).then(function (res) {
      if (currentView !== "mock") return;
      var st = res[0] || { open_date: null, is_open: false, attempted: false, attempts_used: 0, max_attempts: 1 };
      var maxAtt = st.max_attempts || 1;
      var usedAtt = st.attempts_used || 0;
      var att = attempts["mock:full"];
      var head = backBarHTML() +
        '<div class="card" style="padding:1.5rem 1.6rem; text-align:center; max-width:760px; margin:0 auto;">' +
        '<img src="assets/logo.png" alt="Rozgar Pakistan Update logo" width="76" height="76" style="border-radius:50%; margin-bottom:0.8rem;" />' +
        '<h3 style="margin:0 0 0.4rem;">Full Mock Test — ASF Preparation</h3>' +
        '<p style="color:var(--muted); margin:0 0 1.2rem; max-width:60ch; margin-left:auto; margin-right:auto;">This is the exact pattern of the real ASF written test — 50 MCQs, 50 marks, 10 questions from each subject. Use it to check your full preparation before the test day.</p>' +
        '<div class="stat-grid three" style="margin-bottom:1.4rem;">' +
        '<div class="card stat"><span>Total Questions</span><b>50</b></div>' +
        '<div class="card stat"><span>Total Marks</span><b>50</b></div>' +
        '<div class="card stat"><span>Time</span><b>30 minutes</b></div>' +
        '<div class="card stat"><span>English</span><b>10 MCQs</b></div>' +
        '<div class="card stat"><span>Mathematics</span><b>10 MCQs</b></div>' +
        '<div class="card stat"><span>GK</span><b>10 MCQs</b></div>' +
        '<div class="card stat"><span>Islamiat</span><b>10 MCQs</b></div>' +
        '<div class="card stat"><span>ASF Act</span><b>10 MCQs</b></div>' +
        '<div class="card stat"><span>Negative Marking</span><b>None</b></div>' +
        '</div>';
      var foot = '<div class="card" style="padding:1rem 1.2rem; text-align:left; margin-bottom:1.4rem;"><b>Before you start</b><ul class="steps-num" style="margin:0.6rem 0 0;"><li>Attempts allowed: ' + maxAtt + (usedAtt ? " — you have used " + usedAtt + "." : ".") + '</li><li>Select an answer, then press Done to lock it. You can go back with Previous to change an unlocked answer.</li><li>Skipped questions stay unanswered — go back and answer them before you press Submit Test.</li><li>When the time ends, the test submits itself automatically.</li><li>The result shows your score, subject-wise marks and the correct answers.</li></ul></div>';
      var subjSection = '<div id="mockSubjectList" style="max-width:760px; margin:1.4rem auto 0; text-align:left;"></div>';
      if (st.attempted) {
        content.innerHTML = head +
          '<div class="card" style="padding:1.2rem 1.4rem; margin-bottom:1.2rem; background:var(--gold-soft); border-color:var(--gold);"><b>You have used all ' + maxAtt + ' attempt' + (maxAtt > 1 ? "s" : "") + ' of the Full Mock Test.</b><p style="margin:0.4rem 0 0; color:var(--ink-2);">' + (att ? "Your latest score: <b>" + att.score + "/" + att.total + "</b>." : "") + ' You can see the full result in My Results.</p></div>' +
          '<button class="btn gold big" id="mockResultsBtn">View My Results</button></div>' + subjSection;
        bindBackBar();
        $("mockResultsBtn").addEventListener("click", function () { showView("results"); });
        renderMockSubjectList();
        return;
      }
      if (!st.is_open) {
        content.innerHTML = head +
          '<div class="card" style="padding:1.2rem 1.4rem; margin-bottom:1.2rem; background:var(--gold-soft); border-color:var(--gold);"><b>' + (st.open_date ? "Mock test " + fmtDate(st.open_date) + " ko open hoga." : "Mock test abhi band hai.") + '</b><p style="margin:0.4rem 0 0; color:var(--ink-2);">' + (st.open_date ? "Is date se pehle mock test start nahi hoga. Tab tak lectures, handouts aur quizzes se tayyari karein." : "Admin jald opening date batayenge. Tab tak lectures, handouts aur quizzes se tayyari karein.") + '</p></div>' +
          '<button class="btn" disabled>Start Mock Test</button>' +
          '<p style="color:var(--muted); font-size:0.9rem;">Attempts allowed: ' + maxAtt + '. Timer: 30:00.</p></div>' + subjSection;
        bindBackBar();
        renderMockSubjectList();
        return;
      }
      content.innerHTML = head + foot +
        '<button class="btn gold big" id="startMockBtn">Start Mock Test</button>' +
        '<p style="color:var(--muted); font-size:0.9rem;">Attempts allowed: ' + maxAtt + (usedAtt ? " · Used: " + usedAtt : "") + '. Timer: 30:00.</p></div>' + subjSection;
      bindBackBar();
      $("startMockBtn").addEventListener("click", startMockTest);
      renderMockSubjectList();
    });
  }

  // Subject mock tests on the Full Mock Test page (same list as in each
  // subject's Quizzes tab — only mocks assigned to this student).
  function renderMockSubjectList() {
    var box = $("mockSubjectList");
    if (!box) return;
    ensureSubjectMocks().then(function (list) {
      if (!$("mockSubjectList") || currentView !== "mock") return;
      if (!list.length) { box.innerHTML = ""; return; }
      box.innerHTML = '<div class="section-title"><h3>Subject Mock Tests</h3></div>' + list.map(function (m) {
        var s = getSubject(m.subject_id);
        var state = m.attempts_used >= m.max_attempts
          ? '<span class="chip">Attempted ✓ · ' + m.attempts_used + "/" + m.max_attempts + ' attempts used</span><button class="btn small" disabled>Done</button>'
          : (!m.is_open
            ? '<span class="chip">Opens ' + fmtDate(m.open_date) + '</span><button class="btn small" disabled>Closed</button>'
            : '<button class="btn small gold" data-submock="' + m.id + '">Start Mock Test</button>');
        return '<div class="card quiz-row"><div style="flex:1; min-width:200px;"><b>' + esc(m.title) + '</b><span>' + esc(s ? s.name : m.subject_id) + ' · ' + m.question_count + ' MCQs · Attempts allowed: ' + m.max_attempts + (m.open_date ? " · Opens " + fmtDate(m.open_date) : "") + "</span></div>" + state + "</div>";
      }).join("");
      box.querySelectorAll("[data-submock]").forEach(function (b) {
        b.addEventListener("click", function () { startSubjectMock(b.getAttribute("data-submock")); });
      });
    });
  }

  /* ==================== QUIZ ENGINE ==================== */
  var quiz = null;
  var quizTimer = null;
  var QUIZ_TITLE = { weekly: "Weekly Quiz", lecture: "Lecture Quiz", asflec: "Lecture Quiz", asfmock: "ASF Act Mock Test", mock: "Full Mock Test" };

  function isAttempted(key) { return !!attempts[key]; }

  function startQuiz(subjectId) {
    var s = getSubject(subjectId);
    api("/api/quizzes/weekly?subject=" + subjectId).then(function (j) {
      launchQuiz("weekly", s.name + " — Weekly Quiz", j.questions, (j.time_minutes || 10) * 60, s.name, subjectId, null, "weekly:" + subjectId, 1, quizReturnFor(subjectId, "quizzes"));
    }).catch(function (err) { toast(err.message); });
  }
  function startLectureQuiz(subjectId, topicIdx, lectureIdx, fromTab) {
    var s = getSubject(subjectId);
    api("/api/quizzes/lecture?subject=" + subjectId + "&topic=" + topicIdx + "&lecture=" + lectureIdx).then(function (j) {
      var t = (subjectCache[subjectId] || s).topics[topicIdx];
      launchQuiz("lecture", s.name + " — Lecture Quiz " + (topicIdx + 1), j.questions, (j.time_minutes || 5) * 60, s.name, subjectId, null, "lec:" + subjectId + ":" + topicIdx + ":" + lectureIdx, 1, quizReturnFor(subjectId, fromTab || "quizzes"));
    }).catch(function (err) { toast(err.message); });
  }
  function startAsfLectureQuiz(topicIdx, fromTab) {
    api("/api/quizzes/asf-lecture?topic=" + topicIdx).then(function (j) {
      launchQuiz("asflec", "ASF Act — Lecture Quiz " + (topicIdx + 1), j.questions, (j.time_minutes || 10) * 60, "ASF Act", "asf", null, "asflec:" + topicIdx, 1, quizReturnFor("asf", fromTab || "quizzes"));
    }).catch(function (err) { toast(err.message); });
  }
  function startAsfMock(n) {
    api("/api/quizzes/asf-mock?n=" + n).then(function (j) {
      launchQuiz("asfmock", "ASF Act — Mock Test " + n, j.questions, (j.time_minutes || 50) * 60, "ASF Act", "asf", null, "asfmock:" + n, 1, quizReturnFor("asf", "quizzes"));
    }).catch(function (err) { toast(err.message); });
  }
  function startCustomQuiz(subjectId, quizId) {
    api("/api/quizzes/custom?quiz=" + quizId).then(function (j) {
      var s = getSubject(subjectId);
      launchQuiz("quiz", j.title, j.questions, (j.time_minutes || 10) * 60, s ? s.name : subjectId, subjectId, null, "custom:" + quizId, 1, quizReturnFor(subjectId, "quizzes"));
    }).catch(function (err) { toast(err.message); });
  }
  function startSubjectMock(mockId) {
    api("/api/subject-mocks/" + mockId + "/questions").then(function (j) {
      var m = (subjectMocksCache || []).filter(function (x) { return x.id === mockId; })[0];
      var subjectId = m ? m.subject_id : null;
      var s = subjectId ? getSubject(subjectId) : null;
      launchQuiz("submock", j.title, j.questions, (j.time_minutes || 10) * 60, s ? s.name : "Mock Test", subjectId, null, "submock:" + mockId, 1, subjectId ? quizReturnFor(subjectId, "quizzes") : { view: "mock", label: "Back to Mock Test" });
    }).catch(function (err) { toast(err.message); });
  }
  function startMockTest() {
    // Re-check the gate right before starting (the intro already checked it).
    api("/api/settings/mock").then(function (st) {
      if (st.attempted) { toast("You have used all " + (st.max_attempts || 1) + " attempt" + ((st.max_attempts || 1) > 1 ? "s" : "") + " of the Full Mock Test."); return; }
      if (!st.is_open) { toast(st.open_date ? "The Full Mock Test opens on " + fmtDate(st.open_date) + "." : "The Full Mock Test is closed right now."); return; }
      api("/api/mock").then(function (j) {
        launchQuiz("mock", "Full Mock Test — ASF Preparation", j.questions, (j.time_minutes || 30) * 60, "Mock", null, null, "mock:full", 1, { view: "mock", label: "Back to Mock Test" });
      }).catch(function (err) { toast(err.message); });
    }).catch(function (err) { toast(err.message); });
  }

  function launchQuiz(kind, title, questions, seconds, subjectName, subjectId, meta, quizKey, attemptLimit, returnTo) {
    if (isAttempted(quizKey)) { toast("You have already attempted this quiz. One attempt only."); return; }
    if (!questions || !questions.length) { toast("No questions available for this quiz yet."); return; }
    quiz = {
      kind: kind, title: title, questions: questions, subject: subjectName, subjectId: subjectId,
      key: quizKey, left: seconds, total: seconds,
      current: 0, answers: new Array(questions.length).fill(null),
      locked: new Array(questions.length).fill(false),
      submitted: false, finished: false, startedAt: Date.now(),
    };
    // Where to go back to when the quiz is left or finished — the topic/quiz
    // list the student came from, never the dashboard.
    quizReturn = returnTo || { view: "dashboard", label: "Back to Dashboard" };
    currentView = "quiz";
    document.querySelectorAll("#sideNav button").forEach(function (b) { b.classList.remove("active"); });
    $("pageTitle").textContent = "Quiz — " + title;
    renderQuiz();
  }

  function exitQuiz() {
    stopQuizTimer();
    var back = quizReturn || { view: "dashboard", label: "Back to Dashboard" };
    quiz = null;
    quizReturn = null;
    if (back.tab) subjectTab = back.tab;
    showView(back.view, back.arg || null);
  }

  function quizLeftSeconds() { return quiz.left; }

  function renderQuiz() {
    var content = $("content");
    var q = quiz.questions[quiz.current];
    var answered = quiz.answers.filter(function (a) { return a !== null; }).length;
    var total = quiz.questions.length;
    var pct = Math.round((answered / total) * 100);
    var html = '<div class="qw">' +
      '<div class="qw-top"><button class="qw-exit" id="quitQuizBtn">&larr; Exit Quiz</button>' +
      '<div class="qw-prog"><div class="qw-prog-text"><b>Question ' + (quiz.current + 1) + " of " + total + "</b><span>" + answered + " answered</span></div>" +
      '<div class="qw-bar"><i style="width:' + pct + '%"></i></div></div>' +
      '<div class="qw-timer" id="quizTimer">' + fmtTime(quiz.left) + "</div></div>" +
      '<div class="qw-head"><span class="qw-kicker">' + esc(quiz.title) + '</span><h3 class="qw-title">Q' + (quiz.current + 1) + ". " + esc(q.question) + "</h3>" +
      '<p class="qw-urdu">Sahi option par tap karein — phir Done dabayein.</p></div>' +
      '<div class="qw-opts">' + q.options.map(function (opt, i) {
        var sel = quiz.answers[quiz.current] === i;
        var locked = quiz.locked[quiz.current];
        return '<button class="qw-opt' + (sel ? " sel" : "") + '" data-opt="' + i + '"' + (locked ? " disabled" : "") + "><span class=\"qw-letter\">" + String.fromCharCode(65 + i) + "</span><span>" + esc(opt) + "</span></button>";
      }).join("") + "</div>" +
      (quiz.locked[quiz.current] ? '<p class="qw-locked-note">Answer locked ✓ — you cannot change it now. Use Previous / Next to move.</p>' : "") +
      '<div class="qw-nav">' +
      '<button class="btn ghost" id="quizPrev"' + (quiz.current === 0 ? " disabled" : "") + '>Previous</button>' +
      (quiz.locked[quiz.current] ? "" : '<button class="btn gold" id="quizDone"' + (quiz.answers[quiz.current] === null ? " disabled" : "") + '>Done — Lock Answer</button>') +
      '<span style="flex:1;"></span>' +
      '<button class="btn gold" id="quizFinish">Finish</button>' +
      '<button class="btn" id="quizNext">' + (quiz.current === total - 1 ? "Finish — Review" : "Skip") + "</button>" +
      "</div>" +
      '<div class="qw-dots">' + quiz.questions.map(function (_, i) {
        var cls = "";
        if (i === quiz.current) cls = " cur";
        else if (quiz.answers[i] !== null) cls = quiz.locked[i] ? " done" : " ans";
        return '<button class="qw-dot' + cls + '" data-dot="' + i + '"' + (i > quiz.current && quiz.answers[i] === null ? " disabled" : "") + ">" + (i + 1) + "</button>";
      }).join("") + "</div>" +
      '<p class="qw-legend"><span><i class="lg-cur"></i>Current</span><span><i class="lg-ans"></i>Answered</span><span><i class="lg-done"></i>Locked</span></p>' +
      "</div>";
    content.innerHTML = html;
    bindQuizButtons();
    startQuizTimer();
  }

  function bindQuizButtons() {
    $("quitQuizBtn").addEventListener("click", function () { openConfirm("Are you sure you want to leave this quiz?<br>Your progress will be lost.", "Yes, Leave", function () { exitQuiz(); }); });
    document.querySelectorAll("[data-opt]").forEach(function (btn) {
      btn.addEventListener("click", function () {
        var i = parseInt(btn.getAttribute("data-opt"), 10);
        quiz.answers[quiz.current] = i;
        document.querySelectorAll("[data-opt]").forEach(function (b) { b.classList.toggle("sel", b === btn); });
        var done = $("quizDone");
        if (done) done.disabled = false;
      });
    });
    var prev = $("quizPrev");
    if (prev) prev.addEventListener("click", function () { if (quiz.current > 0) { quiz.current--; renderQuiz(); } });
    var done = $("quizDone");
    if (done) done.addEventListener("click", function () {
      if (quiz.answers[quiz.current] === null) { toast("Select an answer first."); return; }
      quiz.locked[quiz.current] = true;
      if (quiz.current < quiz.questions.length - 1) { quiz.current++; renderQuiz(); }
      else renderQuiz();
    });
    $("quizNext").addEventListener("click", function () {
      if (quiz.current < quiz.questions.length - 1) { quiz.current++; renderQuiz(); }
      else finishQuizReview();
    });
    // Finish button: jump straight to the review screen from any question
    // (answered or not — the review screen lists skipped questions too).
    $("quizFinish").addEventListener("click", function () { finishQuizReview(); });
    document.querySelectorAll("[data-dot]").forEach(function (d) {
      d.addEventListener("click", function () {
        var i = parseInt(d.getAttribute("data-dot"), 10);
        if (i <= quiz.current || quiz.answers[i] !== null) { quiz.current = i; renderQuiz(); }
      });
    });
  }

  function startQuizTimer() {
    stopQuizTimer();
    quizTimer = setInterval(function () {
      quiz.left--;
      var t = $("quizTimer");
      if (t) t.textContent = fmtTime(quiz.left);
      if (quiz.left <= 0) {
        stopQuizTimer();
        toast("Time is up — the test has been submitted automatically.");
        submitQuiz(true);
      }
    }, 1000);
  }
  function stopQuizTimer() { if (quizTimer) { clearInterval(quizTimer); quizTimer = null; } }

  function finishQuizReview() {
    if (quiz.finished) return;
    quiz.finished = true;
    stopQuizTimer();
    var unanswered = quiz.answers.filter(function (a) { return a === null; }).length;
    var html = '<div class="qw">' +
      '<div class="qw-head"><span class="qw-kicker">' + esc(quiz.title) + '</span><h3 class="qw-title">Review before submitting</h3>' +
      '<p class="qw-urdu">Sab answers check kar lein — phir Submit karein. Skipped questions bhi dekh lein.</p></div>' +
      '<p style="text-align:center; color:var(--muted); margin:0 0 1.2rem;">You answered <b>' + (quiz.questions.length - unanswered) + " of " + quiz.questions.length + "</b> questions" + (unanswered ? " — <b>" + unanswered + " question" + (unanswered > 1 ? "s are" : " is") + " unanswered</b> and will count as wrong." : ".") + "</p>" +
      '<div class="qw-review">' + quiz.questions.map(function (q, i) {
        var a = quiz.answers[i];
        return '<div class="qw-rev-row' + (a === null ? " skipped" : "") + '"><span class="qw-rev-num">Q' + (i + 1) + "</span><span class=\"qw-rev-q\">" + esc(q.question) + '</span><span class="qw-rev-a">' + (a === null ? "Skipped" : "Option " + String.fromCharCode(65 + a) + " — " + esc(q.options[a])) + "</span>" + (a === null ? '<button class="btn small gold" data-review="' + i + '">Answer</button>' : "") + "</div>";
      }).join("") + "</div>" +
      '<div class="qw-nav"><button class="btn ghost" id="reviewBack">Go Back</button><span style="flex:1;"></span><button class="btn gold" id="submitQuizBtn">Submit ' + (quiz.kind === "mock" ? "Test" : "Quiz") + "</button></div>" +
      '<p style="color:var(--muted); font-size:0.9rem; text-align:center;">After you submit, you cannot change any answer and this quiz cannot be attempted again.</p></div>';
    $("content").innerHTML = html;
    $("reviewBack").addEventListener("click", function () { quiz.finished = false; renderQuiz(); });
    document.querySelectorAll("[data-review]").forEach(function (b) {
      b.addEventListener("click", function () { quiz.finished = false; quiz.current = parseInt(b.getAttribute("data-review"), 10); renderQuiz(); });
    });
    $("submitQuizBtn").addEventListener("click", function () {
      var submitNow = function () { submitQuiz(false); };
      if (unanswered > 0) openConfirm("You have " + unanswered + " unanswered question" + (unanswered > 1 ? "s" : "") + ". Submit anyway?", "Submit Test", submitNow);
      else submitNow();
    });
  }

  function submitQuiz(auto) {
    if (quiz.submitted) return;
    quiz.submitted = true;
    stopQuizTimer();
    $("content").innerHTML = '<div class="card empty"><p>Submitting…</p></div>';
    // The backend scores by question id, so send the ids in order plus the
    // student's answer for each id (answers keyed by question id).
    var answersObj = {};
    quiz.questions.forEach(function (q, i) {
      if (quiz.answers[i] !== null && quiz.answers[i] !== undefined) answersObj[q.id] = quiz.answers[i];
    });
    var body = {
      quiz_key: quiz.key,
      kind: quiz.kind,
      subject: quiz.subjectId || quiz.subject,
      title: quiz.title,
      question_ids: quiz.questions.map(function (q) { return q.id; }),
      answers: answersObj,
    };
    api("/api/results", { method: "POST", body: body }).then(function (j) {
      // Re-fetch attempts, results AND progress so the next lecture unlocks
      // and progress updates in this same session (no refresh/re-login).
      return Promise.all([refreshAttempts(), refreshResults(), refreshProgress()]).then(function () {
        renderQuizResult(j, auto);
      });
    }).catch(function (err) {
        quiz.submitted = false;
        $("content").innerHTML = '<div class="card empty"><p>Could not submit: ' + esc(err.message) + '</p><p><button class="btn gold" id="retrySubmit">Try again</button></p></div>';
        $("retrySubmit").addEventListener("click", function () { submitQuiz(auto); });
      });
  }

  // Per-question review rows, shared by the fresh result screen and the
  // past-result report view (My Results -> View report).
  function reviewRowsHTML(review) {
    return (review || []).map(function (r, i) {
      if (r.missing) return '<div class="qw-rev-row skipped"><span class="qw-rev-num">Q' + (i + 1) + '</span><span class="qw-rev-q">Question could not be loaded.</span></div>';
      var ok = r.correct;
      var chosenText = (r.chosen === null || r.chosen === undefined) ? "<i>Skipped</i>" : esc(r.options[r.chosen]);
      var correctText = esc(r.options[r.correct_answer]);
      return '<div class="qw-rev-row' + (ok ? " ok" : " wrong") + '"><span class="qw-rev-num">' + (ok ? "✓" : "✗") + "</span><span class=\"qw-rev-q\">Q" + (i + 1) + ". " + esc(r.question) + "<br><span style=\"color:" + (ok ? "var(--green)" : "var(--danger)") + "; font-size:0.86rem;\">Your answer: " + chosenText + "</span><br><span style='color:var(--green); font-size:0.86rem;'>Correct answer: " + correctText + "</span>" + (r.explanation ? "<br><span style='color:var(--muted); font-size:0.86rem;'>" + esc(r.explanation) + "</span>" : "") + (r.explanation_ru ? "<br><span style='color:var(--green); font-size:0.86rem;'>Easy Wording: " + esc(r.explanation_ru) + "</span>" : "") + "</span></div>";
    }).join("");
  }

  function renderQuizResult(j, auto) {
    var score = j.score, total = j.total;
    var pct = total ? Math.round((score / total) * 100) : 0;
    var pass = pct >= 50;
    var quizTitle = quiz ? quiz.title : (j.title || "Quiz");
    var quizSubject = quiz ? quiz.subject : "";
    j.title = quizTitle;
    // Subject-wise breakdown, computed from the review (each item carries
    // its subject_id) — the backend returns the flat review only.
    var perSubj = {};
    (j.review || []).forEach(function (r) {
      if (r.missing) return;
      var key = r.subject_id || quizSubject;
      if (!perSubj[key]) perSubj[key] = { name: (getSubject(key) || {}).name || key, score: 0, total: 0 };
      perSubj[key].total++;
      if (r.correct) perSubj[key].score++;
    });
    var perSubject = Object.keys(perSubj).map(function (k) { return perSubj[k]; });
    j.perSubject = perSubject;
    var title = pct >= 80 ? "Excellent!" : pct >= 60 ? "Well done!" : pct >= 40 ? "Good effort!" : "Keep practicing!";
    var back = quizReturn || { view: "dashboard", label: "Back to Dashboard" };
    var html = '<div class="qw">' +
      '<div class="qw-head"><span class="qw-kicker">' + esc(quizTitle) + '</span><h3 class="qw-title">' + title + '</h3>' +
      '<p class="qw-urdu">' + esc(quizSubject) + " · " + new Date().toLocaleDateString() + (auto ? " · Submitted automatically — time was up" : "") + "</p></div>" +
      '<div class="qw-score"><div class="qw-ring" style="--pct:' + pct + ';"><b>' + pct + '%</b></div>' +
      '<div class="qw-score-num"><b>' + score + " / " + total + '</b><span>correct answers · ' + (pass ? "Passed ✓" : "Keep practising") + "</span></div></div>";
    if (perSubject.length) {
      html += '<div class="stat-grid three" style="margin:0 0 1.2rem;">' + perSubject.map(function (r) {
        return '<div class="card stat"><span>' + esc(r.name) + "</span><b>" + r.score + "/" + r.total + "</b></div>";
      }).join("") + "</div>";
    }
    html += '<div class="qw-review">' + reviewRowsHTML(j.review) + "</div>" +
      '<div class="qw-nav"><button class="btn gold" id="resultDoneBtn">' + esc(back.label) + '</button><button class="btn" id="dlResultPdf">Download Result PDF</button>' + (quiz && (quiz.kind === "mock" || quiz.kind === "asfmock") ? '<button class="btn" id="resultScoresBtn">View My Results</button>' : "") + "</div></div>";
    $("content").innerHTML = html;
    $("resultDoneBtn").addEventListener("click", function () { exitQuiz(); });
    var rs = $("resultScoresBtn");
    if (rs) rs.addEventListener("click", function () { exitQuiz(); showView("results"); });
    $("dlResultPdf").addEventListener("click", function () { downloadResultPdf(j); });
    quiz = null;
  }

  function downloadResultPdf(j) {
    var GREEN = [0.04, 0.35, 0.23], GOLD = [0.6, 0.45, 0.05], MUT = [0.4, 0.45, 0.42];
    var pct = j.total ? Math.round((j.score / j.total) * 100) : 0;
    var blocks = [
      { t: "QUIZ RESULT", b: true, s: 10, c: GOLD },
      { t: (j.title || "Quiz") + " - " + session.name, b: true, s: 15, c: GREEN, box: true },
      { t: "Student: " + session.name + "  |  Username: " + session.username + "  |  Date: " + new Date().toLocaleDateString(), s: 10.5, c: MUT },
      { t: "Score: " + j.score + " / " + j.total + "  (" + pct + "%)" + (j.status ? "  |  " + j.status : ""), b: true, s: 13, c: GREEN },
      { rule: true },
    ];
    (j.perSubject || []).forEach(function (r) { blocks.push({ t: r.name + ": " + r.score + " / " + r.total, s: 11 }); });
    blocks.push({ rule: true });
    blocks.push({ t: "Question Review", b: true, s: 12.5, c: GREEN, gap: true });
    (j.review || []).forEach(function (r, i) {
      if (r.missing) { blocks.push({ t: "Q" + (i + 1) + ". (question could not be loaded)", b: true, s: 11 }); return; }
      blocks.push({ t: "Q" + (i + 1) + ". " + r.question, b: true, s: 11 });
      blocks.push({ t: "Your answer: " + ((r.chosen === null || r.chosen === undefined) ? "Skipped" : r.options[r.chosen]), s: 10.5, c: r.correct ? GREEN : [0.65, 0.15, 0.1] });
      blocks.push({ t: "Correct answer: " + r.options[r.correct_answer], s: 10.5, c: GREEN, gap: !r.explanation });
      if (r.explanation) blocks.push({ t: r.explanation, s: 10.5, c: MUT, gap: !r.explanation_ru });
      if (r.explanation_ru) blocks.push({ t: "Easy Wording: " + r.explanation_ru, s: 10, c: [0.1, 0.38, 0.22], gap: true });
    });
    blocks.push({ rule: true });
    blocks.push({ t: "Rozgar Pakistan Update — ASF Preparation", s: 9.5, c: MUT });
    savePdfBlob(buildStyledPdf(blocks), "Quiz-Result-" + (j.title || "Quiz").replace(/[^a-z0-9]+/gi, "-") + ".pdf");
    toast("Result PDF downloaded.");
  }

  /* ==================== MY RESULTS ==================== */
  function renderResults() {
    var content = $("content");
    content.innerHTML = backBarHTML() + '<div class="section-title"><h3>My Results</h3></div><div class="card" style="padding:1.2rem;">' + skeletonHTML(3) + "</div>";
    bindBackBar();
    ensureResults().then(function () {
      if (currentView !== "results") return;
      var html = backBarHTML() + '<div class="section-title"><h3>My Results</h3></div>';
      if (!myResults.length) {
        html += '<div class="card empty"><h3 style="margin:0 0 0.4rem; color:var(--ink);">No results yet</h3><p style="margin:0;">Attempt a lecture quiz, a weekly quiz or a mock test — your results will appear here.</p></div>';
      } else {
        html += '<div class="card"><div class="table-wrap"><table class="sched-table"><tr><th style="text-align:left;">Test</th><th>Marks</th><th>Percentage</th><th>Grade</th><th>Date</th><th>Report</th></tr>' +
          myResults.map(function (r) {
            var total = r.total || 0;
            var pct = total ? Math.round((r.score / total) * 100) : 0;
            return "<tr><td><b>" + esc(resultDisplayTitle(r)) + "</b><br><span style='color:var(--muted); font-size:0.86rem;'>" + esc(r.subject || "") + "</span></td><td><b>" + r.score + "/" + total + "</b></td><td>" + pct + "%</td><td><b>" + gradeFor(pct) + "</b></td><td>" + new Date(r.taken_at).toLocaleDateString() + '</td><td><button class="btn small ghost" data-report="' + r.id + '">View report</button></td></tr>';
          }).join("") + "</table></div></div>";
      }
      content.innerHTML = html;
      bindBackBar();
      content.querySelectorAll("[data-report]").forEach(function (b) {
        b.addEventListener("click", function () { showResultReport(b.getAttribute("data-report")); });
      });
    });
  }

  // Past-result report: the full per-question review with explanations,
  // plus a Download PDF button. (The fresh result screen shows the same
  // review right after submitting.)
  function showResultReport(id) {
    var content = $("content");
    content.innerHTML = backBarHTML() + '<div class="card" style="padding:1.2rem;">' + skeletonHTML(3) + "</div>";
    bindBackBar();
    api("/api/results/" + id).then(function (j) {
      if (currentView !== "results") return;
      var pct = j.total ? Math.round((j.score / j.total) * 100) : 0;
      var perSubj = {};
      (j.review || []).forEach(function (r) {
        if (r.missing) return;
        var key = r.subject_id || j.subject;
        if (!perSubj[key]) perSubj[key] = { name: (getSubject(key) || {}).name || key, score: 0, total: 0 };
        perSubj[key].total++;
        if (r.correct) perSubj[key].score++;
      });
      j.perSubject = Object.keys(perSubj).map(function (k) { return perSubj[k]; });
      j.status = pct >= 50 ? "Pass" : "Needs improvement";
      var html = backBarHTML() + '<div class="qw">' +
        '<div class="qw-head"><span class="qw-kicker">' + esc(j.title) + '</span><h3 class="qw-title">Result Report</h3>' +
        '<p class="qw-urdu">' + esc(j.subject || "") + " · " + new Date(j.taken_at).toLocaleDateString() + "</p></div>" +
        '<div class="qw-score"><div class="qw-ring" style="--pct:' + pct + ';"><b>' + pct + '%</b></div>' +
        '<div class="qw-score-num"><b>' + j.score + " / " + j.total + '</b><span>correct answers · ' + (pct >= 50 ? "Passed ✓" : "Keep practising") + "</span></div></div>";
      if (j.perSubject.length) {
        html += '<div class="stat-grid three" style="margin:0 0 1.2rem;">' + j.perSubject.map(function (r) {
          return '<div class="card stat"><span>' + esc(r.name) + "</span><b>" + r.score + "/" + r.total + "</b></div>";
        }).join("") + "</div>";
      }
      html += '<div class="qw-review">' + reviewRowsHTML(j.review) + "</div>" +
        '<div class="qw-nav"><button class="btn gold" id="reportBackBtn">Back to My Results</button><button class="btn" id="reportDlPdf">Download Result PDF</button></div></div>';
      content.innerHTML = html;
      bindBackBar();
      $("reportBackBtn").addEventListener("click", function () { renderResults(); });
      $("reportDlPdf").addEventListener("click", function () { downloadResultPdf(j); });
    }).catch(function (err) {
      content.innerHTML = backBarHTML() + '<div class="card empty"><p>Could not load this report: ' + esc(err.message) + "</p></div>";
      bindBackBar();
    });
  }

  /* ==================== FEE & ADMISSION ==================== */
  function renderFee() {
    var html = backBarHTML() +
      '<div class="card fee-hero-light"><div style="display:flex; align-items:center; gap:0.8rem; margin-bottom:0.6rem;"><img src="assets/logo.png" alt="Rozgar Pakistan Update logo" width="52" height="52" style="border-radius:50%;" /><div><h3 style="margin:0;">Account Book — Fee &amp; Admission</h3><span style="color:var(--muted); font-size:0.9rem;">Your admission record and fee details</span></div></div>' +
      '<div class="fee-amount-light">' + (session.fee != null ? "Rs " + session.fee : "—") + '</div><span style="color:var(--muted);">One-time fee for ASF Preparation</span></div>' +
      '<div class="help-card"><h4>Your Fee Record</h4><table class="pattern-table">' +
      "<tr><td>Student</td><td><b>" + esc(session.name) + "</b></td></tr>" +
      "<tr><td>Username</td><td>" + esc(session.username) + "</td></tr>" +
      "<tr><td>Course</td><td>" + esc(courseName(session.course)) + "</td></tr>" +
      "<tr><td>Fee</td><td><b>" + (session.fee != null ? "Rs " + session.fee : "—") + "</b></td></tr>" +
      "<tr><td>Payment Status</td><td><b style='color:var(--green-text);'>" + esc(session.fee_status || "Paid") + "</b></td></tr>" +
      "<tr><td>Payment Method</td><td>" + esc(session.payment_method || "—") + "</td></tr>" +
      "</table></div>" +
      '<div class="help-card"><h4>How admission works</h4><ol class="steps-num">' +
      "<li>Join the WhatsApp channel of Rozgar Pakistan Update.</li>" +
      (session.fee != null ? "<li>Pay the fee of Rs " + session.fee + " by JazzCash / Easypaisa.</li>" : "") +
      "<li>Share the payment screenshot with the admin on WhatsApp.</li>" +
      "<li>The admin will create your account and send you your email and password.</li>" +
      "<li>Login with your email and password and start learning.</li>" +
      "</ol></div>" +
      '<div class="help-card"><h4>Fee Policy</h4><ul class="steps-num">' +
      (session.fee != null ? "<li>Rs " + session.fee + " is the one-time fee for the complete ASF preparation.</li>" : "") +
      "<li>Lectures, handouts, practice quizzes and mock tests are all included.</li>" +
      "<li>If you have a problem, contact the admin on WhatsApp.</li>" +
      "</ul></div>" +
      '<div style="display:flex; gap:0.6rem; flex-wrap:wrap;"><a class="btn gold" href="' + esc((socials.filter(function (s) { return s.key === "whatsapp"; })[0] || {}).url || "https://whatsapp.com/channel/0029Vb9YnAnI7Be6HjimDx3p") + '" target="_blank" rel="noopener">Open WhatsApp Channel</a>' +
      '<button class="btn ghost" id="feeHelp">Contact Admin</button></div>';
    $("content").innerHTML = html;
    bindBackBar();
    $("feeHelp").addEventListener("click", function () { showView("contact"); });
  }

  /* ==================== CONTACT ADMIN ==================== */
  // The Contact Admin button opens THIS view — never the Instructions tab.
  // Every link here is a verified live profile of @rozgarpakistanupdate.
  function contactLinksHTML() {
    var verified = {
      whatsapp: "https://whatsapp.com/channel/0029Vb9YnAnI7Be6HjimDx3p",
      facebook: "https://www.facebook.com/rozgarpakistanupdate",
      instagram: "https://www.instagram.com/rozgarpakistanupdate",
      tiktok: "https://www.tiktok.com/@rozgarpakistanupdate",
    };
    var byKey = {};
    socials.forEach(function (s) { if (s.key) byKey[s.key] = s.url; });
    function link(key, label) {
      var url = byKey[key] || verified[key];
      if (!url) return "";
      return '<a class="btn ' + (key === "whatsapp" ? "gold" : "ghost") + '" href="' + esc(url) + '" target="_blank" rel="noopener">' + label + "</a>";
    }
    return '<div style="display:flex; gap:0.6rem; flex-wrap:wrap;">' +
      link("whatsapp", "Open WhatsApp Channel") +
      link("facebook", "Facebook") +
      link("instagram", "Instagram") +
      link("tiktok", "TikTok") +
      "</div>";
  }
  function renderContact() {
    var html = backBarHTML() +
      '<div class="help-card"><h3>Contact Admin</h3><p>If you have a problem with login, payment or a lecture, contact the admin on the WhatsApp channel. For admissions and fee payment, message the admin with your payment screenshot.</p></div>' +
      '<div class="help-card"><h4>Contact &amp; Links</h4><p style="margin-bottom:0.9rem;">Rozgar Pakistan Update — all links are the official accounts:</p>' + contactLinksHTML() +
      '<p style="margin-top:0.9rem;">WhatsApp Channel: <a href="https://whatsapp.com/channel/0029Vb9YnAnI7Be6HjimDx3p" target="_blank" rel="noopener">Open channel</a><br>Facebook, Instagram and TikTok: @rozgarpakistanupdate</p></div>' +
      '<div class="help-card"><h4>Before you message</h4><ol class="steps-num"><li>Write your full name and username.</li><li>For fee payment, attach the payment screenshot.</li><li>For a lecture problem, write the subject and lecture name.</li></ol></div>';
    $("content").innerHTML = html;
    bindBackBar();
  }

  /* ==================== HELP / INSTRUCTIONS ==================== */
  function renderHelp() {
    var html = backBarHTML() +
      '<div class="help-card"><h3>Instructions</h3><p>Follow these steps to get the most out of your preparation.</p></div>' +
      '<div class="help-card"><h4>Daily Routine</h4><ol class="steps-num">' +
      "<li>Login every day and open Lecture Schedule.</li>" +
      "<li>Watch the lecture of the day (one lecture every day).</li>" +
      "<li>Read the handout of that lecture and revise the key points.</li>" +
      "<li>Attempt the lecture quiz — one attempt only.</li>" +
      "<li>At the end of the week, attempt the Weekly Quiz of the subject.</li>" +
      "<li>On Sundays, attempt the mock test of the subject.</li>" +
      "<li>At the end, attempt the Full Mock Test (50 MCQs, 30 minutes) and check your result.</li>" +
      "</ol></div>" +
      '<div class="help-card"><h4>Quiz Rules</h4><ol class="steps-num">' +
      "<li>Each lecture quiz can be attempted only once.</li>" +
      "<li>Select an answer, then press Done to lock it. You cannot change a locked answer.</li>" +
      "<li>Unanswered questions count as wrong.</li>" +
      "<li>When the timer ends, the test submits itself automatically.</li>" +
      "<li>The result shows your score, subject-wise marks and the correct answers.</li>" +
      "</ol></div>" +
      '<div class="help-card"><h4>Contact &amp; Links</h4><p style="margin-bottom:0.9rem;">Rozgar Pakistan Update — all links are the official accounts:</p>' + contactLinksHTML() + '<p style="margin-top:0.9rem;">WhatsApp Channel: <a href="https://whatsapp.com/channel/0029Vb9YnAnI7Be6HjimDx3p" target="_blank" rel="noopener">Open channel</a><br>Facebook, Instagram and TikTok: @rozgarpakistanupdate</p></div>';
    $("content").innerHTML = html;
    bindBackBar();
  }

  /* ==================== ADMIN PANEL ==================== */
  // Wipe the Add Student form. The browser's saved admin login keeps
  // autofilling into it (the admin username lands in the Full name field),
  // so the fields are cleared when the panel renders — at once, and again
  // a beat later in case the autofill lands after the render.
  function clearAddStudentForm() {
    ["admName", "admUsername", "admEmail", "admWhats", "admNotes", "admPass", "admShot"].forEach(function (id) {
      var el = $(id);
      if (el) el.value = "";
    });
    var pm = $("admPayMethod");
    if (pm) pm.value = "";
  }
  // Leaderboard is its own tab, admin only: students never see the tab,
  // the view redirects them to the dashboard, and /api/leaderboard
  // itself requires admin on the backend.
  function renderLeaderboard() {
    if (!session || session.role !== "admin") { showView("dashboard"); return; }
    var content = $("content");
    content.innerHTML = backBarHTML() + '<div class="card empty"><p>Loading leaderboard…</p></div>';
    bindBackBar();
    apiOrNull("/api/leaderboard").then(function (rows) {
      rows = rows || [];
      var html = backBarHTML() + '<div class="section-title"><h3>Leaderboard</h3><span class="chip">' + rows.length + ' students · admin only</span></div>' +
        '<div class="card" style="padding:1.2rem 1.3rem;"><p class="note" style="margin:0 0 0.8rem;">Students cannot see this. All quiz/mock marks of each student are combined into one row, so 5-MCQ and 10-MCQ quizzes do not rank separately.</p>' +
        (rows.length ? '<div class="table-wrap"><table class="sched-table"><tr><th style="text-align:left;">Rank</th><th style="text-align:left;">Student</th><th style="text-align:left;">Username</th><th>Tests</th><th>Total Marks</th><th>Percentage</th><th>Grade</th></tr>' +
          rows.map(function (r) {
            var pct = Number(r.percentage) || 0;
            return '<tr><td><b>#' + r.rank + '</b></td><td><b>' + esc(r.student_name || "") + '</b></td><td>' + esc(r.username || "") + '</td><td>' + r.tests_taken + '</td><td><b>' + r.score + "/" + r.total + '</b></td><td>' + pct + '%</td><td><b>' + gradeFor(pct) + '</b></td></tr>';
          }).join("") + "</table></div>" : '<p style="color:var(--muted); font-size:0.9rem; margin:0;">No results yet.</p>') + "</div>";
      content.innerHTML = html;
      bindBackBar();
    });
  }
  function renderAdmin() {
    if (!session || session.role !== "admin") { showView("dashboard"); return; }
    var content = $("content");
    content.innerHTML = backBarHTML() + '<div class="card empty"><p>Loading admin panel…</p></div>';
    bindBackBar();
    Promise.all([apiOrNull("/api/admin/students"), apiOrNull("/api/admin/results"), apiOrNull("/api/admin/settings"), apiOrNull("/api/admin/subject-mocks"), apiOrNull("/api/admin/quizzes"), apiOrNull("/api/assignments"), apiOrNull("/api/handouts"), apiOrNull("/api/admin/chat/settings"), apiOrNull("/api/admin/chat/messages?limit=30"), apiOrNull("/api/admin/login-logs")]).then(function (res) {
      var students = res[0] || [];
      var results = res[1] || [];
      var mockSettings = res[2] || {};
      var subjectMocks = res[3] || [];
      var customQuizzes = res[4] || [];
      var assignments = res[5] || [];
      var handouts = res[6] || [];
      var chatAdmin = res[7] || {};
      var chatRecent = res[8] || [];
      var loginLogs = res[9] || [];
      var chatSettingsAdmin = chatAdmin.settings || { announcement_only: false, slow_mode_seconds: 30 };
      var chatMutes = chatAdmin.mutes || [];
      var maxAtt = mockSettings.mock_max_attempts || 1;
      var html = backBarHTML() + '<div class="section-title"><h3>Admin Panel</h3><span class="chip">' + students.length + " students</span></div>" +
        '<div class="stat-grid three" style="margin-bottom:1rem;">' +
        '<div class="card stat"><span>Total Students</span><b>' + students.length + "</b></div>" +
        '<div class="card stat"><span>Active Accounts</span><b>' + students.filter(function (s) { return s.status === "Active"; }).length + "</b></div>" +
        '<div class="card stat"><span>Mock Tests Taken</span><b>' + results.filter(function (r) { return r.kind === "mock"; }).length + "</b></div></div>" +
        '<div class="card" style="margin-bottom:1rem; padding:1.2rem 1.3rem;"><h4 style="margin:0 0 0.8rem;">Data — everything saved in the LMS database</h4>' +
        '<div class="stat-grid four">' +
        '<div class="card stat"><span>Students</span><b>' + students.length + '</b></div>' +
        '<div class="card stat"><span>Active students</span><b>' + students.filter(function (s) { return s.status === "Active"; }).length + '</b></div>' +
        '<div class="card stat"><span>Quiz results</span><b>' + results.length + '</b></div>' +
        '<div class="card stat"><span>Assignments</span><b>' + assignments.length + '</b></div>' +
        '<div class="card stat"><span>Handouts</span><b>' + handouts.length + '</b></div>' +
        '<div class="card stat"><span>Custom quizzes</span><b>' + customQuizzes.length + '</b></div>' +
        '<div class="card stat"><span>Subject mocks</span><b>' + subjectMocks.length + '</b></div>' +
        '<div class="card stat"><span>Mock tests taken</span><b>' + results.filter(function (r) { return r.kind === "mock"; }).length + '</b></div></div>' +
        '<p class="note" style="margin:0.8rem 0 0;">Every list in this panel can be downloaded as CSV — use the Download CSV button on each list.</p></div>' +
        adminCollapseHTML("Recent Logins", loginLogs.length + " logins · admin only",
          '<p class="note" style="margin:0 0 0.8rem;">Who logged in, when, and from which device — latest 100 logins, newest first. Only you (admin) can see this.</p>' +
          (loginLogs.length ? '<div>' + loginLogs.map(function (lg) {
            return '<div class="quiz-row card" style="margin-bottom:0.5rem;"><div style="flex:1; min-width:200px;"><b>' + esc(lg.name || lg.username || "") + ' <span style="color:var(--muted); font-weight:400;">(' + esc(lg.username || "") + ')</span></b><span>' + fmtChatTime(lg.logged_in_at) + " · " + esc(lg.device || "Unknown device") + "</span></div></div>";
          }).join("") + "</div>" : '<p style="color:var(--muted); font-size:0.9rem; margin:0;">Abhi tak koi login record nahi hai.</p>')) +
        '<div class="card" style="margin-bottom:1rem; padding:1.2rem 1.3rem;"><h4 style="margin:0 0 0.4rem;">Full Mock Test — Opening Date &amp; Attempts</h4>' +
        '<p class="note" style="margin:0 0 0.8rem;">The Full Mock Test stays closed for students until the opening date you set here. Leave the date empty to keep it closed. Students see "Mock test [date] ko open hoga". Each student may take it up to the max attempts you set (default 1).</p>' +
        '<form id="adminMockForm" style="display:flex; gap:0.6rem; flex-wrap:wrap; align-items:center;"><input class="input" id="mockOpenDate" type="date" style="max-width:220px;" value="' + esc(mockSettings.mock_open_date || "") + '" /><label style="font-weight:700; font-size:0.9rem;">Max attempts <select class="input" id="mockMaxAtt" style="max-width:90px; display:inline-block; margin-left:0.3rem;"><option value="1"' + (maxAtt === 1 ? " selected" : "") + '>1</option><option value="2"' + (maxAtt === 2 ? " selected" : "") + '>2</option><option value="3"' + (maxAtt === 3 ? " selected" : "") + '>3</option></select></label><button class="btn gold" type="submit">Save</button><button class="btn ghost" type="button" id="mockClearDate">Clear — Keep Closed</button><span style="color:var(--muted); font-size:0.9rem;">' + (mockSettings.mock_open_date ? "Currently opens on " + fmtDate(mockSettings.mock_open_date) + "." : "Currently closed — no opening date set.") + "</span></form>" +
        '<form id="adminMockResetForm" style="display:flex; gap:0.6rem; flex-wrap:wrap; align-items:center; margin-top:0.9rem; border-top:1px solid var(--line); padding-top:0.9rem;"><span style="font-weight:700; font-size:0.9rem;">Reset a student\'s mock attempt:</span><select class="input" id="mockResetStudent" style="max-width:260px;">' + students.filter(function (s) { return s.role !== "admin"; }).map(function (s) { return '<option value="' + s.id + '">' + esc(s.name) + " (" + esc(s.username) + ")</option>"; }).join("") + '</select><button class="btn ghost" type="submit">Reset Mock Attempt</button><span style="color:var(--muted); font-size:0.88rem;">Deletes their mock attempt + mock result, so they can take it again.</span></form></div>' +
        '<div class="card" style="margin-bottom:1rem; padding:1.2rem 1.3rem;"><h4 style="margin:0 0 0.4rem;">Community Chat — Settings &amp; Moderation</h4>' +
        '<p class="note" style="margin:0 0 0.8rem;">Students chat by username (ID) only — no real names are shown. Links are blocked except YouTube video links; Rozgar Bot warns in the chat when a link is rejected.</p>' +
        '<form id="adminChatSettingsForm" style="display:flex; gap:0.6rem; flex-wrap:wrap; align-items:center;"><label style="font-weight:700; font-size:0.9rem;"><input type="checkbox" id="chatAnnounceOnly"' + (chatSettingsAdmin.announcement_only ? " checked" : "") + ' /> Announcement-only mode (sirf admin likh sakta hai)</label><label style="font-weight:700; font-size:0.9rem;">Slow mode <input class="input" id="chatSlowMode" type="number" min="0" max="300" value="' + (chatSettingsAdmin.slow_mode_seconds != null ? chatSettingsAdmin.slow_mode_seconds : 30) + '" style="max-width:90px; display:inline-block; margin-left:0.3rem;" /> sec</label><button class="btn gold" type="submit">Save</button></form>' +
        '<form id="adminChatMuteForm" style="display:flex; gap:0.6rem; flex-wrap:wrap; align-items:center; margin-top:0.9rem; border-top:1px solid var(--line); padding-top:0.9rem;"><span style="font-weight:700; font-size:0.9rem;">Mute a student:</span><select class="input" id="chatMuteStudent" style="max-width:240px;">' + students.filter(function (s) { return s.role !== "admin"; }).map(function (s) { return '<option value="' + s.id + '">' + esc(s.name) + " (" + esc(s.username) + ")</option>"; }).join("") + '</select><select class="input" id="chatMuteDuration"><option value="1">1 hour</option><option value="6">6 hours</option><option value="24">24 hours</option><option value="168">7 days</option></select><input class="input" id="chatMuteReason" placeholder="Reason (optional)" style="max-width:200px;" /><button class="btn gold" type="submit">Mute</button></form>' +
        (chatMutes.length ? '<div style="margin-top:0.8rem;">' + chatMutes.map(function (mu) {
          return '<div class="quiz-row card" style="margin-bottom:0.5rem;"><div style="flex:1; min-width:200px;"><b>' + esc(mu.username) + '</b><span>Muted until ' + new Date(mu.muted_until).toLocaleString() + (mu.reason ? " · " + esc(mu.reason) : "") + "</span></div>" + '<button class="btn small ghost" data-chat-unmute="' + mu.student_id + '">Unmute</button></div>';
        }).join("") + "</div>" : '<p style="color:var(--muted); font-size:0.9rem; margin:0.8rem 0 0;">Koi student mute nahi hai.</p>') +
        adminCollapseHTML("Recent chat messages", chatRecent.length + " messages · admin only",
          (chatRecent.length ? '<div>' + chatRecent.map(function (cm) {
            return '<div class="quiz-row card" style="margin-bottom:0.5rem;"><div style="flex:1; min-width:200px;"><b>' + esc(cm.display_id) + '</b><span>' + (cm.deleted_at ? "Deleted · " : "") + fmtChatTime(cm.created_at) + " · " + esc(chatReplyPreview(cm)) + "</span></div>" + (cm.deleted_at ? "" : '<button class="btn small ghost" data-chat-del="' + cm.id + '">Delete</button>') + "</div>";
          }).join("") + "</div>" : '<p style="color:var(--muted); font-size:0.9rem; margin:0;">Chat mein abhi koi message nahi hai.</p>')) + "</div>" +
        '<div class="card" style="margin-bottom:1rem; padding:1.2rem 1.3rem;"><div class="row-head"><h4 style="margin:0;">Subject Mock Tests</h4><button class="btn small gold" id="exportSubMocksCsv">Download CSV</button></div>' +
        '<p class="note" style="margin:0.8rem 0;">Create a mock test for one subject. Questions come from that subject\'s question bank. Leave the date empty to open it at once; choose students or leave it on "All students".</p>' +
        '<form id="adminSubMockForm" class="form-grid"><input class="input" id="smTitle" placeholder="Mock title * (e.g. English Mock Test 1)" required /><select class="input" id="smSubject">' + orderedSubjects(subjects).map(function (s) { return '<option value="' + s.id + '">' + s.name + "</option>"; }).join("") + '</select><input class="input" id="smCount" type="number" min="1" max="200" value="10" placeholder="Question count" /><input class="input" id="smDate" type="date" /><select class="input" id="smMaxAtt"><option value="1">Max attempts: 1</option><option value="2">Max attempts: 2</option><option value="3">Max attempts: 3</option></select><select class="input" id="smAssign" multiple size="3" title="Hold Ctrl to select more than one — empty means all students">' + students.filter(function (s) { return s.role !== "admin"; }).map(function (s) { return '<option value="' + s.id + '">' + esc(s.name) + " (" + esc(s.username) + ")</option>"; }).join("") + '</select><button class="btn gold" type="submit">Create Subject Mock</button></form>' +
        '<p class="note">Assign: leave the student list empty for all students, or select specific students (hold Ctrl/Cmd to pick more than one).</p>' +
        (subjectMocks.length ? '<div style="margin-top:0.8rem;">' + subjectMocks.map(function (m) {
          var s = getSubject(m.subject_id);
          var assignedNames = !(m.assigned_to && m.assigned_to.length) ? "All students" : m.assigned_to.map(function (id) { var st = students.filter(function (x) { return x.id === id; })[0]; return st ? st.name : id; }).map(esc).join(", ");
          return '<div class="quiz-row card" style="margin-bottom:0.5rem;"><div style="flex:1; min-width:200px;"><b>' + esc(m.title) + '</b><span>' + esc(s ? s.name : m.subject_id) + ' · ' + m.question_count + ' MCQs · Attempts allowed: ' + m.max_attempts + '</span><span> · ' + (m.open_date ? "Opens " + fmtDate(m.open_date) : "Open now") + ' · Assigned: ' + assignedNames + ' · ' + (m.students_attempted || 0) + ' attempted</span></div>' + '<label style="font-size:0.85rem; font-weight:700;">Opens <input class="input" type="date" data-mock-date="' + m.id + '" value="' + esc(m.open_date ? String(m.open_date).split("T")[0] : "") + '" style="max-width:160px; display:inline-block; margin-left:0.2rem;" /></label><button class="btn small gold" data-mock-date-save="' + m.id + '">Save date</button><button class="btn small ghost" data-del-submock="' + m.id + '" data-title="' + esc(m.title) + '">Delete</button></div>';
        }).join("") + "</div>" : '<p style="color:var(--muted); font-size:0.9rem; margin:0.8rem 0 0;">No subject mock tests yet.</p>') + "</div>" +
        '<div class="card" style="margin-bottom:1rem; padding:1.2rem 1.3rem;"><h4 style="margin:0 0 0.8rem;">Add Student</h4>' +
        '<form id="adminAddForm" class="form-grid" autocomplete="off"><input class="input" id="admName" placeholder="Full name *" required autocomplete="off" /><input class="input" id="admUsername" placeholder="Username (no spaces) *" required autocomplete="off" /><input class="input" id="admEmail" type="email" placeholder="Email" autocomplete="off" /><input class="input" id="admWhats" placeholder="WhatsApp number" autocomplete="off" /><input class="input" id="admNotes" placeholder="Notes (optional)" autocomplete="off" /><select class="input" id="admPayMethod"><option value="">Payment method — not set</option><option>JazzCash</option><option>Easypaisa</option><option>Bank transfer</option><option>Cash</option></select>' +
        '<div class="pw-wrap"><input class="input" id="admPass" type="password" placeholder="Password *" required autocomplete="new-password" /><button class="pw-eye" type="button" id="admPassEye" aria-label="Show password">&#128065;</button></div>' +
        '<p class="note" style="grid-column:1/-1; margin:-0.2rem 0 0;">Password must be at least 8 characters, with one capital letter, one number and one special character (e.g. @).</p>' +
        '<p class="note err" id="admPassErr" style="grid-column:1/-1; display:none;"></p>' +
        '<label class="note" style="grid-column:1/-1;">Payment screenshot (image, under 3 MB)<br /><input class="input" id="admShot" type="file" accept="image/*" style="margin-top:0.3rem;" /></label>' +
        '<button class="btn gold" type="submit">Add Student</button></form>' +
        '<p class="note">New accounts are created Active. The student can log in from any device with the username/email and password you set — the account lives in the database, not on one phone.</p></div>' +
        adminCollapseHTML("Students", students.length + " accounts · admin only",
          '<div class="row-head"><h4 style="margin:0;">Student List</h4><button class="btn small gold" id="exportStudentsCsv">Download CSV</button></div>' +
          '<input class="input admin-search" id="adminStudentSearch" type="search" placeholder="Search student by name, username or email…" style="margin:0.8rem 0;" />' +
          '<div class="table-wrap"><table class="sched-table"><thead><tr><th style="text-align:left;">Student</th><th style="text-align:left;">Username / Email</th><th style="text-align:left;">Password</th><th style="text-align:left;">Course</th><th style="text-align:left;">Notes</th><th style="text-align:left;">Fee</th><th style="text-align:left;">Screenshot</th><th>Status</th><th style="text-align:right;">Actions</th></tr></thead><tbody id="adminStudentsBody">' +
        students.map(function (s) {
          return '<tr data-student-search="' + esc((s.name + " " + s.username + " " + (s.email || "")).toLowerCase()) + '"><td><b>' + esc(s.name) + "</b>" + (s.whatsapp ? "<br><span style='color:var(--muted); font-size:0.85rem;'>" + esc(s.whatsapp) + "</span>" : "") + "</td><td>" + esc(s.username) + "<br><span style='color:var(--muted); font-size:0.85rem;'>" + esc(s.email || "—") + "</span></td><td data-pw-cell=\"" + s.id + "\">" + (s.password_plain ? '<span data-pw-text="' + s.id + '">••••••</span> <button class="btn small ghost" type="button" data-pw-eye="' + s.id + '" data-pw="' + esc(s.password_plain) + '" aria-label="Show password">👁</button>' : "—") + "</td><td>" + esc(s.course || "asf") + "</td><td>" + esc(s.notes || "—") + "</td><td>" + (s.fee != null ? "Rs " + s.fee : "—") + (s.payment_method ? "<br><span style='color:var(--muted); font-size:0.85rem;'>" + esc(s.payment_method) + "</span>" : "") + "</td><td>" + (s.screenshot_url ? '<a href="' + esc(s.screenshot_url) + '" target="_blank" rel="noopener"><img src="' + esc(s.screenshot_url) + '" alt="Payment screenshot" style="width:44px; height:44px; object-fit:cover; border-radius:6px; border:1px solid var(--line); vertical-align:middle;" /></a>' : "—") + '</td><td><label class="switch"><input type="checkbox" data-student-switch="' + s.id + '"' + (s.status === "Active" ? " checked" : "") + (s.role === "admin" ? " disabled" : "") + ' /><i></i></label><br><span class="chip' + (s.status === "Active" ? " gold" : "") + '">' + esc(s.status) + '</span></td><td style="text-align:right;"><button class="btn small ghost" data-pw-change="' + s.id + '" data-name="' + esc(s.name) + '">Change password</button>' + (s.role === "admin" ? ' <span style="color:var(--muted); font-size:0.85rem;">Admin</span>' : ' <button class="btn small ghost" data-del-student="' + s.id + '" data-name="' + esc(s.name) + '">Delete</button>') + "</td></tr>";
        }).join("") + "</tbody></table></div>") +
        '<div class="card" style="margin-bottom:1rem; padding:1.2rem 1.3rem;"><h4 style="margin:0 0 0.8rem;">Add Assignment</h4>' +
        '<form id="adminAssignForm" class="form-grid"><input class="input" id="asgTitle" placeholder="Assignment title *" required /><select class="input" id="asgSubject"><option value="">General</option>' + orderedSubjects(subjects).map(function (s) { return '<option value="' + s.id + '">' + s.name + "</option>"; }).join("") + '</select><label class="note">Start date<br /><input class="input" id="asgStart" type="date" style="margin-top:0.3rem;" /></label><label class="note">Due date<br /><input class="input" id="asgDue" type="date" style="margin-top:0.3rem;" /></label><input class="input" id="asgFile" placeholder="File link (Drive link, optional)" /><input class="input" id="asgDetail" placeholder="Details (optional)" /><label class="note" style="grid-column:1/-1;">Upload a file from this device (PDF/image, under 3 MB) — or paste a link above; either one is fine<br /><input class="input" id="asgUpload" type="file" accept=".pdf,image/*" style="margin-top:0.3rem;" /></label><button class="btn gold" type="submit">Add Assignment</button></form>' +
        '<div class="row-head" style="margin-top:1rem;"><h4 style="margin:0;">Assignments</h4><button class="btn small gold" id="exportAssignmentsCsv">Download CSV</button></div>' +
        (assignments.length ? '<div style="margin-top:0.8rem;">' + assignments.map(function (a) {
          var s = getSubject(a.subject_id);
          return '<div class="quiz-row card" style="margin-bottom:0.5rem;"><div style="flex:1; min-width:200px;"><b>' + esc(a.title) + '</b><span>' + esc(s ? s.name : (a.subject_id || "General")) + (a.start_date ? " · Start " + fmtDate(a.start_date) : "") + (a.due_date ? " · Due " + fmtDate(a.due_date) : "") + (a.file_url ? " · File attached" : "") + "</span></div>" + '<button class="btn small ghost" data-del-assignment="' + a.id + '" data-title="' + esc(a.title) + '">Delete</button></div>';
        }).join("") + "</div>" : '<p style="color:var(--muted); font-size:0.9rem; margin:0.8rem 0 0;">No assignments yet.</p>') + "</div>" +
        '<div class="card" style="margin-bottom:1rem; padding:1.2rem 1.3rem;"><h4 style="margin:0 0 0.4rem;">Add Quiz</h4>' +
        '<p class="note" style="margin:0 0 0.8rem;">Create an MCQ quiz for one subject. Each question has 4 options and one correct answer. Students see it in that subject\'s Quizzes list — one attempt only, with the same review screen as other quizzes.</p>' +
        '<form id="adminQuizForm" class="form-grid"><input class="input" id="cqTitle" placeholder="Quiz title * (e.g. English Grammar Quiz 1)" required /><select class="input" id="cqSubject">' + orderedSubjects(subjects).map(function (s) { return '<option value="' + s.id + '">' + s.name + "</option>"; }).join("") + '</select></form>' +
        '<div id="cqQuestions"></div>' +
        '<div style="display:flex; gap:0.6rem; flex-wrap:wrap; margin-top:0.8rem;"><button class="btn ghost" type="button" id="cqAddQ">Add another question</button><button class="btn gold" type="button" id="cqSubmit">Create Quiz</button></div>' +
        '<div class="row-head" style="margin-top:1rem;"><h4 style="margin:0;">Quizzes</h4><button class="btn small gold" id="exportQuizzesCsv">Download CSV</button></div>' +
        (customQuizzes.length ? '<div style="margin-top:0.8rem;">' + customQuizzes.map(function (q) {
          var s = getSubject(q.subject_id);
          return '<div class="quiz-row card" style="margin-bottom:0.5rem;"><div style="flex:1; min-width:200px;"><b>' + esc(q.title) + '</b><span>' + esc(s ? s.name : q.subject_id) + " · " + q.question_count + " questions · One attempt</span></div>" + '<button class="btn small ghost" data-del-quiz="' + q.id + '" data-title="' + esc(q.title) + '">Delete</button></div>';
        }).join("") + "</div>" : '<p style="color:var(--muted); font-size:0.9rem; margin:0.8rem 0 0;">No custom quizzes yet.</p>') + "</div>" +
        '<div class="card" style="margin-bottom:1rem; padding:1.2rem 1.3rem;"><h4 style="margin:0 0 0.8rem;">Add Handout</h4>' +
        '<form id="adminHandoutForm" class="form-grid"><input class="input" id="hndTitle" placeholder="Handout title *" required /><select class="input" id="hndSubject">' + orderedSubjects(subjects).map(function (s) { return '<option value="' + s.id + '">' + s.name + "</option>"; }).join("") + '</select><input class="input" id="hndFile" placeholder="File URL (Drive link)" /><label class="note" style="grid-column:1/-1;">Upload a file from this device (PDF/image, under 3 MB)<br /><input class="input" id="hndUpload" type="file" accept=".pdf,image/*" style="margin-top:0.3rem;" /></label><button class="btn gold" type="submit">Add Handout</button></form>' +
        '<p class="note">Upload a file from this device, or paste a Google Drive link — one of the two is required. The LMS stores the file or the link.</p>' +
        '<div class="row-head" style="margin-top:1rem;"><h4 style="margin:0;">Handouts</h4><button class="btn small gold" id="exportHandoutsCsv">Download CSV</button></div>' +
        (handouts.length ? '<div style="margin-top:0.8rem;">' + handouts.map(function (h) {
          var s = getSubject(h.subject_id);
          return '<div class="quiz-row card" style="margin-bottom:0.5rem;"><div style="flex:1; min-width:200px;"><b>' + esc(h.title) + '</b><span>' + esc(s ? s.name : h.subject_id) + (h.file_url ? (h.file_url.indexOf("data:") === 0 ? " · Uploaded file" : ' · <a href="' + esc(h.file_url) + '" target="_blank" rel="noopener">Open file</a>') : "") + "</span></div>" + '<button class="btn small ghost" data-del-handout="' + h.id + '" data-title="' + esc(h.title) + '">Delete</button></div>';
        }).join("") + "</div>" : '<p style="color:var(--muted); font-size:0.9rem; margin:0.8rem 0 0;">No admin handouts yet.</p>') + "</div>" +
        adminCollapseHTML("Results", results.length + " results · admin only",
          '<div class="row-head"><h4 style="margin:0;">All Results</h4><button class="btn small gold" id="exportResultsCsv">Download CSV</button></div>' +
          '<input class="input admin-search" id="adminResultSearch" type="search" placeholder="Search by student name, username or test…" style="margin:0.8rem 0;" />' +
          '<div class="table-wrap"><table class="sched-table"><thead><tr><th style="text-align:left;">Student</th><th style="text-align:left;">Username</th><th style="text-align:left;">Test</th><th>Marks</th><th>Percentage</th><th>Grade</th><th>Date</th></tr></thead><tbody id="adminResultsBody">' +
          (results.map(function (r) {
            var pct = r.total ? Math.round((r.score / r.total) * 100) : 0;
            var searchText = ((r.student_name || "") + " " + (r.username || "") + " " + resultDisplayTitle(r)).toLowerCase();
            return '<tr data-result-search="' + esc(searchText) + '"><td><b>' + esc(r.student_name || "") + '</b></td><td>' + esc(r.username || "") + '</td><td>' + esc(resultDisplayTitle(r)) + '</td><td><b>' + r.score + "/" + r.total + '</b></td><td>' + pct + '%</td><td><b>' + gradeFor(pct) + '</b></td><td>' + new Date(r.taken_at).toLocaleDateString() + "</td></tr>";
          }).join("") || '<tr><td colspan="7" style="color:var(--muted);">No results yet.</td></tr>') +
          '</tbody></table></div><p class="note" id="adminResultSearchEmpty" style="display:none; margin:0.8rem 0 0;">No matching result.</p>');
      content.innerHTML = html;
      bindBackBar();
      clearAddStudentForm();
      setTimeout(clearAddStudentForm, 50);
      $("adminAddForm").addEventListener("submit", function (e) {
        e.preventDefault();
        var errBox = $("admPassErr");
        var pw = $("admPass").value;
        var pwErr = passwordError(pw);
        if (pwErr) {
          errBox.textContent = pwErr;
          errBox.style.display = "block";
          return;
        }
        errBox.style.display = "none";
        var body = { name: $("admName").value.trim(), username: $("admUsername").value.trim(), email: $("admEmail").value.trim(), whatsapp: $("admWhats").value.trim(), password: pw, course: "asf", notes: $("admNotes").value.trim(), payment_method: $("admPayMethod").value };
        if (!body.name || !body.username || !body.password) { toast("Name, username and password are required."); return; }
        var file = $("admShot").files && $("admShot").files[0];
        function send() {
          api("/api/admin/students", { method: "POST", body: body }).then(function () { toast("Student added: " + body.name); renderAdmin(); }).catch(function (err) { toast(err.message); });
        }
        if (file) {
          if (file.size > 3 * 1024 * 1024) { toast("Screenshot must be under 3 MB."); return; }
          var reader = new FileReader();
          reader.onload = function () { body.screenshot = reader.result; send(); };
          reader.onerror = function () { toast("Could not read the screenshot file."); };
          reader.readAsDataURL(file);
        } else { send(); }
      });
      // Password eye toggle — the password is visible while the admin sets it.
      $("admPassEye").addEventListener("click", function () {
        var f = $("admPass");
        var show = f.type === "password";
        f.type = show ? "text" : "password";
        this.textContent = show ? "🙈" : "👁";
        this.setAttribute("aria-label", show ? "Hide password" : "Show password");
      });
      content.querySelectorAll("[data-student-switch]").forEach(function (sw) {
        sw.addEventListener("change", function () {
          var id = sw.getAttribute("data-student-switch");
          var next = sw.checked ? "Active" : "Inactive";
          api("/api/admin/students/" + id, { method: "PATCH", body: { status: next } }).then(function () { toast("Student access " + next.toLowerCase() + "."); renderAdmin(); }).catch(function (err) { toast(err.message); renderAdmin(); });
        });
      });
      content.querySelectorAll("[data-del-student]").forEach(function (b) {
        b.addEventListener("click", function () {
          var id = b.getAttribute("data-del-student");
          openConfirm("Delete student <b>" + esc(b.getAttribute("data-name")) + "</b>? Their results will also be deleted.", "Yes, Delete", function () {
            api("/api/admin/students/" + id, { method: "DELETE" }).then(function () { toast("Student deleted."); renderAdmin(); }).catch(function (err) { toast(err.message); });
          }, "Delete karein?", "No, cancel");
        });
      });
      $("exportStudentsCsv").addEventListener("click", function () {
        downloadCsv("students.csv", [["Name", "Username", "Email", "Password", "Course", "Status", "WhatsApp", "Notes", "Fee", "Payment Method", "Screenshot", "Joined"]].concat(students.map(function (s) { return [s.name, s.username, s.email || "", s.password_plain || "", s.course || "", s.status, s.whatsapp || "", s.notes || "", s.fee != null ? s.fee : "", s.payment_method || "", s.screenshot_url ? "Yes" : "No", s.created_at || ""]; })));
      });
      $("exportResultsCsv").addEventListener("click", function () {
        downloadCsv("results.csv", [["Student", "Username", "Test", "Score", "Total", "Date"]].concat(results.map(function (r) { return [r.student_name || "", r.username || "", resultDisplayTitle(r), r.score, r.total, r.taken_at || ""]; })));
      });
      var studentSearch = $("adminStudentSearch");
      if (studentSearch) studentSearch.addEventListener("input", function () {
        var q = studentSearch.value.trim().toLowerCase();
        content.querySelectorAll("[data-student-search]").forEach(function (row) {
          row.style.display = !q || row.getAttribute("data-student-search").indexOf(q) >= 0 ? "" : "none";
        });
      });
      var resultSearch = $("adminResultSearch");
      if (resultSearch) resultSearch.addEventListener("input", function () {
        var q = resultSearch.value.trim().toLowerCase();
        var visible = 0;
        content.querySelectorAll("[data-result-search]").forEach(function (row) {
          var show = !q || row.getAttribute("data-result-search").indexOf(q) >= 0;
          row.style.display = show ? "" : "none";
          if (show) visible++;
        });
        var empty = $("adminResultSearchEmpty");
        if (empty) empty.style.display = visible ? "none" : "block";
      });
      $("exportSubMocksCsv").addEventListener("click", function () {
        downloadCsv("subject-mocks.csv", [["Title", "Subject", "Questions", "Max attempts", "Open date", "Assigned", "Attempted"]].concat(subjectMocks.map(function (m) { var s = getSubject(m.subject_id); var names = !(m.assigned_to && m.assigned_to.length) ? "All students" : m.assigned_to.map(function (id) { var st = students.filter(function (x) { return x.id === id; })[0]; return st ? st.name : id; }).join("; "); return [m.title, s ? s.name : m.subject_id, m.question_count, m.max_attempts, m.open_date || "", names, m.students_attempted || 0]; })));
      });
      $("exportAssignmentsCsv").addEventListener("click", function () {
        downloadCsv("assignments.csv", [["Title", "Subject", "Type", "Start date", "Due date", "File", "Details", "Created"]].concat(assignments.map(function (a) { var s = getSubject(a.subject_id); return [a.title, s ? s.name : (a.subject_id || "General"), a.type || "", a.start_date || "", a.due_date || "", a.file_url || "", a.detail || "", a.created_at || ""]; })));
      });
      $("exportQuizzesCsv").addEventListener("click", function () {
        downloadCsv("custom-quizzes.csv", [["Title", "Subject", "Questions", "Created"]].concat(customQuizzes.map(function (q) { var s = getSubject(q.subject_id); return [q.title, s ? s.name : q.subject_id, q.question_count, q.created_at || ""]; })));
      });
      $("exportHandoutsCsv").addEventListener("click", function () {
        downloadCsv("handouts.csv", [["Title", "Subject", "File URL", "Created"]].concat(handouts.map(function (h) { var s = getSubject(h.subject_id); return [h.title, s ? s.name : h.subject_id, h.file_url || "", h.created_at || ""]; })));
      });
      // Password eye toggle — the admin can reveal a student's password.
      content.querySelectorAll("[data-pw-eye]").forEach(function (b) {
        b.addEventListener("click", function () {
          var id = b.getAttribute("data-pw-eye");
          var span = content.querySelector('[data-pw-text="' + id + '"]');
          if (!span) return;
          var showing = b.getAttribute("data-showing") === "1";
          if (showing) { span.textContent = "••••••"; b.textContent = "👁"; b.setAttribute("data-showing", "0"); }
          else { span.textContent = b.getAttribute("data-pw"); b.textContent = "🙈"; b.setAttribute("data-showing", "1"); }
        });
      });
      // Change password — inline editor in the password cell, same policy
      // as account creation. Works for every row, including the admin row.
      content.querySelectorAll("[data-pw-change]").forEach(function (b) {
        b.addEventListener("click", function () {
          var id = b.getAttribute("data-pw-change");
          var cell = content.querySelector('[data-pw-cell="' + id + '"]');
          if (!cell) return;
          cell.innerHTML = '<input class="input" type="password" autocomplete="new-password" placeholder="New password" style="max-width:150px;" /> <button class="btn small gold" type="button" data-pw-save="' + id + '">Save</button> <button class="btn small ghost" type="button" data-pw-cancel>Cancel</button><br /><span style="color:var(--muted); font-size:0.8rem;">8+ chars, 1 capital, 1 number, 1 special (@)</span>';
          var input = cell.querySelector("input");
          input.focus();
          cell.querySelector("[data-pw-save]").addEventListener("click", function () {
            var err = passwordError(input.value);
            if (err) { toast(err); return; }
            api("/api/admin/students/" + id + "/reset-password", { method: "POST", body: { password: input.value } }).then(function () { toast("Password changed."); renderAdmin(); }).catch(function (err) { toast(err.message); });
          });
          cell.querySelector("[data-pw-cancel]").addEventListener("click", function () { renderAdmin(); });
        });
      });
      $("adminMockForm").addEventListener("submit", function (e) {
        e.preventDefault();
        var d = $("mockOpenDate").value;
        var maxAtt = parseInt($("mockMaxAtt").value, 10) || 1;
        api("/api/admin/settings", { method: "POST", body: { mock_open_date: d || null, mock_max_attempts: maxAtt } }).then(function () { toast(d ? "Mock test will open on " + fmtDate(d) + " (" + maxAtt + " attempt" + (maxAtt > 1 ? "s" : "") + ")." : "Mock test is closed."); renderAdmin(); }).catch(function (err) { toast(err.message); });
      });
      $("mockClearDate").addEventListener("click", function () {
        api("/api/admin/settings", { method: "POST", body: { mock_open_date: null } }).then(function () { toast("Mock test is closed."); renderAdmin(); }).catch(function (err) { toast(err.message); });
      });
      // ---- Community Chat: settings, timed mute, moderation ----
      $("adminChatSettingsForm").addEventListener("submit", function (e) {
        e.preventDefault();
        var slow = parseInt($("chatSlowMode").value, 10);
        if (!Number.isFinite(slow)) slow = 30;
        api("/api/admin/chat/settings", { method: "POST", body: { announcement_only: $("chatAnnounceOnly").checked, slow_mode_seconds: slow } }).then(function () { toast("Chat settings saved."); renderAdmin(); }).catch(function (err) { toast(err.message); });
      });
      $("adminChatMuteForm").addEventListener("submit", function (e) {
        e.preventDefault();
        var sid = $("chatMuteStudent").value;
        if (!sid) { toast("Student select karein."); return; }
        api("/api/admin/chat/mute", { method: "POST", body: { student_id: sid, duration_hours: parseInt($("chatMuteDuration").value, 10) || 1, reason: $("chatMuteReason").value.trim() } }).then(function (r) { toast(r.username + " muted for " + r.muted_hours + " hour" + (r.muted_hours > 1 ? "s" : "") + "."); renderAdmin(); }).catch(function (err) { toast(err.message); });
      });
      content.querySelectorAll("[data-chat-unmute]").forEach(function (b) {
        b.addEventListener("click", function () {
          api("/api/admin/chat/mute/" + b.getAttribute("data-chat-unmute"), { method: "DELETE" }).then(function () { toast("Student unmuted."); renderAdmin(); }).catch(function (err) { toast(err.message); });
        });
      });
      content.querySelectorAll("[data-chat-del]").forEach(function (b) {
        b.addEventListener("click", function () {
          openConfirm("Delete this chat message?", "Yes, Delete", function () {
            api("/api/chat/messages/" + b.getAttribute("data-chat-del"), { method: "DELETE" }).then(function () { toast("Chat message deleted."); renderAdmin(); }).catch(function (err) { toast(err.message); });
          }, "Delete karein?", "No, cancel");
        });
      });
      $("adminMockResetForm").addEventListener("submit", function (e) {
        e.preventDefault();
        var sid = $("mockResetStudent").value;
        var sel = $("mockResetStudent");
        var label = sel.options[sel.selectedIndex] ? sel.options[sel.selectedIndex].text : "this student";
        openConfirm("Reset the Full Mock Test attempt for <b>" + esc(label) + "</b>? They will be able to take the mock test again.", "Yes, Reset", function () {
          api("/api/admin/mock/reset", { method: "POST", body: { student_id: sid } }).then(function (r) { toast("Mock attempt reset — " + (r.deleted_attempts || 0) + " attempt(s) and " + (r.deleted_results || 0) + " result(s) removed."); renderAdmin(); }).catch(function (err) { toast(err.message); });
        });
      });
      $("adminSubMockForm").addEventListener("submit", function (e) {
        e.preventDefault();
        var title = $("smTitle").value.trim();
        var count = parseInt($("smCount").value, 10) || 10;
        var assigned = Array.prototype.slice.call($("smAssign").selectedOptions || []).map(function (o) { return o.value; });
        if (!title) { toast("Title is required."); return; }
        api("/api/admin/subject-mocks", { method: "POST", body: { title: title, subject_id: $("smSubject").value, question_count: count, open_date: $("smDate").value || null, max_attempts: parseInt($("smMaxAtt").value, 10) || 1, assigned_to: assigned } }).then(function () { toast("Subject mock test created."); renderAdmin(); }).catch(function (err) { toast(err.message); });
      });
      content.querySelectorAll("[data-del-submock]").forEach(function (b) {
        b.addEventListener("click", function () {
          openConfirm("Delete subject mock test <b>" + esc(b.getAttribute("data-title")) + "</b>? Attempts and results for it will also be deleted.", "Yes, Delete", function () {
            api("/api/admin/subject-mocks/" + b.getAttribute("data-del-submock"), { method: "DELETE" }).then(function () { toast("Subject mock test deleted."); renderAdmin(); }).catch(function (err) { toast(err.message); });
          }, "Delete karein?", "No, cancel");
        });
      });
      // Per-mock open date: changing the date closes or reopens the mock
      // at once (the backend reads the same column for the date gate).
      content.querySelectorAll("[data-mock-date-save]").forEach(function (b) {
        b.addEventListener("click", function () {
          var id = b.getAttribute("data-mock-date-save");
          var input = content.querySelector('[data-mock-date="' + id + '"]');
          var d = input ? input.value : "";
          api("/api/admin/subject-mocks/" + id, { method: "PATCH", body: { open_date: d || null } }).then(function () { toast(d ? "Mock test will open on " + fmtDate(d) + "." : "Mock test opens at once."); renderAdmin(); }).catch(function (err) { toast(err.message); });
        });
      });
      // ---- Add Quiz builder: 2 question blocks to start, up to 20 ----
      var cqCount = 0;
      function cqBlock(n) {
        return '<div class="quiz-block" data-qblock><b>Question ' + n + '</b>' +
          '<input class="input" data-qtext placeholder="Question ' + n + ' *" />' +
          '<input class="input" data-opt="0" placeholder="Option A *" /><input class="input" data-opt="1" placeholder="Option B *" />' +
          '<input class="input" data-opt="2" placeholder="Option C *" /><input class="input" data-opt="3" placeholder="Option D *" />' +
          '<label class="note">Correct answer <select class="input" data-qans style="max-width:120px; display:inline-block; margin-left:0.3rem;"><option value="0">A</option><option value="1">B</option><option value="2">C</option><option value="3">D</option></select></label></div>';
      }
      function cqAddBlock() {
        if (cqCount >= 20) { toast("A quiz can have up to 20 questions."); return; }
        cqCount += 1;
        $("cqQuestions").insertAdjacentHTML("beforeend", cqBlock(cqCount));
      }
      cqAddBlock(); cqAddBlock();
      $("cqAddQ").addEventListener("click", cqAddBlock);
      $("cqSubmit").addEventListener("click", function () {
        var title = $("cqTitle").value.trim();
        if (!title) { toast("Quiz title is required."); return; }
        var questions = [];
        var bad = null;
        content.querySelectorAll("[data-qblock]").forEach(function (block, i) {
          var q = block.querySelector("[data-qtext]").value.trim();
          var opts = [0, 1, 2, 3].map(function (n) { return block.querySelector('[data-opt="' + n + '"]').value.trim(); });
          var ans = parseInt(block.querySelector("[data-qans]").value, 10);
          if (!q || opts.some(function (o) { return !o; })) { bad = i + 1; }
          questions.push({ question: q, options: opts, answer: ans });
        });
        if (bad) { toast("Question " + bad + " is incomplete — every question needs text and 4 options."); return; }
        api("/api/admin/quizzes", { method: "POST", body: { title: title, subject_id: $("cqSubject").value, questions: questions } }).then(function () { toast("Quiz created: " + title); renderAdmin(); }).catch(function (err) { toast(err.message); });
      });
      content.querySelectorAll("[data-del-quiz]").forEach(function (b) {
        b.addEventListener("click", function () {
          openConfirm("Delete quiz <b>" + esc(b.getAttribute("data-title")) + "</b>? Attempts and results for it will also be deleted.", "Yes, Delete", function () {
            api("/api/admin/quizzes/" + b.getAttribute("data-del-quiz"), { method: "DELETE" }).then(function () { toast("Quiz deleted."); renderAdmin(); }).catch(function (err) { toast(err.message); });
          }, "Delete karein?", "No, cancel");
        });
      });
      $("adminAssignForm").addEventListener("submit", function (e) {
        e.preventDefault();
        var body = { title: $("asgTitle").value.trim(), subject: $("asgSubject").value, start_date: $("asgStart").value || null, due_date: $("asgDue").value || null, file_url: $("asgFile").value.trim(), detail: $("asgDetail").value.trim() };
        if (!body.title) { toast("Title is required."); return; }
        var file = $("asgUpload").files && $("asgUpload").files[0];
        function sendAssign() {
          api("/api/admin/assignments", { method: "POST", body: body }).then(function () { toast("Assignment added."); renderAdmin(); }).catch(function (err) { toast(err.message); });
        }
        if (file) {
          // An uploaded file wins over the pasted link when both are given.
          if (file.size > 3 * 1024 * 1024) { toast("File must be under 3 MB."); return; }
          var reader = new FileReader();
          reader.onload = function () { body.file_url = reader.result; sendAssign(); };
          reader.onerror = function () { toast("Could not read the file."); };
          reader.readAsDataURL(file);
        } else { sendAssign(); }
      });
      content.querySelectorAll("[data-del-assignment]").forEach(function (b) {
        b.addEventListener("click", function () {
          openConfirm("Delete assignment <b>" + esc(b.getAttribute("data-title")) + "</b>?", "Yes, Delete", function () {
            api("/api/admin/assignments/" + b.getAttribute("data-del-assignment"), { method: "DELETE" }).then(function () { toast("Assignment deleted."); renderAdmin(); }).catch(function (err) { toast(err.message); });
          }, "Delete karein?", "No, cancel");
        });
      });
      $("adminHandoutForm").addEventListener("submit", function (e) {
        e.preventDefault();
        var body = { title: $("hndTitle").value.trim(), subject: $("hndSubject").value, file_url: $("hndFile").value.trim() };
        if (!body.title) { toast("Title is required."); return; }
        var file = $("hndUpload").files && $("hndUpload").files[0];
        function sendHandout() {
          if (!body.file_url) { toast("Upload a file or paste a Drive link."); return; }
          api("/api/admin/handouts", { method: "POST", body: body }).then(function () { toast("Handout added."); renderAdmin(); }).catch(function (err) { toast(err.message); });
        }
        if (file) {
          if (file.size > 3 * 1024 * 1024) { toast("File must be under 3 MB."); return; }
          var reader = new FileReader();
          reader.onload = function () { body.file_url = reader.result; sendHandout(); };
          reader.onerror = function () { toast("Could not read the file."); };
          reader.readAsDataURL(file);
        } else { sendHandout(); }
      });
      content.querySelectorAll("[data-del-handout]").forEach(function (b) {
        b.addEventListener("click", function () {
          openConfirm("Delete handout <b>" + esc(b.getAttribute("data-title")) + "</b>?", "Yes, Delete", function () {
            api("/api/admin/handouts/" + b.getAttribute("data-del-handout"), { method: "DELETE" }).then(function () { toast("Handout deleted."); renderAdmin(); }).catch(function (err) { toast(err.message); });
          }, "Delete karein?", "No, cancel");
        });
      });
    });
  }

  /* ==================== COMMUNITY CHAT ==================== */
  // One group chat for all students. Identity is the username only — real
  // names are never shown. Messages refresh by polling every 5 seconds
  // while this tab is open. Photos and voice notes travel as base64 data
  // URLs (under 3 MB), the same pattern as the payment-screenshot upload.
  var STICKERS = [
    { id: "sticker-laugh", emoji: "😂", label: "Laugh" },
    { id: "sticker-party", emoji: "🎉", label: "Party" },
    { id: "sticker-clap", emoji: "👏", label: "Clap" },
    { id: "sticker-fire", emoji: "🔥", label: "Fire" },
    { id: "sticker-100", emoji: "💯", label: "100" },
    { id: "sticker-books", emoji: "📚", label: "Books" },
    { id: "sticker-pencil", emoji: "✏️", label: "Pencil" },
    { id: "sticker-trophy", emoji: "🏆", label: "Trophy" },
    { id: "sticker-png-trophy", img: "assets/stickers/trophy.png", label: "Trophy" },
    { id: "sticker-png-books", img: "assets/stickers/books.png", label: "Books" },
    { id: "sticker-png-thumbsup", img: "assets/stickers/thumbs-up.png", label: "Thumbs up" },
    { id: "sticker-png-cap", img: "assets/stickers/graduation-cap.png", label: "Graduation cap" },
  ];
  var REACTION_EMOJIS = ["👍", "❤️", "😂", "🙏", "😮", "😢", "🔥", "👏", "🎉", "💯"];
  var EMOJI_KEYBOARD = ["😀", "😁", "😂", "😃", "😄", "😅", "😆", "😉", "😊", "😍", "😎", "😐", "😒", "😔", "😕", "😘", "😜", "😞", "😢", "😭", "😮", "😰", "😳", "😴", "🙏", "👍", "👎", "👏", "💪", "✌️", "❤️", "💔", "🔥", "⭐", "🎉", "🎊", "💯", "✅", "📖", "📝", "✏️", "💡", "🚀", "🏆", "🎓", "🏫", "🇵🇰", "🇵🇸"];
  var chatTimer = null;
  var chatMsgMap = {};   // id -> message (latest copy of every loaded message)
  var chatMsgs = [];     // chatMsgMap values, oldest first
  var chatSettings = { announcement_only: false, slow_mode_seconds: 30 };
  var chatMutedUntil = null;
  var chatOldest = null; // {created_at, id} of the oldest loaded message
  var chatHasMore = false;
  var chatReplyTo = null;
  var chatEditId = null;
  var chatSearchQ = "";
  var chatSearching = false;
  // Overlay views (search / pins / mentions) replace the live list until
  // the user goes back to the chat. Overlay items are the same shaped
  // messages as the live list, so reply/react/edit/delete work on them too.
  var chatOverlayMode = ""; // "", "search", "pins", "mentions"
  var chatOverlayItems = [];
  var chatOverlayTitle = "";
  var chatOverlayEmpty = "";
  var chatMenuDocBound = false;
  var chatMediaRecorder = null;
  var chatVoiceChunks = [];
  var chatVoiceTimer = null;
  var chatVoiceSeconds = 0;
  var chatVoiceStream = null;

  function stopChatPoll() {
    if (chatTimer) { clearInterval(chatTimer); chatTimer = null; }
  }
  function startChatPoll() {
    stopChatPoll();
    chatTimer = setInterval(function () { if (!chatSearching && currentView === "chat") loadChat(false); }, 5000);
  }
  function stickerById(id) {
    return STICKERS.filter(function (s) { return s.id === id; })[0] || null;
  }
  function syncChatMsgs() {
    chatMsgs = Object.keys(chatMsgMap).map(function (id) { return chatMsgMap[id]; })
      .sort(function (a, b) { return new Date(a.created_at) - new Date(b.created_at); });
    chatOldest = chatMsgs.length ? { created_at: chatMsgs[0].created_at, id: chatMsgs[0].id } : null;
  }
  // Merge a fresh page of messages into the map. On a "latest" page, a
  // message that is newer than the oldest message in the page but missing
  // from it was deleted — drop it. An "older" page (load-more) only adds
  // messages; it never prunes, because the newest messages are not in it.
  function mergeChatMessages(list, isLatest) {
    var seen = {};
    list.forEach(function (m) { seen[m.id] = true; chatMsgMap[m.id] = m; });
    if (isLatest && list.length) {
      var oldest = new Date(list[0].created_at).getTime();
      Object.keys(chatMsgMap).forEach(function (id) {
        var m = chatMsgMap[id];
        if (new Date(m.created_at).getTime() >= oldest && !seen[id]) delete chatMsgMap[id];
      });
    }
    syncChatMsgs();
  }
  function fmtChatTime(iso) {
    var d = new Date(iso);
    if (isNaN(d.getTime())) return "";
    var today = new Date();
    var sameDay = d.toDateString() === today.toDateString();
    var t = d.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
    return sameDay ? t : d.toLocaleDateString() + " " + t;
  }
  function chatReplyPreview(r) {
    if (!r) return "";
    if (r.kind === "photo") return "📷 Photo";
    if (r.kind === "voice") return "🎤 Voice note";
    if (r.kind === "sticker") {
      var st = stickerById(r.body);
      return st ? "Sticker: " + st.label : "Sticker";
    }
    var b = String(r.body || "");
    return b.length > 60 ? b.slice(0, 60) + "…" : b;
  }
  // Message body HTML. Text is escaped first; then @mentions are
  // highlighted and YouTube links (the only links the server allows)
  // become clickable. Other URLs never arrive — the server rejects them.
  function chatBodyHTML(m) {
    if (m.kind === "sticker") {
      var st = stickerById(m.body);
      if (!st) return '<span class="chat-sticker">' + esc(m.body) + "</span>";
      return st.img
        ? '<img class="chat-sticker-img" src="' + esc(st.img) + '" alt="' + esc(st.label) + '" />'
        : '<span class="chat-sticker">' + st.emoji + "</span>";
    }
    if (m.kind === "photo") {
      return '<a href="' + esc(m.media_data) + '" target="_blank" rel="noopener"><img class="chat-photo" src="' + esc(m.media_data) + '" alt="Photo" /></a>';
    }
    if (m.kind === "voice") {
      return '<audio class="chat-audio" controls preload="none" src="' + esc(m.media_data) + '"></audio>';
    }
    var h = esc(m.body || "");
    // @admin / @username — the @ must start a token, so an email address
    // like test@example.com is not highlighted as a mention.
    h = h.replace(/(^|[\s(])@([A-Za-z0-9._-]*[A-Za-z0-9_-])/g, '$1<span class="chat-mention">@$2</span>');
    h = h.replace(/https?:\/\/(?:www\.|m\.|music\.)?(?:youtube\.com|youtu\.be|youtube-nocookie\.com)[^\s<>"']+/gi, function (u) {
      return '<a href="' + u + '" target="_blank" rel="noopener">' + u + "</a>";
    });
    return h;
  }
  function chatMsgHTML(m) {
    var isBot = m.sender_type === "bot";
    var isAdminMsg = m.sender_type === "admin";
    var canEdit = m.mine && m.kind === "text" && (Date.now() - new Date(m.created_at).getTime() < 10 * 60 * 1000);
    var cls = "chat-msg" + (m.mine ? " mine" : "") + (isBot ? " bot" : "");
    var avatar = isBot ? "🤖" : esc((m.display_id || "?").charAt(0).toUpperCase());
    var badge = isAdminMsg ? ' <span class="chip gold">Admin</span>' : (isBot ? ' <span class="chip gold">Bot</span>' : "");
    var html = '<div class="' + cls + '" data-msg="' + m.id + '">' +
      '<div class="chat-avatar">' + avatar + "</div>" +
      '<div class="chat-msg-in">' +
      '<div class="chat-meta"><b>' + esc(m.display_id) + "</b>" + badge + '<span class="chat-time">' + fmtChatTime(m.created_at) + "</span>" + (m.pinned ? ' <span class="chip">📌 Pinned</span>' : "") + "</div>";
    if (m.reply_to) {
      html += '<div class="chat-reply-quote"><b>' + esc(m.reply_to.display_id || "") + "</b> " + esc(chatReplyPreview(m.reply_to)) + "</div>";
    }
    html += '<div class="chat-body">' + chatBodyHTML(m) + "</div>";
    if (m.edited_at) html += '<span class="chat-edited">(edited)</span>';
    if (m.reactions && m.reactions.length) {
      html += '<div class="chat-reactions">' + m.reactions.map(function (r) {
        return '<button class="chat-reaction' + (r.mine ? " mine" : "") + '" data-react="' + m.id + '" data-emoji="' + r.emoji + '">' + r.emoji + " " + r.count + "</button>";
      }).join("") + "</div>";
    }
    html += '<div class="chat-actions">' +
      '<button class="chat-act" data-reply="' + m.id + '">Reply</button>' +
      '<button class="chat-act" data-reactpick="' + m.id + '">😊 React</button>';
    if (canEdit) html += '<button class="chat-act" data-edit="' + m.id + '">Edit</button>';
    if (m.mine || (session && session.role === "admin")) html += '<button class="chat-act" data-del="' + m.id + '">Delete</button>';
    if (session && session.role === "admin") html += '<button class="chat-act" data-pin="' + m.id + '">' + (m.pinned ? "Unpin" : "Pin") + "</button>";
    html += "</div>";
    html += '<div class="chat-react-picker hidden" data-picker="' + m.id + '">' + REACTION_EMOJIS.map(function (e) {
      return '<button class="chat-react-pick" data-react="' + m.id + '" data-emoji="' + e + '">' + e + "</button>";
    }).join("") + "</div>";
    html += "</div></div>";
    return html;
  }
  function chatListAtBottom() {
    var list = $("chatList");
    if (!list) return true;
    return list.scrollTop + list.clientHeight >= list.scrollHeight - 90;
  }
  function scrollChatBottom() {
    var list = $("chatList");
    if (list) list.scrollTop = list.scrollHeight;
  }
  function renderChatList() {
    var list = $("chatList");
    if (!list) return;
    updateChatPinBtn();
    // An overlay (search / pins / mentions) owns the list until the user
    // goes back — never let a live refresh wipe it.
    if (chatOverlayMode) { renderChatOverlay(); return; }
    var atBottom = chatListAtBottom();
    if (!chatMsgs.length) {
      list.innerHTML = '<div class="card empty" style="margin:0.8rem;"><h3 style="margin:0 0 0.4rem; color:var(--ink);">No messages yet</h3><p style="margin:0;">Say Assalam o Alaikum — start the conversation. Sirf study ki baatein, aur YouTube video ke links ke ilawa koi link allowed nahi hai.</p></div>';
    } else {
      list.innerHTML = chatMsgs.map(chatMsgHTML).join("");
    }
    var more = $("chatMore");
    if (more) {
      more.innerHTML = (!chatSearching && chatHasMore)
        ? '<button class="btn small ghost" id="chatLoadMore">Load older messages</button>'
        : "";
      var lm = $("chatLoadMore");
      if (lm) lm.addEventListener("click", loadChatOlder);
    }
    if (atBottom) scrollChatBottom();
  }
  // Keep one message object in both stores: the live map and the overlay
  // list (search / pins / mentions) when it shows the same message.
  function setChatMsg(m) {
    chatMsgMap[m.id] = m;
    for (var i = 0; i < chatOverlayItems.length; i++) {
      if (chatOverlayItems[i].id === m.id) chatOverlayItems[i] = m;
    }
    syncChatMsgs();
  }
  function removeChatMsg(id) {
    delete chatMsgMap[id];
    chatOverlayItems = chatOverlayItems.filter(function (x) { return x.id !== id; });
    syncChatMsgs();
  }
  // Overlay views: search results, pinned messages, mentions. They replace
  // the live list (and stop polling) until the user goes back to the chat.
  function showChatOverlay(mode, title, items, emptyText) {
    chatOverlayMode = mode;
    chatOverlayTitle = title;
    chatOverlayItems = items || [];
    chatOverlayEmpty = emptyText || "Kuch nahi mila.";
    chatSearching = true;
    stopChatPoll();
    renderChatOverlay();
  }
  function renderChatOverlay() {
    var list = $("chatList");
    if (!list) return;
    var html = '<div class="chat-overlay-bar"><button class="btn small ghost" id="chatOverlayBack">← Back to chat</button><b>' + esc(chatOverlayTitle) + "</b></div>";
    if (!chatOverlayItems.length) {
      html += '<div class="card empty" style="margin:0.8rem;"><p style="margin:0;">' + esc(chatOverlayEmpty) + "</p></div>";
    } else {
      html += chatOverlayItems.map(function (m) {
        var h = chatMsgHTML(m);
        if (chatOverlayMode === "mentions") {
          h += '<div style="text-align:right; padding:0 0 0.5rem;"><button class="btn small ghost" data-jump="' + m.id + '">Go to message →</button></div>';
        }
        return h;
      }).join("");
    }
    list.innerHTML = html;
    var back = $("chatOverlayBack");
    if (back) back.addEventListener("click", backToChatLive);
  }
  // Pin button state: gold while at least one message is pinned, plain
  // otherwise. Recomputed after every pin/unpin and every list load, so
  // the button can never stay lit after the last pin is gone.
  function updateChatPinBtn(pins) {
    var btn = $("chatPinBtn");
    if (!btn) return;
    var has = pins ? pins.length > 0 : chatMsgs.some(function (m) { return m.pinned; });
    btn.classList.toggle("has-pins", !!has);
  }
  function openChatPins() {
    apiOrNull("/api/chat/pins").then(function (pins) {
      updateChatPinBtn(pins || []);
      showChatOverlay("pins", "Pinned messages", pins || [], "Koi pinned message nahi hai.");
    });
  }
  function openChatMentions() {
    apiOrNull("/api/chat/mentions").then(function (mentions) {
      showChatOverlay("mentions", "Mentions — jahan aap ko tag kiya gaya", mentions || [], "Aap ko abhi tak kisi ne tag nahi kiya.");
    });
  }
  // Jump from the Mentions list to a message in the live chat: go back to
  // the live list, load older pages until the message appears, then scroll
  // to it and flash it. If it is gone (deleted / hidden), say so.
  function jumpToChatMessage(id) {
    backToChatLive();
    var tries = 0;
    function attempt() {
      var el = document.querySelector('[data-msg="' + id + '"]');
      if (el) {
        el.scrollIntoView({ block: "center" });
        el.classList.add("chat-flash");
        setTimeout(function () { el.classList.remove("chat-flash"); }, 2500);
        return;
      }
      if (tries++ >= 12 || !chatHasMore) {
        toast("Ye message ab chat mein nahi hai (delete ho gaya).");
        return;
      }
      loadChatOlder();
      setTimeout(attempt, 600);
    }
    setTimeout(attempt, 500);
  }
  function loadChat(initial) {
    if (chatSearching) return;
    apiOrNull("/api/chat/messages").then(function (j) {
      if (!j || !j.messages) return;
      chatSettings = j.settings || chatSettings;
      chatMutedUntil = j.muted_until || null;
      mergeChatMessages(j.messages, true);
      chatHasMore = !!j.has_more;
      renderChatList();
      updateChatComposerState();
    });
  }
  function loadChatOlder() {
    if (!chatOldest || !chatHasMore) return;
    var list = $("chatList");
    var oldHeight = list ? list.scrollHeight : 0;
    var oldTop = list ? list.scrollTop : 0;
    apiOrNull("/api/chat/messages?before=" + encodeURIComponent(chatOldest.created_at) + "&before_id=" + chatOldest.id).then(function (j) {
      if (!j || !j.messages) return;
      mergeChatMessages(j.messages, false);
      chatHasMore = !!j.has_more;
      renderChatList();
      // Keep the view anchored where it was (older messages loaded above).
      if (list) list.scrollTop = oldTop + (list.scrollHeight - oldHeight);
    });
  }
  function loadChatSearch(q) {
    chatSearchQ = q;
    var list = $("chatList");
    if (list) list.innerHTML = skeletonHTML(3);
    var more = $("chatMore");
    if (more) more.innerHTML = "";
    apiOrNull("/api/chat/messages?q=" + encodeURIComponent(q)).then(function (j) {
      if (!j || !j.messages) return;
      showChatOverlay("search", 'Search: "' + q + '"', j.messages, '"' + q + '" — koi message nahi mila.');
      var back = $("chatSearchClear");
      if (back) back.classList.remove("hidden");
    });
  }
  function backToChatLive() {
    chatSearching = false;
    chatOverlayMode = "";
    chatOverlayItems = [];
    chatSearchQ = "";
    var inp = $("chatSearchInput");
    if (inp) inp.value = "";
    var back = $("chatSearchClear");
    if (back) back.classList.add("hidden");
    var row = $("chatSearchRow");
    if (row) row.classList.add("hidden");
    loadChat(true);
    startChatPoll();
  }
  function updateChatComposerState() {
    var input = $("chatInput"), send = $("chatSendBtn"), mic = $("chatVoiceBtn"), notice = $("chatNotice");
    if (!input || !send) return;
    var isAdmin = session && session.role === "admin";
    // The admin always bypasses chat restrictions — and a stale mute value
    // left over from another user's session in this tab must never lock
    // the admin's composer either.
    var muted = !isAdmin && chatMutedUntil && new Date(chatMutedUntil).getTime() > Date.now();
    var announce = chatSettings.announcement_only && !isAdmin;
    input.disabled = !!(muted || announce);
    send.disabled = !!(muted || announce);
    if (mic) mic.disabled = !!(muted || announce);
    // Short notice line in the composer area (v1 had one; v2 dropped it):
    // a muted or announcement-only student must see WHY they cannot write.
    // This is not the old bottom instruction text — it only shows while
    // the student is actually restricted.
    if (notice) {
      if (muted) {
        notice.className = "chat-notice";
        notice.textContent = "Aap ko " + new Date(chatMutedUntil).toLocaleString() + " tak restrict kiya gaya hai. Aap chat parh sakte hain, likh nahi sakte.";
      } else if (announce) {
        notice.className = "chat-notice announce";
        notice.textContent = "Announcement mode on hai — sirf admin likh sakta hai.";
      } else {
        notice.className = "chat-notice hidden";
        notice.textContent = "";
      }
    }
  }
  function cancelChatReply() {
    chatReplyTo = null;
    var bar = $("chatReplyBar");
    if (bar) { bar.innerHTML = ""; bar.classList.add("hidden"); }
  }
  function cancelChatEdit() {
    chatEditId = null;
    var bar = $("chatEditBar");
    if (bar) { bar.innerHTML = ""; bar.classList.add("hidden"); }
    var input = $("chatInput");
    if (input) input.value = "";
  }
  function sendChatMessage() {
    var input = $("chatInput");
    if (!input) return;
    var text = input.value.trim();
    if (!text) { toast("Message likhein."); return; }
    if (chatEditId) {
      api("/api/chat/messages/" + chatEditId, { method: "PATCH", body: { body: text } }).then(function (m) {
        setChatMsg(m);
        renderChatList();
        cancelChatEdit();
        toast("Message edited.");
      }).catch(function (err) { toast(err.message); });
      return;
    }
    var body = { body: text };
    if (chatReplyTo) body.reply_to_id = chatReplyTo.id;
    api("/api/chat/messages", { method: "POST", body: body }).then(function (m) {
      setChatMsg(m);
      renderChatList();
      scrollChatBottom();
      input.value = "";
      cancelChatReply();
      loadChat(false);
    }).catch(function (err) { toast(err.message); });
  }
  function sendChatSticker(stickerId) {
    api("/api/chat/messages", { method: "POST", body: { kind: "sticker", body: stickerId } }).then(function (m) {
      setChatMsg(m);
      renderChatList();
      scrollChatBottom();
      loadChat(false);
    }).catch(function (err) { toast(err.message); });
  }
  function sendChatPhoto(file) {
    if (!file) return;
    if (file.size > 3 * 1024 * 1024) { toast("Photo 3 MB se bari hai."); return; }
    if (file.type.indexOf("image/") !== 0) { toast("Sirf image upload kar sakte hain."); return; }
    var reader = new FileReader();
    reader.onload = function () {
      api("/api/chat/messages", { method: "POST", body: { kind: "photo", media_data: reader.result } }).then(function (m) {
        setChatMsg(m);
        renderChatList();
        scrollChatBottom();
        loadChat(false);
      }).catch(function (err) { toast(err.message); });
    };
    reader.onerror = function () { toast("Photo parhi nahi ja saki."); };
    reader.readAsDataURL(file);
  }
  function stopChatVoiceTracks() {
    if (chatVoiceStream) {
      chatVoiceStream.getTracks().forEach(function (t) { try { t.stop(); } catch (e) {} });
      chatVoiceStream = null;
    }
  }
  function stopChatVoice(send) {
    if (chatVoiceTimer) { clearInterval(chatVoiceTimer); chatVoiceTimer = null; }
    var bar = $("chatVoiceBar");
    if (bar) bar.classList.add("hidden");
    if (chatMediaRecorder && chatMediaRecorder.state !== "inactive") {
      if (send === false) chatMediaRecorder.onstop = null;
      try { chatMediaRecorder.stop(); } catch (e) {}
    }
    stopChatVoiceTracks();
  }
  function startChatVoice() {
    if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia || typeof MediaRecorder === "undefined") {
      toast("Is browser mein voice recording support nahi hai.");
      return;
    }
    navigator.mediaDevices.getUserMedia({ audio: true }).then(function (stream) {
      chatVoiceStream = stream;
      chatVoiceChunks = [];
      var mr = new MediaRecorder(stream);
      chatMediaRecorder = mr;
      mr.ondataavailable = function (e) { if (e.data && e.data.size) chatVoiceChunks.push(e.data); };
      mr.onstop = function () {
        stopChatVoiceTracks();
        var blob = new Blob(chatVoiceChunks, { type: mr.mimeType || "audio/webm" });
        if (!blob.size) { toast("Voice note khali hai."); return; }
        if (blob.size > 3 * 1024 * 1024) { toast("Voice note 3 MB se bara hai — chhota record karein (max 2 minute)."); return; }
        var reader = new FileReader();
        reader.onload = function () {
          api("/api/chat/messages", { method: "POST", body: { kind: "voice", media_data: reader.result } }).then(function (m) {
            setChatMsg(m);
            renderChatList();
            scrollChatBottom();
            loadChat(false);
          }).catch(function (err) { toast(err.message); });
        };
        reader.readAsDataURL(blob);
      };
      mr.start();
      chatVoiceSeconds = 0;
      var bar = $("chatVoiceBar");
      if (bar) bar.classList.remove("hidden");
      var tv = $("chatVoiceTime");
      if (tv) tv.textContent = "00:00";
      chatVoiceTimer = setInterval(function () {
        chatVoiceSeconds++;
        var t2 = $("chatVoiceTime");
        if (t2) t2.textContent = fmtTime(chatVoiceSeconds);
        if (chatVoiceSeconds >= 120) stopChatVoice(true);
      }, 1000);
    }).catch(function () { toast("Microphone ki permission nahi mili."); });
  }
  function bindChatComposer() {
    var input = $("chatInput");
    var send = $("chatSendBtn");
    if (send) send.addEventListener("click", sendChatMessage);
    if (input) input.addEventListener("keydown", function (e) {
      if (e.key === "Enter" && !e.shiftKey) { e.preventDefault(); sendChatMessage(); }
    });
    var emojiBtn = $("chatEmojiBtn"), stickerBtn = $("chatStickerBtn");
    var emojiPanel = $("chatEmojiPanel"), stickerPanel = $("chatStickerPanel");
    if (emojiPanel) {
      emojiPanel.innerHTML = EMOJI_KEYBOARD.map(function (e) {
        return '<button class="chat-emoji" data-emoji="' + e + '">' + e + "</button>";
      }).join("");
      emojiPanel.addEventListener("click", function (e) {
        var b = e.target.closest("[data-emoji]");
        if (!b || !input) return;
        input.value += b.getAttribute("data-emoji");
        input.focus();
      });
    }
    if (stickerPanel) {
      stickerPanel.innerHTML = STICKERS.map(function (s) {
        return '<button class="chat-sticker-btn" data-sticker="' + s.id + '" title="' + esc(s.label) + '">' +
          (s.img ? '<img src="' + esc(s.img) + '" alt="' + esc(s.label) + '" />' : '<span>' + s.emoji + "</span>") + "</button>";
      }).join("");
      stickerPanel.addEventListener("click", function (e) {
        var b = e.target.closest("[data-sticker]");
        if (!b) return;
        sendChatSticker(b.getAttribute("data-sticker"));
        stickerPanel.classList.add("hidden");
      });
    }
    if (emojiBtn && emojiPanel) emojiBtn.addEventListener("click", function () {
      emojiPanel.classList.toggle("hidden");
      if (stickerPanel) stickerPanel.classList.add("hidden");
    });
    if (stickerBtn && stickerPanel) stickerBtn.addEventListener("click", function () {
      stickerPanel.classList.toggle("hidden");
      if (emojiPanel) emojiPanel.classList.add("hidden");
    });
    var photoBtn = $("chatPhotoBtn"), photoInput = $("chatPhotoInput");
    if (photoBtn && photoInput) {
      photoBtn.addEventListener("click", function () { photoInput.click(); });
      photoInput.addEventListener("change", function () {
        var f = photoInput.files && photoInput.files[0];
        photoInput.value = "";
        sendChatPhoto(f);
      });
    }
    var voiceBtn = $("chatVoiceBtn");
    if (voiceBtn) voiceBtn.addEventListener("click", function () {
      if (chatMediaRecorder && chatMediaRecorder.state === "recording") stopChatVoice(true);
      else startChatVoice();
    });
    var voiceStop = $("chatVoiceStop"), voiceCancel = $("chatVoiceCancel");
    if (voiceStop) voiceStop.addEventListener("click", function () { stopChatVoice(true); });
    if (voiceCancel) voiceCancel.addEventListener("click", function () { stopChatVoice(false); });
  }
  function bindChatSearch() {
    var btn = $("chatSearchBtn"), inp = $("chatSearchInput"), back = $("chatSearchClear");
    if (btn && inp) {
      btn.addEventListener("click", function () {
        var q = inp.value.trim();
        if (!q) { backToChatLive(); return; }
        loadChatSearch(q);
      });
      inp.addEventListener("keydown", function (e) {
        if (e.key === "Enter") { e.preventDefault(); btn.click(); }
      });
    }
    if (back) back.addEventListener("click", backToChatLive);
  }
  // ---- per-message actions (shared by the inline buttons, the swipe
  // gesture and the long-press sheet) ----
  function startChatReply(m) {
    if (!m) return;
    chatReplyTo = m;
    var bar = $("chatReplyBar");
    if (bar) {
      bar.innerHTML = '<span>Replying to <b>' + esc(m.display_id) + "</b>: " + esc(chatReplyPreview(m)) + '</span> <button class="chat-act" id="chatReplyCancel">Cancel</button>';
      bar.classList.remove("hidden");
      var c = $("chatReplyCancel");
      if (c) c.addEventListener("click", cancelChatReply);
    }
    var inp = $("chatInput");
    if (inp) inp.focus();
  }
  function startChatEdit(m) {
    if (!m) return;
    chatEditId = m.id;
    var bar = $("chatEditBar");
    if (bar) {
      bar.innerHTML = '<span>Editing your message (10 minute ke andar)</span> <button class="chat-act" id="chatEditCancel">Cancel</button>';
      bar.classList.remove("hidden");
      var c = $("chatEditCancel");
      if (c) c.addEventListener("click", cancelChatEdit);
    }
    var inp = $("chatInput");
    if (inp) { inp.value = m.body || ""; inp.focus(); }
  }
  function toggleReactPicker(id) {
    var list = $("chatList");
    if (!list) return;
    list.querySelectorAll("[data-picker]").forEach(function (p) {
      if (p.getAttribute("data-picker") === id) p.classList.toggle("hidden");
      else p.classList.add("hidden");
    });
  }
  function toggleChatPin(id) {
    var cur = chatMsgMap[id];
    var isPinned = cur && cur.pinned;
    api("/api/chat/messages/" + id + "/pin", { method: isPinned ? "DELETE" : "POST" }).then(function () {
      // Update the local copy right away, so the pin button and every list
      // showing this message stay in sync even before the reload lands.
      var nowPinned = !isPinned;
      if (cur) { cur.pinned = nowPinned; setChatMsg(cur); }
      for (var i = 0; i < chatOverlayItems.length; i++) {
        if (chatOverlayItems[i].id === id) chatOverlayItems[i].pinned = nowPinned;
      }
      updateChatPinBtn();
      // Unpinning from inside the Pinned view must refresh that view —
      // loadChat is a no-op while an overlay owns the list, so re-fetch
      // the pins instead (the unpinned message drops out of the list).
      if (chatOverlayMode === "pins") { openChatPins(); return; }
      if (chatOverlayMode) { renderChatOverlay(); return; }
      loadChat(false);
    }).catch(function (err) { toast(err.message); });
  }
  function deleteChatMessageEveryone(id) {
    openConfirm("Delete this message for everyone?", "Yes, Delete", function () {
      api("/api/chat/messages/" + id, { method: "DELETE" }).then(function () {
        removeChatMsg(id);
        renderChatList();
        toast("Message deleted.");
      }).catch(function (err) { toast(err.message); });
    }, "Delete karein?", "No, cancel");
  }
  function deleteChatMessageForMe(id) {
    api("/api/chat/messages/" + id + "/hide", { method: "POST" }).then(function () {
      removeChatMsg(id);
      renderChatList();
      toast("Message aap ke liye delete ho gaya.");
    }).catch(function (err) { toast(err.message); });
  }
  // Delete choice: "Delete for everyone" (own message, or any message for
  // the admin) and "Delete for me" (any message, only for me).
  function askDeleteMessage(id) {
    var m = chatMsgMap[id];
    if (!m) return;
    var canEveryone = m.mine || (session && session.role === "admin");
    openChatMsgSheet(
      '<div class="chat-sheet-title">Delete message</div>' +
      (canEveryone ? '<button class="chat-sheet-btn danger" data-sheet-del-everyone="' + id + '">Delete for everyone</button>' : "") +
      '<button class="chat-sheet-btn" data-sheet-del-me="' + id + '">Delete for me</button>' +
      '<button class="chat-sheet-btn" data-sheet-cancel>Cancel</button>'
    );
  }
  function openChatMsgSheet(html) {
    var sheet = $("chatMsgSheet");
    var body = $("chatSheetBody");
    if (!sheet || !body) return;
    body.innerHTML = html;
    sheet.classList.remove("hidden");
  }
  function closeChatMsgSheet() {
    var sheet = $("chatMsgSheet");
    if (sheet) sheet.classList.add("hidden");
  }
  // Long-press / right-click menu (WhatsApp-style): Reply, React, Edit
  // (own message, within 10 min), Delete, Pin (admin).
  function openChatMsgMenu(id) {
    var m = chatMsgMap[id];
    if (!m) return;
    var canEdit = m.mine && m.kind === "text" && (Date.now() - new Date(m.created_at).getTime() < 10 * 60 * 1000);
    var isAdmin = session && session.role === "admin";
    var html = '<div class="chat-sheet-title">' + esc(m.display_id) + " · " + fmtChatTime(m.created_at) + "</div>" +
      '<button class="chat-sheet-btn" data-sheet-reply="' + id + '">↩ Reply</button>' +
      '<div class="chat-sheet-reacts">' + REACTION_EMOJIS.map(function (e) {
        return '<button class="chat-react-pick" data-sheet-react="' + id + '" data-emoji="' + e + '">' + e + "</button>";
      }).join("") + "</div>" +
      (canEdit ? '<button class="chat-sheet-btn" data-sheet-edit="' + id + '">✏️ Edit</button>' : "") +
      '<button class="chat-sheet-btn" data-sheet-del="' + id + '">🗑 Delete…</button>' +
      (isAdmin ? '<button class="chat-sheet-btn" data-sheet-pin="' + id + '">' + (m.pinned ? "Unpin" : "📌 Pin") + "</button>" : "") +
      '<button class="chat-sheet-btn" data-sheet-cancel>Cancel</button>';
    openChatMsgSheet(html);
  }
  function bindChatSheet() {
    var sheet = $("chatMsgSheet");
    if (!sheet) return;
    sheet.addEventListener("click", function (e) {
      if (e.target.id === "chatSheetBackdrop") { closeChatMsgSheet(); return; }
      var cancel = e.target.closest("[data-sheet-cancel]");
      if (cancel) { closeChatMsgSheet(); return; }
      var reply = e.target.closest("[data-sheet-reply]");
      if (reply) { closeChatMsgSheet(); startChatReply(chatMsgMap[reply.getAttribute("data-sheet-reply")]); return; }
      var react = e.target.closest("[data-sheet-react]");
      if (react) {
        var rid = react.getAttribute("data-sheet-react");
        var emoji = react.getAttribute("data-emoji");
        closeChatMsgSheet();
        api("/api/chat/messages/" + rid + "/react", { method: "POST", body: { emoji: emoji } }).then(function (j) {
          if (chatMsgMap[rid]) {
            chatMsgMap[rid].reactions = j.reactions || [];
            setChatMsg(chatMsgMap[rid]);
            renderChatList();
          }
        }).catch(function (err) { toast(err.message); });
        return;
      }
      var edit = e.target.closest("[data-sheet-edit]");
      if (edit) { closeChatMsgSheet(); startChatEdit(chatMsgMap[edit.getAttribute("data-sheet-edit")]); return; }
      var del = e.target.closest("[data-sheet-del]");
      if (del) { askDeleteMessage(del.getAttribute("data-sheet-del")); return; }
      var delEv = e.target.closest("[data-sheet-del-everyone]");
      if (delEv) { closeChatMsgSheet(); deleteChatMessageEveryone(delEv.getAttribute("data-sheet-del-everyone")); return; }
      var delMe = e.target.closest("[data-sheet-del-me]");
      if (delMe) { closeChatMsgSheet(); deleteChatMessageForMe(delMe.getAttribute("data-sheet-del-me")); return; }
      var pin = e.target.closest("[data-sheet-pin]");
      if (pin) { closeChatMsgSheet(); toggleChatPin(pin.getAttribute("data-sheet-pin")); return; }
    });
  }
  function bindChatList() {
    var list = $("chatList");
    if (!list) return;
    list.addEventListener("click", function (e) {
      // Tapping a mention's "Go to message" button jumps to it in the chat.
      var jumpBtn = e.target.closest("[data-jump]");
      if (jumpBtn) { jumpToChatMessage(jumpBtn.getAttribute("data-jump")); return; }
      var replyBtn = e.target.closest("[data-reply]");
      if (replyBtn) { startChatReply(chatMsgMap[replyBtn.getAttribute("data-reply")]); return; }
      var pickBtn = e.target.closest("[data-reactpick]");
      if (pickBtn) { toggleReactPicker(pickBtn.getAttribute("data-reactpick")); return; }
      var reactBtn = e.target.closest("[data-react]");
      if (reactBtn) {
        var rid = reactBtn.getAttribute("data-react");
        var emoji = reactBtn.getAttribute("data-emoji");
        api("/api/chat/messages/" + rid + "/react", { method: "POST", body: { emoji: emoji } }).then(function (j) {
          if (chatMsgMap[rid]) {
            chatMsgMap[rid].reactions = j.reactions || [];
            setChatMsg(chatMsgMap[rid]);
            renderChatList();
          }
        }).catch(function (err) { toast(err.message); });
        return;
      }
      var editBtn = e.target.closest("[data-edit]");
      if (editBtn) { startChatEdit(chatMsgMap[editBtn.getAttribute("data-edit")]); return; }
      var delBtn = e.target.closest("[data-del]");
      if (delBtn) { askDeleteMessage(delBtn.getAttribute("data-del")); return; }
      var pinBtn = e.target.closest("[data-pin]");
      if (pinBtn) { toggleChatPin(pinBtn.getAttribute("data-pin")); return; }
    });
    // Swipe right on a message to reply (WhatsApp-style, touch screens).
    var touch = null;
    list.addEventListener("touchstart", function (e) {
      if (e.touches.length !== 1) { touch = null; return; }
      var el = e.target.closest(".chat-msg");
      if (!el) { touch = null; return; }
      var t = e.touches[0];
      touch = { id: el.getAttribute("data-msg"), x0: t.clientX, y0: t.clientY, x: t.clientX, y: t.clientY, long: false, timer: null };
      touch.timer = setTimeout(function () {
        if (touch) { touch.long = true; openChatMsgMenu(touch.id); }
      }, 550);
    }, { passive: true });
    list.addEventListener("touchmove", function (e) {
      if (!touch) return;
      var t = e.touches[0];
      touch.x = t.clientX; touch.y = t.clientY;
      if ((Math.abs(t.clientX - touch.x0) > 12 || Math.abs(t.clientY - touch.y0) > 12) && touch.timer) {
        clearTimeout(touch.timer); touch.timer = null;
      }
    }, { passive: true });
    list.addEventListener("touchend", function () {
      if (!touch) return;
      if (touch.timer) clearTimeout(touch.timer);
      var dx = touch.x - touch.x0, dy = touch.y - touch.y0;
      var wasLong = touch.long, id = touch.id;
      touch = null;
      if (wasLong) return;
      if (dx > 70 && Math.abs(dy) < 50) startChatReply(chatMsgMap[id]);
    }, { passive: true });
    // Long-press on desktop: right-click a message for the same options.
    list.addEventListener("contextmenu", function (e) {
      var el = e.target.closest(".chat-msg");
      if (!el) return;
      e.preventDefault();
      openChatMsgMenu(el.getAttribute("data-msg"));
    });
  }
  function bindChatHeader() {
    var menuBtn = $("chatMenuBtn"), menu = $("chatMenu");
    if (menuBtn && menu) {
      menuBtn.addEventListener("click", function (e) {
        e.stopPropagation();
        menu.classList.toggle("hidden");
      });
      menu.addEventListener("click", function (e) {
        var item = e.target.closest("[data-menu]");
        if (!item) return;
        menu.classList.add("hidden");
        var what = item.getAttribute("data-menu");
        if (what === "search") openChatSearch();
        else if (what === "pins") openChatPins();
        else if (what === "mentions") openChatMentions();
      });
      // Close the menu on any tap outside it (bound once — renderChat runs
      // again on every chat visit, but the document listener must not pile up).
      if (!chatMenuDocBound) {
        chatMenuDocBound = true;
        document.addEventListener("click", function (e) {
          var m2 = $("chatMenu");
          var b2 = $("chatMenuBtn");
          if (!m2 || m2.classList.contains("hidden")) return;
          if (m2.contains(e.target) || (b2 && b2.contains(e.target))) return;
          m2.classList.add("hidden");
        });
      }
    }
    var pinBtn = $("chatPinBtn");
    if (pinBtn) pinBtn.addEventListener("click", openChatPins);
  }
  function openChatSearch() {
    var row = $("chatSearchRow");
    if (row) row.classList.remove("hidden");
    var inp = $("chatSearchInput");
    if (inp) inp.focus();
  }
  function renderChat() {
    var content = $("content");
    content.innerHTML = backBarHTML() +
      '<div class="card chat-header">' +
      '<img class="chat-header-logo" src="assets/logo.png" alt="Rozgar Pakistan Update logo" width="44" height="44" style="width:44px;height:44px;object-fit:cover;border-radius:50%;flex:none;" />' +
      '<div class="chat-header-text"><b>Community Chat</b><span>Students group — sirf study ki baatein, sawal aur YouTube lecture links</span></div>' +
      '<button class="chat-icon-btn" id="chatPinBtn" title="Pinned messages">📌</button>' +
      '<button class="chat-icon-btn" id="chatMenuBtn" title="Menu" aria-label="Chat menu">⋮</button>' +
      '<div class="chat-menu hidden" id="chatMenu">' +
      '<button class="chat-menu-item" data-menu="search">🔍 Search messages</button>' +
      '<button class="chat-menu-item" data-menu="pins">📌 Pinned messages</button>' +
      '<button class="chat-menu-item" data-menu="mentions">📣 Mentions</button>' +
      "</div></div>" +
      '<div class="card chat-wrap">' +
      '<div class="chat-search hidden" id="chatSearchRow"><input class="input" id="chatSearchInput" placeholder="Purane messages search karein…" value="' + esc(chatSearchQ) + '" /><button class="btn small ghost" id="chatSearchBtn">Search</button><button class="btn small ghost hidden" id="chatSearchClear">Back to chat</button></div>' +
      '<div id="chatList" class="chat-list">' + skeletonHTML(3) + "</div>" +
      '<div id="chatMore" style="text-align:center; padding:0.4rem 0 0.8rem;"></div>' +
      '<div class="chat-composer" id="chatComposer">' +
      '<div id="chatReplyBar" class="chat-context-bar hidden"></div>' +
      '<div id="chatEditBar" class="chat-context-bar hidden"></div>' +
      '<div id="chatNotice" class="chat-notice hidden"></div>' +
      '<div class="chat-tools">' +
      '<button class="chat-tool-btn" id="chatEmojiBtn" title="Emoji">😊</button>' +
      '<button class="chat-tool-btn" id="chatStickerBtn" title="Stickers">🎨</button>' +
      '<button class="chat-tool-btn" id="chatPhotoBtn" title="Photo">📷</button>' +
      '<input class="input" id="chatInput" placeholder="Message likhein…" autocomplete="off" maxlength="2000" />' +
      '<button class="chat-tool-btn" id="chatVoiceBtn" title="Voice note">🎤</button>' +
      '<button class="btn gold chat-send-btn" id="chatSendBtn" title="Send" aria-label="Send">➤</button>' +
      "</div>" +
      '<div id="chatEmojiPanel" class="chat-panel hidden"></div>' +
      '<div id="chatStickerPanel" class="chat-panel hidden"></div>' +
      '<div id="chatVoiceBar" class="chat-voice-bar hidden"><span class="chat-rec-dot"></span><span id="chatVoiceTime">00:00</span><span style="color:var(--muted); font-size:0.88rem;">Recording… max 2 minute</span><button class="btn small gold" id="chatVoiceStop">Stop &amp; Send</button><button class="btn small ghost" id="chatVoiceCancel">Cancel</button></div>' +
      '<input type="file" id="chatPhotoInput" accept="image/*" class="hidden" />' +
      "</div></div>" +
      '<div id="chatMsgSheet" class="chat-sheet hidden"><div class="chat-sheet-backdrop" id="chatSheetBackdrop"></div><div class="chat-sheet-body" id="chatSheetBody"></div></div>';
    bindBackBar();
    loadChat(true);
    startChatPoll();
    bindChatComposer();
    bindChatSearch();
    bindChatList();
    bindChatHeader();
    bindChatSheet();
  }

  function downloadCsv(filename, rows) {
    var csv = rows.map(function (r) { return r.map(function (c) { return '"' + String(c == null ? "" : c).replace(/"/g, '""') + '"'; }).join(","); }).join("\r\n");
    var blob = new Blob(["\ufeff" + csv], { type: "text/csv;charset=utf-8" });
    var url = URL.createObjectURL(blob);
    var a = document.createElement("a");
    a.href = url; a.download = filename;
    document.body.appendChild(a); a.click(); document.body.removeChild(a);
    setTimeout(function () { URL.revokeObjectURL(url); }, 800);
    toast(filename + " downloaded.");
  }

  /* ---------------- confirm modal ---------------- */
  var confirmCb = null;
  // The dialog title defaults to the quiz heading. Delete confirmations
  // pass their own title ("Delete karein?") so a student/message delete
  // never asks "Finish this test?".
  function openConfirm(text, okLabel, cb, title, noLabel) {
    $("confirmTitle").textContent = title || "Finish this test?";
    $("confirmText").innerHTML = text;
    $("confirmYes").textContent = okLabel || "Yes";
    $("confirmNo").textContent = noLabel || "No, go back to the test";
    confirmCb = cb;
    $("confirmModal").classList.remove("hidden");
    document.body.classList.add("modal-open");
  }
  function closeConfirm() {
    $("confirmModal").classList.add("hidden");
    document.body.classList.remove("modal-open");
    confirmCb = null;
  }
  $("confirmYes").addEventListener("click", function () { var cb = confirmCb; closeConfirm(); if (cb) cb(); });
  $("confirmNo").addEventListener("click", closeConfirm);
  $("confirmModal").addEventListener("click", function (e) { if (e.target === $("confirmModal")) closeConfirm(); });

  /* ---------------- WhatsApp float ---------------- */
  $("waFloat").addEventListener("click", function () {
    var wa = socials.filter(function (s) { return s.key === "whatsapp"; })[0];
    window.open(wa ? wa.url : "https://whatsapp.com/channel/0029Vb9YnAnI7Be6HjimDx3p", "_blank", "noopener");
  });

  /* ---------------- PWA: service worker ---------------- */
  // Registers the offline service worker. Guarded and silent: if the
  // browser has no service worker support, or registration fails, the
  // LMS keeps working exactly as before — login never breaks.
  if ("serviceWorker" in navigator) {
    window.addEventListener("load", function () {
      try {
        var swReloaded = false;
        navigator.serviceWorker.addEventListener("controllerchange", function () {
          if (swReloaded) return;
          swReloaded = true;
          window.location.reload();
        });
        navigator.serviceWorker.register("sw.js").then(function (reg) {
          if (reg && reg.update) reg.update().catch(function () {});
        }).catch(function () {});
      } catch (e) {}
    });
  }

  boot();
})();
