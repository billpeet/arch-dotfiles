#!/usr/bin/env python3
"""Draw the Plasma panel, popup and tooltip frames, with the same corners as the glass effect.

Run it again after changing SquircleExponent or a corner radius in kwinrc.
"""
from pathlib import Path

THEME = Path(__file__).resolve().parent.parent / "kde/.local/share/plasma/desktoptheme/LiquidGlass"
EXPONENT = 2.5  # SquircleExponent / 10
CENTRE = 40


def corner(radius):
    """The effect stretches a superellipse corner so it cuts the diagonal like a circle."""
    size = radius * 0.2928932 / (1 - 2 ** (-1 / EXPONENT))
    steps = [i / 24 for i in range(25)]
    curve = [(size * (1 - t ** (1 / EXPONENT)), size * (1 - (1 - t) ** (1 / EXPONENT)))
             for t in ((1 - s) for s in steps)]
    return size, curve


class Frame:
    def __init__(self, x):
        self.x, self.out, self.defs = x, [], []

    def slices(self, prefix, radius, style):
        """Nine pieces filled with one flat style."""
        size, curve = corner(radius)
        c, x = CENTRE, self.x
        far = size + c
        points = " L ".join(f"{px:.3f},{py:.3f}" for px, py in curve)
        shape = f"M {points} L {size:.3f},{size:.3f} Z"
        for name, sx, sy in (("topleft", 1, 1), ("topright", -1, 1),
                             ("bottomleft", 1, -1), ("bottomright", -1, -1)):
            tx = x if sx > 0 else x + far + size
            ty = 0 if sy > 0 else far + size
            self.out.append(f'<g id="{prefix}{name}"><path transform="translate({tx:.3f},{ty:.3f}) '
                            f'scale({sx},{sy})" d="{shape}" style="{style}"/>'
                            f'<rect x="{x if sx > 0 else x + far:.3f}" y="{0 if sy > 0 else far:.3f}" '
                            f'width="{size:.3f}" height="{size:.3f}" style="fill:none"/></g>')
        for name, px, py, w, h in (("top", size, 0, c, size), ("bottom", size, far, c, size),
                                   ("left", 0, size, size, c), ("right", far, size, size, c),
                                   ("center", size, size, c, c)):
            self.rect(prefix + name, x + px, py, w, h, style)
        self.x += far + size + 10

    def shadow(self, prefix, radius, blur, strength):
        """A soft shadow outside the frame, hollow underneath so the glass stays clear."""
        size, curve = corner(radius)
        full, c, x = size + blur, CENTRE, self.x
        stops = "".join(f'<stop offset="{(size + blur * t) / full:.4f}" '
                        f'style="stop-color:#000;stop-opacity:{strength * (1 - t) ** 2.2:.4f}"/>'
                        for t in (i / 10 for i in range(11)))
        line = "".join(f'<stop offset="{t:.2f}" style="stop-color:#000;'
                       f'stop-opacity:{strength * (1 - t) ** 2.2:.4f}"/>' for t in (i / 10 for i in range(11)))
        gid = prefix.replace("-", "") or "s"
        inner = " L ".join(f"{px + blur:.3f},{py + blur:.3f}" for px, py in reversed(curve))
        shape = f"M {full:.3f},0 L 0,0 L 0,{full:.3f} L {blur:.3f},{full:.3f} L {inner_reverse(inner)} Z"
        self.defs.append(f'<radialGradient id="{gid}r" gradientUnits="userSpaceOnUse" cx="{full:.3f}" '
                         f'cy="{full:.3f}" r="{full:.3f}">{stops}</radialGradient>')
        self.defs.append(f'<linearGradient id="{gid}l" gradientUnits="userSpaceOnUse" x1="0" y1="{blur}" '
                         f'x2="0" y2="0">{line}</linearGradient>')
        far = full + c
        for name, sx, sy in (("topleft", 1, 1), ("topright", -1, 1),
                             ("bottomleft", 1, -1), ("bottomright", -1, -1)):
            tx = x if sx > 0 else x + far + full
            ty = 0 if sy > 0 else far + full
            self.out.append(f'<g id="{prefix}{name}"><path transform="translate({tx:.3f},{ty:.3f}) '
                            f'scale({sx},{sy})" d="{shape}" style="fill:url(#{gid}r)"/>'
                            f'<rect x="{x if sx > 0 else x + far:.3f}" y="{0 if sy > 0 else far:.3f}" '
                            f'width="{full:.3f}" height="{full:.3f}" style="fill:none"/></g>')
        edges = {"top": f"translate({x + full:.3f},0)",
                 "bottom": f"translate({x + full:.3f},{far + full:.3f}) scale(1,-1)",
                 "left": f"matrix(0,1,1,0,{x:.3f},{full:.3f})",
                 "right": f"matrix(0,1,-1,0,{x + far + full:.3f},{full:.3f})"}
        for name, move in edges.items():
            self.out.append(f'<g id="{prefix}{name}" transform="{move}">'
                            f'<rect width="{c}" height="{blur}" style="fill:url(#{gid}l)"/>'
                            f'<rect width="{c}" height="{full:.3f}" style="fill:none"/></g>')
        self.rect(prefix + "center", x + full, full, c, c, "fill:none")
        self.x += far + full + 10
        self.hints(prefix, "margin", blur, blur, blur, blur)

    def hints(self, prefix, kind, top, right, bottom, left):
        for name, w, h in (("top", 4, top), ("bottom", 4, bottom), ("left", left, 4), ("right", right, 4)):
            self.rect(f"{prefix}hint-{name}-{kind}", self.x, 0, w, h, "fill:#f0f")
            self.x += w + 2

    def rect(self, name, x, y, w, h, style):
        self.out.append(f'<rect id="{name}" x="{x:.3f}" y="{y:.3f}" width="{w:.3f}" height="{h:.3f}" style="{style}"/>')

    def save(self, name):
        path = THEME / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.x:.0f}" height="200">\n'
                        f'<defs>{"".join(self.defs)}</defs>\n' + "\n".join(self.out) + "\n</svg>\n")


