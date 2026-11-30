# Story images in Blackbaze (partner asset API)

The app loads story art from the **Blackbaze partner asset API** by asset key.
No manual upload, no bucket to create, no storage policies — the key you put in
the story JSON resolves straight to the image.

## 1. The asset API

```
GET {BLAZE_BASE_URL}/api/v1/partner/asset/{assetKey}?handleError=true
Headers:
  x-api-key:      <BLACKBASE_KEY_ID>   (Partner Key)
  Authorization: <BLACKBASE_KEY_NAME> (Developer Key)
```

In code: `BlackbazeStoryAssetDataSource.getAssetUrl(assetKey)` returns the URL
to use, and `StoryImages.blackbaze(assetKey)` builds
`{BLAZE_BASE_URL}/api/v1/partner/asset/{assetKey}` for the image cache.

## 2. Key layout

The story JSON keeps short, readable keys (`dream_pharaoh_hall`, `aylin`, …).
The data layer maps them onto Blackbaze asset keys:

```
aylin_river_and_well/backgrounds/dream_pharaoh_hall
aylin_river_and_well/main character/aylin
```

- Story backgrounds → Blackbaze asset keys in the `<storyId>/backgrounds/` folder
  (extension `.webp` on Blackbaze).
- Characters → Blackbaze asset keys in the `<storyId>/main character/` folder
  (extension `.webp` on Blackbaze).

When the art in your Blackbaze bucket is named differently, pin the mapping in
`StoryImages.assetKeyOverrides` (`lib/features/stories/data/story_images.dart`):

```dart
StoryImages.assetKeyOverrides = {
  'aylin_river_and_well/backgrounds/dream_pharaoh_hall':
      'aylin_river_and_well/backgrounds/first_scene_1_bg',
};
```

Keys missing from the map fall back to the default
`<storyId>/<folder>/<key>` layout, so adding an override only for the art that
actually lives under another name is enough.

## 3. Your bucket: `AppAssets1234`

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

Keep in mind the API keys are case-sensitive: `main character` is one folder
name with a space, so the asset key must keep it exactly like that.

## 4. Image specs

| Type        | Format                    | Size (portrait)   | Notes |
| ----------- | ------------------------- | ----------------- | ----- |
| Cover       | JPG                       | 1080 × 1440       | Keep the bottom third calm; the title sits there. |
| Background | JPG                       | 1170 × 2532       | Full-screen scene. Keep the bottom ~35% simple; the dialogue box covers it. |
| Character   | PNG, transparent background | ~1000 px tall   | Crop tight. Place the figure's bottom edge at the bottom of the image, since it stands on the dialogue box. |

Keep each file under ~400 KB (export JPG at ~80% quality). Images are cached on
the device after the first view, so they only download once.

## 5. How scenes pick images

- Every chapter has a default `background`. A scene can override it with its own `background`.
- A scene with `character` shows that character. Narration scenes usually have none.

```dart
StoryScene(
  speaker: 'Aylin',         // name shown on the dialogue box
  character: 'aylin',       // characters/aylin.webp
  background: 'dream_pharaoh_hall',   // optional, else the chapter background
  text: 'Sleep arrives like a hand lowering a lamp. …',
  next: 'next-scene-id',   // or choices: [StoryChoice('label', 'scene-id')]
),
```

A scene with no `next` and no `choices` ends the chapter.

## 6. Replacing an image

If you upload a new file under the **same name**, people who already viewed the
old one keep seeing the cached copy for a while. To force an update, upload it
under a new name (for example `dream_pharaoh_hall-v2.webp`) and change the key in
the story JSON or in `StoryImages.assetKeyOverrides`.
