"""Shared procedural art toolkit: gradient-shaded, sticker-outlined sprite
rendering to replace flat-fill SVGs. Renders at SS-times supersampling then
downsamples for anti-aliased edges. Used by gen_sprites.py.
"""
import colorsys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SS = 6
OUTLINE_HEX = "#1a1a2e"


def hx(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))


def lighten(rgb, amt):
    h, l, s = colorsys.rgb_to_hls(*(c / 255 for c in rgb))
    l = max(0.0, min(1.0, l + amt))
    r, g, b = colorsys.hls_to_rgb(h, l, s)
    return (int(r * 255), int(g * 255), int(b * 255))


def darken(rgb, amt):
    return lighten(rgb, -amt)


def gradient_fill(size, base_hex, angle_deg=130, light=0.30, shadow=0.24):
    w, h = size
    base = hx(base_hex)
    hi = np.array(lighten(base, light), dtype=np.float32)
    lo = np.array(darken(base, shadow), dtype=np.float32)
    xs, ys = np.meshgrid(np.linspace(0, 1, w, dtype=np.float32),
                          np.linspace(0, 1, h, dtype=np.float32))
    theta = math.radians(angle_deg)
    t = xs * math.cos(theta) + ys * math.sin(theta)
    t = (t - t.min()) / (t.max() - t.min() + 1e-9)
    t = t[..., None]
    arr = hi[None, None, :] * (1 - t) + lo[None, None, :] * t
    return Image.fromarray(arr.astype('uint8'), 'RGB')


