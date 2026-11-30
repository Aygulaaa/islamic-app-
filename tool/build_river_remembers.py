#!/usr/bin/env python3
"""Builds "The River Remembers" from the episode scenarios in docs/.

    python3 tool/build_river_remembers.py

Reads docs/the_river_remembers_ep{1,2,3}.json (one episode each, as written)
and writes, for the app:

    assets/stories/the_river_remembers/ch{1,2,3}.json   bundled copies
    assets/stories/catalog.json                         the story's wardrobe
    supabase/stories/the_river_remembers.sql            run it to publish

What changes on the way (the story text is never touched):

- Each episode becomes one chapter document ("story-chapter/2"): chapter 1 is
  Episode 1, and so on. Story variables carry over from episode to episode.
- A scene's `chapter` (the episode's parts) becomes `part`, and its
  `chapter_title` becomes a title card: `title` plus a `title_label`
  ("The Dream", "Knot One", "Knot Two", ...).
- Each scene gets an `ambience` (the light in the air) that suits its place.
- Characters the story must never draw are marked `"show": false`, and so
  is everyone who speaks in a dream: in the dreams only Aylin is drawn.
- Aylin is the protagonist: her sprite shows with her thoughts, in the
  outfit the reader picked. The outfits are the pictures in
  b2_upload/stories/the_river_remembers/characters/aylin/ (made from
  art_source/ by tool/prepare_story_art.py), named in OUTFITS.
- The relationship meters named in `ui_hints.toast_labels` become stats, so a
  choice that moves them flashes "Julian +1" like Belief does.
- Every background is mapped in `assets` to its file in b2_upload/ (PNG, in
  any subfolder, named after the key, uploaded as it is); BACKGROUND_FILES
  covers art under another name. Sprites are lossless PNG.
- `assets.living` brings each background to life (see LIVING): lamps and
  fires that flicker, light through windows, rain, drifting mist. Points are
  fractions of the picture, so they stay on the lamp whatever the screen.

Standard library only.
"""
import json
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STORY_ID = 'the_river_remembers'
EPISODES = (1, 2, 3)

STORY = {
    'title': 'The River Remembers',
    'tagline': 'A missing maid, a house in the mountains, and a dream that keeps returning.',
    'description': (
        'Aylin restores old paper for a living. A photograph sent by an unknown '
        'hand brings her to a stone manor high in the mountains, where a maid '
        'has vanished and everyone says she simply left. Each night a dream '
        'carries Aylin into the story of the mother of Musa, peace be upon him, '
        'told only as the Quran tells it; each day there is a case to solve. '
        'Three episodes, and every choice carries forward.'
    ),
    'genre': 'Spiritual mystery',
    'cover_path': f'stories/{STORY_ID}/cover.webp',
}

# Never drawn: the dream's unnamed figures (as in the earlier chapters), the
# stranger at the well (Prophet Musa, peace be upon him) and the driver, a
# shadow. Everyone else who speaks in a dream is hidden too (see convert()).
HIDDEN = {'mother', 'sister', 'queen', 'servant', 'stranger', 'driver'}

# The main character: drawn with her thoughts, dressed from the wardrobe.
PROTAGONIST = 'aylin'

# Outfit id (file name in characters/aylin/) -> name shown in the app, in
# the order the picker shows them. The first is worn until the reader picks.
# A picture in that folder that isn't listed here is added after these, named
# after its file.
OUTFITS = {
    'burgundy_knit': 'Burgundy Knit',
    'tailored_coat': 'Tailored Coat',
    'blossom_satin': 'Blossom Satin',
}

BACKGROUNDS = ROOT / 'b2_upload' / 'stories' / STORY_ID / 'backgrounds'
PICTURES = ('.png', '.jpg', '.jpeg', '.webp')

# Background key -> file name (without extension) in BACKGROUNDS, for art
# under another name; per episode first, then for every episode. Episode 3
# comes back to the courtyard on another day, in its own picture.
BACKGROUND_FILES = {
    3: {'manor_courtyard': 'manor_courtyard_ep3'},
    None: {'dream_throne_hall_night': 'dream_pharaoh_hall'},
}

