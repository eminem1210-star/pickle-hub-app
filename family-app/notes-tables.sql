-- ============================================================
-- 家族共有アプリ 追加モジュール：付箋（家族の伝言・メモ）
-- Supabase セットアップ用 SQL（追加分）
-- 使い方: Supabase ダッシュボード → SQL Editor に貼り付けて Run を1回実行
-- 何度実行しても安全なように作ってあります（idempotent）。
-- テーブルはすべて fam_ 接頭辞。既存の fam_ テーブルには触りません。
-- イニシャルはアプリ側でメンバー名から自動生成して保存します。
-- ============================================================

create extension if not exists pgcrypto;

-- ---------- 付箋 ----------
create table if not exists public.fam_notes (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.fam_households(id) on delete cascade,
  member_name  text not null default '',     -- 貼ったメンバー名
  initial      text not null default '',     -- 名前の頭文字（自動入力）
  text         text not null default '',     -- 付箋の本文
  color        text not null default 'yellow', -- 色キー（yellow/pink/blue/green/orange）
  created_at   timestamptz not null default now()
);

-- ---------- インデックス ----------
create index if not exists idx_fam_notes_household on public.fam_notes(household_id, created_at desc);

-- ============================================================
-- RLS（Row Level Security）
-- 既存の fam_ テーブルと同じ方針：アプリ側で「招待コード + 名前 + PIN」を
-- 照合する方式のため、anon キーからの読み書きを全許可します。
-- ※ 低センシティビティな家庭用メモ専用の割り切りです。
-- ============================================================
alter table public.fam_notes enable row level security;

drop policy if exists fam_notes_anon_all on public.fam_notes;
create policy fam_notes_anon_all on public.fam_notes
  for all to anon, authenticated using (true) with check (true);
