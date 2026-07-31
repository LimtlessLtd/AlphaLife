"""Generates assets/sprites/*.png from the shapes/colors that used to live in
the hand-authored SVGs (see git history for the originals), rendered through
art_toolkit's gradient-shaded, sticker-outlined pipeline instead of flat
fills. Silhouettes and identity colors are preserved; only the rendering
technique changes. Run: python tools/gen_sprites.py
"""
import os
from art_toolkit import Canvas

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites")


# ---------------------------------------------------------------- core -----

def draw_obstacle_low(c):
    c.rect(0, 0, 70, 40, rx=6, fill="#FF3B3B", outline=2.4, highlight=(20, 10, 14, 0.3))
    c.rect(4, 4, 62, 8, rx=0, fill="#FFEA00", outline=0, light=0.18, shadow=0.12)
    c.rect(4, 28, 62, 8, rx=0, fill="#FFEA00", outline=0, light=0.18, shadow=0.12)
    for x in (4, 20, 36, 52):
        c.flat_polygon([(x, 4), (x + 8, 4), (x, 12)], fill="#FF3B3B")
        c.flat_polygon([(x, 36), (x + 8, 36), (x, 28)], fill="#FF3B3B")


def draw_obstacle_high(c):
    c.rect(0, 0, 70, 24, rx=5, fill="#339CFF", outline=2.4, highlight=(20, 8, 10, 0.3))
    c.rect(0, 0, 70, 6, rx=0, fill="#B6E8FF", outline=0, light=0.15, shadow=0.1)
    for x in (8, 30, 52):
        c.rect(x, 8, 10, 4, rx=1, fill="#0a3a5c", outline=0, light=0.15, shadow=0.15)


def draw_pickup_aura(c):
    c.circle(16, 16, 15, fill="#FFEA00", outline=2.2, highlight=(10, 9, 6, 0.65))
    c.ring(16, 16, 10.5, stroke="#FFF7B0", width=2.0, opacity=0.9)
    star = [('M', 16, 8), ('L', 18, 14), ('L', 24, 14), ('L', 19, 18), ('L', 21, 24),
            ('L', 16, 20), ('L', 11, 24), ('L', 13, 18), ('L', 8, 14), ('L', 14, 14), ('Z',)]
    c.path_fill(star, fill="#FFF7B0", outline=0)


def draw_runner(c):
    c.shadow_ellipse(32, 96, 22, 6, opacity=0.3)
    c.rect(18, 76, 12, 22, rx=4, fill="#332538", outline=2.0)
    c.rect(34, 76, 12, 22, rx=4, fill="#332538", outline=2.0)
    c.rect(1, 44, 12, 28, rx=6, fill="#FF6FE8", outline=2.2)
    c.rect(51, 44, 12, 28, rx=6, fill="#FF6FE8", outline=2.2)
    c.rect(9, 40, 46, 40, rx=13, fill="#FF6FE8", outline=2.4, highlight=(20, 48, 10, 0.35))
    c.rect(9, 40, 46, 9, rx=5, fill="#FFB0F5", outline=0)
    c.circle(32, 23, 18, fill="#FFD9A0", outline=2.4, highlight=(24, 15, 8, 0.5))
    c.polygon([(15, 10), (21, 2), (25, 11)], fill="#241a2e", outline=0)
    c.polygon([(25, 7), (32, 0), (39, 7)], fill="#241a2e", outline=0)
    c.polygon([(39, 11), (43, 2), (49, 10)], fill="#241a2e", outline=0)
    c.rect(13, 20, 38, 10, rx=5, fill="#FFD60A", outline=1.6)
    c.rect(30, 22, 4, 6, fill="#12121a", outline=0)
    c.path_stroke([('M', 24, 35), ('Q', 32, 40, 40, 34)], stroke="#8a5a2a", width=2.5)


# ------------------------------------------------------------ generators --

def draw_gen_fanum_tax(c):
    c.circle(20, 18, 15, fill="#FFC182", outline=2.2)
    c.rect(4, 30, 32, 8, rx=2, fill="#3D1B6E", outline=2.0)
    c.rect(16, 28, 8, 7, fill="#FFD60A", outline=1.4)
    c.flat_ellipse(14, 16, 2.4, 2.4, fill="#111111")
    c.flat_ellipse(26, 16, 2.4, 2.4, fill="#111111")
    c.rect(14, 23, 12, 3.4, rx=1.7, fill="#1a1a1a", outline=0)
    c.flat_ellipse(20, 24.7, 2, 2, fill="#FFD60A")


