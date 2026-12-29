#!/usr/bin/env python3
"""The comparison plug-in run in a pretend Lightroom (simulator.lua), with the real presets of LookLab.
Needs Node with webapp's packages, and lupa (pip install lupa). usage: test_compare_export.py"""
import re, subprocess, sys, tempfile, unittest
from pathlib import Path
from lupa.lua51 import LuaRuntime
import make_presets

HERE = Path(__file__).resolve().parent
PLUGIN = HERE / 'compare_export.lrdevplugin'
WEBAPP = HERE.parents[2] / 'webapp'
FOLDER, LOG = 'caduceus-lr-test', 'lightroom-log.txt'
RAW = 'CC170205.ORF'
PER_PHOTO = {'Target': 12, 'Photos': 4, 'Effects': 36, 'Raw': 52}
CHART, CHART_EXPORTS = 'calibration-chart.png', 62


def settings(text, profiles):
    """What applying a preset file changes: its attributes and curves, and the camera profile behind a colour profile."""
    look = re.search(r'<crs:Look\b.*?crs:Name="([^"]*)"', text, re.S)
    own = text[:look.start()]
    out = {k: float(v) if re.fullmatch(r'[-+]?[\d.]+', v) else v for k, v in re.findall(r'crs:(\w+)="([^"]*)"', own)}
    for name, points in re.findall(r'<crs:(ToneCurve\w+)>(.*?)</crs:\1>', text, re.S):
        out[name] = [float(x) for pair in re.findall(r'<rdf:li>(.*?)</rdf:li>', points) for x in pair.split(',')]
    uuid = re.search(r'<crs:Look>.*?crs:UUID="(\w+)"', text, re.S)
    if uuid:
        name, out['CameraProfile'] = profiles[uuid[1]]
        assert name == look[1]
    return out | {'Look': {'Name': look[1]}}


