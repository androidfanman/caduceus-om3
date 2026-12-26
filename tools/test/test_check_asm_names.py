import json, subprocess, sys, tempfile, unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from check_asm_names import check, problems

A, B = 'firmware/src/a.s', 'firmware/src/b.s'
LD = 'firmware/src/editor.ld'
ADDRESS = ' mov (0x60379740),a0\n'


class Problems(unittest.TestCase):
    def added(self, text, old='', path=A):
        return problems({path: old}, {path: old + text})

    def test_bare_stock_address(self):
        for line in (ADDRESS, ' .long 0x6154b480\n', ' mov 0xa32d9d0d,a0\n', ' mov 1614255936,a0\n', ' mov 0x63fffffe,a0\n', ' mov 0xb7fffffe,a0\n'):
            with self.subTest(line):
                self.assertEqual(len(self.added(line)), 1)

    def test_not_an_address(self):
        for line in (' and 0x40000000,d0\n', ' mov 0x7fffffff,d0\n', ' mov 0xa0000000,d0\n', ' cmp 16448,d2\n', ' mov 0x6001fffe,d0\n', ' mov 0x64000002,d0\n',
                     ' mov 0x9ffffffe,d0\n', ' mov 0xb8000002,d0\n', ' mov 0xb7ffffff,d0\n',
                     ' nop /* stock 0x60379740 */\n', '/* one\n * 0x60379740\n */\n', ' nop # 0x60379740\n',
                     ' .ascii "0x60379740"\n', ' .long 0xa00ae278 /* CRC, not an address */\n'):
            with self.subTest(line):
                self.assertEqual(self.added(line), [])

    def test_line_number_after_a_block_comment(self):
        self.assertTrue(self.added('/* one\n two */\n' + ADDRESS)[0].startswith(f'{A}:3:'))

    def test_definition_is_allowed_and_suggested(self):
        found = self.added(' .set PICTAB, 0x60379740 /* pictures */\n' + ADDRESS)
        self.assertEqual(len(found), 1)
        self.assertIn('use PICTAB', found[0])

    def test_existing_code_passes_and_a_copy_does_not(self):
        self.assertEqual(self.added(' nop\n', old=ADDRESS), [])
        self.assertEqual(len(self.added(ADDRESS, old=ADDRESS)), 1)

    def test_copy_is_reported_where_it_was_added(self):
        found = problems({A: '', B: ADDRESS}, {A: ADDRESS, B: ADDRESS})
        self.assertEqual([f.split(':')[0] for f in found], [A])

    def test_moved_line_and_changed_comment_pass(self):
        self.assertEqual(problems({A: ADDRESS, B: ''}, {A: '', B: ' mov  (0x60379740),a0  /* new */\n'}), [])

    def test_second_name(self):
        old = ' .set PICTAB, 0x60379740\n'
        self.assertIn('use PICTAB', self.added(' .set PICTURES, 0x60379740\n', old=old)[0])
        self.assertEqual(problems({A: old}, {A: old, B: old + ' nop\n'}), [])

    def test_second_name_by_alias_or_parentheses(self):
        old = ' .set PICTAB, 0x60379740\n'
        for line in (' .set PICTURES, PICTAB\n', ' .set PICTURES, (0x60379740)\n'):
            with self.subTest(line):
                self.assertIn('use PICTAB', self.added(line, old=old)[0])

    def test_second_name_in_the_linker_script(self):
        old = 'set_value = 0x60b8781f;\n'
        self.assertEqual(len(problems({LD: old}, {LD: old, A: ' .set SETV, 0x60b8781f\n'})), 1)

    def test_linker_section_address_is_allowed(self):
        self.assertEqual(self.added('  .hook_x 0x60518615 : { *(.hook_x) }\n', path=LD), [])

    def test_bare_setting_key(self):
        old = ' .set KEY_SHARPNESS, 0x8119\n'
        for line in (' cmp 33049,d1\n', ' cmp 0x8119,d1\n'):
            with self.subTest(line):
                self.assertIn('use KEY_SHARPNESS', self.added(line, old=old)[0])
        self.assertEqual(self.added(' cmp KEY_SHARPNESS,d1\n', old=old), [])


class Repository(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.source = self.root / A
        self.source.parent.mkdir(parents=True)
        self.source.write_text(ADDRESS)
        self.git('init', '-q', '-b', 'main')
        self.commit()

    def git(self, *args):
        subprocess.run(['git', '-c', 'user.name=t', '-c', 'user.email=t@example.com', *args], cwd=self.root,
                       stderr=subprocess.DEVNULL, check=True)

    def commit(self):
        self.git('add', '.')
        self.git('commit', '-qm', 'change')

    def hook(self, path):
        run = subprocess.run([sys.executable, HERE / 'check_asm_names.py', '--hook'], text=True, capture_output=True,
                             input=json.dumps({'tool_input': {'file_path': str(path)}}), check=True)
        return run.stdout

    def test_untracked_include_file(self):
        self.assertEqual(check(self.root), [])
        (self.root / 'firmware/src/new.inc').write_text(ADDRESS)
        self.assertEqual(len(check(self.root)), 1)

    def test_committed_line_after_main_moves_on(self):
        self.git('checkout', '-qb', 'feature')
        (self.root / B).write_text(ADDRESS)
        self.commit()
        self.assertEqual(len(check(self.root)), 1)
        self.git('checkout', '-q', 'main')
        (self.root / 'firmware/src/c.s').write_text(ADDRESS)
        self.commit()
        self.git('checkout', '-q', 'feature')
        self.assertEqual(len(check(self.root)), 1)

    def test_lines_of_a_merge_in_progress_pass(self):
        self.git('checkout', '-qb', 'feature')
        (self.root / B).write_text(' nop\n')
        self.commit()
        self.git('checkout', '-q', 'main')
        self.source.write_text(ADDRESS * 2)
        self.commit()
        self.git('checkout', '-q', 'feature')
        self.git('merge', '-q', '--no-commit', '--no-ff', 'main')
        self.assertEqual(check(self.root), [])

    def test_lines_of_another_branch_in_a_merge_fail(self):
        self.git('checkout', '-qb', 'other')
        (self.root / B).write_text(ADDRESS)
        self.commit()
        self.git('checkout', '-q', 'main')
        self.git('merge', '-q', '--no-commit', '--no-ff', 'other')
        self.assertEqual(len(check(self.root)), 1)

    def test_stale_first_base(self):
        self.git('update-ref', 'refs/remotes/upstream/main', 'HEAD')
        self.source.write_text(ADDRESS * 2)
        self.commit()
        self.git('update-ref', 'refs/remotes/origin/main', 'HEAD')
        self.assertEqual(check(self.root), [])

    def test_local_main_ahead_of_the_remote_fails(self):
        self.git('update-ref', 'refs/remotes/origin/main', 'HEAD')
        self.source.write_text(ADDRESS * 2)
        self.commit()
        self.assertEqual(len(check(self.root)), 1)

    def test_no_main_fails(self):
        self.git('branch', '-m', 'main', 'other')
        self.assertEqual(len(check(self.root)), 1)

    def test_hook(self):
        self.assertEqual(self.hook(self.source), '')
        self.source.write_text(ADDRESS * 2)
        self.assertEqual(json.loads(self.hook(self.source))['decision'], 'block')
        for other in ('README.md', 'other.s'):
            self.assertEqual(self.hook(self.root / other), '')


if __name__ == '__main__':
    unittest.main()
