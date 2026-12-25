"""Runs boots side by side for emu_test.py, sharing camera starts: boots with one setup and one history run from one
started camera (session_ed1.mjs --serve), and boots that begin with the same tokens from a camera kept after them.

A boot's setup is what the driver sets before the start (Boot's dial, switch, card files, environment, watches). Its
history is every boot before it in its test. A worker thread holds at most one started camera, so there are never more
emulators than threads. The card and settings must match the start's byte for byte, or the boot starts its own camera.
A test that fails after a shared start runs again with starts of its own, and that result counts.
"""
import collections, hashlib, json, os, pathlib, re, selectors, shutil, subprocess, tempfile, threading, time

MAX_KEPT = 4            # cameras a server keeps along a script, besides the start (about 30 MB each)
MAX_RSS = 1400 << 20    # a server past this ends after its script: a job has emu_test.JOB_RAM
# Tokens that leave nothing in the driver itself (session_ed1.mjs runScript), so a camera can be kept after them.
PLAIN = re.compile(r'(?:\w+|\w+:(?:down|up)|(?:main|sub)[+-]\d+|(?:poke|pokeb|pokep|hold|tap|lever|cdial|mode|tilt|sw|ms|kd|ku):\S+'
                   r'|scene:on|expect:(?:mem|gui|pxsame|pxdiff|pxy|ink|noink|val|p):\S+)')
NOT_PLAIN = {'poweroff', 'lenslock', 'pmod', 'vals', 'strpoke', 'strtest', 'malloctest', 'ncall', 'tonecall', 'wbcall'}


def plain_len(tokens):
    for n, t in enumerate(tokens):
        if t in NOT_PLAIN or not PLAIN.fullmatch(t):
            return n
    return len(tokens)


def shared_len(a, b):
    n = 0
    for x, y in zip(a, b):
        if x != y:
            break
        n += 1
    return n


def setup_of(boot):
    return (boot.mode_dial, boot.photo_switch, tuple(sorted(boot.card.items())), boot.env, boot.watch, boot.tids)


def keys_of(boots):
    """Each boot's key: its setup and everything run before it."""
    past, keys = (), []
    for b in boots:
        keys.append((past, setup_of(b)))
        past += ((setup_of(b), b.tokens, b.keep_log),)
    return keys


def digest(path):
    p = pathlib.Path(path)
    return hashlib.sha256(p.read_bytes()).hexdigest() if p.exists() else None


class Server:
    """One started camera. run() is the driver's command line for one script, from that start."""
    def __init__(self, driver, emu, image, card, env, timeout, node_args=()):
        self.dir = pathlib.Path(tempfile.mkdtemp(prefix='emu-warm-'))
        self.timeout, self.kept, self.last, self.rss = timeout, [[]], [], 0
        nv = self.dir / 'nv.bin'
        self.start = (digest(card), digest(env['NV_FILE']))
        if self.start[1]:
            shutil.copy(env['NV_FILE'], nv)
        shutil.copy(card, self.dir / 'card.omsd')
        self.err = open(self.dir / 'stderr', 'w+')
        self.proc = subprocess.Popen(['node', *node_args, '--expose-gc', str(driver), '--serve', str(emu), str(image), str(self.dir / 'card.omsd')],
                                     env={**env, 'NV_FILE': str(nv)}, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=self.err)
        self.buf, self.sel = b'', selectors.DefaultSelector()
        self.sel.register(self.proc.stdout, selectors.EVENT_READ)
        try:
            while not self._line().get('ready'):
                pass
        except Exception:
            self.close()
            raise

    def _line(self):
        """The next JSON object the server prints; its other start-up lines are skipped."""
        end = time.monotonic() + self.timeout
        while True:
            while b'\n' in self.buf:
                line, self.buf = self.buf.split(b'\n', 1)
                if line.startswith((b'{"ready"', b'{"rc"')):
                    return json.loads(line)
            if not self.sel.select(max(0, end - time.monotonic())):
                raise subprocess.TimeoutExpired('session_ed1.mjs --serve', self.timeout)
            got = os.read(self.proc.stdout.fileno(), 1 << 20)
            if not got:
                self.err.seek(0)
                raise RuntimeError(f'the started camera ended: {self.err.read()[-300:]}')
            self.buf += got

    def matches(self, card, nv):
        return self.start == (digest(card), digest(nv))

    def run(self, tokens, words, out, save, nv, others):
        """others: the scripts still to come here, whose shared beginnings are worth keeping a camera for."""
        self.kept = [k for k in self.kept if words[:len(k)] == k]
        marks, room, top = [], MAX_KEPT + 1 - len(self.kept), plain_len(words)
        shared = [min(top, shared_len(words, o)) for o in others]
        for _ in range(room):
            gain = lambda n: sum(max(0, n - max([len(self.kept[-1]), *[m for m in marks if m <= s]])) for s in shared if s >= n)
            best = max({s for s in shared if s > len(self.kept[-1]) and s not in marks}, key=gain, default=0)
            if not best or gain(best) < 2:
                break
            marks.append(best)
        job = dict(tokens=tokens, out=str(out), save=str(save), nv=str(nv), marks=marks)
        self.proc.stdin.write(json.dumps(job).encode() + b'\n')
        self.proc.stdin.flush()
        r = self._line()
        self.kept += [words[:m] for m in sorted(marks)]
        self.last, self.rss, self.ran = words, r['rss'], r['ran']
        return subprocess.CompletedProcess('session_ed1.mjs', r['rc'], r['output'], '')

    def close(self):
        self.proc.kill()
        self.proc.wait()
        self.sel.close()
        self.err.close()
        shutil.rmtree(self.dir, ignore_errors=True)