def draw_gen_gyat_golem(c):
    c.polygon([(20, 3), (35, 12), (32, 32), (8, 32), (5, 12)], fill="#B84FFF", outline=2.4, highlight=(15, 12, 8, 0.4))
    c.circle(14, 18, 3.2, fill="#2DE8D0", outline=1.2, highlight=(13, 17, 1.2, 0.7))
    c.circle(26, 18, 3.2, fill="#2DE8D0", outline=1.2, highlight=(25, 17, 1.2, 0.7))
    c.flat_ellipse(14, 18, 1.4, 1.4, fill="#ffffff")
    c.flat_ellipse(26, 18, 1.4, 1.4, fill="#ffffff")
    c.rect(12, 25, 16, 4, rx=2, fill="#FFD60A", outline=1.4)


def draw_gen_mewing_monk(c):
    c.ring_ellipse(20, 7, 10, 3, stroke="#FFD60A", width=2.4, opacity=0.95)
    c.polygon([(20, 8), (32, 16), (27, 34), (13, 34), (8, 16)], fill="#339CFF", outline=2.2, highlight=(18, 14, 8, 0.35))
    c.path_stroke([('M', 11, 19), ('Q', 14, 17, 17, 19)], stroke="#0a1a2e", width=1.8)
    c.path_stroke([('M', 23, 19), ('Q', 26, 17, 29, 19)], stroke="#0a1a2e", width=1.8)
    c.path_stroke([('M', 15, 26), ('Q', 20, 29, 25, 26)], stroke="#0a1a2e", width=1.8)


def draw_gen_npc_farmer(c):
    c.circle(20, 20, 17, fill="#4ADE80", outline=2.2, highlight=(12, 12, 7, 0.4))
    c.rect(16, 3, 8, 11, rx=2, fill="#FFB020", outline=2.0)
    c.circle(14, 19, 3, fill="#ffffff", outline=1.0, highlight=False)
    c.flat_ellipse(14, 19, 1.5, 1.5, fill="#111111")
    c.circle(26, 19, 3, fill="#ffffff", outline=1.0, highlight=False)
    c.flat_ellipse(26, 19, 1.5, 1.5, fill="#111111")
    c.path_stroke([('M', 13, 27), ('Q', 20, 33, 27, 27)], stroke="#111111", width=2.4)


def draw_gen_ohio_rizzler(c):
    c.circle(20, 20, 17, fill="#C026FF", outline=2.2, highlight=(12, 12, 7, 0.4))
    c.circle(13, 17, 2.6, fill="#ffffff", outline=0.8, highlight=False)
    c.flat_ellipse(13, 17, 1.2, 1.2, fill="#111111")
    c.circle(27, 19, 3.4, fill="#ffffff", outline=0.8, highlight=False)
    c.flat_ellipse(27, 19, 1.5, 1.5, fill="#111111")
    c.path_stroke([('M', 11, 27), ('Q', 20, 33, 30, 24)], stroke="#ffffff", width=2.6)


def draw_gen_sigma_goblin(c):
    c.polygon([(2, 16), (17, 9), (15, 22)], fill="#16E065", outline=1.5)
    c.polygon([(38, 16), (23, 9), (25, 22)], fill="#16E065", outline=1.5)
    c.circle(20, 22, 16, fill="#16E065", outline=2.2, highlight=(12, 15, 7, 0.4))
    c.rect_rot(15, 15, 10, 3, angle_rot=-10, rx=1.5, fill="#FF3B3B", outline=1.2)
    c.circle(14, 19, 2.6, fill="#ffffff", outline=0.8, highlight=False)
    c.flat_ellipse(14, 19, 1.2, 1.2, fill="#111111")
    c.circle(26, 19, 2.6, fill="#ffffff", outline=0.8, highlight=False)
    c.flat_ellipse(26, 19, 1.2, 1.2, fill="#111111")
    c.polygon([(12, 27), (20, 24), (28, 27), (24, 31), (16, 31)], fill="#ffffff", outline=0.8, highlight=False)


