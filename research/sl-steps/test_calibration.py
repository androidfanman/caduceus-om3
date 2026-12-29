#!/usr/bin/env python3
"""calibration.py finds the strengths and the tone curve behind made-up exports. usage: test_calibration.py"""
import contextlib, io, re, shutil, tempfile, unittest
from pathlib import Path
import numpy as np
import tifffile
import calib_target, calibration as cal

HUE, SAT = .3, .45
TRUE = np.r_[HUE, SAT, np.linspace(-.8, .8, cal.POINTS)]       # a bent tone curve


def decode(x):
    return np.where(x <= .04045, x / 12.92, ((np.maximum(x, 0) + .055) / 1.055) ** 2.4)


class Calibration(unittest.TestCase):
    def test_from_tiff_to_strengths(self):
        old = cal.FILE
        with tempfile.TemporaryDirectory() as d:
            d = Path(d)
            cal.FILE = d / 'calibration.json'
            self.addCleanup(setattr, cal, 'FILE', old)
            calib_target.main(d / 'chart.png')
            from PIL import Image
            srgb = np.asarray(Image.open(d / 'chart.png')) / 255
            light = decode(srgb) @ np.linalg.inv(cal.PRO_SRGB).T
            steps = {'zero': {}, **{f'{s}{v:+d}': {s: v} for s in cal.SLIDERS for v in cal.KNOTS},
                     **{f'together{i + 1}': t for i, t in enumerate(cal.TOGETHER)}}
            for name, settings in steps.items():
                out = cal.model(TRUE, light.reshape(-1, 3), settings).reshape(light.shape) ** (1 / cal.PRO_GAMMA)
                tifffile.imwrite(d / f'chart-{name}.tif', np.round(out * cal.FULL).astype(np.uint16), photometric='rgb')
            for name in cal.NEEDED['chart']:
                if name not in steps:
                    shutil.copy(d / 'chart-zero.tif', d / f'chart-{name}.tif')
            cal.collect(d)
            data = cal.load()['chart']
            self.keeps_the_other_kind(d)
            self.refuses_a_canceled_run(d)
        q = cal.fit(data)
        np.testing.assert_allclose(q[:2], [HUE, SAT], atol=2e-3)
        self.assertLess(cal.errors(q, data, cal.CHECKS).max(), .1)

    def keeps_the_other_kind(self, d):
        kept = {'natural-zero': [[.1, .2, .3]]}
        cal.FILE.write_text(cal.json.dumps({'chart': {}, 'raw': kept}))
        with contextlib.redirect_stdout(io.StringIO()):
            cal.collect(d)
        now = cal.json.loads(cal.FILE.read_text())
        self.assertEqual(now['raw'], kept)
        self.assertIn('zero', now['chart'])

    def refuses_a_canceled_run(self, d):
        part = d / 'part'
        shutil.copytree(d, part)
        (part / 'chart-zero-again.tif').unlink()            # the run's last export
        before = cal.FILE.read_text()
        with self.assertRaisesRegex(SystemExit, 'missing'):
            cal.collect(part)
        self.assertEqual(cal.FILE.read_text(), before)

    def test_lightroom_turns_hues_before_it_saturates(self):
        data = cal.load()['chart']
        q = cal.fit(data)
        mean = lambda: cal.errors(q, data, ['together4', 'together5', 'together6']).mean()
        right = mean()
        self.addCleanup(setattr, cal, 'matrix', cal.matrix)
        matrix = cal.matrix
        cal.matrix = lambda s, h, v: (matrix({k: x for k, x in s.items() if k.endswith('Hue')}, h, v)
                                      @ matrix({k: x for k, x in s.items() if k.endswith('Saturation')}, h, v))
        self.assertLess(right, .3)
        self.assertGreater(mean(), 2 * right)

    def test_the_settings_are_the_plug_ins_and_the_firmwares(self):
        lua = (cal.HERE / 'lr-plugin/compare_export.lrdevplugin/Core.lua').read_text()
        block = re.search(r'local TOGETHER = \{(.*?)\n\}', lua, re.S)[1]
        mixes = [{k: int(v) for k, v in re.findall(r'(\w+) = (-?\d+)', line)} for line in block.strip().splitlines()]
        self.assertEqual(mixes, cal.TOGETHER)
        firmware = (cal.HERE.parents[1] / 'firmware/src/colourmix.inc').read_text()
        self.assertEqual(int(re.search(r'\.set MX_UNIT, (\d+)', firmware)[1]), cal.MIX_UNIT)

    def test_finds_a_profile_s_matrix(self):
        scene = np.array([[.6, .3, .1], [.1, .8, .1], [.05, .15, .8]])
        zero = np.random.default_rng(1).uniform(.15, .85, (60, 3))
        after = {f'{s}{v:+d}': ({s: v}, cal.on_picture(scene, zero, {s: v}, (HUE, SAT))) for s in cal.SLIDERS for v in (-50, 50)}
        np.testing.assert_allclose(cal.fit_scene(zero, after, (HUE, SAT)), scene, atol=2e-3)

    def test_rows_add_up_to_one(self):
        np.testing.assert_allclose(cal.matrix(cal.TOGETHER[-1], HUE, SAT).sum(1), 1)


if __name__ == '__main__':
    unittest.main()
