import sys, tempfile, unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_release import PDFS, full, problems

OLD = ['v0.9', 'v0.42', 'v0.42.1', 'v0.41.1-sd', 'v0.42-beta', 'README.md']
NEXT = 'for the next release after v0.42.1'


class Manual(unittest.TestCase):
    def run_it(self, new=(), covers=NEXT, pdfs=PDFS, says='December 2026 | v0.43 EN'):
        with tempfile.TemporaryDirectory() as t:
            for rel in new:
                (Path(t) / rel).mkdir()
                for name in pdfs:
                    (Path(t) / rel / name).write_bytes(b'')
            return problems(OLD + list(new), OLD, covers, Path(t), read=lambda pdf: says)

    def test_order(self):
        self.assertEqual(full(OLD), ['v0.9', 'v0.42', 'v0.42.1'])

    def test_between_releases(self):
        self.assertEqual(self.run_it(), [])
        self.assertEqual(self.run_it(covers='v0.42.1'), [])
        self.assertEqual(len(self.run_it(covers='v0.42')), 1)

    def test_a_release_with_its_manual(self):
        self.assertEqual(self.run_it(['v0.43'], 'v0.43'), [])

    def test_a_release_with_the_old_manual(self):
        for covers in (NEXT, 'v0.42.1', 'for the next release after v0.43'):
            with self.subTest(covers):
                self.assertEqual(len(self.run_it(['v0.43'], covers)), 1)

    def test_pdfs_missing_or_from_before(self):
        self.assertEqual(len(self.run_it(['v0.43'], 'v0.43', pdfs=PDFS[:1])), 1)
        self.assertEqual(len(self.run_it(['v0.43'], 'v0.43', says='December 2026 | ' + NEXT)), 2)
        self.assertEqual(len(self.run_it(['v0.43'], 'v0.43', says='December 2026 | v0.43.1')), 2)

    def test_a_test_version_needs_none(self):
        self.assertEqual(self.run_it(['v0.43-beta', 'v0.43-rc1']), [])


if __name__ == '__main__':
    unittest.main()
