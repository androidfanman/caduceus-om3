#!/usr/bin/env python3
"""Caduceus from the SD card: build the flashed loader (loader.s) into the official OM-3 1.1 firmware, and a card body.

The firmware it makes is stock 1.1 plus loader.s only: the 5-byte hook at FastEndCb, the hook body and loader task in
the section-1 tail, the loader's state in the section-4 tail, and the main component's checksum. Nothing else of
Caduceus is flashed. The card file CORE.BIN (header + a self-relocating body) is made from BODY (default probe.s).

usage: build_sd.py --stock OLY_E_147_1100_0000_0000.BIN --toolchain BINUTILS_BUILD_DIR --out NEW_DIR [--body SRC]

Outputs in NEW_DIR: E1479999.BIN (the camera's firmware), main.bin (its decoded main block), main-emu.bin (the same
loader hooked on the shutter handler, for om-emu, which does not run FastEndCb; never for a camera), CORE.BIN,
build.json (sha256s, sizes, the loader's symbols), loader.elf, loader-emu.elf.

CORE.BIN, loader ABI 1 (loader.s): +0 'OM3C', +4 u16 1, +6 u16 32, +8 body length, +12 sum of the body's 32-bit words,
+16 entry offset, +20 0x01471100, +24 8 x 0, +32 the body: [code | relocations], its +8 relocation count, +12 code
length; relocation p | 0x80000000: the field moves with the block, p: against it (a PC-relative call out of it).
"""
import argparse, hashlib, json, struct, subprocess, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from oe_container import parse, encode, wordsum

STOCK_SHA = '8c133084414533159f587bf46bfb4152714c4074312a47c8d8503e33d605696d'
MAIN_SHA = '5e8d376e9111a44ac0352f26030d7c1b17026d42c45f3600cfa02a0e8c5b7d59'
BASE = 0x60021020
EXT1 = (0x6031e920, 0x6031eff0)     # section-1 tail (FF from 0x6031e910, end 0x6031f000), as editor.ld
EXT4 = (0x60a8f100, 0x60a8f7f0)     # section-4 tail (FF from 0x60a8f088, end 0x60a8f800)
SITE = (0x60217eab, bytes.fromhex('cf20f8fefc'))        # FastEndCb: movm [a2],(sp); add -4,sp
SITE_EMU = (0x60415216, bytes.fromhex('cd2d01f024'))    # the shutter handler: call trig,[d2,d3,a2,a3],36
FW = {                               # firmware 1.1 addresses (editor.ld's, camera-used, and loader.s's notes)
    'fe_back': 0x60217eb0, 'trig': 0x60415343, 'trig_resume': 0x6041521b,
    'sdl_heap_alloc': 0x60dd92e0, 'sdl_heap_tag': 0x60de941d, 'sdl_task_create': 0x6004da3f,
    'sdl_task_start': 0x60030899, 'sdl_dly_tsk': 0x60031581, 'sdl_ext_tsk': 0x60031808,
    'key_state': 0x601780e5, 'malloc': 0x60024068, 'free': 0x6002409a,
    'OS_FOPEN': 0x608d4d22, 'OS_FREAD': 0x608d4eb7, 'OS_FCLOSE': 0x608d4d2b, 'fwrite': 0x608d4da9,
    'OS_FSEEK': 0x608d4fb1, 'OS_FTELL': 0x608d4f47,
    'LOCK': 0x60075f73, 'UNLOCK': 0x60075fbc, 'FLUSH': 0x60070e69}   # editor.ld's (camera-used by v0.41)
FB_L1, FB_L2 = 0x10000000, 0x12345670
MAGIC, ABI, FWID = 0x43334d4f, 0x00200001, 0x01471100
BODY_MAX = 16384


def run(*a):
    subprocess.run([str(x) for x in a], check=True)


def tc(t, n):
    return Path(t) / {'as': 'gas/as-new', 'ld': 'ld/ld-new', 'objcopy': 'binutils/objcopy', 'nm': 'binutils/nm-new'}[n]


def syms_of(t, elf):
    nm = subprocess.run([tc(t, 'nm'), elf], capture_output=True, text=True, check=True).stdout
    return {l.split()[2]: int(l.split()[0], 16) for l in nm.splitlines() if len(l.split()) == 3}


