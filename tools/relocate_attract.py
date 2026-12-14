#!/usr/bin/env python3
"""
Move the Enhanced disc's attract tune engine (MCRsr6) from $8000, which
the C64 game uses for its screen, to another address.

There is no source for it, so the bytes to change are found by running it:
the whole tune is played (the intro and one loop, after which the engine's
state repeats) while tracking which image byte each address's high byte
came from, through loads, stores and arithmetic. Every such byte is
adjusted. The result is then checked: the moved engine must write exactly
the same bytes to the sound chip as the original, and must never touch the
old addresses.

Usage: relocate_attract.py OUTPUT [BASE]     (BASE defaults to 0xE000)
"""
import os
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import radtools                     # rad-tools: common/sim6502.py, the 6502
from sim6502 import CPU

BANK = os.path.join(ROOT, "disasm/enhanced/raw/36_MCRsr6")
OLD = 0x8000
TICKS = 32269               # intro and one loop
SN_PORT = 0xFE41


def opcodes():
    """opcode -> (operation, addressing mode), for those that move data."""
    t = {}
    for op, name, mode in [
        (0xA9, "lda", "imm"), (0xA5, "lda", "zp"), (0xB5, "lda", "zpx"),
        (0xAD, "lda", "abs"), (0xBD, "lda", "absx"), (0xB9, "lda", "absy"),
        (0xA1, "lda", "indx"), (0xB1, "lda", "indy"),
        (0xA2, "ldx", "imm"), (0xA6, "ldx", "zp"), (0xB6, "ldx", "zpy"),
        (0xAE, "ldx", "abs"), (0xBE, "ldx", "absy"),
        (0xA0, "ldy", "imm"), (0xA4, "ldy", "zp"), (0xB4, "ldy", "zpx"),
        (0xAC, "ldy", "abs"), (0xBC, "ldy", "absx"),
        (0x85, "sta", "zp"), (0x95, "sta", "zpx"), (0x8D, "sta", "abs"),
        (0x9D, "sta", "absx"), (0x99, "sta", "absy"), (0x81, "sta", "indx"),
        (0x91, "sta", "indy"),
        (0x86, "stx", "zp"), (0x96, "stx", "zpy"), (0x8E, "stx", "abs"),
        (0x84, "sty", "zp"), (0x94, "sty", "zpx"), (0x8C, "sty", "abs"),
    ]:
        t[op] = (name, mode)
    for base in (0x00, 0x20, 0x40, 0x60, 0xE0):      # ora and eor adc sbc
        for low, mode in [(0x09, "imm"), (0x05, "zp"), (0x15, "zpx"),
                          (0x0D, "abs"), (0x1D, "absx"), (0x19, "absy"),
                          (0x01, "indx"), (0x11, "indy")]:
            t[base + low] = ("alu", mode)
    for op, name in [(0xAA, "tax"), (0x8A, "txa"), (0xA8, "tay"),
                     (0x98, "tya"), (0x48, "pha"), (0x68, "pla")]:
        t[op] = (name, None)
    for op, mode in [(0x24, "zp"), (0x2C, "abs"), (0xC5, "zp"), (0xCD, "abs"),
                     (0xEC, "abs"), (0xCC, "abs"), (0xD5, "zpx"),
                     (0xDD, "absx"), (0xD9, "absy"), (0xD1, "indy"),
                     (0xE6, "zp"), (0xF6, "zpx"), (0xEE, "abs"),
                     (0xFE, "absx"), (0xC6, "zp"), (0xD6, "zpx"),
                     (0xCE, "abs"), (0xDE, "absx"), (0x06, "zp"),
                     (0x0E, "abs"), (0x46, "zp"), (0x4E, "abs"),
                     (0x26, "zp"), (0x2E, "abs"), (0x66, "zp"), (0x6E, "abs"),
                     (0x1E, "absx"), (0x5E, "absx"), (0x3E, "absx"),
                     (0x7E, "absx")]:
        t[op] = ("touch", mode)
    for op in (0x4C, 0x20):
        t[op] = ("jump", "abs")
    t[0x6C] = ("jumpind", "abs")
    return t


OPS = opcodes()


