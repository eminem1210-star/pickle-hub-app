-- ============================================================
-- インビザライン交換お知らせ（家族共有版）Supabase セットアップ用 SQL
-- 使い方: Supabase ダッシュボード → SQL Editor に貼り付けて Run を1回実行
-- 何度実行しても安全なように作ってあります（idempotent）。
-- テーブルはすべて inv_ 接頭辞。PICKLE HUB / 家族共有アプリ（fam_）には触りません。
-- ============================================================

create extension if not exists pgcrypto;

-- ---------- 世帯（家族） ----------
create table if not exists public.inv_households (
  id          uuid primary key default gen_random_uuid(),
  name        text not null,
  invite_code text not null unique,
  created_at  timestamptz not null default now()
);

-- ---------- 家族メンバー（名前 + 4桁PINでログイン） ----------
create table if not exists public.inv_members (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.inv_households(id) on delete cascade,
  name         text not null,
  pin          text not null,
  created_at   timestamptz not null default now(),
  unique (household_id, name)
);

-- ---------- 治療の設定と今の状態（世帯に1行） ----------
create table if not exists public.inv_settings (
  id             uuid primary key default gen_random_uuid(),
  household_id   uuid not null unique references public.inv_households(id) on delete cascade,
  start_date     date not null,                 -- 治療開始日
  first_number   int  not null default 1,       -- 最初のアライナー番号
  total          int  not null default 29,      -- 全部の個数
  cycle_days     int  not null default 7,       -- 交換周期（日）
  current_number int  not null default 1,       -- 今つけている番号
  current_since  date not null,                 -- 今の番号をつけ始めた日
  next_date      date not null,                 -- 次の交換予定日（ずらした結果もここに入る）
  updated_at     timestamptz not null default now()
);

-- ---------- 交換の履歴 ----------
create table if not exists public.inv_exchanges (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.inv_households(id) on delete cascade,
  from_number  int  not null,
  to_number    int  not null,
  exchanged_on date not null,                   -- 実際に交換した日
  prev_since   date not null,                   -- 取り消し用：交換前の current_since
  prev_next    date not null,                   -- 取り消し用：交換前の next_date
  by_name      text not null default '',
  created_at   timestamptz not null default now()
);

-- ---------- まいにちの写真（1日1枚、base64で保存） ----------
create table if not exists public.inv_photos (
  id             uuid primary key default gen_random_uuid(),
  household_id   uuid not null references public.inv_households(id) on delete cascade,
  photo_date     date not null,
  day_number     int  not null,                 -- 開始日から何日目
  aligner_number int  not null,                 -- その日に付けていた番号
  image_data     text not null,                 -- 縮小済み JPEG の data URL
  created_by     text not null default '',
  created_at     timestamptz not null default now(),
  unique (household_id, photo_date)
);

-- ---------- インデックス ----------
create index if not exists idx_inv_members_household   on public.inv_members(household_id);
create index if not exists idx_inv_exchanges_household on public.inv_exchanges(household_id, created_at);
create index if not exists idx_inv_photos_household    on public.inv_photos(household_id, photo_date);

-- ============================================================
-- RLS（Row Level Security）
-- このアプリはログイン認証の代わりに「招待コード + 名前 + PIN」を
-- アプリ側で照合する方式のため、anon キーからの読み書きを全許可します。
-- ※ 低センシティビティな家庭用記録専用の割り切りです。
--   お金・医療など重要な情報は入れないでください。
-- ============================================================
alter table public.inv_households enable row level security;
alter table public.inv_members    enable row level security;
alter table public.inv_settings   enable row level security;
alter table public.inv_exchanges  enable row level security;
alter table public.inv_photos     enable row level security;

drop policy if exists inv_households_anon_all on public.inv_households;
create policy inv_households_anon_all on public.inv_households
  for all to anon, authenticated using (true) with check (true);

drop policy if exists inv_members_anon_all on public.inv_members;
create policy inv_members_anon_all on public.inv_members
  for all to anon, authenticated using (true) with check (true);

drop policy if exists inv_settings_anon_all on public.inv_settings;
create policy inv_settings_anon_all on public.inv_settings
  for all to anon, authenticated using (true) with check (true);

drop policy if exists inv_exchanges_anon_all on public.inv_exchanges;
create policy inv_exchanges_anon_all on public.inv_exchanges
  for all to anon, authenticated using (true) with check (true);

drop policy if exists inv_photos_anon_all on public.inv_photos;
create policy inv_photos_anon_all on public.inv_photos
  for all to anon, authenticated using (true) with check (true);
