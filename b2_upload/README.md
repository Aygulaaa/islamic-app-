# Files for the Backblaze B2 bucket

This folder mirrors the bucket `AppAssets1234`: `stories/the_river_remembers/cover.webp`
here becomes `stories/the_river_remembers/cover.webp` there. It is **not**
bundled into the app; the app downloads these files from Backblaze.

Upload (only new or changed files are sent):

```
python3 tool/upload_to_b2.py --dry-run          # what would be uploaded
B2_KEY_ID=... B2_APPLICATION_KEY=... python3 tool/upload_to_b2.py
```

The script prints the `B2_DOWNLOAD_BASE_URL=...` line to put in `.env`.

Naming: chapters name every file outright in their `assets` block
(`tool/build_river_remembers.py` writes it), so folders and extensions are
free. Everything is uploaded exactly as it is here: no conversion.
A chapter's loading screen shows `stories/<story_id>/cover.webp`, or the file
in `story_chapters.backdrop_path` (an image, a GIF or an .mp4 video).

Backgrounds: put the finished PNG in
`stories/<story_id>/backgrounds/` (any subfolder, e.g. `real_time_ep_2/`),
named after the scene's `background` key, with no spaces. Run
`tool/build_river_remembers.py`; it finds the file, and tells you which
keys still have no picture. What moves in each picture (lamps, rain, mist,
light through windows) is set in `LIVING` in that tool.

Character art: put the raw pictures (PNG, any name) in
`art_source/stories/<story_id>/characters/` and run
`tool/prepare_story_art.py`. It removes plain studio backgrounds, cleans the
edges and writes lossless PNG sprites here under the story's ids.
Don't put raw pictures in `characters/` here: everything here gets uploaded.

Aylin's outfits are `stories/the_river_remembers/characters/aylin/<outfit>.png`.
To add one: drop its picture in `art_source/.../characters/aylin/`, run
`tool/prepare_story_art.py`, give it a name in `OUTFITS` in
`tool/build_river_remembers.py`, run that tool, upload, and run
`supabase/stories/the_river_remembers.sql`. Phones show the new outfit the
next time the library refreshes; no app update is needed.

Keep this folder: it is the source copy of what is in the bucket.
