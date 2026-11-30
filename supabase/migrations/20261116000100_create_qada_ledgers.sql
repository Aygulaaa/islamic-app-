-- Qada (missed prayer) counts, one row per account.
--
-- The app keeps the count on the phone first and copies it here when the
-- reader is signed in, so it survives a reinstall or a new phone. When the
-- phone and this row disagree, the one with the newer `updated_at` wins.
--
-- Run once: Supabase dashboard -> SQL Editor -> paste this file -> Run.

create table if not exists public.qada_ledgers (
  user_id      uuid primary key references auth.users (id) on delete cascade,
  owed         jsonb not null default '{}'::jsonb,  -- {"fajr": 120, "dhuhr": 118, ...}
  made_up      jsonb not null default '{}'::jsonb,  -- same keys: prayers made up so far
  include_witr boolean not null default true,       -- count Witr (Hanafi)
  updated_at   timestamptz not null default now(),  -- set by the app on every change
  constraint owed_is_object check (jsonb_typeof(owed) = 'object'),
  constraint made_up_is_object check (jsonb_typeof(made_up) = 'object')
);

alter table public.qada_ledgers enable row level security;

grant select, insert, update on public.qada_ledgers to authenticated;

create policy "readers see their own qada"
  on public.qada_ledgers for select to authenticated
  using (user_id = auth.uid());

create policy "readers create their own qada"
  on public.qada_ledgers for insert to authenticated
  with check (user_id = auth.uid());

create policy "readers update their own qada"
  on public.qada_ledgers for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());
