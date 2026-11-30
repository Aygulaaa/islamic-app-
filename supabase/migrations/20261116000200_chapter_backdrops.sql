-- What the chapter loading screen shows behind the spinner: an image, a GIF
-- or a video (.mp4 / .mov / .webm) in the Backblaze bucket, e.g.
--   update story_chapters set backdrop_path = 'stories/my_story/ch1_loading.mp4'
--   where story_id = 'my_story' and number = 1;
-- Null shows the story's cover (stories.cover_path).
--
-- Run after 20261116000000_story_chapter_documents.sql.

alter table public.story_chapters
  add column if not exists backdrop_path text;
