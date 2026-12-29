"""Unit tests for patch.py's "keep the card's own films": a changed film keeps its own curves, Color Mix and grain."""
import contextlib, io, pathlib, struct, sys, tempfile, unittest, zlib
from unittest import mock

REPO = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / 'firmware'))
import patch  # noqa: E402

RELEASE = (REPO / 'releases/v0.42.1/FILMS.BIN').read_bytes()
PARTS = patch.films_parts(RELEASE)
GRAIN = 0x80 | 1 << 3 | 4                       # an entry's byte +18: Film Grain 4, size 1


def own_films():
    """The release's films with film 1 changed (Contrast) and its curves entry made for it, with grain."""
    looks, curves = bytearray(PARTS['LOOKS.BIN']), bytearray(PARTS['CURVES.BIN'])
    looks[32 + 41] ^= 1
    struct.pack_into('<I', looks, 8, zlib.crc32(bytes(looks[12:])))
    struct.pack_into('<I', curves, 32, zlib.crc32(bytes(looks[32:96])))
    curves[32 + 18] = GRAIN
    struct.pack_into('<H', curves, 4, 2)
    struct.pack_into('<I', curves, 8, zlib.crc32(bytes(curves[12:])))
    return bytes(looks), bytes(curves)


def entry(films, j):
    """Film j's curves entry in a FILMS.BIN's parts, or None when its check is not the film's (the camera ignores it)."""
    e = films['CURVES.BIN'][32 + 20 * j:52 + 20 * j]
    return e if struct.unpack_from('<I', e)[0] == zlib.crc32(films['LOOKS.BIN'][32 + 64 * j:96 + 64 * j]) else None


class KeepFilms(unittest.TestCase):
    def update(self, files, answer=''):
        """The card's parts after the launcher's copy, with files in its OM3MOD and answer to "Replace them?"."""
        with tempfile.TemporaryDirectory() as t:
            card, out = pathlib.Path(t, 'card'), pathlib.Path(t, 'out')
            for d in (card / 'DCIM', card / 'OM3MOD', out / 'OM3MOD', out / 'DCOLYMP'):
                d.mkdir(parents=True)
            (out / 'OM3MOD/FILMS.BIN').write_bytes(RELEASE)
            for n, b in files.items():
                (card / 'OM3MOD' / n).write_bytes(b)
            with mock.patch.object(patch.sys, 'stdin', mock.Mock(isatty=lambda: True)), \
                    mock.patch.object(patch, 'ask', lambda *a: answer), contextlib.redirect_stdout(io.StringIO()):
                patch.offer_card(out, str(card))
            return patch.films_parts((card / 'OM3MOD/FILMS.BIN').read_bytes())

    def test_a_changed_film_keeps_its_curves_and_grain(self):
        looks, curves = own_films()
        got = self.update({'FILMS.BIN': patch.films_bin({'LOOKS.BIN': looks, 'CURVES.BIN': curves})})
        self.assertEqual(got['LOOKS.BIN'], looks)
        self.assertEqual(entry(got, 0), curves[32:52])
        self.assertTrue(all(entry(got, j) for j in range(20)))

    def test_separate_files_of_an_older_card_are_kept_too(self):
        looks, curves = own_films()
        got = self.update({'LOOKS.BIN': looks, 'CURVES.BIN': curves})
        self.assertEqual(entry(got, 0), curves[32:52])

    def test_films_without_a_curves_file_get_the_versions_own(self):
        looks, _ = own_films()
        got = self.update({'LOOKS.BIN': looks})
        self.assertIsNone(entry(got, 0))
        self.assertEqual(entry(got, 1), PARTS['CURVES.BIN'][52:72])

    def test_a_damaged_curves_file_is_not_kept(self):
        looks, curves = own_films()
        got = self.update({'LOOKS.BIN': looks, 'CURVES.BIN': curves[:-1] + b'\1'})
        self.assertEqual(entry(got, 1), PARTS['CURVES.BIN'][52:72])

    def test_the_made_file_passes_the_cameras_checks(self):
        looks, curves = own_films()
        c = patch.kept_curves(looks, curves, PARTS['CURVES.BIN'])
        self.assertEqual((len(c), c[:4], c[14:32]), (432, b'OM3K', bytes(18)))
        self.assertEqual(struct.unpack_from('<HHIH', c, 4), (2, 432, zlib.crc32(c[12:]), 20))

    def test_yes_takes_the_versions_films(self):
        looks, curves = own_films()
        got = self.update({'FILMS.BIN': patch.films_bin({'LOOKS.BIN': looks, 'CURVES.BIN': curves})}, 'y')
        self.assertEqual(got, PARTS)


if __name__ == '__main__':
    unittest.main()
