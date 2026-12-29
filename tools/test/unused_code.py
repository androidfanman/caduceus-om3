"""Finds routines and data of ours in a build that nothing reaches (#260). static_check.py runs it as `unused-code`.

A node is a named symbol in an .ext* section of p.elf, in the code block (xb.o, GUIDES.BIN) or in the card code file
(pb.o, CODE.BIN), with the bytes up to the next one. A node is reached from:
- a hook, or a changed stock byte that holds or calls its address,
- a block's header (its entry jumps, up to its relocation count),
- a reached node: a relocation, an address build.py wrote into it, or its code running on into the next label.

It does not see code that is called but does nothing, nor code after a `ret` with no label of its own. It reports data
that is read only by its distance from the label before it: look for that before you remove anything, then read the data
by its own label, or drop that label when the two are one block. The grain's Cb / Cr gains were removed for this reason
once, and only the emulator suite caught it.
"""
import bisect, collections, re, struct

R_32, SHT_PROGBITS, SHT_RELA, SHT_SYMTAB, SHF_ALLOC, STT_SECTION, STT_FILE = 1, 1, 4, 2, 2, 3, 4
SHN_LORESERVE = 0xff00
CACHED = 0x40000000                       # address distance between RAM's cached and uncached views
BLOCKS = (('xb', 'xb10000000.elf'), ('pb', 'pb10000000.elf'))      # object, and its link with the firmware's symbols
EXT = '.ext'

# Reached in a way the check cannot see, or kept on purpose: node -> reason.
_COPIED = 'the arrow menu made from it is copied into ds_buf while building (build.py arrow keys, then dial_swap_menu)'
REVIEWED = {
    'ar_list': _COPIED, 'ar_lab': _COPIED,
}

STOP = re.compile(r'(ret|retf|rets|jmp|bra|rti)\b')
LABEL = re.compile(r'\s*([A-Za-z_\\][\w\\]*)\s*:')
NOT_A_STATEMENT = re.compile(r'\.(balign|if|else|elseif|endif|set|globl|include)')


class Obj:
    """An ELF file's sections (type, address, offset, size, link, info, name), symbols (name, value, section, type) and
    loaded sections with contents (name -> address, size, offset)."""
    def __init__(self, path):
        d = self.data = path.read_bytes()
        shoff, = struct.unpack_from('<I', d, 0x20)
        entsize, num, strndx = struct.unpack_from('<HHH', d, 0x2e)
        raw = [struct.unpack_from('<10I', d, shoff + i * entsize) for i in range(num)]
        self.secs = [(t, a, o, n, link, info, self._str(raw[strndx][4] + name))
                     for name, t, _, a, o, n, link, info, *_ in raw]
        self.loaded = {s[6]: (s[1], s[3], s[2]) for s, r in zip(self.secs, raw) if s[0] == SHT_PROGBITS and r[2] & SHF_ALLOC}
        self.syms = []
        for t, _, o, n, link, _, _ in self.secs:
            if t == SHT_SYMTAB:
                for p in range(o, o + n, 16):
                    name, value, _, kind, _, shndx = struct.unpack_from('<IIIBBH', d, p)
                    self.syms.append((self._str(self.secs[link][2] + name), value, shndx, kind & 15))

    def _str(self, p):
        return self.data[p:self.data.index(b'\0', p)].decode()

    def named(self, want):
        """(section, value, name) of the labels in the sections `want` picks by name."""
        return [(sh, v, n) for n, v, sh, k in self.syms if n and not n.startswith('.L') and 0 < sh < SHN_LORESERVE
                and k not in (STT_SECTION, STT_FILE) and want(self.secs[sh][6])]

    def relocs(self):
        """(section, offset, type, symbol, addend)"""
        for t, _, o, n, _, info, _ in self.secs:
            if t == SHT_RELA:
                for p in range(o, o + n, 12):
                    off, i, add = struct.unpack_from('<IIi', self.data, p)
                    yield info, off, i & 255, self.syms[i >> 8], add


class Places:
    """Nodes by address: `at` gives the node that holds an address."""
    def __init__(self, labels, ends):
        names = collections.defaultdict(list)
        for a, n in labels:
            names[a].append(n)
        self.addrs, self.ends = sorted(names), ends
        self.name = {a: '/'.join(sorted(names[a])) for a in names}

    def at(self, a):
        i = bisect.bisect_right(self.addrs, a) - 1
        if i < 0 or not any(lo <= self.addrs[i] and a < hi for lo, hi in self.ends):
            return None
        return self.name[self.addrs[i]]

    def sizes(self):
        for a, b in zip(self.addrs, self.addrs[1:] + [1 << 32]):
            end = next(hi for lo, hi in self.ends if lo <= a <= hi)
            yield self.name[a], a, min(b, end) - a


