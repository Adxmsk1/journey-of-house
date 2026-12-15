# draws the report's artwork with pillow: the cover (a record pulled half out of a white-label sleeve, its grooves
# drawn from the data) and the page backgrounds (paper, a record-spine strip down the left with the side/track code).
# everything is drawn at 2x (2560 x 1440) for a 1280 x 720 power bi page.
#   python powerbi/design/art.py            -> powerbi/design/out/*.png

import math
import random
from pathlib import Path

import duckdb
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
OUT = HERE / "out"
FONTS = HERE / "fonts"
S = 2  # drawing scale
W, H = 1280 * S, 720 * S

# tokens: kept in step with powerbi/build_dashboard.ps1
PAPER = (232, 232, 226)      # inner-sleeve paper
SLEEVE = (248, 248, 245)     # white label sleeve
VINYL = (24, 24, 26)
INK = (28, 28, 30)
MUTED = (110, 110, 108)
STAMP_BLUE = (37, 65, 178)
STAMP_RED = (215, 50, 43)

# style -> colour (validated with the dataviz skill's palette checks; order is the legend order)
STYLE_COLOURS = {
    "Tech House": "#E0402E", "Deep House": "#138A72", "Minimal": "#E3A21A", "Progressive House": "#8E44AD",
    "Nu-Disco": "#E2669E", "Electro House": "#4FA3E0", "UK Garage": "#2541B2", "Other": "#B9B9B3",
}


def font(weight: str, size: int, stencil: bool = False) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(str(FONTS / ("BigShouldersStencilDisplay.ttf" if stencil else "BigShouldersDisplay.ttf")), size)
    f.set_variation_by_name(weight)
    return f


