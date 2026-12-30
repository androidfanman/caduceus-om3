#!/usr/bin/env python3
"""Emulator tests for the SD-card loader (firmware/sdcard: loader.s, probe.s, build_sd.py).

usage: OM3_EMU=.../om-emu/emu python3 tools/test/sdload_test.py BUILD_DIR [--only NAME ...]

BUILD_DIR is build_sd.py's output. om-emu does not run the camera's start-up tasks, so the tests boot main-emu.bin:
the same loader on the shutter handler's call too (a half-press makes the task). The start-up hold's own code is
called directly, at its two hooks (hold-*). They check the loader's
state in sl_info (expect:mem), the card file the probe body writes (OM3MOD/SDPROBE.TXT) and which files were opened.
One more test boots main.bin, the camera's image, to show it starts and runs as stock in om-emu with CORE.BIN on the
card (the hooks are never reached there). Start-up timing, the hook on the camera, caches: camera only.
"""
import argparse, json, os, struct, subprocess, sys, tempfile
from pathlib import Path
REPO = Path(__file__).resolve().parents[1].parent
DRIVER = REPO / 'tools/emulator/session_ed1.mjs'
BASE = 0x60021020
DCF_STATE, CARD_IN, MOUNTING = 0xa33c9c20, 0xa31ff5b4, 0xa33c507c   # loader.s: the card driver's words
PORTS, EMPTY = 0xa32da088, 0x10                 # the ports' copy in RAM that key_state reads; bit 4: no card
SUB_CPU = 0x98e0                                # the sub-processor's window, 0x98e00000 up
H_DONE = 3                                      # loader.s h_st: the hold is over
ST = dict(nofile=4, badhdr=5, badabi=6, badlen=7, short=9, badsum=10, back=12)


def node(*a, env=None):
    return subprocess.run(['node', *map(str, a)], env=env, capture_output=True, text=True, timeout=600)


def card(emu, path, core):
    for args in (('new', path), ('mkdir', path, 'OM3MOD')):
        node(f'{emu}/bin/card.mjs', *args).check_returncode()
    if core is not None:
        f = path.with_suffix('.core')
        f.write_bytes(core)
        node(f'{emu}/bin/card.mjs', 'put', path, f, 'OM3MOD/CORE.BIN').check_returncode()


def boot(emu, image, d, i, cin, tokens, watch, task):
    env = {**os.environ, 'OM_EMU_MODEL': 'E147', 'OM_WORKER_ENTRY': task, 'WATCH': ','.join(watch), 'WSTR': '1',
           'WBOOT': '1', 'WTID': '1', 'NV_FILE': str(d / 'nv.bin')}
    out = d / f'card{i}.omsd'
    r = node(DRIVER, emu, image, cin, d / f'boot{i}.json', out, tokens, env=env)
    (d / f'boot{i}.log').write_text(r.stdout + r.stderr)
    hits = json.loads((d / f'boot{i}.json').read_text())['hits'] if (d / f'boot{i}.json').exists() else []
    g = node(f'{emu}/bin/card.mjs', 'get', out, 'OM3MOD/SDPROBE.TXT', d / f'probe{i}.txt')
    lines = (d / f'probe{i}.txt').read_text().splitlines() if g.returncode == 0 else None
    return r.returncode, out, hits, lines