def expanded(text):
    """The lines of an assembly source, without comments and with its macros in place."""
    text = re.sub(r'/\*.*?\*/', lambda m: '\n' * m[0].count('\n'), text, flags=re.S)
    macros, body = {}, None

    def expand(line):
        label = LABEL.match(line)
        word = line[label.end() if label else 0:].split(None, 1)
        if not word or word[0] not in macros:
            yield line
            return
        if label:
            yield label[0]
        params, inner = macros[word[0]]
        args = dict(zip(params, re.split(r'\s*,\s*', word[1]) if len(word) > 1 else []))
        for x in inner:
            yield from expand(re.sub(r'\\(\w+)', lambda p: args.get(p[1], p[0]), x))

    for line in text.split('\n'):
        line = line.strip()
        if m := re.match(r'\.macro\s+(\w+)\s*(.*)', line):
            body = []
            macros[m[1]] = ([p.split('=')[0] for p in re.split(r'[,\s]+', m[2]) if p], body)
        elif line.startswith('.endm'):
            body = None
        elif body is not None:
            body.append(line)
        else:
            yield from expand(line)


def source_labels(text):
    """({(label, next label)}: code that runs on into the next label, {label}: marks a place and holds nothing)"""
    runs_on, empty, label, last = set(), set(), None, ''

    def close(after):
        if label and not last:
            empty.add(label)
        elif label and after and not last.startswith('.') and not STOP.match(last):
            runs_on.add((label, after))

    for line in expanded(text):
        if line.startswith('.section'):
            close(None)
            label, last = None, ''
            continue
        if m := LABEL.match(line):
            close(m[1])
            label, last, line = m[1], '', line[m.end():]
        line = re.sub(r'^\s*\d+:', '', line).strip()
        if line and not NOT_A_STATEMENT.match(line):
            last = line
    close(None)
    return runs_on, empty


Graph = collections.namedtuple('Graph', 'edges roots held')         # held: node -> (address or block offset, bytes)


def unreached(edges, roots):
    """The nodes of `edges` (node -> the nodes it reaches) that no root reaches."""
    seen, todo = set(), list(roots)
    while todo:
        n = todo.pop()
        if n not in seen:
            seen.add(n)
            todo += edges.get(n, ())
    return set(edges) - seen


def written_addresses(new, old, base, positions):
    """The addresses that the changed bytes at `positions` may hold: a 32-bit word, or the target of a 32-bit call
    or jump (call / jmp d32: from its 1-byte opcode; calls d32: from its 2-byte opcode)."""
    out = set()
    for q in {p - i for p in positions for i in range(4)}:
        if q < 2 or q + 4 > len(new) or new[q:q + 4] == old[q:q + 4]:
            continue
        v, = struct.unpack_from('<I', new, q)
        out.add(v)
        if new[q - 1] in (0xdc, 0xdd):
            out.add((base + q - 1 + v) & 0xffffffff)
        if new[q - 2:q] == b'\xfc\xff':
            out.add((base + q - 2 + v) & 0xffffffff)
    return out


