-- The outfits a story's main character can wear. The app shows them in the
-- outfit picker before the first chapter and behind the hanger button, and
-- draws the chosen one in place of the character's sprite in every chapter.
--
-- { "character": "aylin", "character_name": "Aylin", "default": "burgundy_knit",
--   "outfits": [ { "id": "burgundy_knit", "name": "Burgundy Knit",
--                  "path": "stories/the_river_remembers/characters/aylin/burgundy_knit.webp" } ] }
--
-- To add an outfit later: upload its picture to the bucket, then append it to
-- "outfits" (supabase/stories/the_river_remembers.sql does this for that story).
-- Phones pick it up the next time the library refreshes; no app update needed.

alter table public.stories add column if not exists wardrobe jsonb;

comment on column public.stories.wardrobe is
  'Outfits for the main character: {character, character_name, default, outfits: [{id, name, path}]}';
