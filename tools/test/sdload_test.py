#!/usr/bin/env python3
"""Emulator tests for the SD-card loader (firmware/sdcard: loader.s, probe.s, build_sd.py).

usage: OM3_EMU=.../om-emu/emu python3 tools/test/sdload_test.py BUILD_DIR [--only NAME ...]

BUILD_DIR is build_sd.py's output. om-emu does not run the camera's start-up tasks, so the tests boot main-emu.bin:
the same loader on the shutter handler's call too (a half-press makes the task). The start-up hold (hold-*), the key
task, the start's event (ev_first, of_mark) and the power-off are called directly at their hooks. They check the loader's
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
H_DARK, H_GONE = 4, 8                           # awake with the switch off; live view started without our code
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
    # A start that is H_DARK (loader.s): the camera is awake with the switch off, and a card may come at any time.
    dark = f"wait poke:{se['h_st']:x}={word(H_DARK)} s1 "
    dark_done = f"expect:mem:{se['h_st']:x}={word(H_DARK + H_DONE)}"
    waiting = f"{st(2)} expect:mem:{se['h_st']:x}="
    MOUNTED = 0x30000

    def later(name, first, at_first, then, opens):
        @test(name)
        def _(d):                               # the card driver's state word: 0 (not mounted), then `then` pokes
            card(emu, d / 'c0.omsd', core)
            (d / 'main-emu.bin').write_bytes(driver_says(DCF_STATE, 0)())
            rc, _, hits, lines = boot(emu, d / 'main-emu.bin', d, 1, d / 'c0.omsd', f'{first} {WAITS} {WAITS} {at_first} {then}',
                                      W, task)
            e = [] if rc == 0 else [f'exit {rc} (boot1.log)']
            if len(opened(hits, 'CORE.BIN')) != opens or bool(lines) != bool(opens):
                e.append(f"CORE.BIN opened {len(opened(hits, 'CORE.BIN'))} times, lines {lines}")
            return e

    mount = f'poke:{info + 40:x}={word(MOUNTED)}'
    later('dark-start-waits-for-a-card-without-a-limit', dark, waiting + word(H_DARK + 1), '', 0)
    later('dark-start-loads-from-a-card-put-in-later', dark, waiting + word(H_DARK + 1),
          f"{mount} wait wait {st(ST['back'])} {dark_done}", 1)
    later('no-card-read-while-live-view-starts', dark.replace(word(H_DARK), word(H_GONE)), waiting + word(H_GONE + 1),
          f"{mount} wait wait {waiting}{word(H_GONE + 1)}", 0)

    @test('dark-start-with-a-card-without-caduceus-is-stock')
    def _(d):
        card(emu, d / 'c0.omsd', None)
        rc, _, _, _ = boot(emu, b / 'main-emu.bin', d, 1, d / 'c0.omsd', f"{dark} wait wait {st(ST['nofile'])} {tries(3)} {dark_done}", W, task)
        return [] if rc == 0 else [f'exit {rc} (boot1.log)']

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
    DARK, START_EVENT, SWITCH_OFF = H_DARK, 0xa32d9c98, 0x01
    POWER, CARD, COLD, USB = 12, 0x1506, 0x1000001, 0x1000002
    EV_2, EV_3 = 0x1223, 0x100                  # as loader.s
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

    def hold(name, site, want, tokens='', st=NONE, sections=ALL, in_time=True, empty=False,
             event=12, switch_on=True):
        # want: (sleeps, loader tasks made, live view starts, h_st at the end)
        @test(name)
        def _(d):
            img = (b / 'main.bin').read_bytes()
            limit = img.index(bytes.fromhex('fcc8') + struct.pack('<I', 0x7fffffff - 3000000), sc['h_wait'] - BASE) + BASE + 2
            spec = [dict(name=name, pc=site[0], stop=[site[1]], max=200000, regs=KEPT, count=[SLEEP, sc['sl_hook'], LIVE_START],
                         mem=[[SLEEP, 'dfb010'], [sc['sl_hook'], 'dff020'], [LIVE_START, 'df0004'], [SECTIONS, word(sections)],
                              [sc['h_st'], word(st)], [limit, word(0 if in_time else 0x7fffffff)],
                              [PORTS, f'{EMPTY * empty + SWITCH_OFF * (not switch_on):02x}'], [START_EVENT, word(event)]],
                         read=[[sc['h_st'], 4], [sc['ky_empty'], 4]],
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
            if o['mem'][1] != word(empty and not st & (GONE + OVER)):       # noted by the wait that looks at the slot
                e.append(f"ky_empty {o['mem'][1]}")
            if regs['sp'] != sp or any(regs[k] != x for k, x in KEPT.items()):
                e.append(f'registers changed: {o["regs"]}')
            return e

    GONE = H_GONE
    hold('hold-ends-by-itself-when-the-loader-never-answers', TAKE_OVER, (PASSES, 1, 0, GONE + DONE))
    hold('hold-ends-by-itself-with-section-6-never-in', TAKE_OVER, (PASSES, 0, 0, GONE + OVER), sections=NOT_SIX)
    hold('hold-ends-on-the-clock', TAKE_OVER, (0, 1, 0, GONE + DONE), in_time=False)
    hold('hold-ends-at-once-with-ok-held', TAKE_OVER, (0, 1, 0, DONE), 'ok:down')
    hold('hold-ends-at-once-with-no-card', LIVE, (0, 0, 1, GONE), sections=NOT_SIX, empty=True)
    hold('hold-makes-no-second-loader-task', TAKE_OVER, (PASSES, 0, 0, GONE + DONE), st=LOADER)
    hold('hold-over-early-makes-the-loader-task-later', TAKE_OVER, (0, 1, 0, DONE), st=OVER)
    hold('hold-over-goes-straight-on', TAKE_OVER, (0, 0, 0, DONE), st=DONE)
    hold('hold-over-starts-live-view-once', LIVE, (0, 0, 1, DONE), st=DONE)
    hold('hold-ending-by-itself-starts-live-view-once', LIVE, (PASSES, 1, 1, GONE + LOADER))
    # Without our code, the last hook decides: the switch off after a card change or a new battery is a dark start.
    off = dict(switch_on=False, empty=True)
    hold('card-taken-out-switched-off-is-a-dark-start', TAKE_OVER, (0, 1, 0, GONE + DARK + LOADER), st=GONE, event=CARD, **off)
    hold('new-battery-switched-off-is-a-dark-start', TAKE_OVER, (0, 1, 0, GONE + DARK + LOADER), event=COLD, **off)
    hold('card-change-switched-on-is-no-dark-start', TAKE_OVER, (0, 1, 0, GONE + DONE), st=GONE, event=CARD, empty=True)
    hold('power-switch-off-again-is-no-dark-start', TAKE_OVER, (0, 1, 0, GONE + DONE), st=GONE, **off)
    hold('dark-start-goes-straight-on', TAKE_OVER, (0, 0, 0, GONE + DARK + LOADER), st=GONE + DARK + LOADER, event=CARD, **off)
    hold('card-in-after-live-view-started-is-not-waited-for', TAKE_OVER, (0, 0, 0, GONE + DONE), st=GONE + LOADER)

    # The key task takes a change of the switches from its queue (loader.s ky_pop, ky_wait):
    # (key change, group, marked by h_ov, h_st) -> (sleeps, h_st). The change: the port before and after, a bit 0 = on, a
    # card is in.
    KEY_LOOP, KEY_BACK, KQ, KQ_WRITE, KQ_READ = 0x6017891c, 0x6017892f, 0xa32d9cc4, 0xa32d9d00, 0xa32d9d04
    OFF, NO_CARD, POWER_BIT, LEVER = 0x6f, 0x10, 0x01, 0x02
    ON, ON_EMPTY = (OFF, OFF - POWER_BIT), (OFF + NO_CARD, OFF + NO_CARD - POWER_BIT)
    CARD_COMES = (OFF + NO_CARD, OFF)
    AWAKE = GONE + DARK + LOADER
    COPY = 0x60178e9b                           # the queue routine's memcpy call (not in ncall's memory): one byte, in place
    for name, change, group, marked, st0, loaded, want in (
            ('switch-on-waits-for-our-code', ON, 0, 1, AWAKE, True, (1, AWAKE + OVER)),
            ('switch-on-goes-on-when-the-loader-never-answers', ON, 0, 1, AWAKE, False, (PASSES, AWAKE + OVER)),
            ('switch-on-without-a-card-goes-on-at-once', ON_EMPTY, 0, 1, AWAKE, False, (0, AWAKE + OVER)),
            ('switch-on-with-our-code-in-goes-on-at-once', ON, 0, 1, AWAKE + OVER, False, (0, AWAKE + OVER)),
            ('switch-on-together-with-a-card-goes-on-at-once', (OFF + NO_CARD, OFF - POWER_BIT), 0, 1, AWAKE, False, (0, AWAKE + OVER)),
            ('card-put-in-goes-on-at-once', CARD_COMES, 0, 1, AWAKE, False, (0, AWAKE)),
            ('card-put-in-with-a-lever-on-goes-on-at-once', tuple(x - LEVER for x in CARD_COMES), 0, 1, AWAKE, False, (0, AWAKE)),
            ('switch-off-goes-on-at-once', ON[::-1], 0, 1, AWAKE, False, (0, AWAKE)),
            ('other-keys-go-on-at-once', ON, 1, 1, AWAKE, False, (0, AWAKE)),
            ('other-keys-note-no-empty-slot', ON_EMPTY, 1, 1, AWAKE, False, (0, AWAKE)),
            ('key-task-of-a-normal-start-is-left-alone', ON, 0, 0, LOADER, False, (0, LOADER)),
            ('key-task-before-section-4-is-in', ON, 0, 0, None, False, (0, None)),
            ('card-taken-out-is-noted', (OFF - POWER_BIT, OFF + NO_CARD - POWER_BIT), 0, 0, LOADER, False, (0, LOADER)),
            ('key-task-with-an-empty-queue', None, 0, 1, AWAKE, False, (0, AWAKE))):
        @test(name)
        def _(d, change=change, group=group, marked=marked, st0=st0, loaded=loaded, want=want):
            old, value = change or (0, None)
            img = (b / 'main.bin').read_bytes()
            hold_at, hold_end = sc['h_live'], sc['h_end']
            at = img.index(struct.pack('<I', sc['h_st'] + 0x40000000) + bytes([OVER]), sc['h_wait'] - BASE)
            sleep = (img[at - 2:at + 5] if loaded else b'') + bytes.fromhex('dfb010')      # bset H_OVER,(h_st); ret
            mem = [[SLEEP, sleep.hex()], [KQ_READ, word(KQ)], [KQ_WRITE, word(KQ if value is None else KQ + 4)],
                   [KQ, bytes([value or 0, 0, 1, group]).hex()], [sc['ky_dark'], word(marked)],
                   [PORTS, f'{old:02x}'], [COPY, 'f045f054cbcbcb']]
            mem += [[hold_at, 'ff' * (hold_end - hold_at)]] if st0 is None else [[sc['h_st'], word(st0)]]
            rec, e = ncall(d, dict(name=name, pc=KEY_LOOP, stop=[KEY_BACK], max=200000, regs=KEPT, count=[SLEEP], mem=mem,
                                   read=[[sc['h_st'], 4], [KQ_READ, 4], [sc['ky_empty'], 4]],
                                   restore=[[SLEEP, img[SLEEP - BASE:SLEEP - BASE + len(sleep)].hex()], [COPY, img[COPY - BASE:COPY - BASE + 7].hex()]]))
            if e:
                return e
            o, sp = rec['out'][0], int(rec['SP'], 16)
            regs = {k: int(x, 16) for k, x in o['regs'].items()}
            state = int.from_bytes(bytes.fromhex(o['mem'][0]), 'little')
            got = (o['count'][0], None if st0 is None else state)
            e = [] if got == want else [f'(sleeps, h_st) {got}, not {want}']
            if regs['pc'] != KEY_BACK or regs['d0'] & 0xff != (value is None):
                e.append(f"at {regs['pc']:#x} with d0 {regs['d0']:#x}")
            if o['mem'][2] != word(value is not None and group == 0 and bool(value & NO_CARD)):
                e.append(f"ky_empty {o['mem'][2]}")
            if o['mem'][1] != word(KQ if value is None else KQ + 4):
                e.append(f"the queue's read pointer: {o['mem'][1]}")
            if (regs['sp'], regs['d2'], regs['d3'], regs['a2'], regs['a3']) != (sp, 0, sp + 5, sp + 8, sp + 4):
                e.append(f'registers changed: {o["regs"]}')
            return e

    # The start's event at stock's early card mount (loader.s ev_first):
    # (event, power switch on) -> (where stock goes on, the event it gets there, h_st)
    EVENT_SITE = 0x60219e22
    EVENT_CHECK, EARLY_MOUNT = 0x60219e29, 0x60219e5e      # stock's own look at the event; past it and the switch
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

    # The power-off taken back (loader.s h_again): (h_st, the slot was empty in this start, a card is in now, the key) -> a restart?
    OFF_SITE, OFF_BACK, RESTART, CARD_OFF = 0x60066966, 0x6006696b, 0x6007a4c2, 0x60046355
    KEPT_GET, KEPT_SET, AGAIN, HALF_PRESS, PWR_KEPT = 0x60070ce0, 0x60070cd2, 0x0cad0000, 0x87, 4
    for name, state, was_empty, card_in, key, want in (
            ('card-put-in-at-the-power-off-restarts', GONE + DONE, 1, True, POWER, True),
            ('card-put-in-at-the-power-off-restarts-event-2', GONE + DONE, 1, True, EV_2, True),
            ('card-put-in-at-the-power-off-restarts-event-3', GONE + DONE, 1, True, EV_3, True),
            ('card-put-in-switched-off-restarts', GONE + DONE, 1, True, CARD, True),
            ('power-off-taken-back-by-another-key-is-stock', GONE + DONE, 1, True, HALF_PRESS, False),
            ('power-off-taken-back-with-an-empty-slot-is-stock', GONE + DONE, 1, False, POWER, False),
            ('power-off-taken-back-with-the-same-card-is-stock', DONE, 0, True, POWER, False),
            ('power-off-taken-back-while-the-loader-waits-is-stock', AWAKE, 1, True, POWER, False)):
        @test(name)
        def _(d, state=state, was_empty=was_empty, card_in=card_in, key=key, want=want):
            img = (b / 'main.bin').read_bytes()
            kept = {**KEPT, 'a2': key}
            rec, e = ncall(d, dict(name=name, pc=OFF_SITE, stop=[OFF_BACK, RESTART], max=200000, regs=kept,
                                   count=[SLEEP, CARD_OFF, KEPT_SET],
                                   mem=[[SLEEP, 'dfb010'], [CARD_OFF, 'dfc00c'], [KEPT_SET, 'de0000'], [sc['h_st'], word(state)],
                                        [sc['ky_empty'], word(was_empty)], [PORTS, f'{0 if card_in else EMPTY:02x}']], read=[],
                                   restore=[[x, img[x - BASE:x - BASE + 3].hex()] for x in (SLEEP, CARD_OFF, KEPT_SET)]))
            if e:
                return e
            o, sp = rec['out'][0], int(rec['SP'], 16)
            regs = {k: int(x, 16) for k, x in o['regs'].items()}
            got = (regs['pc'], regs['d0'], *o['count'])         # d0: the mark, or what stock tells the drivers next
            exp = (RESTART, AGAIN + key, 1, 1, 1) if want else (OFF_BACK, PWR_KEPT, 0, 0, 0)
            e = [] if got == exp else [f'(goes on at, d0, sleeps, card driver told, mark set) {got}, not {exp}']
            if regs['sp'] != sp - 4 * want or any(regs[k] != x for k, x in kept.items()):
                e.append(f'registers changed: {o["regs"]}')
            return e

    # The start's event (loader.s of_mark): (event, the word kept through the restart) -> event
    RESET, FOUND, FOUND_NEXT = 0x1000002, 0x6017a5bc, 0x6017a5c3
    for name, event, kept_word, want in (('our-restart-is-a-switch-on', RESET, AGAIN + POWER, POWER),
                                         ('our-restart-by-a-card-is-a-card-start', RESET, AGAIN + CARD, CARD),
                                         ('restart-after-a-crash-keeps-its-event', RESET, 0, RESET),
                                         ('switch-on-keeps-its-event', POWER, AGAIN + CARD, POWER)):
        @test(name)
        def _(d, event=event, kept_word=kept_word, want=want):
            img = (b / 'main.bin').read_bytes()
            rec, e = ncall(d, dict(name=name, pc=FOUND, stop=[FOUND_NEXT], max=200000, regs={**KEPT, 'd0': 0}, count=[KEPT_SET],
                                   mem=[[START_EVENT, word(event)], [KEPT_GET, 'fccc' + word(kept_word) + 'de0000'],
                                        [KEPT_SET, 'de0000']], read=[[START_EVENT, 4]],
                                   restore=[[x, img[x - BASE:x - BASE + 9].hex()] for x in (KEPT_GET, KEPT_SET)]))
            if e:
                return e
            o, sp = rec['out'][0], int(rec['SP'], 16)
            regs = {k: int(x, 16) for k, x in o['regs'].items()}
            got = (int.from_bytes(bytes.fromhex(o['mem'][0]), 'little'), regs['d0'], *o['count'])
            e = [] if got == (want, 0, 1) else [f'(event, kept word cleared with, times) {got}, not {(want, 0, 1)}']
            if regs['sp'] != sp or any(regs[k] != x for k, x in KEPT.items()):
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
