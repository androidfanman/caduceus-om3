#!/usr/bin/env python3
"""Reads OM3MOD/CADDUMP.BIN (trace.s tr_dump, #301): what each camera task waits for and its call chain.

usage: caddump.py CADDUMP.BIN [--all]     needs OM3_MAIN (the decoded main block). Without --all: tasks whose call chain
touches the photo code (0x60450000..0x60620000) or ours. A return address counts only right after a call
instruction. In our own code (not in OM3_MAIN) any address counts.
"""
import os, struct, sys
BASE, PHOTO = 0x60021020, ((0x60450000, 0x60620000), (0x60f49800, 0x60fbd000))
WAITS = {1: 'sleep', 2: 'delay', 4: 'semaphore', 8: 'event flag', 0x40: 'mailbox', 0x80: 'mutex', 0x100: 'message send',
         0x200: 'message receive', 0x2000: 'memory pool'}


def after_call(b, v):
    i = v - BASE
    return 7 <= i < len(b) and (b[i - 7] == 0xdd or b[i - 5] == 0xcd or b[i - 6:i - 4] == b'\xfc\xff'
                                or b[i - 4:i - 2] == b'\xfa\xff' or (b[i - 2] == 0xf0 and b[i - 1] & 0xfc == 0xf0))


def records(d):
    at = 0
    while at + 8 <= len(d):
        a, n = struct.unpack_from('<II', d, at)
        if not n:
            return
        yield a, d[at + 8:at + 8 + n][:n & ~3]
        if at + 8 + n > len(d):
            break
        at += 8 + n
    print('the dump is cut off')


def main():
    d, b = open(sys.argv[1], 'rb').read(), open(os.environ['OM3_MAIN'], 'rb').read()
    show_all, task, tasks = '--all' in sys.argv, None, False      # task: (its stack pointer, its line) until its stack comes
    for a, r in records(d):
        w = struct.unpack(f'<{len(r) // 4}I', r[:len(r) & ~3])
        if task and task[0] & 0x1fffffff == a & 0x1fffffff:
            chain = [v for v in w if after_call(b, v) or PHOTO[1][0] <= v < PHOTO[1][1]]
            if show_all or any(lo <= v < hi for v in chain for lo, hi in PHOTO):
                print(task[1] + '\n    ' + ' '.join(f'{v:08x}' for v in chain[:40]))
            task = None
            continue
        if task and show_all:
            print(task[1] + '\n    no stack in the dump')
        task = None
        if a == 0xa0fe2300 and len(w) == 4 + 6 * 128:
            n = w[1] if w[0] == 0x31425254 else 0
            print(f'trace: {n} events' if n else 'trace: none')
            for k in range(max(0, n - 128), n):
                e = w[4 + 6 * (k & 127):][:6]
                print(f'  {e[0] >> 16:5} ev {e[0] & 255} cpu {e[0] >> 8 & 255} up {(0x7fffffff - e[1]) / 1e6:10.3f} s  '
                      f'{e[2]:08x} {e[3]:08x} {e[4]:08x} tex {e[5]:08x}')
        elif len(r) == 16 and r[4:] == b'UPTM' * 3:
            print(f'dump made at {(0x7fffffff - w[0]) / 1e6:.3f} s')
        elif tasks and len(r) == 128:
            why = w[3] >> 16
            task = (w[6], f'task {w[4] & 0xffff} at {a:08x}: state {w[3] & 0xffff:#x} waits for {WAITS.get(why, hex(why))} '
                          f'entry {w[19]:08x} block {" ".join(f"{x:x}" for x in w[:19])}')
        elif len(r) == 800:                                       # a CPU's task table: its tasks' blocks (128 bytes) follow
            tasks = True
            print(f'{a:08x}: task table, {sum(x > 0 for x in w)} set')
        else:
            print(f'{a:08x}: ' + ' '.join(f'{x:x}' for x in w[:48]))
    if task and show_all:
        print(task[1] + '\n    no stack in the dump')


main()
