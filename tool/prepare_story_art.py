#!/usr/bin/env python3
"""Turns the raw character art in art_source/ into PNG sprites in b2_upload/.

    python3 -m pip install pillow numpy     # once
    python3 tool/prepare_story_art.py

art_source/ holds the pictures as they were made (PNG, WebP, JPG, any size,
any file name). b2_upload/ mirrors the Backblaze bucket, so whatever lands
there is what tool/upload_to_b2.py sends. For every picture this tool:

- names the output after the story's id for it: lower case, spaces become
  underscores, and the RENAMES below map the rest ("adrian voss" -> adrian);
- cuts the figure out when the picture has no transparency (a plain white
  or grey studio background, flood-filled in from the edges);
- trims the light halo that background removal leaves around a figure, so
  sprites sit cleanly on dark scenes;
- writes a lossless PNG at full size: lossy WebP blurred faces and fabric.

Backgrounds are not processed: put the finished PNG (or JPG) straight into
b2_upload/stories/<story>/backgrounds/ (any subfolder), named after the
scene's background key. tool/build_river_remembers.py finds it there and
the file is uploaded exactly as it is.

Outfits of the main character go in art_source/stories/<story>/characters/
<character>/; each picture there becomes one outfit in the wardrobe (see
tool/build_river_remembers.py, OUTFITS).

Run it again after adding or changing a picture: only pictures newer than
their PNG are converted.
"""
import argparse
import re
import sys
from pathlib import Path

try:
    import numpy as np
    from PIL import Image, ImageDraw, ImageFilter
except ImportError:
    sys.exit('Needs Pillow and numpy: python3 -m pip install pillow numpy')

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / 'art_source'
TARGET = ROOT / 'b2_upload'
PICTURES = {'.png', '.webp', '.jpg', '.jpeg'}

# File stem (as normalised by slug()) -> the id the story uses.
RENAMES = {
    'stories/the_river_remembers/characters/adrian_voss': 'adrian',
    'stories/the_river_remembers/characters/iris_calder': 'iris',
    'stories/the_river_remembers/characters/julian_ashford': 'julian',
    'stories/the_river_remembers/characters/nene_fatma': 'nene',
    'stories/the_river_remembers/characters/teo': 'theo',
    'stories/the_river_remembers/characters/teo_shy': 'theo_shy',
    'stories/the_river_remembers/characters/aylin/aylin': 'burgundy_knit',
    'stories/the_river_remembers/characters/aylin/second_outfit': 'tailored_coat',
    'stories/the_river_remembers/characters/aylin/third_outfit': 'blossom_satin',
}

# A pixel this close to the studio background (0-255, per channel) counts
# as background; the soft edge runs from EDGE_LOW to EDGE_HIGH.
BACKGROUND_TOLERANCE = 26
EDGE_LOW, EDGE_HIGH = 8, 70

# Floor shadows: pale (every channel at least FLOOR_LIGHTNESS), grey (channels
# within FLOOR_GREY of each other), below FLOOR_FROM of the picture's height.
FLOOR_LIGHTNESS, FLOOR_GREY, FLOOR_FROM = 150, 24, 0.6


def slug(text):
    return re.sub(r'[^a-z0-9_]+', '_', text.lower()).strip('_')


def target_for(source):
    relative = source.relative_to(SOURCE).with_suffix('')
    key = '/'.join([*relative.parent.parts, slug(relative.name)])
    name = RENAMES.get(key, key.rsplit('/', 1)[-1])
    return TARGET / relative.parent / f'{name}.png'


def dilate(mask, size):
    image = Image.fromarray((mask * 255).astype(np.uint8))
    return np.asarray(image.filter(ImageFilter.MaxFilter(size))) > 0


def erode(mask, size):
    image = Image.fromarray((mask * 255).astype(np.uint8))
    return np.asarray(image.filter(ImageFilter.MinFilter(size))) > 0


def grow(allowed, seeds):
    """The pixels of [allowed] connected to a pixel of [seeds]."""
    # copy(): an image made straight from an array is read-only to floodfill.
    canvas = Image.fromarray(np.where(allowed, 255, 0).astype(np.uint8)).copy()
    for y, x in zip(*np.nonzero(seeds & allowed)):
        if canvas.getpixel((int(x), int(y))) == 255:
            ImageDraw.floodfill(canvas, (int(x), int(y)), 128)
    return np.asarray(canvas) == 128


