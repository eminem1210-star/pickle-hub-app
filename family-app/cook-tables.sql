-- ============================================================
-- 家族共有アプリ 追加モジュール：こんだて／冷蔵庫の写真追加／レシート
-- Supabase セットアップ用 SQL（追加分）
-- 使い方: Supabase ダッシュボード → SQL Editor に貼り付けて Run を1回実行
-- 何度実行しても安全なように作ってあります（idempotent）。
-- テーブルはすべて fam_ 接頭辞。既存の fam_ テーブルには触りません。
-- ============================================================

create extension if not exists pgcrypto;

-- ---------- こんだて：買い物リスト ----------
create table if not exists public.fam_cook_list (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.fam_households(id) on delete cascade,
  item         text not null,                -- 買うもの（食材名）
  done         boolean not null default false, -- 購入済みチェック
  created_at   timestamptz not null default now()
);

-- ---------- 冷蔵庫：写真で追加（認識待ちキュー） ----------
-- image_data は端末側で縮小した圧縮済み base64 data URL をそのまま保存します。
-- status: 'pending'（認識待ち）→ 認識が終わると 'done' になり、写真はアプリの一覧から消えます。
create table if not exists public.fam_fridge_photos (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.fam_households(id) on delete cascade,
  image_data   text not null,                -- 圧縮済み base64 data URL
  status       text not null default 'pending', -- pending / done
  created_at   timestamptz not null default now()
);

-- ---------- レシート（写真で自動記録） ----------
-- 写真を 'pending' で保存し、認識処理が store_name / receipt_date /
-- total_amount / items_json を埋めて status を 'done' にします。
-- items_json は [{"name":"品目","price":金額}, ...] の JSON 文字列です。
create table if not exists public.fam_receipts (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.fam_households(id) on delete cascade,
  image_data   text not null,                -- 圧縮済み base64 data URL
  status       text not null default 'pending', -- pending / done
  store_name   text,                         -- 店名（認識後に記入）
  receipt_date date,                         -- レシートの日付（認識後に記入）
  total_amount integer,                      -- 合計金額（円・認識後に記入）
  items_json   text,                         -- 品目と金額の配列（JSON文字列・認識後に記入）
  created_at   timestamptz not null default now()
);

-- ---------- インデックス ----------
create index if not exists idx_fam_cook_list_household     on public.fam_cook_list(household_id, created_at);
create index if not exists idx_fam_fridge_photos_household on public.fam_fridge_photos(household_id, status, created_at);
create index if not exists idx_fam_receipts_household      on public.fam_receipts(household_id, created_at);

-- ============================================================
-- RLS（Row Level Security）
-- 既存の fam_ テーブルと同じ方針：アプリ側で「招待コード + 名前 + PIN」を
-- 照合する方式のため、anon キーからの読み書きを全許可します。
-- ※ 低センシティビティな家庭用メモ専用の割り切りです。
-- ============================================================
alter table public.fam_cook_list     enable row level security;
alter table public.fam_fridge_photos enable row level security;
alter table public.fam_receipts      enable row level security;

drop policy if exists fam_cook_list_anon_all on public.fam_cook_list;
create policy fam_cook_list_anon_all on public.fam_cook_list
  for all to anon, authenticated using (true) with check (true);

drop policy if exists fam_fridge_photos_anon_all on public.fam_fridge_photos;
create policy fam_fridge_photos_anon_all on public.fam_fridge_photos
  for all to anon, authenticated using (true) with check (true);

drop policy if exists fam_receipts_anon_all on public.fam_receipts;
create policy fam_receipts_anon_all on public.fam_receipts
  for all to anon, authenticated using (true) with check (true);