def loader(t, out, m, emu):
    """assemble and link loader.s; write its hook and tails into m (a bytearray of the main block) -> symbols"""
    tag = '-emu' if emu else ''
    site, stock = SITE_EMU if emu else SITE
    o = lambda a: a - BASE
    assert bytes(m[o(site):o(site) + 5]) == stock, ('hook site', hex(site))
    lds = out / f'loader{tag}.ld'
    lds.write_text('SECTIONS {\n  .hook_fe 0x%x : { *(.hook_fe) }\n  .ext1 0x%x : { *(.ext1) }\n'
                   '  .ext4 0x%x : { *(.ext4) }\n  /DISCARD/ : { *(.text) *(.data) *(.bss) }\n}\n' % (site, EXT1[0], EXT4[0]))
    run(tc(t, 'as'), *(['--defsym', 'EMU=1'] if emu else []), '-o', out / f'loader{tag}.o', HERE / 'loader.s')
    run(tc(t, 'ld'), '-T', lds, *[f'--defsym={k}={v:#x}' for k, v in FW.items()], '-o', out / f'loader{tag}.elf',
        out / f'loader{tag}.o')
    sy = syms_of(t, out / f'loader{tag}.elf')
    for sec, lo, hi in (('.hook_fe', site, site + 5), ('.ext1', *EXT1), ('.ext4', *EXT4)):
        b = out / f'{sec[1:]}{tag}.bin'
        run(tc(t, 'objcopy'), '-O', 'binary', '-j', sec, out / f'loader{tag}.elf', b)
        blob = b.read_bytes()
        assert lo + len(blob) <= hi, (sec, len(blob), hi - lo)
        if sec != '.hook_fe':
            assert set(m[o(lo):o(lo) + len(blob)]) <= {0xff}, (sec, 'not free in the stock image')
        else:
            assert len(blob) == 5 and blob[0] == 0xdc, ('the hook must be one 5-byte jmp', blob.hex())
        m[o(lo):o(lo) + len(blob)] = blob
    return sy