# Light colours of the living layers.
CANDLE, FIRE, LAMP, BULB = '#FFB45C', '#FF8A3D', '#FFD08A', '#FFC777'
DAYLIGHT, MOON = '#FFF1D6', '#DDE6FF'


def glow(x, y, radius, flicker='lamp', strength=0.7, color=None):
    """A light that breathes: lamp (slow), candle, fire (fast) or bulb (dips)."""
    tint = color or {'candle': CANDLE, 'fire': FIRE, 'bulb': BULB}.get(flicker, LAMP)
    return {'type': 'glow', 'x': x, 'y': y, 'radius': radius, 'flicker': flicker,
            'strength': strength, 'color': tint}


def rays(x, y, angle, strength=0.4, spread=28, length=0.75, color=DAYLIGHT):
    """Shafts of light from (x, y), travelling at [angle] degrees (90 = down)."""
    return {'type': 'rays', 'x': x, 'y': y, 'angle': angle, 'spread': spread,
            'length': length, 'strength': strength, 'color': color}


def rain(strength=0.5, area=None):
    layer = {'type': 'rain', 'strength': strength}
    if area:
        layer['area'] = area
    return layer


def mist(y, height=0.18, strength=0.45, speed=1.0, color='#E9EDF0'):
    return {'type': 'mist', 'y': y, 'height': height, 'strength': strength,
            'speed': speed, 'color': color}


# What moves in each picture (by file name), read off the art.
LIVING = {
    'aylin_bedroom': [glow(0.27, 0.45, 0.16), glow(0.885, 0.37, 0.1, 'candle', 0.6),
                      rays(0.1, 0.28, 38, 0.22)],
    'maid_room_candle': [glow(0.465, 0.505, 0.32, 'candle', 0.9),
                         rain(0.35, [0.0, 0.02, 0.25, 0.5])],
    'manor_archive': [rays(0.52, 0.3, 112, 0.45, 30), glow(0.575, 0.17, 0.15),
                      glow(0.225, 0.555, 0.12, 'candle'), glow(0.13, 0.5, 0.09, strength=0.5)],
    'manor_burned_room': [rays(0.2, 0.3, 52, 0.5, 24, 0.8)],
    'manor_corridor': [rays(0.04, 0.3, 24, 0.32, 30), glow(0.82, 0.355, 0.09, 'candle', 0.6),
                       glow(0.5, 0.47, 0.12, strength=0.45)],
    'manor_dining_hall': [glow(0.6, 0.2, 0.28, strength=0.45), glow(0.63, 0.55, 0.22, 'fire', 0.9),
                          glow(0.75, 0.44, 0.1, 'candle', 0.6), glow(0.06, 0.41, 0.08, strength=0.5)],
    'manor_fresco_gallery': [glow(0.33, 0.6, 0.1, 'candle', 0.6), rays(0.12, 0.62, 20, 0.2, 22, 0.5)],
    'manor_library': [glow(0.96, 0.82, 0.22, 'fire', 0.85), glow(0.07, 0.6, 0.12),
                      glow(0.68, 0.555, 0.12), glow(0.22, 0.67, 0.1, strength=0.55),
                      rays(0.12, 0.2, 40, 0.22)],
    'mira_washroom': [rays(0.2, 0.12, 45, 0.35), glow(0.92, 0.36, 0.1),
                      glow(0.72, 0.56, 0.08, 'candle', 0.55)],
    'high_pasture_dawn': [mist(0.47, 0.18, 0.55, 0.7, '#FBE9E4'), mist(0.6, 0.1, 0.35, 1.2, '#F3EEE9')],
    'manor_adrian_study': [glow(0.05, 0.62, 0.22, 'fire', 0.85), glow(0.92, 0.48, 0.15),
                           glow(0.56, 0.3, 0.08, 'candle', 0.55)],
    'manor_courtyard': [rain(0.6), mist(0.12, 0.15, 0.35), glow(0.15, 0.5, 0.08, 'candle', 0.6),
                        glow(0.5, 0.53, 0.08, 'candle', 0.6)],
    'manor_courtyard_ep3': [rain(0.6), mist(0.12, 0.15, 0.35), glow(0.6, 0.52, 0.08, 'candle', 0.6),
                            glow(0.95, 0.62, 0.08, 'candle', 0.6)],
    'mountain_road': [mist(0.38, 0.25, 0.6, 0.8), rain(0.35)],
    'sanatorium_cellar': [glow(0.5, 0.19, 0.2, 'bulb', 0.75), mist(0.42, 0.15, 0.22, 0.5, '#D9D4CC')],
    'sanatorium_leyla_room': [rays(0.05, 0.15, 40, 0.2, 24, 0.6)],
    'sanatorium_ward': [rays(0.07, 0.25, 30, 0.4), glow(0.45, 0.56, 0.1, 'candle', 0.6),
                        glow(0.2, 0.36, 0.08, 'candle', 0.5)],
    'sanatorium_yard_dawn': [mist(0.28, 0.15, 0.35, 0.6, '#F5E6E2'), glow(0.88, 0.53, 0.08, 'candle', 0.6)],
    'sanatorium_fire': [glow(0.7, 0.45, 0.42, 'fire', 1.0), glow(0.28, 0.45, 0.06, 'candle', 0.5)],
    'manor_exterior': [rain(0.45), mist(0.22, 0.2, 0.5, 0.6), glow(0.2, 0.62, 0.12, 'candle', 0.75)],
    'dream_house_night': [glow(0.8, 0.27, 0.12, 'lamp', 0.4, MOON)],
    'dream_pharaoh_hall': [rays(0.05, 0.15, 30, 0.4, 26)],
    'dream_palace_riverbank': [glow(0.53, 0.62, 0.1, 'candle', 0.6)],
    'dream_house_empty_dawn': [rays(0.9, 0.0, 120, 0.3)],
    'dream_river_dawn': [mist(0.55, 0.15, 0.35, 0.6, '#FBEDE2')],
}