def draw_gen_skibidi_uncle(c):
    c.circle(20, 20, 17, fill="#FFC182", outline=2.2, highlight=(12, 12, 7, 0.4))
    c.path_fill([('M', 8, 14), ('Q', 20, -1, 32, 14), ('L', 32, 16), ('Q', 20, 5, 8, 16), ('Z',)],
                fill="#FFE066", outline=1.5, highlight=False)
    c.rect(12, 17, 6, 2.6, rx=1.3, fill="#3a2a1a", outline=0)
    c.rect(22, 17, 6, 2.6, rx=1.3, fill="#3a2a1a", outline=0)
    c.rect(12, 27, 16, 4.5, rx=2.2, fill="#FF9500", outline=1.2)


# ------------------------------------------------------ shop rework defs --

def draw_def_npc_goy(c):
    c.circle(20, 22, 16, fill="#2AD8FF", outline=2.2, highlight=(13, 15, 7, 0.4))
    c.rect(13, 3, 14, 9, rx=3, fill="#0a3a5c", outline=1.6)
    c.circle(14, 21, 3, fill="#ffffff", outline=0.8, highlight=False)
    c.flat_ellipse(14, 21, 1.4, 1.4, fill="#111111")
    c.circle(26, 21, 3, fill="#ffffff", outline=0.8, highlight=False)
    c.flat_ellipse(26, 21, 1.4, 1.4, fill="#111111")
    c.rect(15, 28, 10, 4, rx=1.5, fill="#0a3a5c", outline=1.2)
    c.ring(20, 22, 15, stroke="#eafcff", width=1.4, opacity=0.5)


def draw_def_npc_bodyguard(c):
    c.polygon([(20, 3), (34, 10), (34, 24), (20, 37), (6, 24), (6, 10)],
               fill="#B84FFF", outline=2.4, highlight=(15, 12, 9, 0.35))
    c.circle(20, 17, 9, fill="#FFD9A0", outline=1.8, highlight=(17, 14, 4, 0.4))
    c.flat_ellipse(16, 17, 1.3, 1.3, fill="#111111")
    c.flat_ellipse(24, 17, 1.3, 1.3, fill="#111111")
    c.rect(12, 26, 16, 7, rx=2, fill="#3D1B6E", outline=1.6)
    c.flat_rect(15, 21, 10, 2.4, fill="#241a2e")


def draw_pu_aura_magnet(c):
    c.rect(6, 4, 28, 14, rx=7, fill="#C7CBD1", outline=2.2, highlight=(20, 8, 8, 0.3))
    c.rect(8, 14, 9, 20, rx=3, fill="#FF3B5C", outline=2.0, highlight=(12, 18, 4, 0.3))
    c.rect(23, 14, 9, 20, rx=3, fill="#339CFF", outline=2.0, highlight=(27, 18, 4, 0.3))
    c.flat_rect(8, 30, 9, 4, fill="#ffffff")
    c.flat_rect(23, 30, 9, 4, fill="#ffffff")


def draw_pu_overclock(c):
    c.circle(20, 20, 17, fill="#FF7A1A", outline=2.4, highlight=(13, 13, 8, 0.4))
    c.path_fill([('M', 22, 4), ('L', 10, 22), ('L', 18, 22), ('L', 15, 36),
                 ('L', 30, 16), ('L', 21, 16), ('Z',)], fill="#FFE066", outline=1.4)


def draw_pu_golden_touch(c):
    c.circle(20, 20, 17, fill="#FFD60A", outline=2.4, highlight=(13, 13, 8, 0.45))
    star = [('M', 20, 7), ('L', 23, 16), ('L', 33, 16), ('L', 25, 22), ('L', 28, 32),
            ('L', 20, 26), ('L', 12, 32), ('L', 15, 22), ('L', 7, 16), ('L', 17, 16), ('Z',)]
    c.path_fill(star, fill="#FFF7B0", outline=1.2)
    c.flat_ellipse(9, 10, 1.6, 1.6, fill="#ffffff")
    c.flat_ellipse(31, 12, 1.3, 1.3, fill="#ffffff")


def draw_pu_combo_shield(c):
    c.polygon([(20, 3), (34, 9), (34, 20), (20, 37), (6, 20), (6, 9)],
               fill="#2AD8FF", outline=2.4, highlight=(15, 10, 9, 0.35))
    c.polygon([(20, 9), (28, 13), (28, 20), (20, 31), (12, 20), (12, 13)],
               fill="#0a3a5c", outline=1.4)
    c.flat_rect(18, 15, 4, 10, fill="#ffffff")
    c.flat_rect(15, 18, 10, 4, fill="#ffffff")


