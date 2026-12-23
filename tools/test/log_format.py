"""The debug log's format (CADLOG.TXT, CADPREV.TXT): check(lines) -> the lines that break it.

The rules: research/notes/areas/debug-log.md. emu_test.py checks every log it reads.
"""
import re

TITLE = 'Caduceus for OM-3 debug log'
SECTIONS = ['NOW', 'STARTUP', 'CAMERA', 'SAVES', 'CUSTOM MODES', 'BUTTONS', 'EVENTS', 'DIAG']
END = re.compile(r'\[END\]( truncated=yes)?')
PAIR = r'[a-z0-9_]+=(?:"[^"]*"|[^\s"=]+)'
LOG_LINE = re.compile(r'log: format=2 build="[^"]+"( [a-z_]+=[0-9.]+)+')
WARNING = re.compile(r'WARN [a-z0-9-]+: \S.*|OK no warnings( yet, card files not checked)?')
TOPIC_LINE = re.compile(rf'[a-z0-9][a-z0-9-]*:(?: {PAIR})+')
EVENT_HEAD = re.compile(r'#    Time s +Ev +Mode .*Photos')
EVENT_ROW = re.compile(r'\d+ +\d+\.\d{3} +(half|rel) +\S.*')


def check(lines):
    """The errors of one log (its lines, without the blank ones), each naming its line; [] when it follows the format."""
    errors = []

    def want(ok, number, what):
        if not ok:
            errors.append(f'log format, line {number + 1}: {what}: {lines[number][:120]!r}')

    if len(lines) < 4:
        return [f'log format: only {len(lines)} lines']
    want(lines[0] == TITLE, 0, 'not the title')
    want(LOG_LINE.fullmatch(lines[1]), 1, 'not the log line')
    want(END.fullmatch(lines[-1]), len(lines) - 1, 'not [END]')
    truncated = lines[-1].endswith('truncated=yes')
    section, seen = None, []
    for n, line in enumerate(lines[2:-1], 2):
        if truncated and n == len(lines) - 2:     # the line a full report was cut in
            continue
        head = re.fullmatch(r'\[(.+)\]', line)
        if head:
            section = head.group(1)
            seen.append(section)
        elif section is None:
            want(WARNING.fullmatch(line), n, 'neither a warning nor "OK no warnings"')
        elif section == 'EVENTS':
            want(EVENT_HEAD.fullmatch(line) or EVENT_ROW.fullmatch(line), n, 'not an event')
        else:
            want(TOPIC_LINE.fullmatch(line), n, 'not "topic: key=value ..."')
    if seen != SECTIONS:
        errors.append(f'log format: sections {seen}, want {SECTIONS}')
    return errors