# Sprites under another name, or per expression. Theo's softer moments use
# his second picture (looking away, hands in his pockets). The prologue's
# 'A Woman' is Leyla. Aylin's entry is the default outfit, for app versions
# without the wardrobe; the app itself dresses her from the wardrobe.
CHARACTER_FILES = {
    'theo': {
        'default': 'characters/theo.png',
        'soft': 'characters/theo_shy.png',
        'hurt': 'characters/theo_shy.png',
        'shy': 'characters/theo_shy.png',
    },
    'woman': 'characters/leyla.png',
}

# Citations for dream lines quoted from the Quran without one.
SOURCES = {
    ('e3_dream_well', 'What is your matter?'): 'Quran 28:23',
}

NUMBER_WORDS = ['One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight']


def ambience(scene_id, background, title):
    if title == 'Meanwhile':
        return 'none'  # cold opens: no glitter, only the dark
    if background.startswith('dream_'):
        return 'dream'
    if background.endswith('_fire'):
        return 'embers'
    if background in {
        'manor_kitchen_midnight', 'manor_library_night', 'manor_archive_night',
        'manor_fresco_gallery_night', 'manor_corridor_night',
    }:
        return 'embers'  # lamplight
    if background in {'manor_courtyard_night', 'sanatorium_road_night', 'mountain_ledge_night'}:
        return 'fireflies'
    return 'dust'


def title_label(part, title):
    """Episodes open with a dream; the parts after it are knots on a cord."""
    if title == 'Meanwhile':
        return None
    if part <= 1:
        return 'The Dream'
    return f'Knot {NUMBER_WORDS[part - 2]}'