# ------------------------------------------------------------- level 1 ----

def draw_lvl1_toilet(c):
    c.rect(18, 0, 34, 14, rx=3, fill="#F0FFFC", outline=2.2, highlight=(28, 2, 8, 0.3))
    c.rect(18, 4, 34, 4, rx=0, fill="#7FF5E0", outline=0, light=0.1, shadow=0.1)
    c.ellipse(35, 26, 27, 13, fill="#F0FFFC", outline=2.2, highlight=(24, 18, 10, 0.3))
    c.ellipse(35, 26, 17, 8, fill="#00D9C0", outline=0, highlight=False)
    c.rect(6, 30, 58, 8, rx=3, fill="#BFF7EF", outline=1.6)


def draw_lvl1_pipe_valve(c):
    c.rect(0, 6, 70, 12, rx=3, fill="#22C55E", outline=2.2, highlight=(20, 9, 8, 0.3))
    c.rect(0, 6, 70, 4, rx=0, fill="#7CFF7A", outline=0, light=0.12, shadow=0.1)
    c.circle(35, 12, 11, fill="#FF9500", outline=2.2, highlight=(30, 9, 4, 0.4))
    c.circle(35, 12, 6, fill="#FF3B3B", outline=1.4, highlight=(32, 10, 2, 0.4))
    c.flat_rect(33, 1, 4, 6, fill="#FF9500")
    c.flat_rect(33, 17, 4, 6, fill="#FF9500")
    c.flat_rect(22, 10, 4, 4, fill="#FF9500")
    c.flat_rect(44, 10, 4, 4, fill="#FF9500")


# ------------------------------------------------------------- level 2 ----

def draw_lvl2_raccoon(c):
    c.ellipse(30, 26, 24, 13, fill="#8B7FD6", outline=2.2, highlight=(20, 18, 10, 0.35))
    c.path_fill([('M', 50, 20), ('Q', 66, 14, 64, 30), ('Q', 56, 30, 50, 24), ('Z',)],
                fill="#5C4FB8", outline=2.0)
    c.flat_rect(50, 20, 14, 4, fill="#FFEA00")
    c.flat_rect(56, 26, 8, 4, fill="#FFEA00")
    c.circle(14, 18, 9, fill="#8B7FD6", outline=2.2, highlight=(10, 15, 4, 0.4))
    c.circle(10, 12, 4, fill="#5C4FB8", outline=1.2, highlight=False)
    c.circle(20, 12, 4, fill="#5C4FB8", outline=1.2, highlight=False)
    c.ellipse(14, 19, 7, 4, fill="#ffffff", outline=0, highlight=False)
    c.flat_rect(7, 16, 14, 4, fill="#2D2A5C")
    c.flat_ellipse(10, 17, 1.6, 1.6, fill="#ffffff")
    c.flat_ellipse(18, 17, 1.6, 1.6, fill="#ffffff")


def draw_lvl2_gnome(c):
    c.polygon([(35, 0), (50, 20), (20, 20)], fill="#FF3B3B", outline=2.2, highlight=(30, 8, 6, 0.3))
    c.flat_rect(18, 18, 34, 4, fill="#ffffff")
    c.circle(35, 17, 7, fill="#FFD9A0", outline=1.8, highlight=(32, 14, 3, 0.4))
    c.path_fill([('M', 28, 17), ('Q', 35, 26, 42, 17), ('Z',)], fill="#ffffff", outline=1.2, highlight=False)
    c.flat_rect(22, 20, 26, 4, fill="#22C55E")
    c.flat_ellipse(31, 16, 1.4, 1.4, fill="#222222")
    c.flat_ellipse(39, 16, 1.4, 1.4, fill="#222222")


# ------------------------------------------------------------- level 3 ----

def draw_lvl3_ratio_bot(c):
    c.rect(16, 6, 38, 28, rx=6, fill="#339CFF", outline=2.4, highlight=(26, 14, 10, 0.35))
    c.rect(16, 6, 38, 10, rx=0, fill="#7FD4FF", outline=0, light=0.15, shadow=0.1)
    c.circle(28, 20, 4, fill="#FF3B3B", outline=1.2, highlight=(26, 18, 1.5, 0.5))
    c.circle(42, 20, 4, fill="#FF3B3B", outline=1.2, highlight=(40, 18, 1.5, 0.5))
    c.flat_rect(24, 28, 22, 4, fill="#0a3a5c")
    c.rect(4, 18, 10, 14, rx=4, fill="#7FD4FF", outline=2.0)
    c.rect(8, 30, 8, 8, fill="#339CFF", outline=2.0)


