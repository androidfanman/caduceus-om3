import contextlib, io, subprocess, sys, tempfile, unittest
from pathlib import Path
from unittest import mock

TOOLS = Path(__file__).resolve().parents[2] / 'research/tools'
sys.path.insert(0, str(TOOLS))
import notes  # noqa: E402

ENTRY = '---\ndate: {date}\nstatus: emulator\nareas: [{areas}]\n---\n\n## {title}\n- text\n'


class NotesTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.dir = Path(tmp.name)
        for name, value in (('NOTES_DIR', self.dir), ('RETIRED_INDEX', self.dir / 'INDEX.md'),
                            ('NOTEBOOK', self.dir / 'NOTES.md'), ('SUMMARIES', self.dir / 'areas'),
                            ('STOCK_INDEX', self.dir / 'areas/stock-reuse.md')):
            p = mock.patch.object(notes, name, value)
            p.start()
            self.addCleanup(p.stop)
        self.entry('2026-01-01', 'old', 'grain')
        self.entry('2026-01-02', 'new', 'grain, crop')
        self.entry('2026-01-02', 'middle', 'crop')

    def entry(self, date, title, areas):
        (self.dir / f'{date}-{title}.md').write_text(ENTRY.format(date=date, areas=areas, title=title))

    def check(self):
        with contextlib.redirect_stdout(io.StringIO()) as out:
            code = notes.check()
        return code, out.getvalue()

    def test_list_is_newest_first(self):
        self.assertEqual(notes.list_lines(), [
            '- 2026-01-02 emulator grain,crop [new](2026-01-02-new.md)',
            '- 2026-01-02 emulator crop [middle](2026-01-02-middle.md)',
            '- 2026-01-01 emulator grain [old](2026-01-01-old.md)'])

    def test_list_keeps_only_the_area(self):
        self.assertEqual([line.split('(')[1] for line in notes.list_lines('grain')],
                         ['2026-01-02-new.md)', '2026-01-01-old.md)'])

    def test_unknown_area_names_the_known_ones(self):
        with self.assertRaises(SystemExit) as e:
            notes.print_list('nope')
        self.assertIn('halation', str(e.exception))

    def test_check_passes_without_an_index(self):
        self.assertEqual(self.check(), (0, 'notes: ok\n'))

    def test_check_fails_when_the_index_is_back(self):
        notes.RETIRED_INDEX.write_text('x')
        code, out = self.check()
        self.assertEqual(code, 1)
        self.assertIn('INDEX.md is retired', out)


class ClosedPipeTests(unittest.TestCase):
    def test_list_is_quiet_when_the_reader_stops(self):
        p = subprocess.Popen([sys.executable, str(TOOLS / 'notes.py'), 'list'],
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        p.stdout.close()
        err = p.stderr.read()
        p.stderr.close()
        self.assertEqual((p.wait(), err), (0, b''))


if __name__ == '__main__':
    unittest.main()
