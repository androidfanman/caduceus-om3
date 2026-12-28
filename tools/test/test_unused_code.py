"""Unit tests for unused_code.py: which labels run on into the next, the graph of a small build, and what its failures
say."""
import pathlib, struct, sys, tempfile, unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import unused_code as u  # noqa: E402


class SourceLabels(unittest.TestCase):
    def runs_on(self, text):
        return u.source_labels(text)[0]

    def test_code_runs_on_until_a_return_or_jump(self):
        self.assertEqual(self.runs_on('a:\n clr d0\nb:\n rets\nc:\n jmp a\nd:\n nop\n'), {('a', 'b')})

    def test_a_branch_that_may_not_be_taken_runs_on(self):
        self.assertEqual(self.runs_on('a:\n beq a\nb:\n rets\n'), {('a', 'b')})

    def test_data_does_not_run_on(self):
        self.assertEqual(self.runs_on('a:\n .long 0\nb:\n rets\n'), set())

    def test_a_section_ends_the_code(self):
        self.assertEqual(self.runs_on('a:\n nop\n.section .ext2,"ax"\nb:\n rets\n'), set())

    def test_comments_are_not_statements(self):
        self.assertEqual(self.runs_on('a:\n rets /* on\n nop */\nb:\n rets\n'), set())

    def test_labels_and_code_in_macros(self):
        text = ' .macro GO name, to\n\\name:\n nop\n jmp \\to\n .endm\na:\n clr d0\n GO b, a\nc:\n rets\n'
        self.assertEqual(self.runs_on(text), {('a', 'b')})

    def test_a_label_before_only_alignment_is_empty(self):
        self.assertEqual(u.source_labels('a:\n .long 0\nend:\n .balign 4\nb:\n .long 0\n')[1], {'end'})


class Problems(unittest.TestCase):
    def graph(self):
        edges = {'root': {'used'}, 'used': set(), 'old': {'helper'}, 'helper': {'old'}}
        return u.Graph(edges, {'root'}, {n: (0x100, 4) for n in edges})

    def test_unused_nodes_that_reach_each_other_are_reported(self):
        got = u.problems(self.graph(), {})
        self.assertEqual([p.split()[0] for p in got], ['helper', 'old'])

    def test_the_message_names_the_label_before_it(self):
        g = u.Graph({'table': set(), 'more': set(), 'xb:other': set()}, {'table', 'xb:other'},
                    {'table': (0x100, 10), 'more': (0x10a, 10), 'xb:other': (0x108, 2)})
        (got,) = u.problems(g, {})
        self.assertIn('past the end of table into it', got)

    def test_a_reviewed_node_and_what_it_reaches_pass(self):
        self.assertEqual(u.problems(self.graph(), {'old': 'why'}), [])

    def test_a_reviewed_node_that_is_used_or_gone_is_reported(self):
        got = u.problems(self.graph(), {'old': 'why', 'used': 'why', 'gone': 'why'})
        self.assertEqual([p.split(':')[0] for p in got], ['gone', 'used'])


class WrittenAddresses(unittest.TestCase):
    def test_words_and_call_targets(self):
        base, target = 0x60021020, 0x60f49800
        for head, at in ((b'', 0), (b'\xdc', 4), (b'\xdd', 4), (b'\xfc\xff', 4)):
            word = target if not head else (target - base - at) & 0xffffffff
            new = bytes(at or 4) + head + struct.pack('<I', word) + bytes(4)
            old = bytes(len(new))
            changed = [i for i in range(len(new)) if new[i] != old[i]]
            self.assertIn(target, u.written_addresses(new, old, base, changed), head)


def elf(sections, symbols, relocs=()):
    """A small ELF file. sections: (name, address, bytes); symbols: (name, value, section name);
    relocs: (section name, offset, type, symbol name, addend)."""
    names, strings = b'\0', b'\0'
    index = {name: i for i, (name, *_) in enumerate(sections, 1)}
    rows = [(0,) * 7]                                   # name, type, flags, address, link, info, bytes
    symtab = len(sections) + 1

    def add(name, *row):
        nonlocal names
        rows.append((len(names), *row))
        names += name.encode() + b'\0'

    for name, address, data in sections:
        add(name, u.SHT_PROGBITS, u.SHF_ALLOC, address, 0, 0, data)
    table = bytes(16)
    for name, value, section in symbols:
        table += struct.pack('<IIIBBH', len(strings), value, 0, 0, 0, index[section])
        strings += name.encode() + b'\0'
    add('.symtab', u.SHT_SYMTAB, 0, 0, symtab + 1, 0, table)
    add('.strtab', 3, 0, 0, 0, 0, strings)
    number = {name: i for i, (name, *_) in enumerate(symbols, 1)}
    for section in dict.fromkeys(r[0] for r in relocs):
        data = b''.join(struct.pack('<IIi', at, number[name] << 8 | typ, addend)
                        for where, at, typ, name, addend in relocs if where == section)
        add('.rela' + section, u.SHT_RELA, 0, 0, symtab, index[section], data)
    add('.shstrtab', 3, 0, 0, 0, 0, b'')
    rows[-1] = rows[-1][:-1] + (names,)
    out, headers = bytes(52), b''
    for name, typ, flags, address, link, info, data in rows or ():
        headers += struct.pack('<10I', name, typ, flags, address, len(out), len(data or b''), link, info, 0, 0)
        out += data or b''
    out = bytearray(out + headers)
    struct.pack_into('<I', out, 0x20, len(out) - len(headers))
    struct.pack_into('<HHH', out, 0x2e, 40, len(rows), len(rows) - 1)
    return bytes(out)