def draw_lvl3_spam_column(c):
    c.rect(10, 0, 50, 8, rx=3, fill="#00D9C0", outline=1.6, highlight=(20, 2, 6, 0.3))
    c.rect(6, 9, 58, 8, rx=3, fill="#00B8A3", outline=1.6, highlight=(16, 11, 6, 0.3))
    c.rect(14, 18, 42, 6, rx=3, fill="#FF3B3B", outline=1.6, highlight=(24, 19, 5, 0.3))


# ------------------------------------------------------------- level 4 ----

def draw_lvl4_rubble_low(c):
    c.polygon([(10, 34), (20, 14), (34, 20), (30, 34)], fill="#FF9500", outline=2.2, highlight=(18, 20, 6, 0.3))
    c.polygon([(34, 34), (40, 18), (54, 16), (60, 34)], fill="#FFB020", outline=2.2, highlight=(44, 22, 6, 0.3))
    c.flat_ellipse(22, 24, 2.4, 2.4, fill="#FFEA00")
    c.flat_ellipse(46, 22, 2.4, 2.4, fill="#FFEA00")


def draw_lvl4_rubble_high(c):
    c.polygon([(8, 20), (16, 4), (30, 8), (26, 20)], fill="#FFB020", outline=2.0, highlight=(16, 10, 4, 0.3))
    c.polygon([(30, 20), (38, 2), (52, 6), (48, 20)], fill="#FF9500", outline=2.0, highlight=(40, 8, 4, 0.3))
    c.polygon([(50, 20), (56, 8), (66, 10), (62, 20)], fill="#FFB020", outline=2.0, highlight=(56, 12, 3, 0.3))
    c.flat_ellipse(20, 14, 1.8, 1.8, fill="#FFEA00")
    c.flat_ellipse(42, 12, 1.8, 1.8, fill="#FFEA00")


# ------------------------------------------------------------- level 5 ----

def draw_lvl5_drone_low(c):
    c.ellipse(35, 24, 26, 12, fill="#3D2B6E", outline=2.4, highlight=(24, 16, 10, 0.3))
    c.rect(14, 16, 42, 8, rx=4, fill="#7B5CFF", outline=1.8, highlight=(24, 18, 8, 0.3))
    c.flat_ellipse(24, 20, 3.4, 3.4, fill="#FFEA00")
    c.flat_ellipse(46, 20, 3.4, 3.4, fill="#FFEA00")
    c.rect(30, 6, 10, 12, rx=2, fill="#FF3B3B", outline=1.6, highlight=(28, 8, 3, 0.4))


def draw_lvl5_drone_high(c):
    c.rect(4, 6, 62, 12, rx=5, fill="#3D2B6E", outline=2.2, highlight=(20, 10, 10, 0.3))
    c.rect(4, 6, 62, 4, rx=0, fill="#7B5CFF", outline=0, light=0.15, shadow=0.1)
    c.flat_ellipse(20, 12, 3.4, 3.4, fill="#FFEA00")
    c.flat_ellipse(35, 12, 3.4, 3.4, fill="#FFEA00")
    c.flat_ellipse(50, 12, 3.4, 3.4, fill="#FFEA00")


# ------------------------------------------------------------- level 6 ----

def draw_lvl6_thief_high(c):
    c.rect(8, 4, 54, 16, rx=6, fill="#22C55E", outline=2.2, highlight=(20, 8, 8, 0.3))
    c.rect(8, 4, 54, 5, rx=0, fill="#7CFF7A", outline=0, light=0.12, shadow=0.1)
    c.flat_polygon([(16, 10), (22, 4), (28, 10)], fill="#0F5C2E")
    c.flat_polygon([(42, 10), (48, 4), (54, 10)], fill="#0F5C2E")
    c.circle(35, 14, 3.4, fill="#FFD60A", outline=1.0, highlight=(34, 13, 1.2, 0.5))