class Unit:
    """steps(first): a generator that yields (boot number, boot, card, settings file) and gets run_boot's result; it
    returns the unit's result. after: the unit whose result is first. bad(result): whether it failed."""
    def __init__(self, name, steps, boots, after=None, bad=bool):
        self.name, self.steps, self.after, self.bad = name, steps, after, bad
        self.keys = keys_of(boots)
        self.cold = self.warmed = self.done = False
        self.result = None


class Pool:
    def __init__(self, units, tasks, jobs, boot, start, errors, cold=False, report=lambda unit: None):
        """tasks: functions that run on their own. boot(unit, request, launch) runs one boot. start(request) -> a Server.
        errors: the exceptions that fail a test, not the run. report(unit): called as each unit ends."""
        self.units, self.tasks, self.jobs, self.boot, self.start, self.errors = units, list(tasks), jobs, boot, start, errors
        self.no_warm, self.report, self.cv = cold, report, threading.Condition()
        self.ready, self.servers = collections.defaultdict(list), {}     # key -> [(unit, generator, request, words)]
        self.left, self.crash = len(units) + len(self.tasks), None
        self.stats = collections.Counter()

    def run(self):
        for u in self.units:
            if u.after is None:
                self._begin(u, None)
        threads = [threading.Thread(target=self._work, args=(n,)) for n in range(self.jobs)]
        for t in threads:
            t.start()
        for t in threads:
            t.join()
        if self.crash:
            raise self.crash

    def _begin(self, u, first):
        self._advance(u, u.steps(first), None)

    def _advance(self, u, gen, send):
        """Moves the unit on to its next boot, or ends it. send: run_boot's result, or an exception from it."""
        try:
            req = gen.throw(send) if isinstance(send, BaseException) else gen.send(send)
        except StopIteration as e:
            result = e.value
        except self.errors as e:
            result = [f'runner error: {e}']
        else:
            key = u.keys[req[0] - 1]
            with self.cv:
                self.ready[None if u.cold or self.no_warm else key].append((u, gen, req, req[1].tokens.split()))
                self.cv.notify_all()
            return
        if u.warmed and not u.cold and u.bad(result):
            u.cold = True
            self.stats['failed after a shared start, run again on its own'] += 1
            self._begin(u, None)
            return
        with self.cv:
            u.result, u.done, self.left = result, True, self.left - 1
            self.cv.notify_all()
        self.report(u)
        for v in self.units:
            if v.after is u:
                self._begin(v, result)

    def _pick(self, n):
        """The next piece of work for thread n, or None while everything left waits on a running boot."""
        mine = self.servers.get(n)
        if mine and self.ready.get(mine[0]):
            return self._take(mine[0], lambda s: shared_len(s[3], mine[1].last))
        if self.tasks:
            return self.tasks.pop(0)
        keys = [k for k, v in self.ready.items() if v]
        if not keys:
            return None
        on = collections.Counter(k for k, _ in self.servers.values())
        key = max(keys, key=lambda k: len(self.ready[k]) / (1 + on[k]))
        lasts = [s.last for k, s in self.servers.values() if k == key and s]
        return self._take(key, lambda s: -max((shared_len(s[3], l) for l in lasts), default=0))

    def _take(self, key, score):
        steps = self.ready[key]
        step = max(steps, key=score)
        steps.remove(step)
        return key, step

    def _drop(self, n):
        with self.cv:
            old = self.servers.pop(n, None)
        if old and old[1]:
            old[1].close()

    def _work(self, n):
        try:
            while True:
                with self.cv:
                    while (job := self._pick(n)) is None and self.left and not self.crash:
                        self.cv.wait()
                    if job is None or self.crash:
                        return
                if callable(job):
                    self._drop(n)
                    job()
                    with self.cv:
                        self.left -= 1
                        self.cv.notify_all()
                else:
                    self._step(n, *job)
        except BaseException as e:
            with self.cv:
                self.crash = self.crash or e
                self.cv.notify_all()
        finally:
            self._drop(n)

    def _step(self, n, key, step):
        u, gen, req, words = step

        def launch(card, out, save, nv, tokens, env, cold):
            """run_boot's call of the driver -> its CompletedProcess."""
            mine = self.servers.get(n)
            with self.cv:
                others = [s[3] for s in self.ready.get(key, [])] if key is not None else []
            if mine and mine[0] != key or not mine:
                self._drop(n)
                mine = None
                if others:
                    self.servers[n] = (key, None)
                    try:
                        mine = key, self.start(card, {**env, 'NV_FILE': str(nv)})
                    except self.errors:
                        self._drop(n)
                    else:
                        self.servers[n] = mine
                        self.stats['shared starts'] += 1
            if mine and not mine[1].matches(card, nv):
                self.stats['card or settings differ from the shared start'] += 1
                mine = None
                self._drop(n)
            if mine:
                u.warmed = True
                try:
                    r = mine[1].run(tokens, tokens.split(), out, save, nv, others)
                except Exception:
                    self._drop(n)
                    raise
                self.stats['scripts from a shared start'] += 1
                self.stats['tokens run there'] += mine[1].ran
                self.stats['tokens asked for there'] += len(words)
                if r.returncode or mine[1].rss > MAX_RSS:
                    self._drop(n)
                return r
            self._drop(n)
            self.stats['own starts'] += 1
            return cold()
        try:
            got = self.boot(req, launch)
        except self.errors as e:
            got = e
        self._advance(u, gen, got)
