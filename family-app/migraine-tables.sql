-- ============================================================
-- 偏頭痛チェック（単体版「偏頭痛リスクチェック」と同じ内容への拡張用）
-- fam_migraine_logs へ列を追加するだけの冪等なSQLです。
-- 既存の行・既存の列には一切影響しません（新しい列は既定値で埋まります）。
-- Supabase ダッシュボード → SQL Editor で1回だけ実行してください。
-- ============================================================

-- 今日の体調チェック10項目（キーの配列。例: ["sleep_short","neck"]）
alter table public.fam_migraine_logs
  add column if not exists factors jsonb not null default '[]'::jsonb;

-- 頭痛の強さ（0〜10、未記録は null）
alter table public.fam_migraine_logs
  add column if not exists severity int;

-- 薬を飲んだか
alter table public.fam_migraine_logs
  add column if not exists took_medicine boolean not null default false;

-- メモ
alter table public.fam_migraine_logs
  add column if not exists memo text not null default '';

-- 判定に使った地域（tokai/obu/chita/handa/nagoya）
alter table public.fam_migraine_logs
  add column if not exists area text not null default 'tokai';
