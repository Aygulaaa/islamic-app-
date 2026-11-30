# Interactive stories: architecture and storage

How the story feature is built, where each piece lives, and the answer to one
question: **should chapters be stored as JSON documents, or line by line in
database rows?**

---

## 1. The decision: one JSON document per chapter

**Store each chapter as one JSON document**, in a `jsonb` column
(`story_chapters.script`), with one small row per story and per chapter for
the library. Do **not** split dialogue into one database row per line.

| | One JSON document per chapter (chosen) | One row per line / scene |
| --- | --- | --- |
| Writing a chapter | Write or export one file, paste it in, done | Hundreds of `INSERT`s; ids must line up by hand |
| Branching logic (choices, conditions, effects, branches) | Natural: nested JSON, exactly what the engine runs | Awkward: needs extra tables or JSON columns anyway |
| Loading in the app | **1 query**, one small download (10–60 KB) | Joins across tables, many rows, more to go wrong |
| Offline and caching | Cache one document per chapter with its `version` | Must cache and re-assemble many rows |
| Publishing a change | Update one row; `version` bumps; phones refresh | Partial edits can leave a chapter half-updated |
| Consistency | A chapter is always complete and self-contained | A missing or mistyped row breaks the flow |
| Validation | Parser and SQL view check the whole document | Must check links across rows (the old `story_problems` view) |
| Per-line statistics, translation tools | Possible with SQL on `jsonb`, or later | Easier |

**Why:** a chapter is read and written as a whole. It is a tree of scenes
and steps with logic inside, not a table of independent facts. Relational rows
help when you query and update small pieces independently, and stories don't
need that. The previous version of this app had both (`story_scenes` rows
*and* `story_scripts` documents), and only the documents could carry the real
story; the rows held a simplified copy that drifted.