def draw_lvl6_thief_low(c):
    c.path_fill([('M', 20, 38), ('L', 24, 14), ('Q', 35, 4, 46, 14), ('L', 50, 38), ('Z',)],
                fill="#8B2FD6", outline=2.2, highlight=(28, 16, 8, 0.3))
    c.circle(35, 12, 8, fill="#FFC182", outline=0, highlight=(32, 9, 3, 0.4))
    c.path_fill([('M', 25, 10), ('Q', 35, -2, 45, 10), ('Q', 40, 6, 35, 6), ('Q', 30, 6, 25, 10), ('Z',)],
                fill="#3D1B6E", outline=1.4, highlight=False)
    c.ellipse(35, 30, 14, 8, fill="#B24FFF", outline=0, highlight=(30, 27, 4, 0.3))
    c.circle(46, 30, 6, fill="#FFD60A", outline=1.4, highlight=(44, 28, 2, 0.5))


# ------------------------------------------------------------- level 7 ----

def draw_lvl7_monk_high(c):
    c.rect(10, 4, 50, 16, rx=6, fill="#339CFF", outline=2.2, highlight=(22, 8, 8, 0.3))
    c.rect(10, 4, 50, 5, rx=0, fill="#B6E8FF", outline=0, light=0.12, shadow=0.1)
    c.flat_ellipse(24, 12, 3.4, 3.4, fill="#0a3a5c")
    c.flat_ellipse(46, 12, 3.4, 3.4, fill="#0a3a5c")
    c.path_stroke([('M', 30, 15), ('Q', 35, 18, 40, 15)], stroke="#0a3a5c", width=1.8)


def draw_lvl7_monk_low(c):
    c.ellipse(35, 34, 26, 6, fill="#339CFF", outline=2.0, highlight=False)
    c.path_fill([('M', 17, 34), ('Q', 17, 12, 35, 10), ('Q', 53, 12, 53, 34), ('Z',)],
                fill="#7FD4FF", outline=2.2, highlight=(26, 18, 8, 0.3))
    c.circle(35, 12, 7, fill="#FFD9A0", outline=2.2, highlight=(32, 9, 3, 0.4))
    c.path_stroke([('M', 25, 22), ('Q', 35, 26, 45, 22)], stroke="#0a3a5c", width=2.2)
    c.ring_ellipse(35, 6, 9, 2.4, stroke="#FFD60A", width=2.0, opacity=0.95)


# ------------------------------------------------------------- level 8 ----

def draw_lvl8_farmer_high(c):
    c.rect(8, 2, 54, 18, rx=8, fill="#4ADE80", outline=2.2, highlight=(20, 6, 8, 0.3))
    c.rect(28, 0, 14, 8, rx=2, fill="#FFB020", outline=1.6, highlight=(30, 1, 3, 0.4))
    c.flat_ellipse(24, 12, 2.8, 2.8, fill="#111111")
    c.flat_ellipse(46, 12, 2.8, 2.8, fill="#111111")
    c.flat_rect(22, 16, 26, 3, rx=1.5, fill="#111111")


def draw_lvl8_farmer_low(c):
    c.ellipse(35, 26, 24, 12, fill="#4ADE80", outline=2.2, highlight=(24, 18, 8, 0.3))
    c.rect(29, 4, 12, 16, rx=2, fill="#FFB020", outline=1.6, highlight=(27, 6, 3, 0.4))
    c.flat_ellipse(26, 24, 3.4, 3.4, fill="#111111")
    c.flat_ellipse(44, 24, 3.4, 3.4, fill="#111111")
    c.flat_rect(23, 32, 24, 4, rx=2, fill="#111111")


# ------------------------------------------------------------- level 9 ----

def draw_lvl9_dancer_high(c):
    c.circle(35, 5, 4.6, fill="#2AF5FF", outline=2.0, highlight=(33, 3.5, 1.6, 0.5))
    body = [('M', 35, 10), ('L', 35, 16), ('M', 20, 6), ('L', 35, 10), ('L', 50, 6),
            ('M', 35, 16), ('L', 24, 22), ('M', 35, 16), ('L', 46, 22)]
    c.path_stroke(body, stroke="#2AF5FF", width=2.5, glow=("#7FE9FF", 5))


def draw_lvl9_dancer_low(c):
    c.circle(35, 8, 7, fill="#FF2A9E", outline=2.2, highlight=(32, 6, 2.5, 0.5))
    body = [('M', 35, 15), ('L', 35, 26), ('M', 35, 26), ('L', 22, 34), ('M', 35, 26), ('L', 48, 34),
            ('M', 35, 18), ('L', 18, 12), ('M', 35, 18), ('L', 52, 12)]
    c.path_stroke(body, stroke="#FF2A9E", width=3, glow=("#FF6FD8", 6))


