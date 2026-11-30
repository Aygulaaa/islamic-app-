-- Chapter results: what the reader did in one reading session.
--
-- The app keeps a run's choices in local storage while it is being played.
-- When the reader ends a chapter, the whole session's choices and the final
-- variable values are written here, and the local copy (plus the downloaded
-- story assets) is deleted from the device.
--
-- Run once: Supabase dashboard -> SQL Editor -> paste this file -> Run.

create table public.story_results (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid references auth.users (id) on delete cascade, -- null = anonymous reader
  story_id    text not null,
  chapter     int  not null,                 -- the chapter that was ended
  replayed    boolean not null default false, -- the chapter was replayed before ending
  choices     jsonb not null default '[]'::jsonb,
              -- every choice of the session, in order:
              -- [{"chapter": 1, "sceneId": "alarm", "label": "Get up…", "next": "wudu", "at": "…"}]
  values      jsonb not null default '{}'::jsonb, -- story variables at the end (stats, flags)
  ending      text,                               -- ending id, when the chapter reached one
  created_at  timestamptz not null default now()
);

create index story_results_user_idx on public.story_results (user_id, story_id, created_at);
create index story_results_story_idx on public.story_results (story_id, chapter);

alter table public.story_results enable row level security;

-- Readers write their own runs; anonymous readers write runs without a user.
create policy "readers save their own chapter results"
  on public.story_results for insert
  to anon, authenticated
  with check (auth.uid() is null or user_id = auth.uid());

-- Readers read back their own runs; there is nothing to see for anonymous ones.
create policy "readers see their own chapter results"
  on public.story_results for select
  to authenticated
  using (user_id = auth.uid());