class Engine:
    """The engine loaded at base, with a record of where bytes came from."""

    def __init__(self, image, base):
        self.base, self.size = base, len(image)
        mem = bytearray(65536)
        mem[base:base + len(image)] = image
        self.cpu = CPU(mem)
        self.sn = []
        self.cpu.write_hooks.append(
            lambda a, v: self.sn.append(v) if a == SN_PORT else None)
        # follow only bytes that could be the high byte of an old address
        first, last = OLD >> 8, (OLD + len(image) - 1) >> 8
        self.origin = {base + i: i for i, v in enumerate(image)
                       if first <= v <= last}
        self.reg = {"a": None, "x": None, "y": None}
        self.found = set()
        self.track = False

    def inside(self, addr):
        return self.base <= addr < self.base + self.size

    def pick(self, first, second):
        """Which origin survives when two values are combined."""
        return first if first is not None else second

    def note(self, addr, high_origin):
        if self.inside(addr) and high_origin is not None:
            self.found.add(high_origin)

    def trace(self):
        c, m, o = self.cpu, self.cpu.m, self.origin
        pc = c.pc
        entry = OPS.get(m[pc])
        if not entry:
            return
        name, mode = entry
        ea = None
        if mode == "imm":
            ea = pc + 1
        elif mode in ("zp", "zpx", "zpy"):
            index = {"zp": 0, "zpx": c.x, "zpy": c.y}[mode]
            ea = (m[pc + 1] + index) & 0xFF
        elif mode in ("abs", "absx", "absy"):
            addr = m[pc + 1] | m[pc + 2] << 8
            self.note(addr, o.get(pc + 2))
            index = {"abs": 0, "absx": c.x, "absy": c.y}[mode]
            ea = (addr + index) & 0xFFFF
        elif mode in ("indx", "indy"):
            zp = (m[pc + 1] + (c.x if mode == "indx" else 0)) & 0xFF
            addr = m[zp] | m[(zp + 1) & 0xFF] << 8
            self.note(addr, o.get((zp + 1) & 0xFF))
            ea = (addr + (c.y if mode == "indy" else 0)) & 0xFFFF

        r = self.reg
        if name in ("lda", "ldx", "ldy"):
            r[name[2]] = o.get(ea)
        elif name in ("sta", "stx", "sty"):
            o[ea] = r[name[2]]
        elif name == "alu":
            r["a"] = self.pick(r["a"], o.get(ea))
        elif name in ("tax", "tay", "txa", "tya"):
            r[name[2]] = r[name[1]]
        elif name == "pha":
            o[0x100 + c.sp] = r["a"]
        elif name == "pla":
            r["a"] = o.get(0x100 + ((c.sp + 1) & 0xFF))
        elif name == "jumpind":
            ptr = m[pc + 1] | m[pc + 2] << 8
            hi = (ptr & 0xFF00) | ((ptr + 1) & 0xFF)
            self.note(m[ptr] | m[hi] << 8, o.get(hi))

    def call(self, offset, a=0, x=0, y=0):
        c = self.cpu
        c.a, c.x, c.y, c.sp = a, x, y, 0xFD
        c.push(0xFF)
        c.push(0xFE)
        c.pc = self.base + offset
        steps = 0
        while c.pc != 0xFFFF:
            if self.track:
                self.trace()
            c.step()
            steps += 1
            if steps > 100000:                  # (a BRK stops the simulator with an error too)
                raise RuntimeError("engine ran away")

    def play(self, ticks, sound=0xFF):
        """Start the tune and run it; return the bytes sent per tick."""
        self.call(0x00AD)                       # silence
        self.call(0x0121, y=7)                  # reset the four channels
        out = []
        for _ in range(ticks):
            self.sn.clear()
            self.call(0x0006, a=sound, x=0x0F, y=0xD0)
            out.append(bytes(self.sn))
        return out


def main():
    output = sys.argv[1]
    base = int(sys.argv[2], 0) if len(sys.argv) > 2 else 0xE000
    image = open(BANK, "rb").read()
    if base & 0xFF:
        sys.exit("BASE must be on a page boundary")

    original = Engine(image, OLD)
    original.track = True
    expected = original.play(TICKS)

    moved = bytearray(image)
    for offset in original.found:
        value = image[offset]
        if not OLD >> 8 <= value < (OLD + len(image) + 255) >> 8:
            sys.exit("byte %04X (%02X) is not a high byte" % (offset, value))
        moved[offset] = (value + ((base - OLD) >> 8)) & 0xFF

    check = Engine(bytes(moved), base)

    def read(addr):
        if OLD <= addr < OLD + len(image) and not check.inside(addr):
            raise RuntimeError("moved engine read old address %04X" % addr)
        return check.cpu.m[addr & 0xFFFF]

    check.cpu.rd = read
    if check.play(TICKS) != expected:
        sys.exit("moved engine's output differs from the original's")

    with open(output, "wb") as f:
        f.write(moved)
    print("%s: %d bytes at $%04X, %d adjusted, %d ticks identical"
          % (output, len(moved), base, len(original.found), TICKS))


if __name__ == "__main__":
    main()
