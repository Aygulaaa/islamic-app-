# Story chapter JSON format

One JSON document = one chapter. The app downloads it from Supabase
(`story_chapters.script`), reads it with `StoryJsonParser`
(`lib/features/stories/data/parsing/story_json_parser.dart`), downloads every
image it mentions from Backblaze B2, and plays it.

The parser is **lenient**: field names have synonyms, missing parts get
sensible defaults, and a broken line is skipped (with a warning in the debug
console), not fatal. Only a document with no scenes at all is rejected. Still,
write the canonical form below. It is the one the tools and the SQL checks
know best.

A complete working example: [`assets/stories/the_river_remembers/ch1.json`](../assets/stories/the_river_remembers/ch1.json)
(Episode 1, generated from `docs/the_river_remembers_ep1.json` by
`tool/build_river_remembers.py`).

---

## 1. The whole document

```jsonc
{
  "format": "story-chapter/2",            // optional, for your own tooling
  "meta": {
    "story_id": "the_river_remembers",
    "chapter": 1,
    "title": "The Basket",
    "start_scene": "s01_dream_house",     // default: the first scene
    "background": "dream_pharaoh_hall",   // default for scenes without one
    "ambience": "dust",                   // default particles, see §6
    "protagonist": "aylin"                // optional: drawn with every thought
  },

  "stats": {                              // numbers the reader moves; clamped
    "belief": { "label": "Belief", "min": 0, "max": 100, "start": 40, "color": "#C9A227" }
  },
  "variables": {                          // any other story state
    "interpret": "",
    "clue_paper": 0
  },

  "characters": {
    "nene":     { "name": "Nene Fatma", "role": "Grandmother", "expressions": ["smile", "wise"] },
    "mother":   { "name": "The Mother", "sprite": null },        // never drawn
    "stranger": { "name": "The Stranger at the Well", "show": false }
  },

  "assets": { ... },                      // where the images live, see §5

  "scenes": {
    "s01_dream_house": {
      "title": "The Basket",                // optional: opens a new part, see below
      "title_label": "The Dream",           // optional: small line above the title
      "background": "dream_pharaoh_hall",
      "ambience": "dust",
      "music": "dream_theme_low_strings",   // parsed, not played yet
      "steps": [ ... ]                      // see §2
    }
  }
}
```

A scene with a `title` opens a new part of the chapter. Each time the flow
enters it, the reader dims the art and shows the label and title for a
moment (a tap skips it) before the scene's first beat. `chapter_title` and
`part_title` work too.

Stats and variables share one namespace: `belief` in a condition reads the
stat. A stat's `start` is its default value unless `variables` sets one.
Variables **carry over** from chapter to chapter.

## 2. Steps

A scene is a list of steps, run in order. Every step may also have:

- `"if": [conditions]`: the step is skipped unless all of them hold;
- `"effect": { "add": {...}, "set": {...}, "toast": "..." }`: applied when the
  reader moves past the step.

| `type` | Fields | What the reader sees |
| --- | --- | --- |
| `narration` | `text`, `source`?, `background`?, `ambience`? | Narrator text (italic) |
| `dialogue` | `speaker`, `text`, `expression`?, `source`? | The speaker's name, their sprite, the line |
| `thought` | `text`, `tone`? | Inner voice, set off with a thin accent rule; the `protagonist`'s sprite shows with it |
| `choice` | `prompt`, `options[]` | The question and its buttons; waits for a tap |
| `effects` | `add`, `set`, `toast`? | Nothing; changes variables (shows `toast` / stat changes) |
| `branch` | `cases[]`, `else`? | Nothing; jumps to the first case whose `if` holds |
| `goto` | `scene` | Nothing; jumps to the scene |
| `end` | `ending_id`, `title` | The chapter-end card |

`source` is shown under the text, e.g. `"Quran 28:7"`.

### Choice options

```json
{
  "type": "choice",
  "prompt": "What do you do with the dream before it fades?",
  "options": [
    { "text": "Write down every detail.", "add": { "skepticism": 4 }, "set": { "interpret": "log" }, "goto": "s07_nene" },
    { "text": "Call Nene.", "goto": "s07_nene",
      "requires": [{ "var": "respect", "op": ">=", "value": 40 }],
      "lock_hint": "Nene needs to trust you a little more" }
  ]
}
```

An option whose `requires` fails is shown greyed out with its `lock_hint`. A
choice's stat changes flash briefly at the top of the screen ("Belief +4").

### Branch

```json
{
  "type": "branch",
  "cases": [
    { "if": [{ "var": "proof", "op": ">=", "value": 3 }], "goto": "end_evidence" },
    { "if": [{ "var": "bond_idris", "op": ">=", "value": 2 }], "goto": "end_trust" }
  ],
  "else": "end_lonely"
}
```

No case holds and no `else` (or `"else": "continue"`): the flow carries on
with the next step.

### Leaving the chapter

- an `end` step ends the chapter;
- a scene that runs out of steps ends the chapter;
- a `goto` / choice / branch to a scene that is **not in this chapter** ends
  the chapter, and the next chapter starts at that scene if it has it
  (otherwise at its own `start_scene`).

## 3. Conditions

```json
{ "var": "belief", "op": ">=", "value": 50 }
```

`op`: `==` `!=` `>` `>=` `<` `<=` (also `eq`, `ne`, `gt`, `gte`, `lt`, `lte`).
Numbers compare as numbers (a variable never set counts as 0), anything else
as text. These shorter forms work too:

```jsonc
"if": "belief >= 50"                          // one condition as text
"if": ["interpret == 'log'", "!met_idris"]    // "!x" means x is 0
"if": { "belief": { ">=": 50 }, "interpret": "log" }
```

## 4. Effects

```jsonc
"effect": { "add": { "belief": 4 }, "set": { "interpret": "gift" }, "toast": "Nene will remember this" }
```

`add` adds to numbers (negative to subtract), `set` overwrites, `toast` is a
short note shown at the top. Without a toast, the stats that changed are shown.
`add`, `set` and `toast` can also sit directly on a step or an option.

## 5. Assets: where the images live

Images live in the **Backblaze B2 bucket**. The `assets` block maps the keys
the story uses to files in the bucket:

```json
"assets": {
  "base": "stories/the_river_remembers",
  "backgrounds": {
    "dream_pharaoh_hall": "backgrounds/dream_pharaoh_hall.webp",
    "river_at_dawn": "backgrounds/dream_river_dawn.webp"
  },
  "characters": {
    "nene": { "default": "characters/nene.webp", "smile": "characters/nene_smile.webp" }
  }
}
```

- Paths are relative to `base` (a folder in the bucket). Start a path with `/`
  to ignore `base`; an `https://` URL is used as it is.
- `{ "path": ..., "fallback": "assets/..." }` adds an image bundled inside the
  app, shown when the bucket can't serve the file. The app currently bundles
  no story art (it all lives in the bucket), so this is only for special cases.
- **Keys you don't declare follow the convention**
  `<base>/backgrounds/<key>.webp` and `<base>/characters/<id>.webp`. If you
  upload files with those names, you don't need an `assets` block at all.
- A character's sprite can also be given on the character:
  `"nene": { "name": "Nene", "sprite": "characters/nene.webp" }`, or per
  expression with `"sprites": { "smile": "..." }`.
- `"sprite": null`, `"sprite": false` or `"show": false` mean the character is
  **never drawn**: no sprite, no stand-in. Use it for every Prophet, and for
  anyone the story must not show.

Before a chapter opens, the app downloads **every** background and sprite the
chapter can show, so reading never waits on the network.

Image specs: backgrounds 1170 × 2532 (portrait, keep the bottom third calm,
since the text card covers it); sprites ~1000 px tall, transparent PNG/WebP,
feet at the bottom edge; WebP at ~80 % quality, under ~400 KB each. To
replace an image, upload it under a **new name** and update the path (phones
cache by path).

## 6. Ambience: light in the air

`"ambience"` on a scene (or a single step, or `meta`) sets the particles drawn
over the background photo. They are deliberately tiny, a few pixels each,
like visual-novel glitter: each one fades in, drifts, fades out and appears
somewhere else, with an occasional thin four-point glint:

| Value | Looks like | Good for |
| --- | --- | --- |
| `dust` (default) | warm motes drifting up, a rare glint | rooms, halls, daylight |
| `dream` | slow golden motes, many glints | dreams, night skies, water |
| `embers` | orange sparks rising | lamps, candles, fire |
| `fireflies` | a few soft blinking lights | gardens, night outdoors |
| `none` | nothing | busy art, close-ups |

The photo also drifts very slowly (a gentle push-in and pan) and new art
sweeps in from left to right. All motion stops when the phone's "reduce
motion" setting is on.

## 7. What else the parser accepts

You don't have to rename anything to try an existing file:

- **Whole-story files** with all scenes tagged `"chapter": n`: chapter *n*'s
  scenes are picked out. When `meta` names the document's own `chapter` or
  `episode`, the tags number parts inside it instead and every scene is kept
  (the episode scenarios in `docs/the_river_remembers_ep*.json` work as written).
- **`"chapters": [ ... ]`** arrays (or maps): the requested chapter is picked;
  `characters`, `stats`, `variables` and `assets` at the top level are shared
  by all chapters.
- **Scenes as a list** with `"id"`, or as a map keyed by id. `nodes`,
  `passages`, `pages` work like `scenes`.
- **Steps** under `steps`, `lines`, `beats`, `script`, `dialogue` or `events`.
  A plain string is a narration line. A file that is just a list of lines is a
  one-scene chapter.
- **Row-style scenes**: `{ "speaker", "body", "next", "choices": [{ "label", "next" }] }`.
- **Field synonyms**, case/underscore insensitive (`startScene` = `start_scene`):
  text = `text` `body` `line` `content` `message`; speaker = `speaker`
  `character` `who` `actor`; options = `options` `choices` `answers`; option
  target = `goto` `next` `scene` `target` `to`; conditions = `if` `when`
  `requires` `conditions`; background = `background` `bg` `backdrop`.
- **Type synonyms**: `say`/`speech`/`line` = dialogue, `think`/`monologue` =
  thought, `menu`/`question` = choice, `jump`/`next` = goto,
  `finish`/`ending` = end, `set`/`add` = effects (also as
  `{ "type": "add", "var": "trust", "value": 3 }`).
- **No `type`** at all: inferred (options → choice, `cases` → branch,
  `ending_id` → end, text with a speaker → dialogue, text → narration,
  `scene` only → goto).
- **Numbers as text** (`"4"`), and `"yes"`/`"no"` for booleans.

Every guess and skip is printed in the debug console as
`Chapter n (source): ...`. Fix those before publishing.
