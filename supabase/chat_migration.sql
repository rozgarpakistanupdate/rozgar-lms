-- ============================================================
-- Rozgar Pakistan Update LMS — Community Chat migration (v1)
-- Run ONCE in the Supabase SQL Editor (project iswnurrwxqqloncoddry).
-- Safe to re-run: every statement is IF NOT EXISTS / ON CONFLICT.
-- ============================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ---------- Chat messages ----------
-- One row per message. student_id is NULL for the auto-moderation bot
-- (Rozgar Bot, sender_type='bot'), which has no student account.
-- display_id is the ONLY identity shown in chat: a student's username,
-- 'Admin' for the admin, 'Rozgar Bot' for the bot — real names are never
-- shown in chat. kind: text / photo / voice / sticker. media_data holds a
-- base64 data URL (photo or voice note, under 3 MB). Deleted messages are
-- soft-deleted (deleted_at set) so the list stays consistent.
CREATE TABLE IF NOT EXISTS chat_messages (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id  uuid REFERENCES students(id) ON DELETE SET NULL,
  sender_type text NOT NULL DEFAULT 'student' CHECK (sender_type IN ('student','admin','bot')),
  display_id  text NOT NULL,
  body        text NOT NULL DEFAULT '',
  kind        text NOT NULL DEFAULT 'text' CHECK (kind IN ('text','photo','voice','sticker')),
  media_data  text,
  reply_to_id uuid REFERENCES chat_messages(id) ON DELETE SET NULL,
  created_at  timestamptz NOT NULL DEFAULT now(),
  edited_at   timestamptz,
  deleted_at  timestamptz
);
CREATE INDEX IF NOT EXISTS idx_chat_messages_created ON chat_messages (created_at DESC, id DESC);
CREATE INDEX IF NOT EXISTS idx_chat_messages_student ON chat_messages (student_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_chat_messages_reply ON chat_messages (reply_to_id);

-- ---------- Reactions ----------
-- One row per (message, student, emoji). Toggling a reaction deletes it.
CREATE TABLE IF NOT EXISTS chat_reactions (
  message_id uuid NOT NULL REFERENCES chat_messages(id) ON DELETE CASCADE,
  student_id uuid NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  emoji      text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (message_id, student_id, emoji)
);
CREATE INDEX IF NOT EXISTS idx_chat_reactions_message ON chat_reactions (message_id);

-- ---------- Pinned messages ----------
-- One row per pinned message (admin only).
CREATE TABLE IF NOT EXISTS chat_pins (
  message_id uuid PRIMARY KEY REFERENCES chat_messages(id) ON DELETE CASCADE,
  pinned_by  uuid REFERENCES students(id) ON DELETE SET NULL,
  pinned_at  timestamptz NOT NULL DEFAULT now()
);

-- ---------- Timed mutes ----------
-- One row per muted student. While muted_until is in the future the
-- student can read the chat but cannot post. Admin sets a duration
-- (1 hour / 6 hours / 24 hours / 7 days); unmute deletes the row.
CREATE TABLE IF NOT EXISTS chat_mutes (
  student_id  uuid PRIMARY KEY REFERENCES students(id) ON DELETE CASCADE,
  muted_until timestamptz NOT NULL,
  reason      text,
  muted_by    uuid REFERENCES students(id) ON DELETE SET NULL,
  created_at  timestamptz NOT NULL DEFAULT now()
);

-- ---------- Chat settings ----------
-- Single row (id = 1): announcement-only mode + slow mode (seconds
-- between messages per student, default 30). Admin edits from the
-- Admin Panel Chat card.
CREATE TABLE IF NOT EXISTS chat_settings (
  id                integer PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  announcement_only boolean NOT NULL DEFAULT false,
  slow_mode_seconds integer NOT NULL DEFAULT 30,
  updated_at        timestamptz NOT NULL DEFAULT now()
);
INSERT INTO chat_settings (id, announcement_only, slow_mode_seconds)
VALUES (1, false, 30)
ON CONFLICT (id) DO NOTHING;