def hex_rgb(h: str) -> tuple:
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def paper(size=(W, H), colour=PAPER, grain=3, seed=7) -> Image.Image:
    # flat paper with a little grain so it doesn't read as a screen colour. the grain averages to zero, so the paper
    # stays PAPER on average and power bi's text boxes (set to the same colour) sit on it without a visible edge
    rng = np.random.default_rng(seed)
    small = rng.integers(-grain, grain + 1, size=(size[1] // 4, size[0] // 4)).astype(np.float32)
    noise = np.asarray(Image.fromarray(small + 128).convert("L").resize(size, Image.BILINEAR), dtype=np.float32) - 128
    arr = np.clip(np.array(colour, dtype=np.float32)[None, None, :] + noise[:, :, None], 0, 255).astype(np.uint8)
    return Image.fromarray(arr, "RGB")


def stamp(text: str, fnt, colour, angle=-3.0, pad=18, border=True, seed=3) -> Image.Image:
    # rubber-stamp text: ink with gaps, optional box, slightly rotated
    l, t, r, b = fnt.getbbox(text)
    w, h = r - l + pad * 2, b - t + pad * 2
    layer = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(layer)
    d.text((pad - l, pad - t), text, font=fnt, fill=255)
    if border:
        d.rectangle([3, 3, w - 4, h - 4], outline=255, width=max(3, fnt.size // 14))
    rnd = random.Random(seed)
    speck = Image.new("L", (w, h), 255)
    sd = ImageDraw.Draw(speck)
    for _ in range(int(w * h / 90)):
        x, y = rnd.randrange(w), rnd.randrange(h)
        rr = rnd.choice([1, 1, 2, 3])
        sd.ellipse([x, y, x + rr, y + rr], fill=rnd.randint(0, 120))
    layer = Image.composite(layer, Image.new("L", (w, h), 0), speck.filter(ImageFilter.GaussianBlur(0.6)))
    out = Image.new("RGBA", (w, h), colour + (0,))
    out.putalpha(layer.point(lambda v: int(v * 0.88)))
    return out.rotate(angle, resample=Image.BICUBIC, expand=True)


# ---------------------------------------------------------------- the record

def record(diameter: int, years: list[int], shares: dict[int, dict[str, float]]) -> Image.Image:
    # one groove ring per year, outermost = first year (a record plays from the edge in). each ring is cut into
    # arcs by that year's style shares. the shares run over the half of the record that shows outside the sleeve,
    # 12 o'clock round to 6 o'clock in legend order; the half inside the sleeve is plain groove
    img = Image.new("RGBA", (diameter, diameter), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = diameter / 2
    d.ellipse([0, 0, diameter - 1, diameter - 1], fill=VINYL + (255,))
    label_r = diameter * 0.165
    band_out, band_in = c - diameter * 0.035, label_r + diameter * 0.045
    step = (band_out - band_in) / len(years)
    gap = max(2, step * 0.22)
    for i, year in enumerate(years):
        r_out = band_out - i * step
        r_in = r_out - step + gap
        start = -90.0
        total = sum(shares.get(year, {}).values()) or 1
        for style, colour in STYLE_COLOURS.items():
            share = shares.get(year, {}).get(style, 0) / total
            if share <= 0:
                continue
            sweep = share * 180
            d.arc([c - r_out, c - r_out, c + r_out, c + r_out], start, start + sweep - 0.6,
                  fill=hex_rgb(colour) + (255,), width=int(r_out - r_in))
            start += sweep
    # fine groove lines over the top, for the sheen of a real record
    for k in range(0, int(band_out - band_in), 3):
        r = band_in + k
        d.ellipse([c - r, c - r, c + r, c + r], outline=(0, 0, 0, 38), width=1)
    # centre label: a white label, the hole, a rubber stamp
    d.ellipse([c - label_r, c - label_r, c + label_r, c + label_r], fill=SLEEVE + (255,))
    hole = diameter * 0.012
    d.ellipse([c - hole, c - hole, c + hole, c + hole], fill=VINYL + (255,))
    return img


def cover(years, shares, path: Path):
    img = paper().convert("RGBA")
    d = ImageDraw.Draw(img)
    # the record, sliding out of the sleeve to the right
    rec_d = 1060
    rec = record(rec_d, years, shares)
    sleeve_x, sleeve_y, sleeve_s = 150, 190, 1060
    img.alpha_composite(rec, (sleeve_x + 560, sleeve_y))
    # sleeve: white square with a die-cut centre hole that shows a sliver of the label underneath
    sl = Image.new("RGBA", (sleeve_s, sleeve_s), SLEEVE + (255,))
    sd = ImageDraw.Draw(sl)
    sd.rectangle([0, 0, sleeve_s - 1, sleeve_s - 1], outline=(206, 206, 200, 255), width=3)
    shadow = Image.new("RGBA", (sleeve_s + 60, sleeve_s + 60), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rectangle([30, 36, sleeve_s + 30, sleeve_s + 36], fill=(0, 0, 0, 70))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(18)), (sleeve_x - 30, sleeve_y - 30))
    img.alpha_composite(sl, (sleeve_x, sleeve_y))
    # title set on the sleeve, big and condensed
    title = font("Black", 214)
    sub = font("SemiBold", 52)
    x0 = sleeve_x + 70
    ImageDraw.Draw(img).text((x0, sleeve_y + 70), "THE", font=font("Black", 120), fill=INK)
    ImageDraw.Draw(img).text((x0, sleeve_y + 170), "JOURNEY", font=title, fill=INK)
    ImageDraw.Draw(img).text((x0, sleeve_y + 380), "OF HOUSE", font=title, fill=INK)
    ImageDraw.Draw(img).text((x0 + 4, sleeve_y + 640), "Seventeen years of house music", font=sub, fill=INK)
    ImageDraw.Draw(img).text((x0 + 4, sleeve_y + 702), "through the records, 2010 to 2026", font=sub, fill=MUTED)
    st = stamp("JOH-001", font("Bold", 64, stencil=True), STAMP_BLUE, angle=4)
    img.alpha_composite(st, (x0 - 6, sleeve_y + sleeve_s - st.height - 60))
    st2 = stamp("TEST PRESSING", font("Bold", 44), STAMP_RED, angle=-6, seed=9)
    img.alpha_composite(st2, (x0 + 330, sleeve_y + sleeve_s - st2.height - 72))
    img.convert("RGB").save(path, optimize=True)


# ---------------------------------------------------------------- page backgrounds

def page(code: str, side: str, title: str, path: Path, stickers=()):
    # paper, a record-spine strip down the left with the track code in stencil, and the page title.
    # stickers: (x, y, diameter, ring colour) in power bi pixels, for the round centre labels that the page's stat cards sit on
    img = paper().convert("RGBA")
    d = ImageDraw.Draw(img)
    spine_w = 72 * S
    d.rectangle([0, 0, spine_w, H], fill=VINYL)
    code_font = font("Black", 92, stencil=True)
    l, t, r, b = code_font.getbbox(code)
    d.text(((spine_w - (r - l)) / 2 - l, 34 * S - t), code, font=code_font, fill=SLEEVE)
    side_font = font("SemiBold", 30)
    l, t, r, b = side_font.getbbox(side)
    d.text(((spine_w - (r - l)) / 2 - l, 34 * S + (b - t) + 110), side, font=side_font, fill=(150, 150, 146))
    # spine title, running up the strip like the spine of a sleeve
    spine = Image.new("RGBA", (H, spine_w), (0, 0, 0, 0))
    sdraw = ImageDraw.Draw(spine)
    sf = font("Bold", 40)
    sdraw.text((60, (spine_w - 40) / 2 - 8), "THE JOURNEY OF HOUSE   2010 \u2013 2026", font=sf, fill=(170, 170, 166))
    img.alpha_composite(spine.rotate(90, expand=True), (0, 0))
    # title, set big and condensed like the type on a sleeve
    tf = font("Black", 104)
    l, t, r, b = tf.getbbox(title)
    d.text((96 * S - l, 22 * S - t), title, font=tf, fill=INK)
    for x, y, dia, ring in stickers:
        x, y, dia = x * S, y * S, dia * S
        d.ellipse([x, y, x + dia, y + dia], fill=VINYL)
        inset = dia * 0.09
        d.ellipse([x + inset, y + inset, x + dia - inset, y + dia - inset], fill=hex_rgb(ring))
        inset2 = dia * 0.17
        d.ellipse([x + inset2, y + inset2, x + dia - inset2, y + dia - inset2], fill=SLEEVE)
    img.convert("RGB").save(path, optimize=True)


def style_shares(db: Path) -> tuple[list[int], dict]:
    # each year's split between the specific house styles (plain 'House' left out, as on page A1)
    con = duckdb.connect(str(db), read_only=True)
    named = ", ".join(f"'{s}'" for s in STYLE_COLOURS if s != "Other")
    rows = con.execute(f"""
        select year, case when style in ({named}) then style else 'Other' end as style, sum(share_of_substyles) as share
        from style_year where format = 'All' and style <> 'House' group by all order by year
    """).fetchall()
    con.close()
    shares = {}
    for year, style, share in rows:
        shares.setdefault(int(year), {})[style] = share
    return sorted(shares), shares


def main():
    OUT.mkdir(exist_ok=True)
    db = HERE.parent.parent / "house.duckdb"
    try:
        years, shares = style_shares(db)
    except Exception:
        # placeholder until the style counts are in, so the layout can be worked on
        years = list(range(2010, 2027))
        shares = {y: {"House": .34, "Tech House": .14 + (y - 2010) * .008, "Deep House": .22 - (y - 2010) * .005,
                      "Minimal": .08, "Progressive House": .07, "Nu-Disco": .05, "Electro House": .06 - (y - 2010) * .003,
                      "Other": .04} for y in years}
    cover(years, shares, OUT / "cover.png")
    # titles and sticker positions are kept in step with powerbi/build_dashboard.ps1
    pages = [
        ("A1", "SIDE A", "How the sound has changed",
         [(918, 132, 150, STYLE_COLOURS["Deep House"]), (918, 300, 150, STYLE_COLOURS["Electro House"]),
          (918, 468, 150, STYLE_COLOURS["Nu-Disco"])]),
        ("A2", "SIDE A", "Sounds by country", []),
        ("A3", "SIDE A", "House on vinyl", []),
        ("B1", "SIDE B", "Who moves where", []),
        ("B2", "SIDE B", "The labels", []),
        ("B3", "SIDE B", "Findings and method", []),
    ]
    for code, side, title, stickers in pages:
        page(code, side, title, OUT / f"page_{code}.png", stickers)
    print(f"wrote {len(pages) + 1} images to {OUT}")


if __name__ == "__main__":
    main()