class Canvas:
    """Working surface at native (viewBox) size, rendered internally at
    SS-times resolution then downsampled once at export."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.W, self.H = w * SS, h * SS
        self.img = Image.new("RGBA", (self.W, self.H), (0, 0, 0, 0))

    def _mask(self, draw_fn):
        m = Image.new("L", (self.W, self.H), 0)
        d = ImageDraw.Draw(m)
        draw_fn(d)
        return m

    def _s(self, v):
        return v * SS

    def _pt(self, p):
        return (p[0] * SS, p[1] * SS)

    def _composite_shape(self, mask, fill_hex, outline_w, angle=130, light=0.30, shadow=0.24, highlight=None):
        if outline_w > 0:
            k = int(outline_w * SS * 2)
            if k % 2 == 0:
                k += 1
            k = max(k, 3)
            outline_mask = mask.filter(ImageFilter.MaxFilter(k))
            oc = Image.new("RGBA", (self.W, self.H), hx(OUTLINE_HEX) + (255,))
            self.img.paste(oc, (0, 0), outline_mask)
        grad = gradient_fill((self.W, self.H), fill_hex, angle, light, shadow).convert("RGBA")
        self.img.paste(grad, (0, 0), mask)
        if highlight:
            hx_, hy_, hr_, hop = highlight
            hl = Image.new("L", (self.W, self.H), 0)
            hd = ImageDraw.Draw(hl)
            cx, cy, r = self._s(hx_), self._s(hy_), self._s(hr_)
            hd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=int(255 * hop))
            hl = hl.filter(ImageFilter.GaussianBlur(r * 0.5))
            hl_arr = np.array(hl).astype(np.float32)
            mask_arr = np.array(mask).astype(np.float32) / 255.0
            hl_arr = hl_arr * mask_arr
            hl_img = Image.fromarray(hl_arr.astype('uint8'), 'L')
            white = Image.new("RGBA", (self.W, self.H), (255, 255, 255, 255))
            self.img.paste(white, (0, 0), hl_img)

    def rect(self, x, y, w, h, rx=0, fill="#ffffff", outline=2.0, angle=130, light=0.30, shadow=0.24, highlight=None):
        def d(draw):
            box = [self._s(x), self._s(y), self._s(x + w), self._s(y + h)]
            if rx > 0:
                draw.rounded_rectangle(box, radius=self._s(rx), fill=255)
            else:
                draw.rectangle(box, fill=255)
        mask = self._mask(d)
        self._composite_shape(mask, fill, outline, angle, light, shadow, highlight)

    def rect_rot(self, cx, cy, w, h, angle_rot=0, rx=0, fill="#ffffff", outline=2.0, angle=130, light=0.30, shadow=0.24):
        def d(draw):
            hw, hh = w / 2, h / 2
            corners = [(-hw, -hh), (hw, -hh), (hw, hh), (-hw, hh)]
            rad = math.radians(angle_rot)
            ca, sa = math.cos(rad), math.sin(rad)
            pts = []
            for px, py in corners:
                rxp = px * ca - py * sa + cx
                ryp = px * sa + py * ca + cy
                pts.append(self._pt((rxp, ryp)))
            draw.polygon(pts, fill=255)
        mask = self._mask(d)
        self._composite_shape(mask, fill, outline, angle, light, shadow)

    def circle(self, cx, cy, r, fill="#ffffff", outline=2.0, angle=130, light=0.30, shadow=0.24, highlight="auto"):
        def d(draw):
            box = [self._s(cx - r), self._s(cy - r), self._s(cx + r), self._s(cy + r)]
            draw.ellipse(box, fill=255)
        mask = self._mask(d)
        hi = highlight
        if hi == "auto":
            hi = (cx - r * 0.35, cy - r * 0.4, r * 0.45, 0.55)
        elif hi is False:
            hi = None
        self._composite_shape(mask, fill, outline, angle, light, shadow, hi)

    def ellipse(self, cx, cy, rx, ry, fill="#ffffff", outline=2.0, angle=130, light=0.30, shadow=0.24, highlight="auto"):
        def d(draw):
            box = [self._s(cx - rx), self._s(cy - ry), self._s(cx + rx), self._s(cy + ry)]
            draw.ellipse(box, fill=255)
        mask = self._mask(d)
        hi = highlight
        if hi == "auto":
            hi = (cx - rx * 0.35, cy - ry * 0.4, min(rx, ry) * 0.45, 0.5)
        elif hi is False:
            hi = None
        self._composite_shape(mask, fill, outline, angle, light, shadow, hi)

    def polygon(self, points, fill="#ffffff", outline=2.0, angle=130, light=0.30, shadow=0.24, highlight=None):
        def d(draw):
            pts = [self._pt(p) for p in points]
            draw.polygon(pts, fill=255)
        mask = self._mask(d)
        self._composite_shape(mask, fill, outline, angle, light, shadow, highlight)

    def path_fill(self, cmds, fill="#ffffff", outline=2.0, angle=130, light=0.30, shadow=0.24, samples=20, highlight=None):
        subpaths = sample_path(cmds, samples)

        def d(draw):
            for sp in subpaths:
                draw.polygon([self._pt(pt) for pt in sp], fill=255)
        mask = self._mask(d)
        self._composite_shape(mask, fill, outline, angle, light, shadow, highlight)

    def path_stroke(self, cmds, stroke="#1a1a2e", width=2.0, samples=20, glow=None):
        subpaths = sample_path(cmds, samples)

        def draw_pass(draw, color, w):
            wpx = int(self._s(w))
            r = wpx // 2
            for sp in subpaths:
                p = [self._pt(pt) for pt in sp]
                if len(p) > 1:
                    draw.line(p, fill=hx(color) + (255,), width=wpx, joint="curve")
                for pt in (p[0], p[-1]):
                    draw.ellipse([pt[0] - r, pt[1] - r, pt[0] + r, pt[1] + r], fill=hx(color) + (255,))
        if glow:
            glow_color, glow_width = glow
            draw_pass(ImageDraw.Draw(self.img), glow_color, glow_width)
        draw_pass(ImageDraw.Draw(self.img), stroke, width)

    def ring(self, cx, cy, r, stroke="#ffffff", width=2.0, opacity=1.0):
        self.ring_ellipse(cx, cy, r, r, stroke, width, opacity)

    def ring_ellipse(self, cx, cy, rx, ry, stroke="#ffffff", width=2.0, opacity=1.0):
        m = Image.new("L", (self.W, self.H), 0)
        dd = ImageDraw.Draw(m)
        box = [self._s(cx - rx), self._s(cy - ry), self._s(cx + rx), self._s(cy + ry)]
        dd.ellipse(box, outline=255, width=int(self._s(width)))
        c = Image.new("RGBA", (self.W, self.H), hx(stroke) + (int(255 * opacity),))
        self.img.paste(c, (0, 0), m)

    def flat_ellipse(self, cx, cy, rx, ry, fill, opacity=1.0):
        # No shading/outline - for tiny flat accent dots.
        m = Image.new("L", (self.W, self.H), 0)
        dd = ImageDraw.Draw(m)
        box = [self._s(cx - rx), self._s(cy - ry), self._s(cx + rx), self._s(cy + ry)]
        dd.ellipse(box, fill=int(255 * opacity))
        c = Image.new("RGBA", (self.W, self.H), hx(fill) + (255,))
        self.img.paste(c, (0, 0), m)

    def flat_rect(self, x, y, w, h, rx=0, fill="#ffffff", opacity=1.0):
        m = Image.new("L", (self.W, self.H), 0)
        dd = ImageDraw.Draw(m)
        box = [self._s(x), self._s(y), self._s(x + w), self._s(y + h)]
        if rx > 0:
            dd.rounded_rectangle(box, radius=self._s(rx), fill=int(255 * opacity))
        else:
            dd.rectangle(box, fill=int(255 * opacity))
        c = Image.new("RGBA", (self.W, self.H), hx(fill) + (255,))
        self.img.paste(c, (0, 0), m)

    def flat_polygon(self, points, fill, opacity=1.0):
        m = Image.new("L", (self.W, self.H), 0)
        dd = ImageDraw.Draw(m)
        dd.polygon([self._pt(p) for p in points], fill=int(255 * opacity))
        c = Image.new("RGBA", (self.W, self.H), hx(fill) + (255,))
        self.img.paste(c, (0, 0), m)

    def shadow_ellipse(self, cx, cy, rx, ry, opacity=0.28):
        m = Image.new("L", (self.W, self.H), 0)
        dd = ImageDraw.Draw(m)
        box = [self._s(cx - rx), self._s(cy - ry), self._s(cx + rx), self._s(cy + ry)]
        dd.ellipse(box, fill=int(255 * opacity))
        m = m.filter(ImageFilter.GaussianBlur(self._s(min(rx, ry)) * 0.35))
        c = Image.new("RGBA", (self.W, self.H), (5, 5, 15, 255))
        base = Image.new("RGBA", (self.W, self.H), (0, 0, 0, 0))
        base.paste(c, (0, 0), m)
        self.img = Image.alpha_composite(base, self.img)

    def glow(self, cx, cy, r, color, opacity=0.35):
        # Soft blurred halo behind everything drawn so far - call first.
        m = Image.new("L", (self.W, self.H), 0)
        dd = ImageDraw.Draw(m)
        box = [self._s(cx - r), self._s(cy - r), self._s(cx + r), self._s(cy + r)]
        dd.ellipse(box, fill=int(255 * opacity))
        m = m.filter(ImageFilter.GaussianBlur(self._s(r) * 0.25))
        c = Image.new("RGBA", (self.W, self.H), hx(color) + (255,))
        base = Image.new("RGBA", (self.W, self.H), (0, 0, 0, 0))
        base.paste(c, (0, 0), m)
        self.img = Image.alpha_composite(base, self.img)

    def export(self, path):
        out = self.img.resize((self.w, self.h), Image.LANCZOS)
        out.save(path)


def sample_path(cmds, samples=20):
    """Returns a list of subpaths (each a list of (x,y) points) - a new M
    starts a new subpath, matching SVG multi-subpath path data."""
    subpaths = []
    cur = None
    current = []
    for cmd in cmds:
        op = cmd[0]
        if op == 'M':
            if current:
                subpaths.append(current)
            cur = (cmd[1], cmd[2])
            current = [cur]
        elif op == 'L':
            cur = (cmd[1], cmd[2])
            current.append(cur)
        elif op == 'Q':
            cx, cy, x, y = cmd[1], cmd[2], cmd[3], cmd[4]
            for i in range(1, samples + 1):
                t = i / samples
                px = (1 - t) ** 2 * cur[0] + 2 * (1 - t) * t * cx + t ** 2 * x
                py = (1 - t) ** 2 * cur[1] + 2 * (1 - t) * t * cy + t ** 2 * y
                current.append((px, py))
            cur = (x, y)
        elif op == 'Z':
            if current:
                current.append(current[0])
    if current:
        subpaths.append(current)
    return subpaths