def inner_reverse(points):
    return " L ".join(reversed(points.split(" L ")))


def tint(opacity, colour="#101014"):
    return f"fill:{colour};fill-opacity:{opacity}"


panel = Frame(0)
# The bar along the top: just enough shade for white text on a bright wallpaper.
# It has no prefix, because Plasma takes every panel's smallest height from these corners.
panel.slices("", 1, tint(0.22))
panel.slices("mask-", 1, "fill:#000")
panel.hints("", "margin", 2, 4, 2, 4)
# Docks: nearly clear, because the icons don't need contrast behind them.
panel.slices("south-", 24, tint(0.16))
panel.slices("south-mask-", 24, "fill:#000")
panel.hints("south-", "margin", 6, 6, 6, 6)
panel.shadow("shadow-", 24, 18, 0.35)
panel.rect("hint-tile-center", panel.x, 0, 4, 4, "fill:#f0f")
panel.save("widgets/panel-background.svg")

# Popups: darker, because they carry text.
popup = Frame(0)
popup.slices("", 20, tint(0.42))
popup.slices("mask-", 20, "fill:#000")
popup.hints("", "margin", 8, 8, 8, 8)
popup.shadow("shadow-", 20, 28, 0.45)
popup.rect("hint-tile-center", popup.x, 0, 4, 4, "fill:#f0f")
popup.save("dialogs/background.svg")

tip = Frame(0)
tip.slices("", 14, tint(0.5))
tip.slices("mask-", 14, "fill:#000")
tip.hints("", "margin", 8, 8, 8, 8)
tip.shadow("shadow-", 14, 16, 0.4)
tip.rect("hint-tile-center", tip.x, 0, 4, 4, "fill:#f0f")
tip.save("widgets/tooltip.svg")
