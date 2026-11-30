-- Interactive stories.
--
-- Text and structure live in these tables; images live on Cloudflare R2 under
--   stories/<story id>/cover.webp
--   stories/<story id>/backgrounds/<key>.webp
--   stories/<story id>/characters/<key>.webp
-- See docs/stories_guide.md for how the pieces fit together.
--
-- Run once: Supabase dashboard -> SQL Editor -> paste this file -> Run.

-- One row per story. `id` is also the story's folder name on R2.
create table public.stories (
  id          text primary key
              check (id ~ '^[a-z0-9]+(-[a-z0-9]+)*$'), -- e.g. before-fajr
  title       text not null,
  tagline     text not null default '',
  description text not null default '',
  genre       text not null default '',
  sort_order  int not null default 0,          -- lower comes first in the app
  published   boolean not null default false,  -- drafts are invisible to the app
  created_at  timestamptz not null default now()
);

-- Chapters are numbered 1, 2, 3... inside a story.
create table public.story_chapters (
  story_id    text not null references public.stories (id)
              on update cascade on delete cascade,
  number      int not null check (number >= 1),
  title       text not null,
  background  text not null,                   -- default background image key
  start_scene text not null default 'start',   -- id of the first scene
  primary key (story_id, number)
);

-- Scenes form a graph inside one chapter: each scene either continues to
-- `next` on tap, offers `choices`, or (neither) ends the chapter.
create table public.story_scenes (
  story_id   text not null,
  chapter    int not null,
  id         text not null,                    -- unique inside the chapter
  speaker    text,                             -- name on the dialogue box; null = narration
  character  text,                             -- character image key
  background text,                             -- overrides the chapter background
  body       text not null,                    -- what the reader sees
  next       text,                             -- scene id shown on tap
  choices    jsonb not null default '[]'::jsonb, -- [{"label": "...", "next": "scene-id"}]
  primary key (story_id, chapter, id),
  foreign key (story_id, chapter)
    references public.story_chapters (story_id, number)
    on update cascade on delete cascade,
  constraint choices_is_a_list check (jsonb_typeof(choices) = 'array'),
  constraint next_or_choices_not_both check (next is null or choices = '[]'::jsonb)
);

-- The app only reads, and only published stories. Writing happens in the
-- dashboard / SQL editor, which bypasses these policies.
alter table public.stories enable row level security;
alter table public.story_chapters enable row level security;
alter table public.story_scenes enable row level security;

grant select on public.stories, public.story_chapters, public.story_scenes
  to anon, authenticated;

create policy "Published stories are readable"
  on public.stories for select to anon, authenticated
  using (published);

create policy "Chapters of published stories are readable"
  on public.story_chapters for select to anon, authenticated
  using (exists (
    select 1 from public.stories s where s.id = story_id and s.published
  ));

create policy "Scenes of published stories are readable"
  on public.story_scenes for select to anon, authenticated
  using (exists (
    select 1 from public.stories s where s.id = story_id and s.published
  ));

-- Every mistake in the story data, one row per problem. After adding or
-- editing a story, run:   select * from story_problems;
-- No rows = all good. The app hides a story that has an "error".
create view public.story_problems
with (security_invoker = true) as
with recursive reachable (story_id, chapter, id) as (
  select c.story_id, c.number, c.start_scene
  from public.story_chapters c
  union
  select s.story_id, s.chapter, target.id
  from reachable r
  join public.story_scenes s
    on s.story_id = r.story_id and s.chapter = r.chapter and s.id = r.id
  cross join lateral (
    select s.next where s.next is not null
    union all
    select choice ->> 'next' from jsonb_array_elements(s.choices) choice
  ) as target (id)
)
select st.id as story_id, null::int as chapter, null::text as scene,
       'error' as level, 'the story has no chapters' as problem
from public.stories st
where not exists (select 1 from public.story_chapters c where c.story_id = st.id)

union all
select c.story_id, c.number, null, 'error',
       'chapters must be numbered 1, 2, 3... without gaps'
from (
  select story_id, number,
         row_number() over (partition by story_id order by number) as expected
  from public.story_chapters
) c
where c.number <> c.expected

union all
select c.story_id, c.number, c.start_scene, 'error',
       'start_scene "' || c.start_scene || '" does not exist in this chapter'
from public.story_chapters c
where not exists (
  select 1 from public.story_scenes s
  where s.story_id = c.story_id and s.chapter = c.number and s.id = c.start_scene
)

union all
select s.story_id, s.chapter, s.id, 'error',
       'next "' || s.next || '" does not exist in this chapter'
from public.story_scenes s
where s.next is not null and not exists (
  select 1 from public.story_scenes t
  where t.story_id = s.story_id and t.chapter = s.chapter and t.id = s.next
)

union all
select s.story_id, s.chapter, s.id, 'error',
       'a choice has no "label": ' || choice::text
from public.story_scenes s
cross join jsonb_array_elements(s.choices) choice
where coalesce(choice ->> 'label', '') = ''

union all
select s.story_id, s.chapter, s.id, 'error',
       'choice "' || coalesce(choice ->> 'label', '') || '" goes to "'
         || coalesce(choice ->> 'next', '') || '", which does not exist in this chapter'
from public.story_scenes s
cross join jsonb_array_elements(s.choices) choice
where not exists (
  select 1 from public.story_scenes t
  where t.story_id = s.story_id and t.chapter = s.chapter
    and t.id = choice ->> 'next'
)

union all
select c.story_id, c.number, null, 'error',
       'no ending: every scene has a next or choices, so the chapter never finishes'
from public.story_chapters c
where not exists (
  select 1 from reachable r
  join public.story_scenes s
    on s.story_id = r.story_id and s.chapter = r.chapter and s.id = r.id
  where r.story_id = c.story_id and r.chapter = c.number
    and s.next is null and s.choices = '[]'::jsonb
)

union all
select s.story_id, s.chapter, s.id, 'warning',
       'nothing leads to this scene, so readers never see it (typo in a next?)'
from public.story_scenes s
where not exists (
  select 1 from reachable r
  where r.story_id = s.story_id and r.chapter = s.chapter and r.id = s.id
);

-- The checklist is for you in the dashboard, not for the app.
revoke all on public.story_problems from anon, authenticated;
