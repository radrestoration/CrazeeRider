class CPU:
    def __init__(self, mem):
        self.mem = mem  # bytearray, 65536
        self.a = 0
        self.x = 0
        self.y = 0
        self.sp = 0xFD
        self.pc = 0
        self.c = 0
        self.z = 0
        self.i = 0
        self.d = 0
        self.b = 0
        self.v = 0
        self.n = 0
        self.trace = None   # optional callback(pc, opcode)
        self.write_hook = None  # optional callback(addr, value) -> called on every memory write
        self.halted = False
        self.steps = 0

    def read(self, addr):
        return self.mem[addr & 0xFFFF]

    def write(self, addr, val):
        addr &= 0xFFFF
        val &= 0xFF
        self.mem[addr] = val
        if self.write_hook:
            self.write_hook(addr, val)

    def push(self, val):
        self.write(0x100 + self.sp, val)
        self.sp = (self.sp - 1) & 0xFF

    def pop(self):
        self.sp = (self.sp + 1) & 0xFF
        return self.read(0x100 + self.sp)

    def set_zn(self, v):
        v &= 0xFF
        self.z = 1 if v == 0 else 0
        self.n = 1 if v & 0x80 else 0
        return v

    def get_p(self):
        return (self.n << 7) | (self.v << 6) | 0x20 | (self.b << 4) | (self.d << 3) | (self.i << 2) | (self.z << 1) | self.c

    def set_p(self, p):
        self.n = (p >> 7) & 1
        self.v = (p >> 6) & 1
        self.b = (p >> 4) & 1
        self.d = (p >> 3) & 1
        self.i = (p >> 2) & 1
        self.z = (p >> 1) & 1
        self.c = p & 1

    def fetch(self):
        b = self.read(self.pc)
        self.pc = (self.pc + 1) & 0xFFFF
        return b

    def fetch16(self):
        lo = self.fetch()
        hi = self.fetch()
        return lo | (hi << 8)

    # addressing mode helpers return an address (for memory ops) or None (implied/accum)
    def am_zp(self):
        return self.fetch()

    def am_zpx(self):
        return (self.fetch() + self.x) & 0xFF

    def am_zpy(self):
        return (self.fetch() + self.y) & 0xFF

    def am_abs(self):
        return self.fetch16()

    def am_absx(self):
        return (self.fetch16() + self.x) & 0xFFFF

    def am_absy(self):
        return (self.fetch16() + self.y) & 0xFFFF

    def am_indx(self):
        zp = (self.fetch() + self.x) & 0xFF
        lo = self.read(zp)
        hi = self.read((zp + 1) & 0xFF)
        return lo | (hi << 8)

    def am_indy(self):
        zp = self.fetch()
        lo = self.read(zp)
        hi = self.read((zp + 1) & 0xFF)
        base = lo | (hi << 8)
        return (base + self.y) & 0xFFFF

    def am_ind(self):
        ptr = self.fetch16()
        lo = self.read(ptr)
        # 6502 page-wrap bug on indirect JMP
        hi = self.read((ptr & 0xFF00) | ((ptr + 1) & 0xFF))
        return lo | (hi << 8)

    def branch(self, cond):
        off = self.fetch()
        if off & 0x80:
            off -= 256
        if cond:
            self.pc = (self.pc + off) & 0xFFFF

    def adc(self, v):
        if self.d:
            raise NotImplementedError("decimal mode not supported")
        total = self.a + v + self.c
        self.v = 1 if (~(self.a ^ v) & (self.a ^ total) & 0x80) else 0
        self.c = 1 if total > 0xFF else 0
        self.a = self.set_zn(total)

    def sbc(self, v):
        self.adc((~v) & 0xFF)

    def cmp(self, reg, v):
        total = reg - v
        self.c = 1 if reg >= v else 0
        self.set_zn(total)

    def step(self):
        pc_at_fetch = self.pc
        op = self.fetch()
        if self.trace:
            self.trace(pc_at_fetch, op)

        def rd(addr_fn):
            return self.read(addr_fn())

        # --- load/store ---
        if op == 0xA9: self.a = self.set_zn(self.fetch())
        elif op == 0xA5: self.a = self.set_zn(rd(self.am_zp))
        elif op == 0xB5: self.a = self.set_zn(rd(self.am_zpx))
        elif op == 0xAD: self.a = self.set_zn(rd(self.am_abs))
        elif op == 0xBD: self.a = self.set_zn(rd(self.am_absx))
        elif op == 0xB9: self.a = self.set_zn(rd(self.am_absy))
        elif op == 0xA1: self.a = self.set_zn(rd(self.am_indx))
        elif op == 0xB1: self.a = self.set_zn(rd(self.am_indy))

        elif op == 0xA2: self.x = self.set_zn(self.fetch())
        elif op == 0xA6: self.x = self.set_zn(rd(self.am_zp))
        elif op == 0xB6: self.x = self.set_zn(rd(self.am_zpy))
        elif op == 0xAE: self.x = self.set_zn(rd(self.am_abs))
        elif op == 0xBE: self.x = self.set_zn(rd(self.am_absy))

        elif op == 0xA0: self.y = self.set_zn(self.fetch())
        elif op == 0xA4: self.y = self.set_zn(rd(self.am_zp))
        elif op == 0xB4: self.y = self.set_zn(rd(self.am_zpx))
        elif op == 0xAC: self.y = self.set_zn(rd(self.am_abs))
        elif op == 0xBC: self.y = self.set_zn(rd(self.am_absx))

        elif op == 0x85: self.write(self.am_zp(), self.a)
        elif op == 0x95: self.write(self.am_zpx(), self.a)
        elif op == 0x8D: self.write(self.am_abs(), self.a)
        elif op == 0x9D: self.write(self.am_absx(), self.a)
        elif op == 0x99: self.write(self.am_absy(), self.a)
        elif op == 0x81: self.write(self.am_indx(), self.a)
        elif op == 0x91: self.write(self.am_indy(), self.a)

        elif op == 0x86: self.write(self.am_zp(), self.x)
        elif op == 0x96: self.write(self.am_zpy(), self.x)
        elif op == 0x8E: self.write(self.am_abs(), self.x)

        elif op == 0x84: self.write(self.am_zp(), self.y)
        elif op == 0x94: self.write(self.am_zpx(), self.y)
        elif op == 0x8C: self.write(self.am_abs(), self.y)

        # --- transfers ---
        elif op == 0xAA: self.x = self.set_zn(self.a)
        elif op == 0x8A: self.a = self.set_zn(self.x)
        elif op == 0xA8: self.y = self.set_zn(self.a)
        elif op == 0x98: self.a = self.set_zn(self.y)
        elif op == 0xBA: self.x = self.set_zn(self.sp)
        elif op == 0x9A: self.sp = self.x

        # --- stack ---
        elif op == 0x48: self.push(self.a)
        elif op == 0x68: self.a = self.set_zn(self.pop())
        elif op == 0x08: self.push(self.get_p() | 0x10)
        elif op == 0x28: self.set_p(self.pop())

        # --- inc/dec ---
        elif op == 0xE8: self.x = self.set_zn(self.x + 1)
        elif op == 0xCA: self.x = self.set_zn(self.x - 1)
        elif op == 0xC8: self.y = self.set_zn(self.y + 1)
        elif op == 0x88: self.y = self.set_zn(self.y - 1)

        elif op == 0xE6:
            a = self.am_zp(); self.write(a, self.set_zn(self.read(a) + 1))
        elif op == 0xF6:
            a = self.am_zpx(); self.write(a, self.set_zn(self.read(a) + 1))
        elif op == 0xEE:
            a = self.am_abs(); self.write(a, self.set_zn(self.read(a) + 1))
        elif op == 0xFE:
            a = self.am_absx(); self.write(a, self.set_zn(self.read(a) + 1))

        elif op == 0xC6:
            a = self.am_zp(); self.write(a, self.set_zn(self.read(a) - 1))
        elif op == 0xD6:
            a = self.am_zpx(); self.write(a, self.set_zn(self.read(a) - 1))
        elif op == 0xCE:
            a = self.am_abs(); self.write(a, self.set_zn(self.read(a) - 1))
        elif op == 0xDE:
            a = self.am_absx(); self.write(a, self.set_zn(self.read(a) - 1))

        # --- arithmetic ---
        elif op == 0x69: self.adc(self.fetch())
        elif op == 0x65: self.adc(self.read(self.am_zp()))
        elif op == 0x75: self.adc(self.read(self.am_zpx()))
        elif op == 0x6D: self.adc(self.read(self.am_abs()))
        elif op == 0x7D: self.adc(self.read(self.am_absx()))
        elif op == 0x79: self.adc(self.read(self.am_absy()))
        elif op == 0x61: self.adc(self.read(self.am_indx()))
        elif op == 0x71: self.adc(self.read(self.am_indy()))

        elif op == 0xE9: self.sbc(self.fetch())
        elif op == 0xE5: self.sbc(self.read(self.am_zp()))
        elif op == 0xF5: self.sbc(self.read(self.am_zpx()))
        elif op == 0xED: self.sbc(self.read(self.am_abs()))
        elif op == 0xFD: self.sbc(self.read(self.am_absx()))
        elif op == 0xF9: self.sbc(self.read(self.am_absy()))
        elif op == 0xE1: self.sbc(self.read(self.am_indx()))
        elif op == 0xF1: self.sbc(self.read(self.am_indy()))

        # --- compares ---
        elif op == 0xC9: self.cmp(self.a, self.fetch())
        elif op == 0xC5: self.cmp(self.a, self.read(self.am_zp()))
        elif op == 0xD5: self.cmp(self.a, self.read(self.am_zpx()))
        elif op == 0xCD: self.cmp(self.a, self.read(self.am_abs()))
        elif op == 0xDD: self.cmp(self.a, self.read(self.am_absx()))
        elif op == 0xD9: self.cmp(self.a, self.read(self.am_absy()))
        elif op == 0xC1: self.cmp(self.a, self.read(self.am_indx()))
        elif op == 0xD1: self.cmp(self.a, self.read(self.am_indy()))

        elif op == 0xE0: self.cmp(self.x, self.fetch())
        elif op == 0xE4: self.cmp(self.x, self.read(self.am_zp()))
        elif op == 0xEC: self.cmp(self.x, self.read(self.am_abs()))

        elif op == 0xC0: self.cmp(self.y, self.fetch())
        elif op == 0xC4: self.cmp(self.y, self.read(self.am_zp()))
        elif op == 0xCC: self.cmp(self.y, self.read(self.am_abs()))

        # --- logic ---
        elif op == 0x29: self.a = self.set_zn(self.a & self.fetch())
        elif op == 0x25: self.a = self.set_zn(self.a & self.read(self.am_zp()))
        elif op == 0x35: self.a = self.set_zn(self.a & self.read(self.am_zpx()))
        elif op == 0x2D: self.a = self.set_zn(self.a & self.read(self.am_abs()))
        elif op == 0x3D: self.a = self.set_zn(self.a & self.read(self.am_absx()))
        elif op == 0x39: self.a = self.set_zn(self.a & self.read(self.am_absy()))
        elif op == 0x21: self.a = self.set_zn(self.a & self.read(self.am_indx()))
        elif op == 0x31: self.a = self.set_zn(self.a & self.read(self.am_indy()))

        elif op == 0x09: self.a = self.set_zn(self.a | self.fetch())
        elif op == 0x05: self.a = self.set_zn(self.a | self.read(self.am_zp()))
        elif op == 0x15: self.a = self.set_zn(self.a | self.read(self.am_zpx()))
        elif op == 0x0D: self.a = self.set_zn(self.a | self.read(self.am_abs()))
        elif op == 0x1D: self.a = self.set_zn(self.a | self.read(self.am_absx()))
        elif op == 0x19: self.a = self.set_zn(self.a | self.read(self.am_absy()))
        elif op == 0x01: self.a = self.set_zn(self.a | self.read(self.am_indx()))
        elif op == 0x11: self.a = self.set_zn(self.a | self.read(self.am_indy()))

        elif op == 0x49: self.a = self.set_zn(self.a ^ self.fetch())
        elif op == 0x45: self.a = self.set_zn(self.a ^ self.read(self.am_zp()))
        elif op == 0x55: self.a = self.set_zn(self.a ^ self.read(self.am_zpx()))
        elif op == 0x4D: self.a = self.set_zn(self.a ^ self.read(self.am_abs()))
        elif op == 0x5D: self.a = self.set_zn(self.a ^ self.read(self.am_absx()))
        elif op == 0x59: self.a = self.set_zn(self.a ^ self.read(self.am_absy()))
        elif op == 0x41: self.a = self.set_zn(self.a ^ self.read(self.am_indx()))
        elif op == 0x51: self.a = self.set_zn(self.a ^ self.read(self.am_indy()))

        elif op == 0x24:
            v = self.read(self.am_zp()); self.z = 1 if (self.a & v) == 0 else 0
            self.n = 1 if v & 0x80 else 0; self.v = 1 if v & 0x40 else 0
        elif op == 0x2C:
            v = self.read(self.am_abs()); self.z = 1 if (self.a & v) == 0 else 0
            self.n = 1 if v & 0x80 else 0; self.v = 1 if v & 0x40 else 0

        # --- shifts ---
        elif op == 0x0A: self.c = (self.a >> 7) & 1; self.a = self.set_zn(self.a << 1)
        elif op == 0x06:
            a = self.am_zp(); v = self.read(a); self.c = (v >> 7) & 1; self.write(a, self.set_zn(v << 1))
        elif op == 0x16:
            a = self.am_zpx(); v = self.read(a); self.c = (v >> 7) & 1; self.write(a, self.set_zn(v << 1))
        elif op == 0x0E:
            a = self.am_abs(); v = self.read(a); self.c = (v >> 7) & 1; self.write(a, self.set_zn(v << 1))
        elif op == 0x1E:
            a = self.am_absx(); v = self.read(a); self.c = (v >> 7) & 1; self.write(a, self.set_zn(v << 1))

        elif op == 0x4A: oldc = self.a & 1; self.a = self.set_zn(self.a >> 1); self.c = oldc
        elif op == 0x46:
            a = self.am_zp(); v = self.read(a); oldc = v & 1; self.write(a, self.set_zn(v >> 1)); self.c = oldc
        elif op == 0x56:
            a = self.am_zpx(); v = self.read(a); oldc = v & 1; self.write(a, self.set_zn(v >> 1)); self.c = oldc
        elif op == 0x4E:
            a = self.am_abs(); v = self.read(a); oldc = v & 1; self.write(a, self.set_zn(v >> 1)); self.c = oldc
        elif op == 0x5E:
            a = self.am_absx(); v = self.read(a); oldc = v & 1; self.write(a, self.set_zn(v >> 1)); self.c = oldc

        elif op == 0x2A:
            oldc = self.c; self.c = (self.a >> 7) & 1; self.a = self.set_zn((self.a << 1) | oldc)
        elif op == 0x26:
            a = self.am_zp(); v = self.read(a); oldc = self.c; self.c = (v >> 7) & 1; self.write(a, self.set_zn((v << 1) | oldc))
        elif op == 0x36:
            a = self.am_zpx(); v = self.read(a); oldc = self.c; self.c = (v >> 7) & 1; self.write(a, self.set_zn((v << 1) | oldc))
        elif op == 0x2E:
            a = self.am_abs(); v = self.read(a); oldc = self.c; self.c = (v >> 7) & 1; self.write(a, self.set_zn((v << 1) | oldc))
        elif op == 0x3E:
            a = self.am_absx(); v = self.read(a); oldc = self.c; self.c = (v >> 7) & 1; self.write(a, self.set_zn((v << 1) | oldc))

        elif op == 0x6A:
            oldc = self.c; self.c = self.a & 1; self.a = self.set_zn((self.a >> 1) | (oldc << 7))
        elif op == 0x66:
            a = self.am_zp(); v = self.read(a); oldc = self.c; self.c = v & 1; self.write(a, self.set_zn((v >> 1) | (oldc << 7)))
        elif op == 0x76:
            a = self.am_zpx(); v = self.read(a); oldc = self.c; self.c = v & 1; self.write(a, self.set_zn((v >> 1) | (oldc << 7)))
        elif op == 0x6E:
            a = self.am_abs(); v = self.read(a); oldc = self.c; self.c = v & 1; self.write(a, self.set_zn((v >> 1) | (oldc << 7)))
        elif op == 0x7E:
            a = self.am_absx(); v = self.read(a); oldc = self.c; self.c = v & 1; self.write(a, self.set_zn((v >> 1) | (oldc << 7)))

        # --- jumps/calls ---
        elif op == 0x4C: self.pc = self.am_abs()
        elif op == 0x6C: self.pc = self.am_ind()
        elif op == 0x20:
            target = self.am_abs()
            ret = (self.pc - 1) & 0xFFFF
            self.push((ret >> 8) & 0xFF); self.push(ret & 0xFF)
            self.pc = target
        elif op == 0x60:
            lo = self.pop(); hi = self.pop()
            self.pc = ((lo | (hi << 8)) + 1) & 0xFFFF

        # --- branches ---
        elif op == 0x90: self.branch(self.c == 0)
        elif op == 0xB0: self.branch(self.c == 1)
        elif op == 0xF0: self.branch(self.z == 1)
        elif op == 0xD0: self.branch(self.z == 0)
        elif op == 0x10: self.branch(self.n == 0)
        elif op == 0x30: self.branch(self.n == 1)
        elif op == 0x50: self.branch(self.v == 0)
        elif op == 0x70: self.branch(self.v == 1)

        # --- flags ---
        elif op == 0x18: self.c = 0
        elif op == 0x38: self.c = 1
        elif op == 0x58: self.i = 0
        elif op == 0x78: self.i = 1
        elif op == 0xB8: self.v = 0
        elif op == 0xD8: self.d = 0
        elif op == 0xF8: self.d = 1

        # --- misc ---
        elif op == 0xEA: pass
        elif op == 0x00: self.halted = True  # BRK - treat as a halt (shouldn't occur in real paths)
        else:
            raise NotImplementedError(f"opcode {op:02X} at {pc_at_fetch:04X} not implemented")

        self.steps += 1

    def run_until_rts(self, max_steps=2_000_000):
        """Call with pc already set and a known return address pushed (sp set up by caller)."""
        start_sp = self.sp
        n = 0
        while n < max_steps:
            if self.halted:
                return
            self.step()
            n += 1
            if self.sp > start_sp:
                # stack unwound past our call frame -> the matching RTS fired
                return
        raise RuntimeError("run_until_rts exceeded max_steps")