class Plugin(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.dir = tempfile.TemporaryDirectory()
        folder = Path(cls.dir.name)
        subprocess.run(['node', 'scripts/looklab.mjs', 'lightroom', folder], cwd=WEBAPP, check=True)
        make_presets.main(folder)
        texts = {p.stem: p.read_text() for p in folder.glob('*.xmp')}
        _, adobe_uuid, *_ = make_presets.ADOBE_COLOR
        profiles = {adobe_uuid: ('Adobe Color', 'Adobe Standard')}
        for name, t in texts.items():
            if 'crs:PresetType="Look"' in t:
                profiles[re.search(r'crs:UUID="(\w+)"', t)[1]] = name, re.search(r'crs:CameraProfile="([^"]*)"', t)[1]
        cls.presets = {n: settings(t, profiles) for n, t in texts.items() if 'crs:PresetType="Normal"' in t}
        cls.set = next(n for n in texts if n.startswith('No film SLIDERS'))[len('No film SLIDERS'):]

    @classmethod
    def tearDownClass(cls):
        cls.dir.cleanup()

    def run_menu(self, menu, photos=(RAW,), without=(), also=None, old=(), **switches):
        with tempfile.TemporaryDirectory() as desk:
            (Path(desk) / FOLDER).mkdir()
            lua = LuaRuntime()
            for name in old:
                (Path(desk) / FOLDER / name).write_text('old')
            g = lua.globals()
            g.DESK, g.PLUG = desk, str(PLUGIN)
            lua.execute((HERE / 'simulator.lua').read_text())
            table = lambda v: lua.table_from({k: table(x) for k, x in v.items()} if isinstance(v, dict) else v) if isinstance(v, (dict, list)) else v
            preset = lua.eval('function(n, s) return { getName = function() return n end, getSetting = function() return s end, s = s } end')
            g.SIM.presets = lua.table_from([preset(n, table(s)) for n, s in {**self.presets, **(also or {})}.items() if n not in without])
            for k, v in switches.items():
                g.SIM[k] = table(v)
            g.SIM.photos = lua.table_from([g.newPhoto(p) for p in photos])
            lua.execute((PLUGIN / f'{menu}.lua').read_text())
            log = Path(desk) / FOLDER / LOG
            self.log = log.read_text() if log.exists() else ''
            self.messages = ' '.join(g.SIM.msgs.values())
            self.files = {f.name for f in (Path(desk) / FOLDER).iterdir()}
            self.asked = bool(g.SIM.asked)
            self.exports = {e.name: e.s for e in g.SIM.exports.values()}
            self.formats = {e.e.LR_format for e in g.SIM.exports.values()}
            for p in g.SIM.photos.values():               # whatever happens, the photo's own edit stays as it was
                self.assertEqual((p.s.mine, p.s.Clarity2012, p.s.Look.Name), (1, 33, 'Adobe Color'))
        return self.log.count('ok   '), self.log.count('WRONG')

    def test_every_menu_line_exports_the_right_settings(self):
        for menu, n in PER_PHOTO.items():
            self.assertEqual(self.run_menu(menu), (n, 0), menu + self.log)
            self.assertIn('All settings were right', self.messages)

    def test_each_export_has_its_own_film(self):
        self.run_menu('Target')
        film, plain = self.exports['target-portra400-preset'], self.exports['target-nofilm']
        self.assertNotEqual(film.HueAdjustmentOrange, plain.HueAdjustmentOrange)
        self.assertEqual(self.exports['target-portra400-profile'].Look.Name, 'Portra 400 PROFILE' + self.set)
        self.assertEqual(self.exports['target-portra400-profile'].HueAdjustmentOrange, 0)

    def test_calibration_on_the_chart_needs_no_presets(self):
        self.assertEqual(self.run_menu('Chart', [CHART], without=tuple(self.presets)), (CHART_EXPORTS, 0), self.log)
        self.assertFalse(self.asked)
        self.assertEqual(self.formats, {'TIFF'})
        keys = ('RedHue', 'RedSaturation', 'GreenHue', 'GreenSaturation', 'BlueHue', 'BlueSaturation')
        at = lambda name: [self.exports[f'chart-{name}'][k] or 0 for k in keys]
        self.assertEqual(at('GreenHue-75'), [0, 0, -75, 0, 0, 0])
        self.assertEqual(at('zero-again'), [0] * 6)
        self.assertEqual(at('curve'), [0] * 6)
        self.assertEqual(at('curve-calibration'), at('together6'))

    def test_calibration_on_a_raw_keeps_each_camera_profile(self):
        self.assertEqual(self.run_menu('Raw', ['A.ORF']), (PER_PHOTO['Raw'], 0), self.log)
        natural, standard = self.exports['raw-natural-BlueHue-100'], self.exports['raw-standard-BlueHue-100']
        self.assertEqual((natural.CameraProfile, standard.CameraProfile), ('Camera Natural', 'Adobe Standard'))
        self.assertEqual((natural.BlueHue, standard.BlueHue), (-100, -100))

    def test_photos_one_by_one(self):
        self.assertEqual(self.run_menu('Photos', ['A.ORF', 'B.ORF']), (2 * PER_PHOTO['Photos'], 0))

    def test_a_lost_change_is_applied_again(self):
        self.assertEqual(self.run_menu('Target', flaky=True), (PER_PHOTO['Target'], 0))

    def test_an_ignored_reset_is_asked_for_again(self):
        self.assertEqual(self.run_menu('Target', flakyreset=True), (PER_PHOTO['Target'], 0))

    def test_calibration_needs_no_reset(self):
        self.assertEqual(self.run_menu('Raw', noreset=True), (PER_PHOTO['Raw'], 0), self.log)
        self.assertEqual(self.run_menu('Chart', [CHART], noreset=True), (CHART_EXPORTS, 0), self.log)

    def test_calibration_leaves_develop_first(self):
        self.assertEqual(self.run_menu('Raw', module='develop'), (PER_PHOTO['Raw'], 0), self.log)

    def test_an_edit_of_the_photo_stays_out_of_calibration(self):
        edit = {'Exposure2012': 1.5, 'Sharpness': 110, 'GrainAmount': 50}
        for menu, photo, name in (('Raw', 'A.ORF', 'raw-natural-zero'), ('Chart', CHART, 'chart-zero')):
            self.assertEqual(self.run_menu(menu, [photo], edit=edit)[1], 0, self.log)
            self.assertEqual([self.exports[name][k] for k in ('Exposure2012', 'GrainAmount')], [0, 0])
        self.assertEqual(self.exports['chart-zero'].Sharpness, 0)

    def test_a_canceled_calibration_run_leaves_no_older_exports(self):
        self.run_menu('Chart', [CHART], old=['chart-zero-again.tif', 'raw-natural-zero.tif'], cancelat=3)
        self.assertNotIn('chart-zero-again.tif', self.files)
        self.assertIn('raw-natural-zero.tif', self.files)

    def test_changes_that_stay_lost_are_reported(self):
        self.assertGreater(self.run_menu('Target', lost=True)[1], 0)
        self.assertIn('did not get the right settings', self.messages)

    def test_stops_with_a_message(self):
        for switches, said in (({'noreset': True}, 'Reset did not work'), ({'failat': 3}, 'export broke'),
                               ({'hidden': True}, 'is hidden'), ({'without': ('Portra 160 SLIDERS' + self.set,)}, 'Portra 160 SLIDERS')):
            self.run_menu('Target', **switches)
            self.assertIn(said, self.messages)

    def test_an_older_set_is_left_alone(self):
        old = {n.replace(self.set, ' #20200101000000'): s | {'HueAdjustmentOrange': 99.} for n, s in self.presets.items() if self.set in n}
        self.assertEqual(self.run_menu('Target', also=old), (PER_PHOTO['Target'], 0))
        self.assertNotEqual(self.exports['target-portra400-preset'].HueAdjustmentOrange, 99)

    def test_finds_a_copy_another_source_hides(self):
        self.assertEqual(self.run_menu('Target', hidden='source'), (PER_PHOTO['Target'], 0))

    def test_another_photo_is_asked_about(self):
        self.assertEqual(self.run_menu('Target', ['X.ORF'], answer='cancel'), (0, 0))
        self.assertTrue(self.asked)

    def test_too_many_photos(self):
        self.assertEqual(self.run_menu('Effects', ['A.ORF', 'B.ORF']), (0, 0))


if __name__ == '__main__':
    unittest.main()