class Scan(unittest.TestCase):
    """Each kind of edge, in a build of three firmware nodes (a 8 B in, b, c), a hook and two blocks."""
    BASE, EXT = 0x1000, 0x1100
    LABELS = {'a': 8, 'b': 16, 'c': 24}

    def graph(self, relocs=(), words=None, hook=None, block_relocs=(), source=''):
        """relocs: p.o's; words: {offset in .ext1: word build.py wrote}; hook: a word in the stock firmware;
        block_relocs: xb.o's."""
        ext, size = bytes(32), 0x120
        main, stock = bytearray(size), bytes(size)
        for at, word in (words or {}).items():
            struct.pack_into('<I', main, self.EXT - self.BASE + at, word)
        if hook:
            struct.pack_into('<I', main, 0x20, hook)
        symbols = [(n, v, '.ext1') for n, v in self.LABELS.items()]
        sections = [('.hook_x', 0, bytes(8)), ('.ext1', 0, ext)]
        with tempfile.TemporaryDirectory() as d:
            build = pathlib.Path(d)
            (build / 'p.o').write_bytes(elf(sections, symbols, relocs))
            (build / 'p.elf').write_bytes(elf([('.hook_x', self.BASE, bytes(8)), ('.ext1', self.EXT, ext)],
                                              [(n, self.EXT + v, s) for n, v, s in symbols]))
            for tag, linked in u.BLOCKS:
                own = [(f'{tag}_nrel', 0, '.text'), (f'{tag}_go', 8, '.text'), (f'{tag}_t', 16, '.text')]
                block = [('.text', 0, bytes(24)), ('.other', 0, bytes(4))]
                (build / f'{tag}.o').write_bytes(elf(block, own + [('a', 0, '.other')],
                                                     block_relocs if tag == 'xb' else ()))
                (build / linked).write_bytes(elf(block, own + [('a', self.EXT + self.LABELS['a'], '.text')]))
            changed = [i for i in range(0x20, 0x24) if main[i]]
            return u.scan(build, bytes(main), self.BASE, changed, stock, [source])

    def test_nothing_reaches_a_node_without_a_reference(self):
        g = self.graph()
        self.assertEqual(u.unreached(g.edges, g.roots),
                         {'a', 'b', 'c', 'xb:xb_go', 'xb:xb_t', 'pb:pb_go', 'pb:pb_t'})
        self.assertEqual(g.held['b'], (self.EXT + 16, 8))

    def test_a_relocation_is_an_edge_from_its_node_and_a_root_from_a_hook(self):
        g = self.graph([('.ext1', 10, u.R_32, 'b', 0), ('.hook_x', 2, u.R_32, 'c', 0)])
        self.assertEqual((g.edges['a'], g.edges['b'], g.roots & {'a', 'b', 'c'}), ({'b'}, set(), {'c'}))

    def test_a_written_word_is_an_edge_from_its_node(self):
        g = self.graph(words={16: self.EXT + 24})
        self.assertEqual((g.edges['b'], g.roots & {'c'}), ({'c'}, set()))

    def test_a_word_written_before_the_first_label_is_a_root(self):
        self.assertIn('b', self.graph(words={0: self.EXT + 16}).roots)

    def test_a_written_word_may_hold_the_uncached_address(self):
        self.assertIn('b', self.graph(hook=self.EXT + 16 + u.CACHED).roots)

    def test_a_changed_stock_word_is_a_root(self):
        self.assertEqual(self.graph(hook=self.EXT + 16).roots & {'a', 'b', 'c'}, {'b'})

    def test_a_block_reaches_its_own_nodes_and_the_firmware(self):
        g = self.graph(block_relocs=[('.text', 0, u.R_32, 'xb_go', 0), ('.text', 10, u.R_32, 'xb_t', 0),
                                     ('.text', 18, u.R_32, 'a', 0)])
        self.assertIn('xb:xb_nrel', g.roots)
        self.assertEqual([g.edges[f'xb:{n}'] for n in ('xb_nrel', 'xb_go', 'xb_t')], [{'xb:xb_go'}, {'xb:xb_t'}, {'a'}])

    def test_code_that_runs_on_is_an_edge(self):
        self.assertEqual(self.graph(source='a:\n nop\nb:\n rets\nc:\n rets\n').edges['a'], {'b'})


if __name__ == '__main__':
    unittest.main()
