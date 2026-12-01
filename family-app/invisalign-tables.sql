-- ============================================================
-- 家族共有アプリ 追加モジュール：インビザライン
-- Supabase セットアップ用 SQL（追加分）
-- 使い方: Supabase ダッシュボード → SQL Editor に貼り付けて Run を1回実行
-- 何度実行しても安全なように作ってあります（idempotent）。
-- テーブルはすべて fam_ 接頭辞。既存の fam_ テーブルには触りません。
-- ============================================================

create extension if not exists pgcrypto;

-- ---------- インビザラインの状態（世帯ごとに1行） ----------
create table if not exists public.fam_inv_state (
  id            uuid primary key default gen_random_uuid(),
  household_id  uuid not null references public.fam_households(id) on delete cascade,
  start_date    date not null,               -- 治療をはじめた日
  current_no    int  not null default 1,     -- 今つけている番号
  total_count   int  not null default 29,    -- 全部で何番まで
  cycle_days    int  not null default 7,     -- 交換の周期（何日ごと）
  current_since date not null,               -- 今の番号をつけ始めた日
  next_date     date not null,               -- 次の交換予定日（ずらし対応のため保持）
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  unique (household_id)
);

-- ---------- インビザラインの交換履歴 ----------
-- aligner_no は「交換後につけた番号」。prev_since / prev_next は
-- 取り消し（もどす）で交換前の状態に戻すために保持します。
create table if not exists public.fam_inv_history (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.fam_households(id) on delete cascade,
  aligner_no   int  not null,                -- 交換後につけた番号
  exchanged_on date not null,                -- 交換した日
  prev_since   date,                         -- 交換前の「つけ始めた日」
  prev_next    date,                         -- 交換前の「次の交換予定日」
  created_by   text not null default '',
  created_at   timestamptz not null default now()
);

-- ---------- インビザラインの毎日の写真（1日1枚・同日は入れ替え） ----------
-- image_data は端末側で縮小した圧縮済み base64 data URL をそのまま保存します。
create table if not exists public.fam_inv_photos (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.fam_households(id) on delete cascade,
  taken_date   date not null,                -- 写真の日
  aligner_no   int  not null,                -- その日に付けていた番号
  image_data   text not null,                -- 圧縮済み base64 data URL
  created_by   text not null default '',
  created_at   timestamptz not null default now(),
  unique (household_id, taken_date)
);

-- ---------- インデックス ----------
create index if not exists idx_fam_inv_state_household   on public.fam_inv_state(household_id);
create index if not exists idx_fam_inv_history_household on public.fam_inv_history(household_id, created_at);
create index if not exists idx_fam_inv_photos_household  on public.fam_inv_photos(household_id, taken_date);

-- ============================================================
-- RLS（Row Level Security）
-- 既存の fam_ テーブルと同じ方針：アプリ側で「招待コード + 名前 + PIN」を
-- 照合する方式のため、anon キーからの読み書きを全許可します。
-- ※ 低センシティビティな家庭用メモ専用の割り切りです。
-- ============================================================
alter table public.fam_inv_state   enable row level security;
alter table public.fam_inv_history enable row level security;
alter table public.fam_inv_photos  enable row level security;

drop policy if exists fam_inv_state_anon_all on public.fam_inv_state;
create policy fam_inv_state_anon_all on public.fam_inv_state
  for all to anon, authenticated using (true) with check (true);

drop policy if exists fam_inv_history_anon_all on public.fam_inv_history;
create policy fam_inv_history_anon_all on public.fam_inv_history
  for all to anon, authenticated using (true) with check (true);

drop policy if exists fam_inv_photos_anon_all on public.fam_inv_photos;
create policy fam_inv_photos_anon_all on public.fam_inv_photos
  for all to anon, authenticated using (true) with check (true);