# ------------------------------------------------------------ level 10 ----

def draw_lvl10_glitch_high(c):
    c.rect(4, 2, 58, 18, rx=3, fill="#2D1B4E", outline=2.2, highlight=(16, 6, 8, 0.25))
    c.flat_rect(0, 4, 30, 6, fill="#FF2A6D")
    c.flat_rect(30, 10, 36, 6, fill="#2AF5FF")
    c.flat_rect(8, 15, 26, 4, fill="#39FF6A")
    c.flat_rect(44, 4, 6, 4, fill="#ffffff")


def draw_lvl10_glitch_low(c):
    c.rect(14, 4, 40, 30, rx=3, fill="#2D1B4E", outline=2.2, highlight=(24, 10, 10, 0.25))
    c.flat_rect(10, 6, 40, 8, fill="#FF2A6D")
    c.flat_rect(18, 16, 40, 8, fill="#2AF5FF")
    c.flat_rect(12, 26, 36, 6, fill="#39FF6A")
    c.flat_rect(24, 10, 6, 4, fill="#ffffff")
    c.flat_rect(40, 20, 8, 3, fill="#ffffff")


# ------------------------------------------------------------ level 11 ----

def draw_lvl11_drone_high(c):
    c.polygon([(8, 12), (30, 2), (62, 4), (62, 20), (30, 22)], fill="#C026D3", outline=2.2, highlight=(20, 8, 10, 0.3))
    c.flat_polygon([(30, 6), (56, 7), (56, 17), (30, 18)], fill="#F7A8FF")
    c.flat_rect(0, 10, 10, 4, fill="#C026D3")


def draw_lvl11_drone_low(c):
    c.polygon([(35, 4), (54, 24), (35, 36), (16, 24)], fill="#FF5A1F", outline=2.4, highlight=(30, 14, 8, 0.3))
    c.flat_polygon([(35, 10), (46, 24), (35, 30), (24, 24)], fill="#FFD166")
    c.flat_rect(0, 21, 16, 4, fill="#FF5A1F")
    c.flat_rect(54, 21, 16, 4, fill="#FF5A1F")


# ------------------------------------------------------------ level 12 ----

def draw_lvl12_minion_high(c):
    c.rect(6, 2, 58, 18, rx=3, fill="#0F3D22", outline=2.2, highlight=(18, 6, 8, 0.25))
    c.flat_rect(10, 6, 8, 3, fill="#1FEF8A")
    c.flat_rect(26, 10, 8, 3, fill="#1FEF8A")
    c.flat_rect(42, 6, 8, 3, fill="#1FEF8A")
    c.flat_rect(54, 12, 6, 3, fill="#1FEF8A")


def draw_lvl12_minion_low(c):
    c.rect(18, 6, 34, 26, rx=3, fill="#0F3D22", outline=2.2, highlight=(28, 12, 8, 0.25))
    c.flat_rect(22, 10, 6, 4, fill="#1FEF8A")
    c.flat_rect(34, 10, 6, 4, fill="#1FEF8A")
    c.flat_rect(42, 16, 6, 4, fill="#1FEF8A")
    c.flat_rect(24, 22, 18, 4, fill="#1FEF8A")
    c.flat_rect(16, 4, 38, 2.6, fill="#1FEF8A")


def draw_lvl12_algorithm(c):
    c.glow(60, 60, 58, "#1FEF8A", 0.25)
    c.circle(60, 60, 56, fill="#0F3D22", outline=4.0, highlight=(40, 40, 20, 0.25))
    c.ring(60, 60, 44, stroke="#39FF6A", width=2.0, opacity=0.7)
    c.ring(60, 60, 30, stroke="#39FF6A", width=2.0, opacity=0.6)
    c.circle(60, 60, 18, fill="#0F3D22", outline=2.0, highlight=(52, 52, 7, 0.3))
    c.circle(60, 60, 10, fill="#1FEF8A", outline=0, highlight=(57, 57, 4, 0.5))
    c.flat_ellipse(60, 60, 4, 4, fill="#ffffff")
    c.flat_rect(10, 58, 14, 4, fill="#1FEF8A")
    c.flat_rect(96, 58, 14, 4, fill="#1FEF8A")
    c.flat_rect(58, 10, 4, 14, fill="#1FEF8A")
    c.flat_rect(58, 96, 4, 14, fill="#1FEF8A")
    c.flat_rect(24, 24, 8, 3, fill="#FF2A9E")
    c.flat_rect(88, 30, 8, 3, fill="#FF2A9E")
    c.flat_rect(20, 88, 8, 3, fill="#2AF5FF")
    c.flat_rect(90, 86, 8, 3, fill="#2AF5FF")


