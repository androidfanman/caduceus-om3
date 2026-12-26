import contextlib, io, json, subprocess, sys, tempfile, unittest
from pathlib import Path
from unittest import mock

TOOLS = Path(__file__).resolve().parents[2] / 'research/tools'
sys.path.insert(0, str(TOOLS))
import notes  # noqa: E402
import notes_hook  # noqa: E402

ENTRY = '---\ndate: {date}\nstatus: emulator\nareas: [{areas}]\n---\n\n## {title}\n- text\n'


class NotesTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.dir = Path(tmp.name).resolve()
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

    def test_print_list_prints_the_list_lines(self):
        for args in ((), ('grain',)):
            with self.subTest(args=args):
                with contextlib.redirect_stdout(io.StringIO()) as out:
                    notes.print_list(*args)
                self.assertEqual(out.getvalue(), '\n'.join(notes.list_lines(*args)) + '\n')
                self.assertIn('[new](2026-01-02-new.md)', out.getvalue())

    def test_headerless_note_is_left_out_and_fails_check(self):
        (self.dir / '2026-01-03-bare.md').write_text('## Bare\n- x\n')
        (self.dir / 'areas').mkdir(exist_ok=True)
        (self.dir / 'areas/stock-reuse.md').write_text('---\narea: stock-reuse\nthrough: 2026-01-03\n---\n\n# Stock\n')
        self.assertFalse(any('2026-01-03-bare.md' in line for line in notes.list_lines()))
        code, out = self.check()
        self.assertEqual(code, 1)
        self.assertIn('2026-01-03-bare.md: no header', out)

    def test_name_must_carry_the_header_date(self):
        path = self.dir / '2026-01-04-date.md'
        for date in ('', '2026', '2026-01'):
            with self.subTest(date=date):
                path.write_text(ENTRY.format(date=date, areas='grain', title='date'))
                code, out = self.check()
                self.assertEqual(code, 1)
                self.assertIn("name must be DATE-slug.md with the header's date", out)
        with self.subTest(date=None):
            path.write_text('---\nstatus: emulator\nareas: [grain]\n---\n\n## date\n- text\n')
            code, out = self.check()
            self.assertEqual(code, 1)
            self.assertIn("name must be DATE-slug.md with the header's date", out)

    def test_note_without_a_date_in_its_name_fails_check(self):
        (self.dir / 'note.md').write_text(ENTRY.format(date='2026-01-05', areas='grain', title='note'))
        code, out = self.check()
        self.assertEqual(code, 1)
        self.assertIn('note.md: name must be DATE-slug.md', out)

    def test_list_survives_an_incomplete_header(self):
        (self.dir / '2026-01-03-short.md').write_text('---\nbranch: x\n---\n\n## Short\n')
        self.assertIn('- ? ? ? [Short](2026-01-03-short.md)', notes.list_lines())
        self.assertEqual(len(notes.list_lines('grain')), 2)

    def test_hidden_file_passes_check(self):
        (self.dir / '.DS_Store').write_bytes(b'\0')
        self.assertEqual(self.check(), (0, 'notes: ok\n'))

    def test_hook_blocks_with_the_check_output(self):
        call = json.dumps({'tool_input': {'file_path': str(notes.NOTES_DIR / '2026-01-01-old.md')}})
        failed = subprocess.CompletedProcess([], 1, stdout='bad\n', stderr='trace\n')
        with mock.patch('sys.stdin', io.StringIO(call)), \
                mock.patch.object(notes_hook.subprocess, 'run', return_value=failed), \
                contextlib.redirect_stdout(io.StringIO()) as out:
            notes_hook.main()
        decision = json.loads(out.getvalue())
        self.assertEqual(decision['decision'], 'block')
        self.assertIn('bad', decision['reason'])
        self.assertIn('trace', decision['reason'])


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
