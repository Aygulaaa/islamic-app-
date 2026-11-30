# Aylin — "The River Remembers": setup guide

This is where everything about **Aylin's story** lives, and what to do with the
JSON you already wrote.

- The story itself: [`aylin_story.json`](./aylin_story.json) (source of truth).
- The engine that runs it: `lib/features/stories/domain/entities/story_engine.dart`.
- The reader that plays it: `lib/features/stories/presentation/pages/story_reader_page.dart`.

## 1. Where the story JSON goes

`docs/aylin_story.json` is the authoring file. To make the app able to load it,
copy it into the Flutter asset folder as **one chapter file per chapter**:

```
assets/
  stories/
    aylin_river_and_well/
      ch1.json     ← stories s01–s07 (chapter 1: "The Basket" — the dream house through Nene)
      ch2.json     ← stories s08–s09 + inv_* (chapter 2: the library hub, then the investigation)
      ch3.json     ← stories s10–s13 (chapter 3)
      ch4.json     ← stories s14–s_rush (chapter 4)
      ch5.json     ← stories s16–s19 (chapter 5)
      ch6.json     ← stories end_* (chapter 6: endings)
```

The chapters are generated from the story JSON (`docs/the_river_remembers_v1_1.json`
/ `docs/first_chapter.json`, story version **1.1** — "The River Remembers",
subtitle "Aylin and the Page That Floated"). The dream sequences (`s01*`–`s06_wake`)
and the real-life investigation beats (`inv_*`, `s08`+ library, …) share these
chapter slots; the real-life part is still being rewritten, the dream part is the
current, locked version.

Why one file per chapter: the app loads only the chapter the reader opens, and
the reader retrieves only that chapter's backgrounds/characters — the whole
story never lands in memory at once.

To add a new chapter later, copy the previous chapter file and rename it
(`ch7.json`), keep its scenes, and bump the next chapter's `start_scene` where
the flow continues.

The app loads a chapter through the clean architecture stack:

```
GetStory (domain/usecases) 
  → StoryRepository.getScript(storyId, chapter: n)   (data/repositories)
    → StoryScriptDataSource.load(storyId, chapter: n) (data/datasources, assets/stories/<storyId>/ch<n>.json)
      → StoryScriptModel.fromJson(json)     (data/models)
        → StoryScript                        (domain/entities/story_engine.dart)
          → StoryEngine                       (domain/entities/story_engine.dart)
```

The reader page (`lib/features/stories/presentation/pages/story_reader_page.dart`)
is driven by that engine: it loads the chapter script, walks scenes with
`StoryEngine.advance`, renders choices with `StoryEngine.optionsFor`,
locks choices with `StoryEngine.isUsable`, and applies picks with
`StoryEngine.choose` — all through the clean architecture layers.

The text itself is rendered by the reusable presentation widget
`lib/features/stories/presentation/widgets/story_dialogue_box.dart`
(`StoryDialogueBox`): narration, dialogue, prompts, choices, ending slot and
the "tap to continue" affordance in one place. It is styled with Flutter layers
(gradient scrim + border + typography), not an SVG asset — recommended, since an
SVG would only be needed for ornate artwork behind the text, and the widget can
be swapped later without touching the engine.

Omit `chapter` to load the full story (`assets/stories/<storyId>.json`).
If the file is missing the datasource returns `null` and the reader shows its
empty state.

When a chapter's flow runs past the scenes bundled for it (the last scene of a
chapter `goto`s / branches / chooses into a scene that belongs to the next
chapter), the reader hands off: it opens the chapter that owns the target scene
and continues there. A branch that falls through (e.g. `else: "continue"`) simply
opens the next chapter.

## 2. What every part of the JSON means

| JSON key | Goes to / means |
| --- | --- |
| `meta.id` | story id, also the asset/story folder name |
| `meta.title`, `meta.subtitle` | library card copy |
| `meta.start_scene` | first scene id the reader enters at |
| `stats` | stat definitions: `key`, `label`, `min`, `max`, `start`, `color` |
| `variables` | flat runtime values: stats and story variables share one namespace |
| `characters` | `name`, `role`, `expressions` (sprite per expression) |
| `backgrounds` | list of background keys, e.g. `dream_house_night` |
| `scenes.<sceneId>.background`, `.music` | scene art/music overrides |
| `scenes.<sceneId>.steps[]` | ordered steps: `narration`, `dialogue`, `thought`, `effects`, `choice`, `branch`, `goto`, `end` |

Steps:

- `narration` / `dialogue` / `thought` / `effects` — what the reader sees, or the
  variable changes (`effects.add`, `effects.set`, `effects.toast`).