# ------------------------------------------------------------ registry ----

SPRITES = [
    ("obstacle_low", 70, 40, draw_obstacle_low),
    ("obstacle_high", 70, 24, draw_obstacle_high),
    ("pickup_aura", 32, 32, draw_pickup_aura),
    ("runner", 64, 100, draw_runner),
    ("gen_fanum_tax", 40, 40, draw_gen_fanum_tax),
    ("gen_gyat_golem", 40, 40, draw_gen_gyat_golem),
    ("gen_mewing_monk", 40, 40, draw_gen_mewing_monk),
    ("gen_npc_farmer", 40, 40, draw_gen_npc_farmer),
    ("gen_ohio_rizzler", 40, 40, draw_gen_ohio_rizzler),
    ("gen_sigma_goblin", 40, 40, draw_gen_sigma_goblin),
    ("gen_skibidi_uncle", 40, 40, draw_gen_skibidi_uncle),
    ("def_npc_goy", 40, 40, draw_def_npc_goy),
    ("def_npc_bodyguard", 40, 40, draw_def_npc_bodyguard),
    ("pu_aura_magnet", 40, 40, draw_pu_aura_magnet),
    ("pu_overclock", 40, 40, draw_pu_overclock),
    ("pu_golden_touch", 40, 40, draw_pu_golden_touch),
    ("pu_combo_shield", 40, 40, draw_pu_combo_shield),
    ("lvl1_toilet", 70, 40, draw_lvl1_toilet),
    ("lvl1_pipe_valve", 70, 24, draw_lvl1_pipe_valve),
    ("lvl2_raccoon", 70, 40, draw_lvl2_raccoon),
    ("lvl2_gnome", 70, 24, draw_lvl2_gnome),
    ("lvl3_ratio_bot", 70, 40, draw_lvl3_ratio_bot),
    ("lvl3_spam_column", 70, 24, draw_lvl3_spam_column),
    ("lvl4_rubble_low", 70, 40, draw_lvl4_rubble_low),
    ("lvl4_rubble_high", 70, 24, draw_lvl4_rubble_high),
    ("lvl5_drone_low", 70, 40, draw_lvl5_drone_low),
    ("lvl5_drone_high", 70, 24, draw_lvl5_drone_high),
    ("lvl6_thief_high", 70, 24, draw_lvl6_thief_high),
    ("lvl6_thief_low", 70, 40, draw_lvl6_thief_low),
    ("lvl7_monk_high", 70, 24, draw_lvl7_monk_high),
    ("lvl7_monk_low", 70, 40, draw_lvl7_monk_low),
    ("lvl8_farmer_high", 70, 24, draw_lvl8_farmer_high),
    ("lvl8_farmer_low", 70, 40, draw_lvl8_farmer_low),
    ("lvl9_dancer_high", 70, 24, draw_lvl9_dancer_high),
    ("lvl9_dancer_low", 70, 40, draw_lvl9_dancer_low),
    ("lvl10_glitch_high", 70, 24, draw_lvl10_glitch_high),
    ("lvl10_glitch_low", 70, 40, draw_lvl10_glitch_low),
    ("lvl11_drone_high", 70, 24, draw_lvl11_drone_high),
    ("lvl11_drone_low", 70, 40, draw_lvl11_drone_low),
    ("lvl12_minion_high", 70, 24, draw_lvl12_minion_high),
    ("lvl12_minion_low", 70, 40, draw_lvl12_minion_low),
    ("lvl12_algorithm", 120, 120, draw_lvl12_algorithm),
]


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, w, h, draw_fn in SPRITES:
        c = Canvas(w, h)
        draw_fn(c)
        c.export(os.path.join(OUT, f"{name}.png"))
        print(f"rendered {name}.png ({w}x{h})")
    print(f"done - {len(SPRITES)} sprites")


if __name__ == "__main__":
    main()