def scan(build, main, main_base, site_positions, stock, sources):
    """The Graph of a build. `site_positions`: offsets of the changed bytes in `main` outside our own sections."""
    elf, obj = Obj(build / 'p.elf'), Obj(build / 'p.o')
    is_ext = lambda name: name.startswith(EXT)
    ranges = [(a, a + n) for _, a, _, n, _, _, name in elf.secs if is_ext(name) and not name.startswith('.rela')]
    ours = Places([(v, n) for _, v, n in elf.named(is_ext)], ranges)
    final = {n: v for n, v, sh, _ in elf.syms if n}
    edges = {n: set() for n in ours.name.values()}
    roots = set()

    def ours_at(v):
        return {n for a in (v, v - CACHED) if (n := ours.at(a))}

    # The linker shortens code, so an offset in p.o is placed from the label before it.
    starts = collections.defaultdict(list)
    for sh, v, n in obj.named(is_ext):
        starts[sh].append((v, final[n]))
    for v in starts.values():
        v.sort()

    def placed(sh, off):
        i = bisect.bisect_right(starts[sh], (off, 1 << 32)) - 1
        return None if i < 0 else starts[sh][i][1] + off - starts[sh][i][0]

    for sh, off, typ, (name, value, target, kind), add in obj.relocs():
        if name in final and kind != STT_SECTION:
            a = final[name]
        elif 0 < target < SHN_LORESERVE:
            a = placed(target, value + (add if kind == STT_SECTION else 0))
            add = 0 if kind == STT_SECTION else add
        else:
            continue
        if a is None:
            continue
        hit = ours_at(a) | (ours_at(a + add) if typ == R_32 else set())
        src = placed(sh, off) if is_ext(obj.secs[sh][6]) else None
        node = ours.at(src) if src is not None else None
        (edges[node] if node else roots).update(hit)

    # What build.py wrote: into our own sections (an edge from the node it lies in) and into the stock firmware (a root).
    for _, a, o, n, _, _, name in elf.secs:
        if is_ext(name):
            was, now = elf.data[o:o + n], main[a - main_base:a - main_base + n]
            for q in range(n - 3):
                if now[q:q + 4] != was[q:q + 4] and (hit := ours_at(struct.unpack_from('<I', now, q)[0])):
                    (edges[node] if (node := ours.at(a + q)) else roots).update(hit)
    for a in written_addresses(main, stock, main_base, site_positions):
        roots |= ours_at(a)

    known = {n: name for a, name in ours.name.items() for n in name.split('/')}
    sizes = list(ours.sizes())
    for tag, linked in BLOCKS:
        block, values = Obj(build / f'{tag}.o'), {n: v for n, v, *_ in Obj(build / linked).syms if n}
        labels = block.named(lambda name: name == '.text')
        text = next(i for i, s in enumerate(block.secs) if s[6] == '.text')
        size = block.secs[text][3]
        inside = Places([(v, f'{tag}:{n}') for _, v, n in labels], [(0, size)])
        for n in inside.name.values():
            edges[n] = set()
        header = next(v for _, v, n in labels if n == f'{tag}_nrel')
        roots |= {n for a, n in inside.name.items() if a <= header}
        for sh, off, typ, (name, value, target, kind), add in block.relocs():
            node = inside.at(off) if sh == text else None
            if node is None:
                continue
            if target == text:
                a = value + (add if kind == STT_SECTION or typ == R_32 else 0)
                edges[node] |= {n for x in (a, value) if (n := inside.at(x)) and not (kind == STT_SECTION and x == value)}
            elif name in values:
                edges[node] |= ours_at(values[name])
        for name in inside.name.values():
            for part in name.split('/'):
                known[part.split(':')[1]] = name
        sizes += list(inside.sizes())

    empty = set()
    for text in sources:
        runs_on, marks = source_labels(text)
        empty |= marks
        for a, b in runs_on:
            if a in known and b in known:
                edges[known[a]].add(known[b])
    # A place where a named end mark is all there is holds only alignment.
    marks = {n for n in edges if all(x in empty for x in n.split(':')[-1].split('/'))}
    return Graph(edges, roots, {n: (a, size) for n, a, size in sizes if size and n not in marks})


def problems(graph, reviewed=REVIEWED):
    """Failure strings: each unused node that is not reviewed, and each reviewed name that is no longer unused."""
    dead = unreached(graph.edges, graph.roots) & set(graph.held)
    stale = sorted(set(reviewed) - dead)
    dead = unreached(graph.edges, graph.roots | set(reviewed)) & set(graph.held)

    def before(n):
        a = graph.held[n][0]
        kind = n.rpartition(':')[0]
        near = [m for m in graph.held if m.rpartition(':')[0] == kind and graph.held[m][0] < a]
        return max(near, key=lambda m: graph.held[m][0], default='the block')

    where = lambda n: 'GUIDES.BIN +' if n.startswith('xb:') else 'CODE.BIN +' if n.startswith('pb:') else ''
    return ([f'{n} ({where(n)}{graph.held[n][0]:#x}, {graph.held[n][1]} B): nothing names it. Check that no code reads '
             f'past the end of {before(n)} into it: if one does, read it by its own label. If not, remove it, or add it to '
             'REVIEWED in tools/test/unused_code.py with the reason' for n in sorted(dead, key=lambda n: (graph.held[n], n))] +
            [f'{n}: in REVIEWED (tools/test/unused_code.py), but it is reached or gone. Remove its entry' for n in stale])