def cut_out(image):
    """Makes a plain studio background transparent.

    The background colour is read from the picture's border; every pixel
    near it that touches the border (directly or through other background
    pixels) is cleared. Pixels on the figure's outline get partial alpha
    and have the background colour taken out of them.
    """
    rgb = np.asarray(image.convert('RGB')).astype(np.float32)
    border = np.concatenate([rgb[0], rgb[-1], rgb[:, 0], rgb[:, -1]])
    background = np.median(border, axis=0)
    distance = np.abs(rgb - background).max(axis=2)

    # Flood fill from every border pixel through near-background pixels.
    border_mask = np.zeros(distance.shape, dtype=bool)
    border_mask[[0, -1], :] = border_mask[:, [0, -1]] = True
    outside = grow(distance < BACKGROUND_TOLERANCE, border_mask)

    # The floor: the shadow under the feet and the light gaps between the
    # legs are pale and grey, but too far from the background colour for
    # the first pass. Only the lower part of the picture is searched, so
    # pale faces and white shirts are never touched.
    lightest = rgb.min(axis=2)
    grey = rgb.max(axis=2) - lightest <= FLOOR_GREY
    floor = (lightest >= FLOOR_LIGHTNESS) & grey
    floor[: int(distance.shape[0] * FLOOR_FROM)] = False
    outside |= grow(floor & ~outside, dilate(outside, 3) & ~outside)
    # Gaps the figure closes off (trouser legs that meet at the hem): any
    # pale grey patch wider than a few pixels, so small highlights such as
    # boot eyelets stay.
    outside |= grow(floor & ~outside, erode(floor, 9))

    # A band two pixels wide around the cleared area gets a soft edge.
    band = dilate(outside, 5) & ~outside

    alpha = np.full(distance.shape, 1.0, dtype=np.float32)
    alpha[outside] = 0
    soft = np.clip((distance - EDGE_LOW) / (EDGE_HIGH - EDGE_LOW), 0, 1)
    alpha[band] = soft[band]

    # Un-mix the background from the outline: c = (c - (1 - a) * bg) / a.
    a = np.maximum(alpha[..., None], 1e-3)
    clean = np.clip((rgb - (1 - a) * background) / a, 0, 255)
    rgba = np.dstack([clean, alpha * 255]).astype(np.uint8)
    return Image.fromarray(rgba)


def defringe(image):
    """Pulls the outline in by a pixel and softens it, removing the light
    halo cut-outs often have. Colours along the new edge are taken from
    just inside the figure, so no background tint is left on them."""
    r, g, b, a = image.split()
    inner = a.filter(ImageFilter.MinFilter(3))
    soft = inner.filter(ImageFilter.GaussianBlur(0.6))
    alpha = np.minimum(np.asarray(soft), np.asarray(a))

    # Edge pixels borrow the colour of the opaque pixels next to them.
    rgb = np.asarray(Image.merge('RGB', (r, g, b))).astype(np.float32)
    weight = (np.asarray(inner).astype(np.float32) / 255)[..., None]
    blur = lambda array: np.asarray(
        Image.fromarray(array.astype(np.uint8)).filter(ImageFilter.BoxBlur(2))
    ).astype(np.float32)
    total = np.dstack([blur(rgb[..., i] * weight[..., 0]) for i in range(3)])
    count = blur(weight[..., 0] * 255)[..., None] / 255
    spread = np.where(count > 0.02, total / np.maximum(count, 1e-3), rgb)
    interior = np.asarray(inner)[..., None] >= 250
    rgb = np.where(interior, rgb, spread)
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8))


def convert(source, target):
    image = Image.open(source).convert('RGBA')
    alpha = np.asarray(image.getchannel('A'))
    cut = (alpha == 255).all()
    if cut:
        image = cut_out(image)
    image = defringe(image)
    target.parent.mkdir(parents=True, exist_ok=True)
    image.save(target, 'PNG', optimize=True)
    return cut


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--force', action='store_true', help='convert every picture, even unchanged ones')
    args = parser.parse_args()

    sources = sorted(
        p for p in SOURCE.rglob('*')
        if p.suffix.lower() in PICTURES and 'backgrounds' not in p.relative_to(SOURCE).parts
    )
    if not sources:
        sys.exit(f'No pictures in {SOURCE.relative_to(ROOT)}/')

    targets = {}
    for source in sources:
        target = target_for(source)
        if target in targets:
            sys.exit(f'{source.name} and {targets[target].name} would both become {target.name}')
        targets[target] = source

    for target, source in targets.items():
        name = target.relative_to(TARGET)
        if not args.force and target.exists() and target.stat().st_mtime >= source.stat().st_mtime:
            print(f'  same      {name}')
            continue
        cut = convert(source, target)
        note = ', background removed' if cut else ''
        print(f'  wrote     {name}  ({target.stat().st_size // 1024} KB{note})')


if __name__ == '__main__':
    main()
