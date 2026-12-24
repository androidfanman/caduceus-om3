"""Does a High Res Shot get the glow of a normal photo of the same scene (#229)? One synthetic scene drawn at 5184, 5760, 8160
and 10368 px wide, hr_model.py on each, compared on the normal photo's pixels: the whole glow's light over the normal
photo's, the mean difference where either glows (Y levels), and each light's own ratio. hr_model.BIG_D's GAINs were chosen with it.

    hr_match.py [SEED]"""
import pathlib, sys
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import hr_model  # noqa: E402

SIZES = ((5184, 648), (5760, 720), (8160, 1020), (10368, 1296))
RADII = (3, 4, 5, 6, 8, 12, 20)              # the lights' sigma, in a normal photo's px


def scene(W, H, lights):
    s = W / 5184
    yy, xx = (np.arange(H) + .5) / s, (np.arange(W) + .5) / s
    Y = np.full((H, W), 35.0)
    for cx, cy, r in lights:
        Y = np.maximum(Y, 300 * np.exp(-((yy - cy)[:, None] ** 2 + (xx - cx)[None, :] ** 2) / (2 * r * r)))
    b = np.full((H, W // 2, 4), 128, np.uint8)
    Y = np.clip(Y, 0, 255).astype(np.uint8)
    b[..., 0], b[..., 2] = Y[:, ::2], Y[:, 1::2]
    return b.reshape(-1)


def glow(W, H, r, lights):
    """What Y0 gains, on the normal photo's grid (every 4th px)."""
    before = scene(W, H, lights)
    after = before.copy()
    hr_model.halate(after, W, H, 2 * W, 5, r)
    d = after.reshape(H, W // 2, 4)[..., 0].astype(int) - before.reshape(H, W // 2, 4)[..., 0]
    s = W / 5184
    return d[((np.arange(0, 648, 4) + .5) * s).astype(int)][:, ((np.arange(0, 2592, 2) + .5) * s).astype(int)]


def main():
    rng = np.random.default_rng(int(sys.argv[1]) if len(sys.argv) > 1 else 5)
    lights = [(rng.uniform(100, 5000), rng.uniform(80, 560), r) for r in RADII]
    for r in (1, 2, 3):
        normal = glow(*SIZES[0], r, lights)
        for W, H in SIZES[1:]:
            g = glow(W, H, r, lights)
            each = [np.s_[max(0, int(y / 4) - 20):int(y / 4) + 20, max(0, int(x / 4) - 20):int(x / 4) + 20] for x, y, _ in lights]
            print(f'{hr_model.RADIUS_PX[r]:>3} px  {W:>5}: light {g.sum() / normal.sum():.2f}  differs by '
                  f'{abs(g - normal)[(g > 0) | (normal > 0)].mean():.1f} of {normal[normal > 0].mean():.1f}  each '
                  + ' '.join(f'{g[w].sum() / max(1, normal[w].sum()):.2f}' for w in each))


if __name__ == '__main__':
    main()