def body(t, out, src, stock_main):
    """the card body: src linked at two bases, its moving fields listed (as build.py's link_block) -> bytes"""
    run(tc(t, 'as'), '-o', out / 'body.o', src)
    imgs, xs = [], None
    for L in (FB_L1, FB_L2):
        d = {**FW, 'FB_LINK': L}
        run(tc(t, 'ld'), '-Ttext', hex(L), '-e', '_start', *[f'--defsym={k}={v:#x}' for k, v in d.items()],
            '-o', out / f'body{L:x}.elf', out / 'body.o')
        run(tc(t, 'objcopy'), '-O', 'binary', '-j', '.text', out / f'body{L:x}.elf', out / f'body{L:x}.bin')
        imgs.append((out / f'body{L:x}.bin').read_bytes())
        if xs is None:
            xs = {k: v - L for k, v in syms_of(t, out / f'body{L:x}.elf').items() if v >= L}
    a, b = imgs
    assert len(a) == len(b)
    delta = (FB_L2 - FB_L1) & 0xffffffff
    rel, i = [], 0
    while i < len(a):
        if a[i] == b[i]:
            i += 1
            continue
        for p in range(max(0, i - 3), i + 1):
            if p + 4 > len(a):
                continue
            dd = (struct.unpack_from('<I', b, p)[0] - struct.unpack_from('<I', a, p)[0]) & 0xffffffff
            if dd == delta:
                rel.append(p | 0x80000000)
                break
            if dd == (-delta) & 0xffffffff:
                rel.append(p)
                break
        else:
            raise SystemExit(f'body: unexplained difference at +{i:#x}')
        i = p + 4
    chk = bytearray(a)
    for e in rel:
        p, dd = e & 0x7fffffff, delta if e >> 31 else -delta
        struct.pack_into('<I', chk, p, (struct.unpack_from('<I', chk, p)[0] + dd) & 0xffffffff)
    assert bytes(chk) == b, 'body relocation check'
    n = xs['fb_end']
    assert n % 4 == 0 and len(a) >= n and not any(a[n:]), 'body: nothing after fb_end'
    code = bytearray(a[:n])
    struct.pack_into('<II', code, 8, len(rel), n)
    ids = 'pr_ids' if 'pr_ids' in xs else 'k_ids' if 'k_ids' in xs else None
    if ids:                                  # the firmware functions' first 8 bytes, from the stock image
        at = xs[ids]
        k = 0
        while True:
            fa = struct.unpack_from('<I', code, at + 12 * k)[0]
            if not (BASE <= fa < BASE + len(stock_main)):
                break
            assert not any(code[at + 12 * k + 4:at + 12 * k + 12])
            code[at + 12 * k + 4:at + 12 * k + 12] = stock_main[fa - BASE:fa - BASE + 8]
            k += 1
        assert k == {'pr_ids': 6, 'k_ids': 13}[ids], k
    blk = bytes(code) + b''.join(struct.pack('<I', e) for e in rel)
    assert len(blk) % 4 == 0 and 4 <= len(blk) <= BODY_MAX, len(blk)
    hdr = struct.pack('<IIIIII8x', MAGIC, ABI, len(blk), wordsum(blk), 0, FWID)
    return hdr + blk, dict(code=n, relocs=len(rel), symbols={k: hex(v) for k, v in xs.items()})


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--stock', required=True)
    ap.add_argument('--toolchain', required=True)
    ap.add_argument('--out', required=True)
    ap.add_argument('--body', default=str(HERE / 'probe.s'))
    ap.add_argument('--v041', help="v0.41's main.bin (firmware/build.py --out): also CADUCEUS.BIN and SDFULL.BIN")
    a = ap.parse_args()
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=False)
    raw = Path(a.stock).read_bytes()
    assert hashlib.sha256(raw).hexdigest() == STOCK_SHA, 'not the official OM-3 1.1 firmware file'
    comps = parse(raw)
    mc = comps[0]
    stock_main = mc['dec']
    assert hashlib.sha256(stock_main).hexdigest() == MAIN_SHA
    images = {}
    for emu in (False, True):
        m = bytearray(stock_main)
        sy = loader(a.toolchain, out, m, emu)
        images[emu] = (m, sy)
    m, sy = images[False]
    (out / 'main-emu.bin').write_bytes(bytes(images[True][0]))
    hdr, trl = mc['hdr'], bytearray(mc['trl'])
    struct.pack_into('<I', trl, 28, 0)
    struct.pack_into('<I', trl, 28, (-(wordsum(hdr) + wordsum(bytes(m)) + wordsum(bytes(trl)))) & 0xFFFFFFFF)
    pkg = hdr + encode(bytes(m)) + bytes(trl) + b''.join(c['hdr'] + c['enc'] + c['trl'] for c in comps[1:])
    again = parse(pkg)
    assert all(c['checksum_ok'] for c in again) and again[0]['dec'] == bytes(m) and len(pkg) == len(raw)
    assert all(again[i]['dec'] == comps[i]['dec'] for i in range(1, len(comps)))
    changed = [i for i, (x, y) in enumerate(zip(m, stock_main)) if x != y]
    (out / 'main.bin').write_bytes(bytes(m))
    (out / 'E1479999.BIN').write_bytes(pkg)
    core, info = body(a.toolchain, out, Path(a.body), stock_main)
    (out / 'CORE.BIN').write_bytes(core)
    card41 = None
    if a.v041:
        v41 = Path(a.v041).read_bytes()
        card41 = mk41(stock_main, v41, bytes(m))
        (out / 'CADUCEUS.BIN').write_bytes(card41['file'])
        (out / 'CADUCEUS-emu.BIN').write_bytes(mk41(stock_main, v41, bytes(images[True][0]))['file'])   # om-emu only
        (out / 'SDFULL.BIN').write_bytes(b'Caduceus SD: v0.41 full (hooks in). Remove this file for load only.\r\n')
    rep = dict(package_sha256=hashlib.sha256(pkg).hexdigest(), main_sha256=hashlib.sha256(bytes(m)).hexdigest(),
               core_sha256=hashlib.sha256(core).hexdigest(), core_bytes=len(core),
               main_bytes_changed=len(changed), main_changed_ranges=ranges(changed),
               body=dict(src=Path(a.body).name, **info),
               loader={k: hex(v) for k, v in sy.items() if k.startswith(('sl', 'ext'))},
               loader_emu={k: hex(v) for k, v in images[True][1].items() if k.startswith('sl_')})
    if card41:
        rep['caduceus_bin'] = {k: v for k, v in card41.items() if k != 'file'}
    (out / 'build.json').write_text(json.dumps(rep, indent=1))
    print(f'E1479999.BIN {rep["package_sha256"]}: {len(changed)} bytes of the main block differ from stock, '
          f'in {rep["main_changed_ranges"]}')
    print(f'CORE.BIN {len(core)} bytes {rep["core_sha256"]}')


V041_MAIN_SHA = '2d157a93f0c3d73ba653921e00ec6ba7c25ab253f13113a1d6950983913d2b7a'   # releases/v0.41 (6cd92c53...)
END_WORDS = (0x60045e94, 0x60045e9c)          # the loader's section 4 and section 6 end words (mov imm32 at -2)
TAILS = [EXT1, EXT4, (0x607187a8, 0x60718800), (0x6081fe10, 0x60820000), (0x60adb5b0, 0x60adb800),
         (0x60f49590, 0x60f49800), (0x6164afd0, 0x6164b000), (0x617e45f0, 0x617e4800), (0x619a9670, 0x619a9800),
         (0x61aa4300, 0x61aa4800)]           # editor.ld's .ext1 .. .ext10 to each section's loaded end


