-- ============================================================
-- 家族共有アプリ 追加モジュール：英語クエストの進捗共有
-- Supabase セットアップ用 SQL（追加分）
-- 使い方: Supabase ダッシュボード → SQL Editor に貼り付けて Run を1回実行
-- 何度実行しても安全なように作ってあります（idempotent）。
-- テーブルはすべて fam_ 接頭辞。既存の fam_ テーブルには触りません。
-- ============================================================

create extension if not exists pgcrypto;

-- ---------- 英語クエストの進捗（メンバーごとに1行） ----------
-- data は英語クエスト本体が localStorage に保存している進捗JSON文字列を
-- そのまま入れる。端末をまたいで同じメンバーの続きから遊べるようにする。
create table if not exists public.fam_quest_progress (
  id            uuid primary key default gen_random_uuid(),
  household_id  uuid not null references public.fam_households(id) on delete cascade,
  member_id     uuid not null references public.fam_members(id) on delete cascade,
  data          text not null default '{}',   -- 進捗JSON文字列
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  unique (household_id, member_id)
);

-- ---------- インデックス ----------
create index if not exists idx_fam_quest_progress_household on public.fam_quest_progress(household_id, member_id);

-- ============================================================
-- RLS（Row Level Security）
-- 既存の fam_ テーブルと同じ方針：アプリ側で「招待コード + 名前 + PIN」を
-- 照合する方式のため、anon キーからの読み書きを全許可します。
-- ※ 低センシティビティな家庭用メモ専用の割り切りです。
-- ============================================================
alter table public.fam_quest_progress enable row level security;

drop policy if exists fam_quest_progress_anon_all on public.fam_quest_progress;
create policy fam_quest_progress_anon_all on public.fam_quest_progress
  for all to anon, authenticated using (true) with check (true);
