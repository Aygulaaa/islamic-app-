-- Story chapters as documents.
--
-- Each chapter of a story is ONE JSON document (scenes, dialogue, choices,
-- characters, assets), stored in `story_chapters.script`. The app reads:
--
--   stories         the library: one row per story
--   story_chapters  one row per chapter, the whole chapter in `script`
--                   (or a JSON file in the `stories` Storage bucket, named
--                   in `script_path`)
--
-- See docs/STORY_ARCHITECTURE.md for why, and docs/STORY_JSON_FORMAT.md for
-- the document format.
--
-- Builds on either earlier schema (20260930120000_create_stories.sql or
-- docs/legacy/aylin_story_supabase.sql) and is safe to run more than once.
-- `story_scenes` and `story_scripts` are no longer read by the app; they are
-- left in place so nothing is lost.
--
-- Run: Supabase dashboard -> SQL Editor -> paste this file -> Run.

-- Story ids may use underscores, e.g. the_river_remembers.
alter table public.stories drop constraint if exists stories_id_check;
alter table public.stories drop constraint if exists stories_id_format;
alter table public.stories
  add constraint stories_id_format check (id ~ '^[a-z0-9]+([_-][a-z0-9]+)*$');

alter table public.stories
  add column if not exists cover_path text,  -- cover image path in the B2 bucket
  add column if not exists updated_at timestamptz not null default now();

alter table public.story_chapters
  add column if not exists script      jsonb,  -- the chapter document
  add column if not exists script_path text,   -- or a JSON file in Storage bucket `stories`
  add column if not exists version     int not null default 1,
  add column if not exists loader_path text,   -- optional Lottie (B2 path) shown while loading
  add column if not exists updated_at  timestamptz not null default now();

-- Document chapters carry their own start scene and backgrounds.
alter table public.story_chapters alter column background drop not null;
alter table public.story_chapters alter column start_scene drop not null;

alter table public.story_chapters drop constraint if exists story_chapters_script_shape;
alter table public.story_chapters
  add constraint story_chapters_script_shape
  check (script is null or jsonb_typeof(script) in ('object', 'array'));

-- Every change to a chapter's document bumps its version, so phones holding
-- an older cached copy download the new one; unchanged chapters are served
-- from the phone without a download.
create or replace function public.story_chapters_bump_version()
returns trigger
language plpgsql
as $$
begin
  if new.script is distinct from old.script
     or new.script_path is distinct from old.script_path then
    new.version := old.version + 1;
    new.updated_at := now();
  end if;
  return new;
end;
$$;

drop trigger if exists story_chapters_bump_version on public.story_chapters;
create trigger story_chapters_bump_version
  before update on public.story_chapters
  for each row execute function public.story_chapters_bump_version();

-- The app only reads, and only published stories.
alter table public.stories enable row level security;
alter table public.story_chapters enable row level security;
grant select on public.stories, public.story_chapters to anon, authenticated;

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'stories'
      and policyname = 'Published stories are readable'
  ) then
    create policy "Published stories are readable"
      on public.stories for select to anon, authenticated
      using (published);
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'story_chapters'
      and policyname = 'Chapters of published stories are readable'
  ) then
    create policy "Chapters of published stories are readable"
      on public.story_chapters for select to anon, authenticated
      using (exists (
        select 1 from public.stories s where s.id = story_id and s.published
      ));
  end if;
end;
$$;

-- Optional: chapter documents as files in Storage instead of in `script`.
insert into storage.buckets (id, name, public)
values ('stories', 'stories', false)
on conflict (id) do nothing;

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname = 'storage' and tablename = 'objects'
      and policyname = 'Story chapter files are readable'
  ) then
    create policy "Story chapter files are readable"
      on storage.objects for select to anon, authenticated
      using (bucket_id = 'stories');
  end if;
end;
$$;

-- Authoring checklist: after adding or editing a chapter, run
--   select * from story_chapter_problems;
-- No rows = every chapter has a readable document. (The app also logs, in
-- debug builds, each line it had to skip or guess.)
create or replace view public.story_chapter_problems
with (security_invoker = true) as
select story_id, number, 'no document: set script or script_path' as problem
from public.story_chapters
where script is null and coalesce(script_path, '') = ''

union all
select story_id, number, 'the document has no scenes, steps or lines'
from public.story_chapters
where jsonb_typeof(script) = 'object'
  and not (script ?| array['scenes', 'nodes', 'steps', 'lines', 'chapters'])

union all
select story_id, number,
       'meta.start_scene "' || (script -> 'meta' ->> 'start_scene') || '" is not one of the scenes'
from public.story_chapters
where jsonb_typeof(script -> 'scenes') = 'object'
  and script -> 'meta' ->> 'start_scene' is not null
  and not ((script -> 'scenes') ? (script -> 'meta' ->> 'start_scene'))

union all
select c.story_id, c.number, 'chapter numbers must be 1, 2, 3... without gaps'
from (
  select story_id, number,
         row_number() over (partition by story_id order by number) as expected
  from public.story_chapters
) c
where c.number <> c.expected;

revoke all on public.story_chapter_problems from anon, authenticated;
