"""Draws the small icons as text pixel maps and writes them to assets/art/icons/.

Run: python tools/pixel_icons.py [--preview out/screenshots/icons_preview.png]

Each map is a list of rows; each character is a palette key ("." is transparent).
The colours come from the existing art (the worker bust, the calendar, the bell) so the
icons match it. Edit a map and run this again to redraw an icon.
"""
import argparse
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "art", "icons")

PALETTE = {
	".": None,
	"O": (69, 47, 48),      # outline (bust)
	"p": (222, 210, 188),   # worker silhouette (bust shirt shade)
	"q": (198, 185, 162),   # worker silhouette shade (bust)
	"G": (252, 216, 125),   # lit silhouette (bell gold)
	"g": (204, 160, 78),    # lit silhouette shade (bell)
	"F": (223, 207, 180),   # slot frame (calendar paper edge)
	"B": (127, 91, 54),     # ticket edge (calendar)
	"P": (250, 243, 228),   # ticket paper (calendar)
	"l": (223, 207, 180),   # ticket lines (calendar)
	"R": (204, 95, 98),     # seal (calendar binding)
	"r": (138, 52, 52),     # seal rim (calendar binding)
}

# A plain head-and-shoulders silhouette, so it stands for any worker, whoever they are.
WAITING = [
	"..............",
	".....OOOO.....",
	"....OppppO....",
	"...OppppppO...",
	"...OpppppqO...",
	"...OpppppqO...",
	"....OpppqO....",
	".....OOOO.....",
	"....OOOOOO....",
	"..OOpppppqOO..",
	".OpppppppppqO.",
	".OpppppppppqO.",
	".OpppppppppqO.",
	".OpppppppppqO.",
	".OpppppppppqO.",
	".OOOOOOOOOOOO.",
]

SLOT_EMPTY = [
	"..............",
	".FFF......FFF.",
	".F..........F.",
	".F..........F.",
	"..............",
	"..............",
	"..............",
	"..............",
	"..............",
	"..............",
	"..............",
	"..............",
	"..............",
	".F..........F.",
	".F..........F.",
	".FFF......FFF.",
]

SLOT_FILLED = [
	"..............",
	".FFFFFFFFFFFF.",
	".F..........F.",
	".F...OOOO...F.",
	".F..OppppO..F.",
	".F..OpppqO..F.",
	".F..OpppqO..F.",
	".F...OOOO...F.",
	".F..OOOOOO..F.",
	".F.OppppppO.F.",
	".FOpppppppqOF.",
	".FOpppppppqOF.",
	".FOpppppppqOF.",
	".FOOOOOOOOOOF.",
	".F..........F.",
	".FFFFFFFFFFFF.",
]

COUNTER = [
	"............",
	".BBBBBBBB...",
	".BPPPPPPBB..",
	".BPPPPPPBlB.",
	".BPllllPBBB.",
	".BPPPPPPPPB.",
	".BPllllllPB.",
	".BPPPPPPPPB.",
	".BPllllPPPB.",
	".BPPPPPPPPB.",
	".BPPPrrrPPB.",
	".BPPrRRRrPB.",
	".BPPrRRRrPB.",
	".BPPPrrrPPB.",
	".BPPPPPPPPB.",
	".BBBBBBBBBB.",
]


def lit(rows: list) -> list:
	"""The waiting worker in gold: the one at the counter."""
	return [r.replace("p", "G").replace("q", "g") for r in rows]


ICONS = {
	"worker_waiting": WAITING,
	"worker_called": lit(WAITING),
	"slot_empty": SLOT_EMPTY,
	"slot_filled": SLOT_FILLED,
	"counter": COUNTER,
}


def draw(rows: list) -> Image.Image:
	w = len(rows[0])
	assert all(len(r) == w for r in rows), "rows differ in length"
	im = Image.new("RGBA", (w, len(rows)), (0, 0, 0, 0))
	for y, row in enumerate(rows):
		for x, key in enumerate(row):
			c = PALETTE[key]
			if c is not None:
				im.putpixel((x, y), c + (255,))
	return im


def main() -> None:
	ap = argparse.ArgumentParser()
	ap.add_argument("--preview", help="also save an 8x preview sheet on the status bar colour")
	args = ap.parse_args()
	os.makedirs(OUT_DIR, exist_ok=True)
	images = {}
	for name, rows in ICONS.items():
		im = draw(rows)
		im.save(os.path.join(OUT_DIR, name + ".png"))
		images[name] = im
		print("wrote", name, im.size)
	if args.preview:
		scale, gap = 8, 16
		width = sum(im.width * scale + gap for im in images.values()) + gap
		sheet = Image.new("RGBA", (width, 16 * scale + 2 * gap), (41, 41, 46, 255))
		x = gap
		for im in images.values():
			sheet.alpha_composite(im.resize((im.width * scale, im.height * scale), Image.NEAREST), (x, gap))
			x += im.width * scale + gap
		sheet.save(args.preview)
		print("preview", args.preview)


if __name__ == "__main__":
	main()