def word(v):
    return struct.pack('<I', v).hex()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('build')
    ap.add_argument('--only', nargs='*')
    a = ap.parse_args()
    emu = os.environ.get('OM3_EMU') or sys.exit('OM3_EMU: the om-emu emu folder')
    b = Path(a.build).resolve()
    bj = json.loads((b / 'build.json').read_text())
    se = {k: int(v, 16) for k, v in bj['loader_emu'].items()}
    sc = {k: int(v, 16) for k, v in bj['loader'].items()}
    core = (b / 'CORE.BIN').read_bytes()
    info = se['sl_info']
    released = f"expect:mem:{se['h_st']:x}={word(H_DONE)}"
    task = f"{se['sl_task']:x}"
    FOPEN = '608d4d22'
    W = [f"{se['sl_fe']:x}", FOPEN]
    WAITS = ' '.join(['wait'] * 11)

    def st(n):
        return f'expect:mem:{info + 4:x}={word(n)}'

    def bad(off, val):                          # CORE.BIN with the word at off replaced
        c = bytearray(core)
        struct.pack_into('<I', c, off, val)
        return bytes(c)

    flipped = bytearray(core)
    flipped[40] ^= 1                            # one bit of the body
    opened = lambda hits, name: [h for h in hits if h['pc'] == FOPEN and h.get('s', '').endswith(name)]

    tests = {}

    def test(name):
        def f(fn):
            tests[name] = fn
            return fn
        return f

    @test('runs-the-card-body')
    def _(d):
        card(emu, d / 'c0.omsd', core)
        rc, c1, hits, lines = boot(emu, b / 'main-emu.bin', d, 1, d / 'c0.omsd',
                                   f"s1 wait wait {st(ST['back'])} expect:mem:{info + 40:x}={b'PRB1'.hex()} {released}", W, task)
        e = [] if rc == 0 else [f'boot 1: exit {rc} (boot1.log)']
        if not lines or len(lines) != 1 or not lines[0].startswith('Caduceus SD loader probe 1, start 1: hook at '):
            e.append(f'SDPROBE.TXT: {lines}')
        o = opened(hits, 'CORE.BIN')
        if len(o) != 1 or o[0]['tid'] == hits[0]['tid']:
            e.append('CORE.BIN not opened by a task of its own')
        rc, _, _, lines = boot(emu, b / 'main-emu.bin', d, 2, c1, 's1 wait wait', W, task)
        if rc or not lines or len(lines) != 2 or ', start 2:' not in lines[1]:
            e.append(f'second start: exit {rc}, {lines}')
        return e

    def refused(name, data, state, tokens='s1 wait wait', image=None):
        @test(name)
        def _(d):
            card(emu, d / 'c0.omsd', data)
            main_emu = b / 'main-emu.bin'
            if image:
                main_emu = d / 'main-emu.bin'
                main_emu.write_bytes(image())
            rc, _, hits, lines = boot(emu, main_emu, d, 1, d / 'c0.omsd', f'{tokens} {st(state)} {released}', W, task)
            e = [] if rc == 0 else [f'exit {rc} (boot1.log)']
            if lines is not None or opened(hits, 'SDPROBE.TXT'):
                e.append('the body ran')
            return e

    def driver_says(addr, state):               # the loader reads the driver's word at addr from one that stays at state
        def image():
            img = bytearray((b / 'main-emu.bin').read_bytes())
            at = img.index(struct.pack('<I', addr), se['sl_task'] - BASE)
            struct.pack_into('<I', img, at, info + 40)
            struct.pack_into('<I', img, info + 40 - BASE, state)
            return bytes(img)
        return image

    def tries(n):
        return f'expect:mem:{info + 24:x}={word(n)}'

    refused('no-file-on-a-mounted-card-three-tries', None, ST['nofile'], f's1 wait wait {tries(3)}')
    for name, addr, state in (('card-never-mounted', DCF_STATE, 0),
                              ('card-in-the-middle-of-its-mount', DCF_STATE, 0x10000),
                              ('card-not-seen-yet', CARD_IN, 0),
                              ('mount-not-ended', MOUNTING, 1)):
        refused(f'{name}-sixty-tries', None, ST['nofile'], f's1 {WAITS} {tries(60)}', driver_says(addr, state))
    refused('damaged-body-refused', bytes(flipped), ST['badsum'])
    refused('bad-magic-refused', bad(0, 0x43334d50), ST['badhdr'])
    refused('other-abi-refused', bad(4, 0x00200002), ST['badabi'])
    refused('other-firmware-refused', bad(20, 0x01481100), ST['badabi'])
    refused('too-long-refused', bad(8, 16388), ST['badlen'])
    refused('short-file-refused', core[:-4], ST['short'])
    @test('ok-held-still-reads-the-card')  # the loader task itself: OK ends the hold only (hold-ends-at-once-with-ok-held)
    def _(d):
        card(emu, d / 'c0.omsd', core)
        rc, _, hits, lines = boot(emu, b / 'main-emu.bin', d, 1, d / 'c0.omsd',
                                  f"ok:down s1 wait ok:up wait {st(ST['back'])}", W, task)
        e = [] if rc == 0 else [f'exit {rc} (boot1.log)']
        if not lines or len(lines) != 1:
            e.append(f'the body did not run with OK held: {lines}')
        return e

    @test('one-task-per-power-on')
    def _(d):
        card(emu, d / 'c0.omsd', core)
        rc, _, hits, lines = boot(emu, b / 'main-emu.bin', d, 1, d / 'c0.omsd',
                                  's1 wait s1 wait s1 wait', W, task)   # a half-press: 2 shutter events
        e = [] if rc == 0 else [f'exit {rc}']
        if len([h for h in hits if h['pc'] == W[0]]) < 2:
            e.append('the hook was not reached twice')
        if len(opened(hits, 'CORE.BIN')) != 1 or not lines or len(lines) != 1:
            e.append(f'CORE.BIN opened {len(opened(hits, "CORE.BIN"))} times, lines {lines}')
        return e

    @test('camera-image-runs-as-stock-in-om-emu')
    def _(d):
        card(emu, d / 'c0.omsd', core)
        rc, _, hits, lines = boot(emu, b / 'main.bin', d, 1, d / 'c0.omsd',
                                  f"s1 wait menu wait menu wait s1 wait expect:mem:{sc['sl_info'] + 4:x}={word(0)}",
                                  [f"{sc['h_live']:x}", f"{sc['h_ov']:x}", FOPEN], f"{sc['sl_task']:x}")
        e = [] if rc == 0 else [f'exit {rc}']
        if lines is not None or [h for h in hits if h['pc'] != FOPEN] or opened(hits, 'CORE.BIN'):
            e.append('the loader ran in om-emu (it does not run the start-up tasks)')
        return e

    # The hold (loader.s h_wait), called at its two hooks in the camera's image, up to the stock code it goes back to.
    # Its sleep, the task maker and live view's start are cut to their return, and counted.
    LIVE, TAKE_OVER = (0x60215b60, 0x60215b65), (0x6021920b, 0x60219211)
    SLEEP, LIVE_START, SECTIONS = 0x60031581, 0x6021609c, 0xa32de58c
    NONE, LOADER, OVER, DONE, PASSES = 0, 1, 2, 3, 300
    ALL, NOT_SIX = 0x3ff, 0x1f
    KEPT = dict(d2=0x22222222, d3=0x33333333, a2=0x66666666, a3=0x77777777)

    def ncall(d, *spec, tokens=''):             # direct calls in the camera's image -> (the record, errors)
        (d / 'spec.json').write_text(json.dumps(spec))
        card(emu, d / 'c0.omsd', None)
        r = node(DRIVER, emu, b / 'main.bin', d / 'c0.omsd', d / 'boot.json', d / 'c1.omsd', f'wait {tokens} ncall', env={
            **os.environ, 'OM_EMU_MODEL': 'E147', 'NV_FILE': str(d / 'nv.bin'), 'NCALL': str(d / 'spec.json'),
            'NOUT': str(d / 'out.json')})
        (d / 'boot.log').write_text(r.stdout + r.stderr)
        if r.returncode or not (d / 'out.json').exists():
            return None, [f'exit {r.returncode} (boot.log)']
        return json.loads((d / 'out.json').read_text()), []

    def hold(name, site, want, tokens='', st=NONE, sections=ALL, in_time=True, empty=False):
        # want: (sleeps, loader tasks made, live view starts, h_st at the end)
        @test(name)
        def _(d):
            img = (b / 'main.bin').read_bytes()
            limit = img.index(bytes.fromhex('fcc8') + struct.pack('<I', 0x7fffffff - 3000000), sc['h_wait'] - BASE) + BASE + 2
            spec = [dict(name=name, pc=site[0], stop=[site[1]], max=200000, regs=KEPT, count=[SLEEP, sc['sl_hook'], LIVE_START],
                         mem=[[SLEEP, 'dfb010'], [sc['sl_hook'], 'dff020'], [LIVE_START, 'df0004'], [SECTIONS, word(sections)],
                              [sc['h_st'], word(st)], [limit, word(0 if in_time else 0x7fffffff)],
                              [PORTS, f'{EMPTY if empty else 0:02x}']],
                         read=[[sc['h_st'], 4]],
                         restore=[[x, img[x - BASE:x - BASE + 3].hex()] for x in (SLEEP, sc['sl_hook'], LIVE_START)]
                         + [[SECTIONS, word(ALL)]])]
            rec, e = ncall(d, *spec, tokens=tokens)
            if e:
                return e
            o, sp = rec['out'][0], int(rec['SP'], 16)
            regs = {k: int(x, 16) for k, x in o['regs'].items()}
            e = []
            if regs['pc'] != site[1]:
                e.append(f"stopped at {regs['pc']:#x}, not back in the stock code")
            got = (*o['count'], int.from_bytes(bytes.fromhex(o['mem'][0]), 'little'))
            if got != want:
                e.append(f'(sleeps, tasks made, live view starts, h_st) {got}, not {want}')
            if regs['sp'] != sp or any(regs[k] != x for k, x in KEPT.items()):
                e.append(f'registers changed: {o["regs"]}')
            return e

    hold('hold-ends-by-itself-when-the-loader-never-answers', TAKE_OVER, (PASSES, 1, 0, DONE))
    hold('hold-ends-by-itself-with-section-6-never-in', TAKE_OVER, (PASSES, 0, 0, OVER), sections=NOT_SIX)
    hold('hold-ends-on-the-clock', TAKE_OVER, (0, 1, 0, DONE), in_time=False)
    hold('hold-ends-at-once-with-ok-held', TAKE_OVER, (0, 1, 0, DONE), 'ok:down')
    hold('hold-ends-at-once-with-no-card', LIVE, (0, 0, 1, OVER), sections=NOT_SIX, empty=True)
    hold('hold-makes-no-second-loader-task', TAKE_OVER, (PASSES, 0, 0, DONE), st=LOADER)
    hold('hold-over-early-makes-the-loader-task-later', TAKE_OVER, (0, 1, 0, DONE), st=OVER)
    hold('hold-over-goes-straight-on', TAKE_OVER, (0, 0, 0, DONE), st=DONE)
    hold('hold-over-starts-live-view-once', LIVE, (0, 0, 1, DONE), st=DONE)
    hold('hold-ending-by-itself-starts-live-view-once', LIVE, (PASSES, 1, 1, DONE))

    # The start's event at stock's early card mount (loader.s ev_first):
    # (event, power switch on) -> (where stock goes on, the event it gets there, h_st)
    START_EVENT, EVENT_SITE, SWITCH_OFF = 0xa32d9c98, 0x60219e22, 0x01
    EVENT_CHECK, EARLY_MOUNT = 0x60219e29, 0x60219e5e      # stock's own look at the event; past it and the switch
    POWER, CARD, COLD, USB = 12, 0x1506, 0x1000001, 0x1000002
    for name, event, on, want in (('power-switch-start-is-held', POWER, True, (EVENT_CHECK, POWER, NONE)),
                                  ('power-switch-off-again-is-not-held', POWER, False, (EVENT_CHECK, POWER, OVER)),
                                  ('card-put-in-start-mounts-the-card', CARD, True, (EARLY_MOUNT, CARD, NONE)),
                                  ('card-put-in-switched-off-mounts-the-card', CARD, False, (EARLY_MOUNT, CARD, NONE)),
                                  ('new-battery-start-mounts-the-card', COLD, True, (EARLY_MOUNT, COLD, NONE)),
                                  ('new-battery-switched-off-mounts-the-card', COLD, False, (EARLY_MOUNT, COLD, NONE)),
                                  ('start-without-an-early-mount-is-not-held', USB, True, (EVENT_CHECK, USB, OVER))):
        @test(name)
        def _(d, event=event, on=on, want=want):
            rec, e = ncall(d, dict(name=name, pc=EVENT_SITE, stop=[EVENT_CHECK, EARLY_MOUNT], max=200000, regs=KEPT,
                                   mem=[[START_EVENT, word(event)], [sc['h_st'], word(NONE)],
                                        [PORTS, f'{0 if on else SWITCH_OFF:02x}']], read=[[sc['h_st'], 4]]))
            if e:
                return e
            o, sp = rec['out'][0], int(rec['SP'], 16)
            regs = {k: int(x, 16) for k, x in o['regs'].items()}
            got = (regs['pc'], regs['d0'], int.from_bytes(bytes.fromhex(o['mem'][0]), 'little'))
            e = [] if got == want else [f'(goes on at, event, h_st) {got}, not {want}']
            if regs['sp'] != sp or any(regs[k] != x for k, x in KEPT.items() if k != 'd2'):      # stock sets d2 next
                e.append(f'registers changed: {o["regs"]}')
            return e

    @test('loader-never-reads-the-sub-processor')
    def _(d):
        # Stock start-up asks key_state for the card switch and never reads its register there.
        return [f'{n}: an address in {SUB_CPU:#x}0000' for n in ('ext1.bin', 'hold.bin')
                if struct.pack('<H', SUB_CPU) in (b / n).read_bytes()]

    names = a.only or list(tests)
    fails = 0
    root = Path(tempfile.mkdtemp(prefix='sdload-', dir=b))
    for n in names:
        d = root / n
        d.mkdir()
        errs = tests[n](d)
        print(f"{'FAIL' if errs else 'pass'} {n}" + (': ' + '; '.join(errs) if errs else ''))
        fails += bool(errs)
    print(f'{len(names) - fails} pass, {fails} FAIL ({root})')
    sys.exit(1 if fails else 0)


if __name__ == '__main__':
    main()
