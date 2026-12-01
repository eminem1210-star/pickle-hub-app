-- ============================================================
-- 家族共有アプリ 追加モジュール：ダンス練習ノート
-- Supabase セットアップ用 SQL（追加分）
-- 使い方: Supabase ダッシュボード → SQL Editor に貼り付けて Run を1回実行
-- 何度実行しても安全なように作ってあります（idempotent）。
-- テーブルはすべて fam_ 接頭辞。既存の fam_ テーブルには触りません。
-- スター・レベル・バッジ・スタンプは表示時に記録から計算するため、
-- 集計用のテーブルは作りません。
-- ============================================================

create extension if not exists pgcrypto;

-- ---------- ダンス：レッスン記録 ----------
create table if not exists public.fam_dance_logs (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.fam_households(id) on delete cascade,
  member_name  text not null default '',     -- 記録したメンバー名
  lesson_date  date not null,                -- レッスンの日付
  learned      text not null default '',     -- 習ったこと
  reflection   text not null default '',     -- 反省・気づき
  next_goal    text not null default '',     -- 次回の目標
  created_at   timestamptz not null default now()
);

-- ---------- ダンス：やること（チェックリスト） ----------
create table if not exists public.fam_dance_todos (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.fam_households(id) on delete cascade,
  item         text not null,                -- やること（宿題・持ち物・発表会準備など）
  done         boolean not null default false, -- 完了チェック
  created_at   timestamptz not null default now()
);

-- ---------- ダンス：おうち練習メモ ----------
create table if not exists public.fam_dance_practice (
  id            uuid primary key default gen_random_uuid(),
  household_id  uuid not null references public.fam_households(id) on delete cascade,
  member_name   text not null default '',    -- 練習したメンバー名
  practice_date date not null,               -- 練習した日付
  minutes       integer not null default 0,  -- 練習時間（分）
  memo          text not null default '',    -- 練習メモ
  created_at    timestamptz not null default now()
);

-- ---------- インデックス ----------
create index if not exists idx_fam_dance_logs_household     on public.fam_dance_logs(household_id, lesson_date desc);
create index if not exists idx_fam_dance_todos_household    on public.fam_dance_todos(household_id, created_at);
create index if not exists idx_fam_dance_practice_household on public.fam_dance_practice(household_id, practice_date desc);

-- ============================================================
-- RLS（Row Level Security）
-- 既存の fam_ テーブルと同じ方針：アプリ側で「招待コード + 名前 + PIN」を
-- 照合する方式のため、anon キーからの読み書きを全許可します。
-- ※ 低センシティビティな家庭用メモ専用の割り切りです。
-- ============================================================
alter table public.fam_dance_logs     enable row level security;
alter table public.fam_dance_todos    enable row level security;
alter table public.fam_dance_practice enable row level security;

drop policy if exists fam_dance_logs_anon_all on public.fam_dance_logs;
create policy fam_dance_logs_anon_all on public.fam_dance_logs
  for all to anon, authenticated using (true) with check (true);

drop policy if exists fam_dance_todos_anon_all on public.fam_dance_todos;
create policy fam_dance_todos_anon_all on public.fam_dance_todos
  for all to anon, authenticated using (true) with check (true);

drop policy if exists fam_dance_practice_anon_all on public.fam_dance_practice;
create policy fam_dance_practice_anon_all on public.fam_dance_practice
  for all to anon, authenticated using (true) with check (true);
