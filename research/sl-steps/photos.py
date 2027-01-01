"""Shared by the tools that compare JPEGs: even blocks of a photo."""
import numpy as np
from PIL import Image, ImageOps
from scipy.ndimage import maximum_filter, minimum_filter

BLOCK = 8                     # pixels a side: hides grain, sharpening and shifts of a pixel
NEIGHBOURS = 5


def blocks(path, size=BLOCK):
    """The photo the right way up as the mean RGB (0..255) of each size x size block."""
    a = np.asarray(ImageOps.exif_transpose(Image.open(path)).convert('RGB')).astype(np.float32)
    h, w = (x // size * size for x in a.shape[:2])
    return a[:h, :w].reshape(h // size, size, w // size, size, 3).mean((1, 3))


def even(a, limit):
    """Blocks whose neighbours differ by less than limit levels: edges and small shifts do not count there."""
    return np.max([maximum_filter(a[..., c], NEIGHBOURS) - minimum_filter(a[..., c], NEIGHBOURS) for c in range(3)], 0) < limit
