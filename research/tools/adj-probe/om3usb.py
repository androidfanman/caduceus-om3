#!/usr/bin/env python3
"""Read and patch the OM-3's RAM over USB through the factory debug shell (Linux and macOS).

UNTESTED ON HARDWARE. The PTP sequence is the one the Windows tool (Om3Usb.cs) proved on the
camera 2026-12-10; this is a mechanical pyusb port and must be verified on a real Linux/macOS
machine (or WSL via usbipd) before it is trusted. Read-only unless the sub-command says write.

Needs: pip install pyusb, and libusb present. Camera USB setting: MTP.
First free the device from the OS auto-grabber:
  Linux: `gio mount -s gphoto2` / kill gvfsd-gphoto2; run as a user with a udev rule for 33a2:012f, or sudo.
  macOS: `killall PTPCamera` (and/or quit Image Capture / Photos) first.

Usage:
  om3usb.py read ADDR LEN        hex dump (hex args)
  om3usb.py version              the running build's VERSION line
  om3usb.py log [OUT]            the Caduceus debug log (needs OM3MOD/DEBUG.TXT + a half-press)
  om3usb.py writetest            prove the write path, self-restoring
  om3usb.py fwset STRING         set the on-screen Firmware Version line (cosmetic, power-off reverts)
  om3usb.py verstamp | verrestore
"""
import sys, struct, re, time
import usb.core, usb.util

VID, PID = 0x33a2, 0x012f
# factory channel
OP_SESSION, OP_IN, OP_OUT = 0x9034, 0x902a, 0x902b
OPEN, CLOSE, SKIP_TAKE_INIT = 1, 2, 0xa55a
SUB_CMD, SUB_OUT, CAPTURE_RUN, READ_FREE = 0x0f, 0x2f, 3, 0
SUB_USB_INFO = 0x34
OK = 0x2001
# addresses (from the current builds; re-derive with nm p.elf if a build moves them)
LOG_BUF, LOG_SIZE = 0x60f8c670, 9216
VERSION_STR = 0x60f8eb9d
FWVER_STR, FWVER_MAX = 0x60f968ba, 15
CHUNK = 0x800                      # bytes per mdump4, under the 16 KiB capture ring

class Ptp:
    def __init__(self):
        self.dev = usb.core.find(idVendor=VID, idProduct=PID)
        if self.dev is None:
            raise SystemExit("camera not found (VID 33a2 PID 012f). MTP mode? auto-grabber stopped?")
        cfg = self.dev.get_active_configuration()
        intf = next((i for i in cfg if i.bInterfaceClass == 6), None)  # 6 = still-image / PTP
        if intf is None:
            raise SystemExit("no PTP interface (class 6); is the camera in MTP mode?")
        if self.dev.is_kernel_driver_active(intf.bInterfaceNumber):
            self.dev.detach_kernel_driver(intf.bInterfaceNumber)
        self.intf = intf
        self.ep_out = usb.util.find_descriptor(intf, custom_match=lambda e: usb.util.endpoint_direction(e.bEndpointAddress) == usb.util.ENDPOINT_OUT and usb.util.endpoint_type(e.bmAttributes) == usb.util.ENDPOINT_TYPE_BULK)
        self.ep_in = usb.util.find_descriptor(intf, custom_match=lambda e: usb.util.endpoint_direction(e.bEndpointAddress) == usb.util.ENDPOINT_IN and usb.util.endpoint_type(e.bmAttributes) == usb.util.ENDPOINT_TYPE_BULK)
        self.tid = 0

    def _txn(self, code, params=(), send=None, receiving=False):
        self.tid += 1; tid = self.tid
        hdr = struct.pack("<IHHI", 12 + 4 * len(params), 1, code, tid) + b"".join(struct.pack("<I", p) for p in params)
        self.ep_out.write(hdr)
        if send is not None:
            self.ep_out.write(struct.pack("<IHHI", 12 + len(send), 2, code, tid) + send)
        data = b""
        while True:
            pkt = bytes(self.ep_in.read(self.ep_in.wMaxPacketSize * 64, timeout=8000))
            if len(pkt) < 6:
                continue
            ctype = struct.unpack_from("<H", pkt, 4)[0]
            if ctype == 2:                           # data phase
                total = struct.unpack_from("<I", pkt, 0)[0]
                data = pkt[12:]
                while len(data) + 12 < total:
                    data += bytes(self.ep_in.read(self.ep_in.wMaxPacketSize * 64, timeout=8000))
                data = data[:total - 12]
            elif ctype == 3:                         # response phase
                resp = struct.unpack_from("<H", pkt, 6)[0]
                return resp, data
    def check(self, code, params=(), send=None, receiving=False, what=""):
        resp, data = self._txn(code, params, send, receiving)
        if resp != OK:
            raise SystemExit("%s: response 0x%04x" % (what or ("0x%04x" % code), resp))
        return data

    def open(self):
        self.check(0x1002, (1,), what="OpenSession")          # PTP session
        self.check(OP_SESSION, (OPEN, SKIP_TAKE_INIT), what="factory open")
    def close(self):
        try: self.check(OP_SESSION, (CLOSE,), what="factory close")
        finally: self.check(0x1003, what="CloseSession")

    def shell(self, cmd):
        self.check(OP_OUT, (SUB_CMD, CAPTURE_RUN), send=cmd.encode(), what="shell cmd")
        return self.check(OP_IN, (SUB_OUT, READ_FREE), receiving=True, what="shell out").decode("latin1")
    def dump(self, addr, length):
        text = self.shell("mdump4 %x %x" % (addr, length))
        out = bytearray()
        for m in re.finditer(r"^([0-9a-f]{8}):((?: [0-9a-f]{8}){1,4})", text, re.M):
            for w in m.group(2).split():
                out += struct.pack("<I", int(w, 16))
        if len(out) < length:
            raise SystemExit("mdump4 %x: short read; output: %s" % (addr, text.strip()))
        return bytes(out[:length])
    def read_mem(self, addr, length):
        start = addr & ~0xf; total = (addr - start + length + 0xf) & ~0xf
        out = b"".join(self.dump(start + off, min(CHUNK, total - off)) for off in range(0, total, CHUNK))
        return out[addr - start: addr - start + length]
    def put4(self, addr, val): self.shell("mem_put4 %x %x" % (addr, val))
    def put1(self, addr, val): self.shell("mem_put1 %x %x" % (addr, val))