- `choice` — `{ prompt, options: [{ text, requires[], lock_hint, add, set, goto }] }`.
- `branch` — `{ cases: [{ if: [{ var, op, value }], goto }], else }`.
- `goto` — `{ scene }` → move to that scene.
- `end` — `{ ending_id, title }` → the ending.

Conditions: `{ var, op, value }` with `op` in `==`, `!=`, `>`, `>=`, `<`, `<=`.

## 3. Scene → background map

One scene does **not** get one background. Several scenes share a background
(the same place, different story beat), and scenes without their own fall back
to the chapter background.

Story version **1.1** — backgrounds are named after the story beat they carry
(`dream_*` for the dream sequences, plain names for the real-life places).

| Scene | Background |
| --- | --- |
| s01_dream_house | `dream_pharaoh_hall` |
| s01b_dream_street | `dream_street_night` |
| s01c_dream_mother / s01d_dream_chest | `dream_house_night` |
| s02_dream_river | `dream_river_dawn` |
| s03_dream_home / s05_dream_return | `dream_house_empty_dawn` |
| s04_dream_found / s04b_dream_nurses | `dream_palace_riverbank` |
| s06_wake | `aylin_bedroom_dawn` |
| s07_nene / s07_nene_b | `nene_kitchen` |
| s08_library / s09_hub | `library_reading_room` |
| inv_lab | `lab_bench` |
| inv_watch | `library_register_lamp` |
| inv_idris / inv_idris_b | `ebru_workshop_day` |
| s10_night | `aylin_bedroom_night` |
| s11_dream_well | `dream_well_noon` |
| s12_zeynep … s13c_nene_nudge | `library_corridor_morning` |
| s14_discovery | `ebru_workshop_night` |
| s_rush | `police_station` |
| s15a_plan_team / s15b_plan_alone | `library_night_planning` |
| s16_stakeout … s18_confession | `ebru_workshop_stakeout` |
| s19_branch / end_both / end_evidence / end_trust / end_appeal | `courthouse_steps` |
| end_lonely | `library_reading_room` |

### Chapter → start scene and background

The reader opens a chapter at its `start_scene`; that scene's background is the
chapter's background unless the scene overrides it.

| Chapter | Start scene | Background |
| --- | --- | --- |
| 1 | `s01_dream_house` | `dream_pharaoh_hall` |
| 2 | `s08_library` | `library_reading_room` |
| 3 | `s10_night` | `aylin_bedroom_night` |
| 4 | `s14_discovery` | `ebru_workshop_night` |
| 5 | `s16_stakeout` | `ebru_workshop_stakeout` |
| 6 | `end_both` | `courthouse_steps` |

Practical consequence for your `AppAssets1234` bucket: it holds **4** backgrounds
(`first_scene_1/2/4/5_bg.webp`) for a story that uses ~19 distinct scene
backgrounds — so either the art is batched by generation run, or you map several
scenes onto fewer backgrounds. When you rename or add art in Blackbaze, keep the
story keys (`dream_pharaoh_hall` and friends) and map them through
`StoryImages.assetKeyOverrides`.

## 4. Environment variables (`.env`)

```
SUPABASE_URL=...
SUPABASE_ANON_KEY=...
BOOK_API_BASE_URL=...
RAPIDAPI_KEY=...

# Blackbaze (partner asset API) — story images are retrieved with these
BLACKBASE_KEY_ID=0051c1274409c9b0000000001
BLACKBASE_KEY_NAME=ISLAMICAPP
BLAZE_BASE_URL=https://api.partners.blaze.me   # optional, default is this
```

- `BLACKBASE_KEY_ID` → sent as the `x-api-key` header (Partner Key).
- `BLACKBASE_KEY_NAME` → sent as the `Authorization` header (Developer Key).
- `BLAZE_BASE_URL` → base URL of the Blackbaze partner API (optional).

## 5. Retrieving story images from Blackbaze

Story art is fetched from Blackbaze by asset key:

```
GET {BLAZE_BASE_URL}/api/v1/partner/asset/{assetKey}?handleError=true
Headers: x-api-key: <BLACKBASE_KEY_ID>, Authorization: <BLACKBASE_KEY_NAME>
```

In code: `BlackbazeStoryAssetDataSource.getAssetUrl(assetKey)` returns the URL
to use, and `StoryImages.blackbaze(assetKey)` builds
`{BLAZE_BASE_URL}/api/v1/partner/asset/{assetKey}` for the image cache.

The data layer adds the story-key → Blackbaze asset-key mapping, so the story
JSON keeps readable keys (`dream_house_night`) while the Blackbaze bucket holds
the real file names:

```dart
StoryImages.backgroundAssetKey(storyId, backgroundKey)   // → 'aylin_river_and_well/backgrounds/dream_house_night'
StoryImages.characterAssetKey(storyId, characterKey)     // → 'aylin_river_and_well/main character/aylin'
StoryAssetDataSource.getBackgroundUrl(storyId: ..., backgroundKey: ...)  // → resolved URL
StoryAssetDataSource.getCharacterUrl(storyId: ..., characterKey: ...)    // → resolved URL
```

`assetKeyOverrides` in `StoryImages` lets you pin stories to exact Blackbaze
asset keys when they differ from the default `<storyId>/<folder>/<key>` layout.

### Your bucket: `AppAssets1234`

```
AppAssets1234/
  backgrounds/
    first_scene_1_bg.webp
    first_scene_2_bg.webp
    first_scene_4_bg.webp
    first_scene_5_bg.webp
  main character/
    aylin.webp
    anry.webp
    main_character.webp
    sad.webp
    angry.webp
```

- `backgrounds/` holds the scene art. `first_scene_1_bg.webp` … are the
  backgrounds for the story's scenes (first/second/… scene art).
- `main character/` holds the character sprites (e.g. `aylin.webp`, `anry.webp`,
  `main_character.webp`, `sad.webp`, `angry.webp`). `angry.webp` is the
  angry-expression sprite.

When you name the asset keys in `aylin_story.json` / the docs, use the same
names as the files inside these folders, for example:

```
aylin_river_and_well/backgrounds/first_scene_1_bg
aylin_river_and_well/main character/aylin
```

Keep in mind the API keys are case-sensitive: `main character` is one folder
name with a space, so the asset key must keep it exactly like that.

So in the story JSON you write scene backgrounds as `dream_house_night` (short,
readable, unique per place) and the code maps them to the Blackbaze asset keys of
your bucket. If your bucket art is named differently, add the mapping to
`StoryImages.assetKeyOverrides` (story key → Blackbaze asset key) instead of
touching the story JSON.

## 6. What goes into Supabase (SQL)

Besides the story JSON, the app keeps a **published catalogue** in Supabase with
three tables the reader expects (`lib/features/stories/data/story_rows.dart`):

- `stories` — one row per story (`id`, `title`, `tagline`, `description`, `genre`, `published`, `sort_order`).
- `story_chapters` — one row per chapter (`story_id`, `number`, `title`, `background`, `start_scene`).
- `story_scenes` — one row per scene (`chapter_id` → its chapter, `id`, `speaker`, `character`, `background`, `body`, `next`, `choices` jsonb).

A ready-to-run script with the Aylin story rows lives at
[`aylin_story_supabase.sql`](./aylin_story_supabase.sql) (generated from
`aylin_story.json`).

Two rules the reader enforces when deciding whether a story can be shown:

1. **Every scene's `next` must stay inside its own chapter** — a lead out of a
   chapter makes the story "hidden".
2. **Choices are a JSON array of `{ "label": ..., "next": ... }`** inside the
   `choices` jsonb column.
3. The chapter's `start_scene` must exist among that chapter's scenes.

For the Aylin story: story id `aylin_river_and_well`, chapters 1–6
("The Basket", "Chapter 2", "What Is Your Matter?", …) with scenes like
`s01_dream_house`, `s07_nene`, `s09_hub`, … — each chapter owning the scenes the
reader opens at. Chapter starts: ch1 → `s01_dream_house`, ch2 → `s08_library`,
ch3 → `s10_night`, ch4 → `s14_discovery`, ch5 → `s16_stakeout`, ch6 → an ending.

### Hosting a chapter as one JSON document

Instead of inserting story scenes line by line, you can store a whole chapter
as a single jsonb row in `story_scripts`:

```sql
insert into public.story_scripts (story_id, chapter, script) values
  ('aylin_river_and_well', 1, '<json of ch1>'::jsonb);
```

The app reads this via `SupabaseStoryScriptDataSource` (`story_scripts` table)
and uses it in preference to the bundled `assets/stories/<storyId>/ch<n>.json`,
falling back to the bundled file when no row exists — so you can develop against
bundled chapters and just drop in Supabase-hosted JSON whenever you want.

### Local catalog cache (Hive)

The published catalogue is cached locally in a **Hive box** (`stories_catalog`,
JSON key `stories`) through `StoryRepository.cached()`, and the `StoriesCubit`
serves it instantly before hitting Supabase again — so the library never waits
on a fetch every time it opens. Clear it anytime via:

```dart
await Hive.deleteBox('stories_catalog');
```

### Full story JSON in one table (easy authoring)

If you ever want *all* story data (meta + stats + scenes) in Supabase as a single
JSON document per story, add a `script jsonb` row to `story_scripts` keyed by
`chapter = 0` (or a dedicated `story_id`-only design) and let the datasource
treat `chapter == null` as "whole story". The current per-chapter layout
(`chapter = 1..6`) is what the reader uses.

