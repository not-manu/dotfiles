import os
import sys

COLOR = sys.stdout.isatty() and "NO_COLOR" not in os.environ

TX, TX2, TX3, RULE = "#CECDC3", "#878580", "#575653", "#343331"
RED, ORANGE, ORANGE2, YELLOW = "#D14D41", "#DA702C", "#BC5215", "#D0A215"
GREEN, CYAN, BLUE, PURPLE, MAGENTA = "#879A39", "#3AA99F", "#4385BE", "#8B7EC8", "#CE5D97"

GLYPHS = {
    "0": ("█▀█", "█ █", "▀▀▀"), "1": ("▀█ ", " █ ", "▀▀▀"), "2": ("▀▀█", "█▀▀", "▀▀▀"),
    "3": ("▀▀█", "▀▀█", "▀▀▀"), "4": ("█ █", "▀▀█", "  ▀"), "5": ("█▀▀", "▀▀█", "▀▀▀"),
    "6": ("█▀▀", "█▀█", "▀▀▀"), "7": ("▀▀█", "  █", "  ▀"), "8": ("█▀█", "█▀█", "▀▀▀"),
    "9": ("█▀█", "▀▀█", "▀▀▀"), ",": (" ", " ", "█"),
}


def paint(s, hex_, bold=False):
    if not COLOR:
        return s
    r, g, b = (int(hex_[i:i + 2], 16) for i in (1, 3, 5))
    return f"\033[{'1;' if bold else ''}38;2;{r};{g};{b}m{s}\033[0m"


def big(text, pre, post, color, accent):
    rows = [" ".join(GLYPHS[ch][i] for ch in text) for i in range(3)]
    lines = [paint(pre, accent) + paint(rows[0], color, True) + paint(post, accent)]
    lines += [" " * len(pre) + paint(r, color, True) + " " * len(post) for r in rows[1:]]
    return lines, len(pre) + len(rows[0]) + len(post)


def header(title, sub, right, width):
    gap = width - len(f"{title} · {sub}") - len(right)
    return ["", "  " + paint(title, TX, True) + paint(" · ", TX3) + paint(sub, ORANGE, True)
            + " " * gap + paint(right, TX2), "  " + paint("─" * width, RULE), ""]


def panel(lines, width, stats, bigw):
    lw, vw = max(len(k) for k, _ in stats), max(len(v) for _, v in stats)
    pad = " " * (width - bigw - lw - vw - 1)
    return ["  " + line + pad + paint(k.ljust(lw), TX3) + " " + paint(v.rjust(vw), TX)
            for line, (k, v) in zip(lines, stats)]


def hbar(frac, width, color, mark=None):
    n = max(0.0, min(1.0, frac)) * width
    full, half = int(n), n - int(n) >= 0.5
    cells = [("━", color) if i < full else ("╸", color) if i == full and half else ("━", RULE)
             for i in range(width)]
    if mark is not None:
        cells[min(width - 1, int(max(0.0, mark) * width))] = ("┃", TX)
    return "".join(paint(ch, c) for ch, c in cells)
