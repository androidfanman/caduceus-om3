"""The color math the Python tools share: sRGB and light, the JPEG's Y / Cb / Cr, CIE Lab and CIEDE2000.

Values are 0..1, colors along the last axis. It needs only numpy, as the firmware build uses it too (color_mix.py). Its
twin in LookLab is webapp/src/lab.ts."""
import numpy as np

TO_XYZ = np.array([[.4124, .3576, .1805], [.2126, .7152, .0722], [.0193, .1192, .9505]])
WHITE = np.array([.9505, 1, 1.089])


def decode(c):
    """sRGB -> light."""
    c = np.asarray(c, float)
    return np.where(c <= .04045, c / 12.92, ((np.maximum(c, 0) + .055) / 1.055) ** 2.4)


def encode(x):
    """Light -> sRGB."""
    return np.where(x <= .0031308, 12.92 * x, 1.055 * np.maximum(x, 1e-9) ** (1 / 2.4) - .055)


def ycc(c):
    """R, G, B -> the JPEG's Y, Cb, Cr, as three arrays. The JPEG standard's four digits: the measured numbers were made with them."""
    r, g, b = np.moveaxis(np.asarray(c, float), -1, 0)
    return .299 * r + .587 * g + .114 * b, -.1687 * r - .3313 * g + .5 * b, .5 * r - .4187 * g - .0813 * b


def rgb_of(y, cb, cr):
    """Y, Cb, Cr -> R, G, B."""
    return np.stack(np.broadcast_arrays(y + 1.402 * cr, y - .344136 * cb - .714136 * cr, y + 1.772 * cb), -1)


def angle(c):
    """Hue as the angle in the JPEG's Cb / Cr plane, degrees."""
    _, cb, cr = ycc(c)
    return np.degrees(np.arctan2(cr, cb)) % 360


def chroma(c):
    _, cb, cr = ycc(c)
    return np.hypot(cb, cr)


def lstar(c):
    """CIE L*."""
    y = decode(c) @ TO_XYZ[1]
    return np.where(y > .008856, 116 * np.cbrt(y) - 16, 903.3 * y)


def lab(c):
    """CIE Lab (D65) of sRGB values, n x 3."""
    light = decode(c) @ TO_XYZ.T / WHITE
    f = np.where(light > .008856, np.cbrt(np.maximum(light, 1e-9)), 7.787 * light + 16 / 116)
    return np.stack([116 * f[:, 1] - 16, 500 * (f[:, 0] - f[:, 1]), 200 * (f[:, 1] - f[:, 2])], 1)


def de2000(x, y):
    """CIEDE2000 between sRGB values, n x 3. About 1 is the smallest difference an eye sees."""
    (l1, a1, b1), (l2, a2, b2) = lab(x).T, lab(y).T
    rad, far = np.radians, 25.0 ** 7
    mean = (np.hypot(a1, b1) + np.hypot(a2, b2)) / 2
    g = 1 + (1 - np.sqrt(mean ** 7 / (mean ** 7 + far))) / 2
    a1, a2 = a1 * g, a2 * g
    c1, c2 = np.hypot(a1, b1), np.hypot(a2, b2)
    h1, h2 = np.degrees(np.arctan2(b1, a1)) % 360, np.degrees(np.arctan2(b2, a2)) % 360
    turn = np.where(c1 * c2 == 0, 0, (h2 - h1 + 180) % 360 - 180)
    dh = 2 * np.sqrt(c1 * c2) * np.sin(rad(turn / 2))
    l, c, h = (l1 + l2) / 2, (c1 + c2) / 2, np.where(c1 * c2 == 0, h1 + h2, (h1 + turn / 2) % 360)
    t = 1 - .17 * np.cos(rad(h - 30)) + .24 * np.cos(rad(2 * h)) + .32 * np.cos(rad(3 * h + 6)) - .2 * np.cos(rad(4 * h - 63))
    sl, sc, sh = 1 + .015 * (l - 50) ** 2 / np.sqrt(20 + (l - 50) ** 2), 1 + .045 * c, 1 + .015 * c * t
    rt = -2 * np.sqrt(c ** 7 / (c ** 7 + far)) * np.sin(rad(60 * np.exp(-((h - 275) / 25) ** 2)))
    return np.sqrt(((l2 - l1) / sl) ** 2 + ((c2 - c1) / sc) ** 2 + (dh / sh) ** 2 + rt * (c2 - c1) / sc * dh / sh)
