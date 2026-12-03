-- ============================================================
-- Rozgar Pakistan Update LMS — Community Chat migration v2
-- (UI improvements, 4 Dec 2026)
-- Run ONCE in the Supabase SQL Editor (project iswnurrwxqqloncoddry).
-- Safe to re-run: every statement is IF NOT EXISTS / ON CONFLICT.
-- ============================================================

-- ---------- "Delete for me" ----------
-- One row per (message, student). A hidden message stays visible to
-- everyone else — this is only a per-user hide, enforced in every chat
-- list query (messages, search, pins, mentions). No unhide: like
-- WhatsApp's "Delete for me", it is permanent.
CREATE TABLE IF NOT EXISTS chat_hidden (
  message_id uuid NOT NULL REFERENCES chat_messages(id) ON DELETE CASCADE,
  student_id uuid NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (message_id, student_id)
);
CREATE INDEX IF NOT EXISTS idx_chat_hidden_student ON chat_hidden (student_id);