**When rows would make sense:** if you later want per-line analytics ("which
line do readers quit at?") or a translation workflow per line. Even then, keep
the document as the source of truth and *derive* rows from it with a SQL view
(`jsonb_array_elements` over `script->'scenes'`), so there is still one place
to edit.

**Where the JSON lives:** in the `script` column. Supabase Storage is
supported too (`script_path` names a file in the `stories` bucket), which is
worth it only for documents over ~1 MB. Chapters are far smaller.

## 2. How a chapter reaches the screen

```
 Library tab                 Chapter tap                         Reading
 ───────────                 ───────────                         ───────
 Supabase: stories      ──►  ChapterLoadingPage (Lottie star)  ──► StoryReaderPage
  + story_chapters            │                                     │
  (titles, versions)          ├─ 1. ChapterRepository                ├─ StoryReaderCubit
                              │     cache (same version?) ──► use it │    └─ StoryEngine
                              │     else Supabase script  ──► cache  │       (steps, choices,
                              │     else cache (offline)             │        conditions, effects)
                              │     else bundled copy                │
                              ├─ 2. StoryJsonParser ──► ChapterScript├─ LivingBackground
                              ├─ 3. script.requiredAssets()          │    photo + slow drift
                              ├─ 4. StoryAssetRepository             │    + AmbientParticles
                              │     on phone? ──► use file           │
                              │     else Backblaze B2 ──► save file  └─ StoryDialogueBox
                              │     else bundled fallback
                              └─ 5. ChapterBundle (script + every image on disk)
```

1. **Library.** `StoriesCubit` shows the cached library instantly, then
   refreshes it from Supabase (`stories` + `story_chapters`, no scripts).
2. **Chapter tap.** `ChapterLoadingPage` shows the chapter's backdrop
   full-screen (an image, GIF or video from the bucket: `backdrop_path`, else
   the story cover) with sparkles over it, and at the bottom the star spinner
   (Lottie, recoloured to the theme) and a thin progress line, while
   `PrepareChapter`:
   - loads the chapter document: from the phone's cache when it already has
     the version the library lists; otherwise from Supabase (and caches it);
     offline from any cached copy; finally from the copy bundled in the app;
   - parses it into a `ChapterScript`;
   - lists every background and sprite the chapter can show;
   - downloads them from Backblaze B2 to the phone, 4 at a time, skipping what
     is already there (a file missing from the bucket shows the pastel
     stand-in).
3. **Reading.** `StoryReaderPage` gets a `ChapterBundle` with the script and
   every image already on disk, so taps never wait on the network.
   `StoryReaderCubit` drives the pure `StoryEngine`; the page only draws.
4. **Saving.** The bookmark (scene, step, variables) is saved after every beat.
   Every choice is kept on the phone until the chapter ends, then the whole run
   goes to `story_results`.
5. **Cleaning up.** Opening the next chapter deletes images it no longer needs.
   "Finish story" / "Stop here for now" deletes all of the story's downloads.

## 3. Clean architecture: where each piece lives

The rule: **dependencies point inwards.** `presentation` → `domain` ←
`data`. The domain is plain Dart (no Flutter, Supabase or Backblaze), so it
is easy to test and never changes when a backend does.

```
lib/features/stories/
├── domain/                              pure Dart: what a story IS and DOES
│   ├── entities/
│   │   ├── story.dart                   Story, ChapterInfo (the library)
│   │   ├── chapter_script.dart          ChapterScript, StoryScene, sealed StoryStep
│   │   │                                (LineStep, ChoiceStep, BranchStep, GotoStep,
│   │   │                                EffectsStep, EndStep), conditions, effects
│   │   ├── story_asset.dart             StoryAsset, AssetCatalog, ArtSource
│   │   ├── chapter_bundle.dart          a chapter ready to read
│   │   ├── story_progress.dart          the bookmark
│   │   └── chapter_result.dart          a finished run; ChapterSession
│   ├── engine/story_engine.dart         StoryEngine + StoryState: walks a chapter
│   ├── repositories/                    contracts only (abstract classes)
│   │   ├── story_catalog_repository.dart
│   │   ├── chapter_repository.dart
│   │   ├── story_asset_repository.dart
│   │   ├── story_progress_repository.dart
│   │   └── story_results_repository.dart
│   └── usecases/
│       ├── get_stories.dart
│       ├── prepare_chapter.dart         script → assets → ChapterBundle, with progress
│       ├── story_assets.dart            ResolveAssetUrl, ReleaseStoryAssets
│       └── save_chapter_result.dart
│
├── data/                                how and where: Supabase, B2, disk
│   ├── parsing/
│   │   ├── json_fields.dart             lenient field reading (synonyms, coercion)
│   │   ├── story_json_parser.dart       any chapter JSON → ChapterScript
│   │   └── story_catalog_parser.dart    library rows → Story
│   ├── datasources/
│   │   ├── story_remote_data_source.dart    Supabase tables (+ Storage files)
│   │   ├── story_local_data_source.dart     Hive cache; bundled stories
│   │   ├── story_file_store.dart            downloaded images on the phone
│   │   ├── backblaze/b2_url_builder.dart    bucket path → download URL (public/token)
│   │   └── story_results_remote_data_source.dart
│   └── repositories/                    implement the domain contracts
│
└── presentation/                        Flutter: state and widgets
    ├── providers/                       stories, progress, session,
    │                                    chapter_loader, story_reader cubits
    ├── pages/                           stories, story_detail,
    │                                    chapter_loading (Lottie), story_reader
    └── widgets/
        ├── living_background.dart       cross-fade, slow drift
        ├── ambient_particles.dart       dust / dream / embers / fireflies
        ├── chapter_backdrop.dart        loading-screen image, GIF or video
        ├── star_loader.dart             the Lottie spinner, themed
        ├── story_dialogue_box.dart      the text card for each beat
        ├── story_frame.dart             its ornate frame, nameplate, choice banners
        └── story_art.dart               images from disk/bundle, covers
```

The same layering is used by the two other features added in this change:

```
lib/features/qada/                       missed (qada) prayer tracker
├── domain/   entities/qada_ledger.dart, repositories/qada_repository.dart
├── data/     datasources/ (SharedPreferences, Supabase `qada_ledgers`, JSON)
│             repositories/qada_repository_impl.dart   phone first, account sync
└── presentation/  providers/qada_cubit.dart, pages/qada_page.dart,
                   widgets/ (home card, add-days sheet, prayer styles)

lib/features/book/                       Quran (additions)
├── domain/repository/reading_progress_repository.dart
├── data/repository/reading_progress_repository_impl.dart
└── presentation/providers/reading_progress_cubit.dart
                                         + progress line on the surah list and reader
lib/core/widgets/app_progress_bar.dart   the shared thin progress line
```

Wiring: classes are registered with `injectable` annotations. After adding or
renaming one, run `dart run build_runner build`.

## 4. Backblaze B2: the images

The app downloads each image straight from the bucket, by path.

**Bucket layout (recommended for new stories):**

```
AppAssets1234/
└── stories/
    └── <story_id>/
        ├── cover.webp
        ├── backgrounds/<key>.webp       e.g. dream_pharaoh_hall.webp
        ├── characters/<id>.webp         default sprite
        ├── characters/<id>_<expr>.webp  optional, declare in "assets"
        ├── ch1_loading.mp4              optional loading backdrop (or .gif/.webp)
        └── loader.json                  optional chapter Lottie
```

**All story art lives in the bucket**; none is bundled into the app. The
folder `b2_upload/` in the project mirrors the bucket, and
`tool/upload_to_b2.py` uploads it (only new or changed files):

```
python3 tool/upload_to_b2.py --dry-run
B2_KEY_ID=... B2_APPLICATION_KEY=... python3 tool/upload_to_b2.py
```

It ends by printing the `B2_DOWNLOAD_BASE_URL=` line for `.env`. The key
needs read and write access to the bucket, and stays on your computer.

With that layout and `"assets": { "base": "stories/<story_id>" }`, a chapter
needs no other asset declarations. Files with other names are mapped in the
chapter's `assets` block. That mapping is data, so nothing about file names
is hard-coded in the app any more.

**Loading backdrops.** The loading screen shows `story_chapters.backdrop_path`,
or the story's `cover_path` when it is empty. The file type picks the player:
`.webp`/`.png`/`.jpg` are still images, `.gif` animates, `.mp4`/`.mov`/`.webm`
play muted and looping. To change it, upload the file and update the path:

```sql
update story_chapters set backdrop_path = 'stories/my_story/ch1_loading.mp4'
where story_id = 'my_story' and number = 1;
```

**Public or private bucket**

| | Public bucket (simplest) | Private bucket |
| --- | --- | --- |
| Setup | Bucket Settings → Files in Bucket: **Public** | Keep private, deploy `supabase/functions/b2-download-token` |
| `.env` | `B2_DOWNLOAD_BASE_URL=https://f00X.backblazeb2.com/file/AppAssets1234` | `B2_TOKEN_FUNCTION=b2-download-token` |
| Who can read | Anyone who knows a file's URL | Only the app, with a token that expires (default 1 h) |
| Keys in the app | none | none (the key is a Supabase secret) |

To find the `f00X` host: in the B2 web console open any file in the bucket;
its **Friendly URL** is `https://f00X.backblazeb2.com/file/AppAssets1234/<file>`.
Copy everything before the file name.

**Private bucket setup** (`AppAssets1234` is private, on `f005`). The keys
live in `supabase/.env.secrets`, which stays on your computer (it is not
bundled into the app and is git-ignored):

```
set -a; . supabase/.env.secrets; set +a
supabase secrets set --project-ref iseohujhacmxlvbcyuno \
  B2_KEY_ID="$B2_KEY_ID" B2_APPLICATION_KEY="$B2_APPLICATION_KEY" \
  B2_BUCKET_NAME=AppAssets1234 B2_FILE_PREFIX=stories/ B2_TOKEN_SECONDS=86400
supabase functions deploy b2-download-token --project-ref iseohujhacmxlvbcyuno --no-verify-jwt
```

`--no-verify-jwt` is required: the app's `sb_publishable_` key is not a
JWT, so with verification on, signed-out readers would get no images. The
token only reads files under `stories/` and lasts a day; the app asks for a
new one five minutes before it expires. Images are cached on the phone by
path, so a new token doesn't download anything again.

> **Security:** `.env` is bundled into the app, so anyone can read it from
> an installed copy. Never put a B2 application key in it. For a private
> bucket the key goes into Supabase secrets only, as above.

> **What changed:** the previous code called `api.partners.blaze.me` (the
> BLAZE retail partner API), not Backblaze, so no image could ever download.
> It also kept a hard-coded map of file names in Dart. Both are gone.

## 4b. The wardrobe: outfits for the main character

A story can let the reader dress its main character. The outfits live in
`stories.wardrobe` (jsonb; bundled copy in `assets/stories/catalog.json`):

```json
{ "character": "aylin", "character_name": "Aylin", "default": "burgundy_knit",
  "outfits": [ { "id": "burgundy_knit", "name": "Burgundy Knit",
                 "path": "stories/the_river_remembers/characters/aylin/burgundy_knit.webp" } ] }
```

- **Before the first chapter** the outfit picker opens (`OutfitPickerPage`);
  "Begin the story" saves the choice and opens chapter 1.
- **The hanger button** (on the story page and in the reader's top bar) opens
  the picker again at any time; the reader cross-fades to the new outfit.
- The choice is kept per story on the phone (`WardrobeCubit`,
  SharedPreferences `story_outfits`) and worn in **every chapter**, whatever
  the line's expression. An outfit later removed falls back to the default.
- `PrepareChapter` downloads **every** outfit with each chapter (and skips the
  character's own `characters/<id>.webp`), so changing clothes mid-chapter
  works offline.
- The chapter's `meta.protagonist` is drawn with her thoughts. In The River
  Remembers that puts Aylin in every dream, where everyone else is hidden.

Adding an outfit: see `b2_upload/README.md`.

## 5. Supabase: setting up and publishing

**One-time setup** (SQL Editor, in order):

1. `supabase/migrations/20261116000000_story_chapter_documents.sql`
   adds `script`, `version`, `cover_path`, `loader_path`, the version trigger,
   read policies, and the `story_chapter_problems` check.
2. `supabase/migrations/20261116000100_create_qada_ledgers.sql`
   creates the qada sync table.
3. `supabase/migrations/20261116000200_chapter_backdrops.sql`
   adds `backdrop_path` (the library query reads it).
3b. `supabase/migrations/20261127000000_story_wardrobes.sql`
   adds `stories.wardrobe` (the library query reads it).
4. Optional sample: `supabase/stories/the_river_remembers.sql`.

**Publishing a story:**

```sql
insert into public.stories (id, title, tagline, description, genre, cover_path, published)
values ('my_story', 'My Story', 'One line', 'A paragraph.', 'Spiritual',
        'stories/my_story/cover.webp', true);

insert into public.story_chapters (story_id, number, title, script)
values ('my_story', 1, 'Chapter title', $chapter$ { ...the chapter JSON... } $chapter$::jsonb);

select * from story_chapter_problems;   -- no rows = ready
```

`$chapter$ ... $chapter$` quoting means apostrophes inside the JSON need no
escaping.

**Updating a chapter:** `update story_chapters set script = '...' where ...`.
The trigger bumps `version`; phones download the new copy the next time the
chapter opens, and keep using their cached copy otherwise.

**Without a backend:** the chapter documents listed in
`assets/stories/catalog.json` ship inside the app (text only, a few KB). They
fill the library when Supabase has nothing published, and serve as the offline
fallback for chapters with the same story id. Their images still come from the
bucket.

## 6. Content rules for the Prophet scenes

The sample chapters are the Prophet Musa (peace be upon him) dream sequence,
kept word for word. The format supports the rules they follow:

- `"show": false` or `"sprite": null` on a character: never drawn, no stand-in.
  Use it for every Prophet.
- `"source": "Quran 28:7"` on a line shows the citation under it.
- `"ambience": "dream"` gives dream scenes their own light.

## 7. Checklist for a new chapter

1. Write the chapter JSON (see `docs/STORY_JSON_FORMAT.md`).
2. Put its images in `b2_upload/stories/<story_id>/…` (WebP, < 400 KB) and
   run `tool/upload_to_b2.py`.
3. Insert or update the `story_chapters` row.
4. `select * from story_chapter_problems;` returns nothing.
5. Open the chapter in a debug build; fix anything logged as
   `Chapter n (Supabase): …`.