def hexdump(addr, b):
    for i in range(0, len(b), 16):
        row = b[i:i+16]
        print("%08x: %s" % (addr + i, " ".join("%02x" % x for x in row)))

def main(argv):
    if len(argv) < 2 or argv[1] not in ("read", "version", "log", "writetest", "fwset", "verstamp", "verrestore"):
        print(__doc__); return 2
    cmd = argv[1]
    p = Ptp(); p.open()
    try:
        if cmd == "read":
            addr, length = int(argv[2], 16), int(argv[3], 16); hexdump(addr, p.read_mem(addr, length))
        elif cmd == "version":
            b = p.read_mem(VERSION_STR, 0x60); print(b.split(b"\0")[0].decode("latin1"))
        elif cmd == "log":
            b = p.read_mem(LOG_BUF, LOG_SIZE); text = b.split(b"\0")[0].decode("latin1")
            if not text.startswith("Caduceus for OM-3 debug log"):
                print("no debug log in memory (DEBUG.TXT on the card, then a half-press, fills it)")
            if len(argv) > 2: open(argv[2], "w").write(text)
            else: sys.stdout.write(text)
        elif cmd == "writetest":
            t = LOG_BUF + 0x200; p.put4(LOG_BUF + 0x100, 0)
            before = struct.unpack("<I", p.read_mem(t, 4))[0]; print("%08x: before   = %08x" % (t, before))
            if before != 0: raise SystemExit("target not zero; aborting to stay reversible")
            p.put4(t, 0xa5a5a5a5); after = struct.unpack("<I", p.read_mem(t, 4))[0]
            print("%08x: readback = %08x -> %s" % (t, after, "WRITE WORKS" if after == 0xa5a5a5a5 else "MISMATCH"))
            p.put4(t, before); print("%08x: restored = %08x" % (t, struct.unpack("<I", p.read_mem(t, 4))[0]))
        elif cmd in ("verstamp", "verrestore"):
            four = b"USB!" if cmd == "verstamp" else b"v0.4"
            for i, c in enumerate(four): p.put1(VERSION_STR + i, c)
            print("version now:", p.read_mem(VERSION_STR, 32).split(b"\0")[0].decode("latin1"))
        elif cmd == "fwset":
            if len(argv) < 3: raise SystemExit("fwset needs a STRING")
            s = argv[2][:FWVER_MAX]
            for i, c in enumerate(s.encode()): p.put1(FWVER_STR + i*2, c); p.put1(FWVER_STR + i*2 + 1, 0)
            p.put1(FWVER_STR + len(s)*2, 0); p.put1(FWVER_STR + len(s)*2 + 1, 0)
            b = p.read_mem(FWVER_STR, FWVER_MAX*2)
            print("fw version now:", "".join(chr(b[i*2]) for i in range(FWVER_MAX) if b[i*2]))
    finally:
        p.close()
    return 0

if __name__ == "__main__":
    sys.exit(main(sys.argv))