def wardrobe():
    """The outfits in b2_upload/, in OUTFITS order, as the catalog lists them."""
    folder = ROOT / 'b2_upload' / 'stories' / STORY_ID / 'characters' / PROTAGONIST
    found = sorted(path.stem for path in folder.glob('*.png'))
    missing = [outfit for outfit in OUTFITS if outfit not in found]
    if missing:
        sys.exit(f'Outfits missing in {folder.relative_to(ROOT)}: {missing} '
                 '(run tool/prepare_story_art.py)')
    order = list(OUTFITS) + [outfit for outfit in found if outfit not in OUTFITS]
    return {
        'character': PROTAGONIST,
        'character_name': 'Aylin',
        'default': order[0],
        'outfits': [
            {
                'id': outfit,
                'name': OUTFITS.get(outfit, outfit.replace('_', ' ').title()),
                'path': f'stories/{STORY_ID}/characters/{PROTAGONIST}/{outfit}.png',
            }
            for outfit in order
        ],
    }


def picture_size(path):
    """(width, height) of a PNG, JPEG or WebP, read from its header."""
    data = path.read_bytes()[:64 * 1024]
    if data[:8] == b'\x89PNG\r\n\x1a\n':
        return struct.unpack('>II', data[16:24])
    if data[:4] == b'RIFF' and data[8:12] == b'WEBP':
        chunk = data[12:16]
        if chunk == b'VP8 ':
            w, h = struct.unpack('<HH', data[26:30])
            return w & 0x3FFF, h & 0x3FFF
        if chunk == b'VP8L':
            bits = int.from_bytes(data[21:25], 'little')
            return (bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1
        if chunk == b'VP8X':
            return (int.from_bytes(data[24:27], 'little') + 1,
                    int.from_bytes(data[27:30], 'little') + 1)
    if data[:2] == b'\xff\xd8':
        i = 2
        while i < len(data) - 9:
            if data[i] != 0xFF:
                i += 1
                continue
            marker, length = data[i + 1], struct.unpack('>H', data[i + 2:i + 4])[0]
            if marker in (0xC0, 0xC1, 0xC2):
                h, w = struct.unpack('>HH', data[i + 5:i + 9])
                return w, h
            i += 2 + length
    sys.exit(f'Cannot read the size of {path}')


def background_files():
    """File name (without extension) -> picture in BACKGROUNDS, any subfolder."""
    files = {}
    for path in sorted(BACKGROUNDS.rglob('*')):
        if path.suffix.lower() not in PICTURES:
            continue
        if path.stem != path.stem.strip():
            sys.exit(f'Stray space in the name of {path.relative_to(ROOT)}')
        if path.stem in files:
            sys.exit(f'{path.relative_to(ROOT)} and {files[path.stem].relative_to(ROOT)} '
                     'are both named ' + path.stem)
        files[path.stem] = path
    return files


def backgrounds_of(episode):
    """Every background key the episode shows, scenes and single beats."""
    keys = {scene['background'] for scene in episode['scenes'].values()}
    keys |= {step['bg'] for scene in episode['scenes'].values()
             for step in scene['steps'] if step.get('bg')}
    return sorted(keys)


def background_assets(number, episode, files):
    """The `backgrounds` and `living` blocks: key -> bucket path / effects."""
    paths, living, missing = {}, {}, []
    for key in backgrounds_of(episode):
        name = (BACKGROUND_FILES.get(number, {}).get(key)
                or BACKGROUND_FILES[None].get(key) or key)
        path = files.get(name)
        if path is None:
            missing.append(key)
            continue
        paths[key] = path.relative_to(BACKGROUNDS.parent).as_posix()
        if name in LIVING:
            width, height = picture_size(path)
            living[key] = {'size': [width, height], 'layers': LIVING[name]}
    if missing:
        print(f'Episode {number}: no picture yet for {", ".join(missing)} '
              '(the reader shows the story colours there)', file=sys.stderr)
    return paths, living


def dream_speakers(episode):
    return {
        step['speaker']
        for scene in episode['scenes'].values() if scene['background'].startswith('dream_')
        for step in scene['steps'] if step.get('speaker')
    }


def convert(number, episode, outfits, files):
    meta = episode['meta']
    hints = episode.get('engine_spec', {}).get('ui_hints', {})
    stats = dict(episode['stats'])
    for key, label in hints.get('toast_labels', {}).items():
        stats.setdefault(key, {'label': label, 'min': 0, 'max': 100, 'start': 0})

    # In the dreams only Aylin is drawn, so whoever speaks there is hidden;
    # none of them may also speak awake, or they would vanish there too.
    dreamers = dream_speakers(episode) - {PROTAGONIST}
    awake = {
        step['speaker']
        for scene in episode['scenes'].values() if not scene['background'].startswith('dream_')
        for step in scene['steps'] if step.get('speaker')
    }
    if dreamers & awake:
        sys.exit(f'Episode {number}: {sorted(dreamers & awake)} speak in dreams and awake')

    characters = {}
    for cid, character in episode['characters'].items():
        character = dict(character)
        if cid in HIDDEN or cid in dreamers:
            character['show'] = False
        characters[cid] = character

    # Every sprite is named outright (the app's default guess is .webp).
    sprite_dir = ROOT / 'b2_upload' / 'stories' / STORY_ID / 'characters'
    sprites = {
        cid: f'characters/{cid}.png' for cid, character in characters.items()
        if character.get('show', True) and (sprite_dir / f'{cid}.png').exists()
    }
    sprites.update(CHARACTER_FILES)
    sprites[PROTAGONIST] = outfits['outfits'][0]['path'].removeprefix(f'stories/{STORY_ID}/')

    backgrounds, living = background_assets(number, episode, files)

    scenes = {}
    for sid, scene in episode['scenes'].items():
        background = scene['background']
        title = scene.get('chapter_title')
        part = scene.get('chapter', 1)
        out = {'part': part}
        if title:
            out['title'] = title
            label = title_label(part, title)
            if label:
                out['title_label'] = label
        out['background'] = background
        out['ambience'] = ambience(sid, background, title)
        if scene.get('music'):
            out['music'] = scene['music']
        steps = []
        for step in scene['steps']:
            step = dict(step)
            source = SOURCES.get((sid, step.get('text')))
            if source and 'source' not in step:
                step['source'] = source
            steps.append(step)
        out['steps'] = steps
        scenes[sid] = out

    return {
        'format': 'story-chapter/2',
        'meta': {
            'story_id': STORY_ID,
            'chapter': number,
            'episode': number,
            'title': meta['episode_title'],
            'subtitle': meta.get('subtitle'),
            'start_scene': meta['start_scene'],
            'language': meta.get('language', 'en'),
            'ambience': 'dust',
            'protagonist': PROTAGONIST,
            'source_version': meta.get('version'),
            'setting': meta.get('setting'),
            'content_notes': meta.get('content_notes', []),
            'carry_over': episode.get('engine_spec', {}).get('carry_over'),
        },
        'stats': stats,
        'variables': episode['variables'],
        'characters': characters,
        'assets': {
            'base': f'stories/{STORY_ID}',
            'backgrounds': backgrounds,
            'characters': {
                key: path for key, path in sprites.items()
                if key in episode['characters']
            },
            'living': living,
        },
        'scenes': scenes,
    }


def check(number, chapter):
    """Every link lands on a scene; every scene can be reached."""
    scenes = chapter['scenes']
    problems = []
    if chapter['meta']['start_scene'] not in scenes:
        problems.append('start scene missing')
    links = {chapter['meta']['start_scene']: set()}
    for sid, scene in scenes.items():
        targets = set()
        for step in scene['steps']:
            kind = step.get('type')
            if kind == 'goto':
                targets.add(step['scene'])
            elif kind == 'choice':
                targets.update(o['goto'] for o in step['options'])
            elif kind == 'branch':
                targets.update(c['goto'] for c in step['cases'])
                if step.get('else') not in (None, 'continue'):
                    targets.add(step['else'])
        for target in targets - scenes.keys():
            problems.append(f'{sid} leads to missing scene {target}')
        links[sid] = targets
    seen, todo = set(), [chapter['meta']['start_scene']]
    while todo:
        sid = todo.pop()
        if sid in seen:
            continue
        seen.add(sid)
        todo.extend(links.get(sid, ()))
    for sid in scenes.keys() - seen:
        problems.append(f'{sid} is never reached')
    for problem in problems:
        print(f'Episode {number}: {problem}', file=sys.stderr)
    return not problems


def sql_text(value):
    return "'" + value.replace("'", "''") + "'"


def main():
    outfits = wardrobe()
    files = background_files()
    chapters = {}
    for number in EPISODES:
        source = ROOT / 'docs' / f'the_river_remembers_ep{number}.json'
        chapters[number] = convert(number, json.loads(source.read_text()), outfits, files)
        if not check(number, chapters[number]):
            sys.exit(1)

    out_dir = ROOT / 'assets' / 'stories' / STORY_ID
    for number, chapter in chapters.items():
        path = out_dir / f'ch{number}.json'
        path.write_text(json.dumps(chapter, indent=2, ensure_ascii=False) + '\n')
        print(f'wrote {path.relative_to(ROOT)}')

    catalog_path = ROOT / 'assets' / 'stories' / 'catalog.json'
    catalog = json.loads(catalog_path.read_text())
    for story in catalog['stories']:
        if story['id'] == STORY_ID:
            story['wardrobe'] = outfits
    catalog_path.write_text(json.dumps(catalog, indent=2, ensure_ascii=False) + '\n')
    print(f'wrote {catalog_path.relative_to(ROOT)}')

    lines = [
        f'-- "{STORY["title"]}": three episodes, one chapter document each.',
        '--',
        '-- Run after supabase/migrations/20261116000000_story_chapter_documents.sql',
        '-- and 20261127000000_story_wardrobes.sql.',
        '-- Re-running replaces the story with this file\'s version (and bumps each',
        '-- changed chapter\'s version, so phones refresh their cached copy).',
        '--',
        '-- Generated by tool/build_river_remembers.py from docs/the_river_remembers_ep*.json.',
        '-- Edit the episodes there and run the tool again; don\'t edit this file.',
        '',
        'begin;',
        '',
        'insert into public.stories (id, title, tagline, description, genre, cover_path, wardrobe, sort_order, published)',
        f"values ({sql_text(STORY_ID)}, {sql_text(STORY['title'])}, {sql_text(STORY['tagline'])}, "
        f"{sql_text(STORY['description'])}, {sql_text(STORY['genre'])}, {sql_text(STORY['cover_path'])}, "
        f"{sql_text(json.dumps(outfits, ensure_ascii=False))}::jsonb, 0, true)",
        'on conflict (id) do update set',
        '  title = excluded.title, tagline = excluded.tagline,',
        '  description = excluded.description, genre = excluded.genre,',
        '  cover_path = excluded.cover_path, wardrobe = excluded.wardrobe,',
        '  published = excluded.published;',
        '',
    ]
    for number, chapter in chapters.items():
        title = chapter['meta']['title']
        document = json.dumps(chapter, indent=2, ensure_ascii=False)
        assert '$chapter$' not in document
        lines += [
            f'-- Episode {number}: {title}',
            'insert into public.story_chapters (story_id, number, title, script)',
            f'values ({sql_text(STORY_ID)}, {number}, {sql_text(title)}, $chapter$',
            document,
            '$chapter$::jsonb)',
            'on conflict (story_id, number) do update set',
            '  title = excluded.title, script = excluded.script;',
            '',
        ]
    lines += [
        '-- Chapters this version no longer has.',
        f'delete from public.story_chapters where story_id = {sql_text(STORY_ID)} and number > {len(chapters)};',
        '',
        'commit;',
        '',
        f'select * from public.story_chapter_problems where story_id = {sql_text(STORY_ID)};  -- no rows = ready',
        '',
    ]
    sql = ROOT / 'supabase' / 'stories' / f'{STORY_ID}.sql'
    sql.write_text('\n'.join(lines))
    print(f'wrote {sql.relative_to(ROOT)}')


if __name__ == '__main__':
    main()
