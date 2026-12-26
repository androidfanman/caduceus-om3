import sys, unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from log_format import SECTIONS, check

HEAD = ['Caduceus for OM-3 debug log', 'log: format=2 build="v0.42 (main)" uptime_s=1.876 events=1 writes=0']
EVENTS = ['#    Time s    Ev   Mode     Screen  Photos', '1    1.876     rel  M        shoot   0']


def log(warnings=('OK no warnings',), topic='mode: name="M" code=3', sections=SECTIONS, end='[END]'):
    lines = [*HEAD, *warnings]
    for s in sections:
        lines += [f'[{s}]', *(EVENTS if s == 'EVENTS' else [topic])]
    return [*lines, end]


class Check(unittest.TestCase):
    def test_good_logs(self):
        self.assertEqual(check(log()), [])
        self.assertEqual(check(log(['WARN card-files: 1 does not match'])), [])
        self.assertEqual(check(log(['OK no warnings yet, card files not checked'])), [])

    def test_bad_topic_lines(self):
        for topic in ('Mode: name="M"', 'mode name="M"', 'mode: M', 'mode: name=two words', 'mode: name="M" - code=3'):
            with self.subTest(topic):
                self.assertTrue(check(log(topic=topic)))

    def test_bad_warning(self):
        self.assertTrue(check(log(['Look at: the card files'])))

    def test_missing_or_moved_section(self):
        self.assertTrue(check(log(sections=SECTIONS[:-1])))
        self.assertTrue(check(log(sections=SECTIONS[::-1])))

    def test_missing_end(self):
        self.assertTrue(check(log()[:-1]))

    def test_truncated_log_may_only_break_its_cut_line(self):
        cut = [*log(end='shot-timing: last_'), '[END] truncated=yes']
        self.assertEqual(check(cut), [])
        self.assertTrue(check([*cut[:-1], '[END]']))
        self.assertTrue(check([*log(topic='bad line'), 'shot-timing: last_', '[END] truncated=yes']))


if __name__ == '__main__':
    unittest.main()
