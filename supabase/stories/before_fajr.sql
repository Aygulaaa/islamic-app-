-- "Before Fajr": the sample story, and a model for writing your own.
--
-- Run in Supabase -> SQL Editor. Running it again replaces the story with this
-- file's version, so keep editing the file and re-running it.
--
-- Images (Cloudflare R2):
--   stories/before-fajr/cover.webp
--   stories/before-fajr/backgrounds/bedroom.webp
--   stories/before-fajr/backgrounds/kitchen.webp
--   stories/before-fajr/backgrounds/dawn-window.webp
--   stories/before-fajr/characters/nana.webp
--   stories/before-fajr/characters/amina.webp

begin;

-- Deleting the story also deletes its chapters and scenes.
delete from public.stories where id = 'before-fajr';

insert into public.stories
  (id, title, tagline, description, genre, sort_order, published)
values
  ('before-fajr', 'Before Fajr',
   'A quiet morning, and one small choice.',
   'Amina''s alarm goes off before dawn, and her grandmother is already awake. Two short chapters about small choices, early mornings and the comfort of being looked after.',
   'Slice of life', 0, true);

insert into public.story_chapters
  (story_id, number, title, background, start_scene)
values
  ('before-fajr', 1, 'The Alarm', 'bedroom', 'start'),
  ('before-fajr', 2, 'Tea with Nana', 'kitchen', 'start');

insert into public.story_scenes
  (story_id, chapter, id, speaker, character, background, body, next, choices)
values
  -- Chapter 1: The Alarm
  ('before-fajr', 1, 'start', null, null, null,
   '4:52 a.m. The room is still dark. Somewhere outside, a bird tries out the first note of the morning.',
   'alarm', '[]'),
  ('before-fajr', 1, 'alarm', null, null, null,
   'Amina''s phone buzzes softly on the nightstand. Fajr is in eight minutes.',
   null, '[{"label": "Get up and make wudu", "next": "wudu"},
            {"label": "Five more minutes…", "next": "snooze"}]'),
  ('before-fajr', 1, 'snooze', null, null, null,
   'She pulls the blanket over her head. The warmth is convincing. Then the buzzing comes again, and this time, so does a knock.',
   'nana', '[]'),
  ('before-fajr', 1, 'nana', 'Nana', 'nana', null,
   'Amina, jaan. The water is warm and the prayer mat is waiting. Come, we''ll pray together.',
   null, '[{"label": "Coming, Nana", "next": "wudu"},
            {"label": "Why does it have to be so early?", "next": "why"}]'),
  ('before-fajr', 1, 'why', 'Nana', 'nana', null,
   'Because the world is quiet now, and a quiet heart listens best. You''ll see.',
   'wudu', '[]'),
  ('before-fajr', 1, 'wudu', null, null, 'dawn-window',
   'Cool water on her face. By the time she reaches the mat, sleep has slipped away and the window has turned the palest blue.',
   'after', '[]'),
  ('before-fajr', 1, 'after', 'Amina', 'amina', 'dawn-window',
   'It''s strange. I feel more awake than I did all day yesterday.',
   null, '[]'),
  -- Chapter 2: Tea with Nana
  ('before-fajr', 2, 'start', null, null, null,
   'The kettle hums. Nana sets two glasses on the table, the way she has every morning for as long as Amina can remember.',
   'ask', '[]'),
  ('before-fajr', 2, 'ask', 'Nana', 'nana', null,
   'You''re quiet today. Something on your heart?',
   null, '[{"label": "Tell her about the exam", "next": "exam"},
            {"label": "Say it''s nothing", "next": "nothing"}]'),
  ('before-fajr', 2, 'nothing', 'Amina', 'amina', null,
   'It''s nothing, really.',
   'nana-knows', '[]'),
  ('before-fajr', 2, 'nana-knows', 'Nana', 'nana', null,
   'Mm. ''Nothing'' usually has a name. Take your time.',
   'exam', '[]'),
  ('before-fajr', 2, 'exam', 'Amina', 'amina', null,
   'I have my exam today. What if I study everything and still fail?',
   'advice', '[]'),
  ('before-fajr', 2, 'advice', 'Nana', 'nana', null,
   'Then you''ll have done your part. Tie your camel, jaan, and trust Allah with the rest.',
   'end', '[]'),
  ('before-fajr', 2, 'end', null, null, null,
   'Amina wraps her hands around the warm glass. The worry is still there, but smaller now, like a stone she can carry.',
   null, '[]');
commit;

-- Should return no rows.
select * from public.story_problems where story_id = 'before-fajr';