def mk41(stock, v41, cam):
    """CADUCEUS.BIN (v41.s): v0.41's main block as blocks + a patch list over cam (stock 1.1 + the loader, as the
    camera has it in memory: its hook site is one more record, back to what v0.41 has there)"""
    assert hashlib.sha256(v41).hexdigest() == V041_MAIN_SHA, 'not the v0.41 release main block'
    o = lambda a: a - BASE
    u32 = lambda b, a: struct.unpack_from('<I', b, o(a))[0]
    blocks, skip = [], set()
    for w in END_WORDS:
        lo, hi = u32(stock, w), u32(v41, w)
        assert hi > lo and u32(cam, w) == lo, hex(w)
        blocks.append((lo, hi))
        skip.update(range(o(w), o(w) + 4))
    inblk = lambda i: any(o(lo) <= i < o(hi) for lo, hi in blocks)
    recs = []                                  # (address, kind, new, expected)
    for k, (lo, hi) in enumerate(TAILS):
        d = [i for i in range(o(lo), o(hi)) if v41[i] != cam[i]]
        if k < 2:                              # .ext1 / .ext4: the loader's own, written whole
            recs.append((lo, 2, v41[o(lo):o(hi)], None))
            continue
        assert set(cam[o(lo):o(hi)]) <= {0xff}, hex(lo)
        if d:
            recs.append((lo, 2, v41[o(lo):d[-1] + 1], None))
    tail = lambda i: any(o(lo) <= i < o(hi) for lo, hi in TAILS)
    diff = [i for i in range(len(cam)) if cam[i] != v41[i] and not inblk(i) and i not in skip and not tail(i)]
    runs = []
    for i in diff:
        if runs and i - runs[-1][1] <= 4:
            runs[-1][1] = i
        else:
            runs.append([i, i])
    for a, b in runs:
        recs.append((a + BASE, 3, v41[a:b + 1], cam[a:b + 1]))
    pl = bytearray()
    for a, kind, new, exp in recs:
        assert 0 < len(new) < 65536 and (exp is None) == (kind == 2)
        r = struct.pack('<IHBB', a, len(new), kind, 0) + new + (exp or b'')
        pl += r + bytes(-len(r) % 4)
    pl += bytes(8)
    # check: cam + blocks + records (kind 2, then 3) = v41 wherever the camera runs it (not the end words)
    sim = bytearray(cam)
    for lo, hi in blocks:
        sim[o(lo):o(hi)] = v41[o(lo):o(hi)]
    for want in (2, 3):
        for a, kind, new, exp in recs:
            if kind == want:
                assert exp is None or sim[o(a):o(a) + len(new)] == exp
                sim[o(a):o(a) + len(new)] = new
    bad = [i for i in range(len(sim)) if sim[i] != v41[i] and i not in skip]
    assert not bad, [hex(i + BASE) for i in bad[:8]]
    tab = b''.join(struct.pack('<IIII', lo, hi - lo, wordsum(v41[o(lo):o(hi)]), 0) for lo, hi in blocks)
    data = b''.join(v41[o(lo):o(hi)] for lo, hi in blocks)
    spo = 64 + len(tab) + len(data)
    total = spo + len(pl)
    hdr = struct.pack('<IIIIIIIII', 0x4b334d4f, 1, FWID, len(blocks), spo, len(pl), wordsum(bytes(pl)), total,
                      wordsum(tab)) + b'v0.41 6cd92c53'.ljust(28, b'\0')
    f = hdr + tab + data + bytes(pl)
    assert len(hdr) == 64 and len(f) == total
    k3 = [r for r in recs if r[1] == 3]
    return dict(file=f, sha256=hashlib.sha256(f).hexdigest(), bytes=len(f),
                blocks=[f'{lo:#x}..{hi:#x}' for lo, hi in blocks], block_bytes=len(data), patch_list_bytes=len(pl),
                tails=sum(1 for r in recs if r[1] == 2), patches=len(k3), patch_bytes=sum(len(r[2]) for r in k3))


def ranges(idx):
    rs = []
    for i in idx:
        if rs and i <= rs[-1][1] + 16:
            rs[-1][1] = i
        else:
            rs.append([i, i])
    return [f'{lo + BASE:#x}..{hi + BASE + 1:#x}' for lo, hi in rs]


if __name__ == '__main__':
    main()
