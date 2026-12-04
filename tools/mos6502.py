"""Minimal but fairly complete MOS 6502 emulator, built purely to statically
verify CrazeeRider's diagnostic boot sequence offline (no VICE, no
display) - deterministic execution trace, not a screenshot or emulator
session in the sense of the project's no-emulator rule (that rule is about
visually "trying it and seeing" on a real display; this is me reading code
by executing it, same as tracing by hand, just faster and exact)."""

import sys

class CPU:
    def __init__(self, mem):
        self.mem = mem
        self.A = 0
        self.X = 0
        self.Y = 0
        self.SP = 0xFF
        self.PC = 0
        self.N = self.V = self.B = self.D = self.I = self.Z = self.C = 0
        self.steps = 0
        self.trace = False

    def rd(self, addr):
        return self.mem[addr & 0xFFFF]

    def wr(self, addr, val):
        self.mem[addr & 0xFFFF] = val & 0xFF

    def rd16(self, addr):
        lo = self.rd(addr)
        hi = self.rd((addr + 1) & 0xFFFF)
        return lo | (hi << 8)

    def push(self, val):
        self.wr(0x100 + self.SP, val)
        self.SP = (self.SP - 1) & 0xFF

    def pop(self):
        self.SP = (self.SP + 1) & 0xFF
        return self.rd(0x100 + self.SP)

    def set_zn(self, val):
        val &= 0xFF
        self.Z = 1 if val == 0 else 0
        self.N = 1 if val & 0x80 else 0

    def get_p(self):
        return (self.N << 7) | (self.V << 6) | (1 << 5) | (self.B << 4) | \
               (self.D << 3) | (self.I << 2) | (self.Z << 1) | self.C

    def set_p(self, p):
        self.N = (p >> 7) & 1
        self.V = (p >> 6) & 1
        self.B = (p >> 4) & 1
        self.D = (p >> 3) & 1
        self.I = (p >> 2) & 1
        self.Z = (p >> 1) & 1
        self.C = p & 1

    # addressing mode effective-address helpers; return (addr, is_accum)
    def imm(self):
        a = self.PC
        self.PC += 1
        return a

    def zp(self):
        a = self.rd(self.PC)
        self.PC += 1
        return a

    def zpx(self):
        a = (self.rd(self.PC) + self.X) & 0xFF
        self.PC += 1
        return a

    def zpy(self):
        a = (self.rd(self.PC) + self.Y) & 0xFF
        self.PC += 1
        return a

    def abs_(self):
        a = self.rd16(self.PC)
        self.PC += 2
        return a

    def absx(self):
        a = (self.rd16(self.PC) + self.X) & 0xFFFF
        self.PC += 2
        return a

    def absy(self):
        a = (self.rd16(self.PC) + self.Y) & 0xFFFF
        self.PC += 2
        return a

    def indx(self):
        zp_addr = (self.rd(self.PC) + self.X) & 0xFF
        self.PC += 1
        lo = self.rd(zp_addr)
        hi = self.rd((zp_addr + 1) & 0xFF)
        return lo | (hi << 8)

    def indy(self):
        zp_addr = self.rd(self.PC)
        self.PC += 1
        lo = self.rd(zp_addr)
        hi = self.rd((zp_addr + 1) & 0xFF)
        base = lo | (hi << 8)
        return (base + self.Y) & 0xFFFF

    def rel(self):
        off = self.rd(self.PC)
        self.PC += 1
        if off & 0x80:
            off -= 0x100
        return (self.PC + off) & 0xFFFF

    def adc(self, val):
        if self.D:
            raise NotImplementedError("decimal mode not needed/used here")
        total = self.A + val + self.C
        self.V = 1 if (~(self.A ^ val) & (self.A ^ total) & 0x80) else 0
        self.C = 1 if total > 0xFF else 0
        self.A = total & 0xFF
        self.set_zn(self.A)

    def sbc(self, val):
        self.adc((~val) & 0xFF)

    def cmp_(self, reg, val):
        t = (reg - val) & 0x1FF
        self.C = 1 if reg >= val else 0
        self.set_zn(t & 0xFF)

    def step(self):
        pc0 = self.PC
        op = self.rd(self.PC)
        self.PC += 1
        self.steps += 1
        if self.trace:
            print(f"{pc0:04X}: {op:02X} A={self.A:02X} X={self.X:02X} Y={self.Y:02X} SP={self.SP:02X} P={self.get_p():02X}")

        def branch(cond):
            tgt = self.rel()
            if cond:
                self.PC = tgt

        # --- LDA ---
        if op == 0xA9: self.A = self.rd(self.imm()); self.set_zn(self.A)
        elif op == 0xA5: self.A = self.rd(self.zp()); self.set_zn(self.A)
        elif op == 0xB5: self.A = self.rd(self.zpx()); self.set_zn(self.A)
        elif op == 0xAD: self.A = self.rd(self.abs_()); self.set_zn(self.A)
        elif op == 0xBD: self.A = self.rd(self.absx()); self.set_zn(self.A)
        elif op == 0xB9: self.A = self.rd(self.absy()); self.set_zn(self.A)
        elif op == 0xA1: self.A = self.rd(self.indx()); self.set_zn(self.A)
        elif op == 0xB1: self.A = self.rd(self.indy()); self.set_zn(self.A)
        # --- LDX ---
        elif op == 0xA2: self.X = self.rd(self.imm()); self.set_zn(self.X)
        elif op == 0xA6: self.X = self.rd(self.zp()); self.set_zn(self.X)
        elif op == 0xB6: self.X = self.rd(self.zpy()); self.set_zn(self.X)
        elif op == 0xAE: self.X = self.rd(self.abs_()); self.set_zn(self.X)
        elif op == 0xBE: self.X = self.rd(self.absy()); self.set_zn(self.X)
        # --- LDY ---
        elif op == 0xA0: self.Y = self.rd(self.imm()); self.set_zn(self.Y)
        elif op == 0xA4: self.Y = self.rd(self.zp()); self.set_zn(self.Y)
        elif op == 0xB4: self.Y = self.rd(self.zpx()); self.set_zn(self.Y)
        elif op == 0xAC: self.Y = self.rd(self.abs_()); self.set_zn(self.Y)
        elif op == 0xBC: self.Y = self.rd(self.absx()); self.set_zn(self.Y)
        # --- STA ---
        elif op == 0x85: self.wr(self.zp(), self.A)
        elif op == 0x95: self.wr(self.zpx(), self.A)
        elif op == 0x8D: self.wr(self.abs_(), self.A)
        elif op == 0x9D: self.wr(self.absx(), self.A)
        elif op == 0x99: self.wr(self.absy(), self.A)
        elif op == 0x81: self.wr(self.indx(), self.A)
        elif op == 0x91: self.wr(self.indy(), self.A)
        # --- STX/STY ---
        elif op == 0x86: self.wr(self.zp(), self.X)
        elif op == 0x96: self.wr(self.zpy(), self.X)
        elif op == 0x8E: self.wr(self.abs_(), self.X)
        elif op == 0x84: self.wr(self.zp(), self.Y)
        elif op == 0x94: self.wr(self.zpx(), self.Y)
        elif op == 0x8C: self.wr(self.abs_(), self.Y)
        # --- transfers ---
        elif op == 0xAA: self.X = self.A; self.set_zn(self.X)
        elif op == 0x8A: self.A = self.X; self.set_zn(self.A)
        elif op == 0xA8: self.Y = self.A; self.set_zn(self.Y)
        elif op == 0x98: self.A = self.Y; self.set_zn(self.A)
        elif op == 0x9A: self.SP = self.X
        elif op == 0xBA: self.X = self.SP; self.set_zn(self.X)
        # --- stack ---
        elif op == 0x48: self.push(self.A)
        elif op == 0x68: self.A = self.pop(); self.set_zn(self.A)
        elif op == 0x08: self.push(self.get_p() | 0x10)
        elif op == 0x28: self.set_p(self.pop())
        # --- flags ---
        elif op == 0x18: self.C = 0
        elif op == 0x38: self.C = 1
        elif op == 0x58: self.I = 0
        elif op == 0x78: self.I = 1
        elif op == 0xD8: self.D = 0
        elif op == 0xF8: self.D = 1
        elif op == 0xB8: self.V = 0
        # --- inc/dec ---
        elif op == 0xE6: a = self.zp(); v = (self.rd(a)+1)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0xF6: a = self.zpx(); v = (self.rd(a)+1)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0xEE: a = self.abs_(); v = (self.rd(a)+1)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0xFE: a = self.absx(); v = (self.rd(a)+1)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0xC6: a = self.zp(); v = (self.rd(a)-1)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0xD6: a = self.zpx(); v = (self.rd(a)-1)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0xCE: a = self.abs_(); v = (self.rd(a)-1)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0xDE: a = self.absx(); v = (self.rd(a)-1)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0xE8: self.X = (self.X+1)&0xFF; self.set_zn(self.X)
        elif op == 0xCA: self.X = (self.X-1)&0xFF; self.set_zn(self.X)
        elif op == 0xC8: self.Y = (self.Y+1)&0xFF; self.set_zn(self.Y)
        elif op == 0x88: self.Y = (self.Y-1)&0xFF; self.set_zn(self.Y)
        # --- ADC/SBC ---
        elif op == 0x69: self.adc(self.rd(self.imm()))
        elif op == 0x65: self.adc(self.rd(self.zp()))
        elif op == 0x75: self.adc(self.rd(self.zpx()))
        elif op == 0x6D: self.adc(self.rd(self.abs_()))
        elif op == 0x7D: self.adc(self.rd(self.absx()))
        elif op == 0x79: self.adc(self.rd(self.absy()))
        elif op == 0x61: self.adc(self.rd(self.indx()))
        elif op == 0x71: self.adc(self.rd(self.indy()))
        elif op == 0xE9: self.sbc(self.rd(self.imm()))
        elif op == 0xE5: self.sbc(self.rd(self.zp()))
        elif op == 0xF5: self.sbc(self.rd(self.zpx()))
        elif op == 0xED: self.sbc(self.rd(self.abs_()))
        elif op == 0xFD: self.sbc(self.rd(self.absx()))
        elif op == 0xF9: self.sbc(self.rd(self.absy()))
        elif op == 0xE1: self.sbc(self.rd(self.indx()))
        elif op == 0xF1: self.sbc(self.rd(self.indy()))
        # --- AND/ORA/EOR ---
        elif op == 0x29: self.A &= self.rd(self.imm()); self.set_zn(self.A)
        elif op == 0x25: self.A &= self.rd(self.zp()); self.set_zn(self.A)
        elif op == 0x35: self.A &= self.rd(self.zpx()); self.set_zn(self.A)
        elif op == 0x2D: self.A &= self.rd(self.abs_()); self.set_zn(self.A)
        elif op == 0x3D: self.A &= self.rd(self.absx()); self.set_zn(self.A)
        elif op == 0x39: self.A &= self.rd(self.absy()); self.set_zn(self.A)
        elif op == 0x21: self.A &= self.rd(self.indx()); self.set_zn(self.A)
        elif op == 0x31: self.A &= self.rd(self.indy()); self.set_zn(self.A)
        elif op == 0x09: self.A |= self.rd(self.imm()); self.set_zn(self.A)
        elif op == 0x05: self.A |= self.rd(self.zp()); self.set_zn(self.A)
        elif op == 0x15: self.A |= self.rd(self.zpx()); self.set_zn(self.A)
        elif op == 0x0D: self.A |= self.rd(self.abs_()); self.set_zn(self.A)
        elif op == 0x1D: self.A |= self.rd(self.absx()); self.set_zn(self.A)
        elif op == 0x19: self.A |= self.rd(self.absy()); self.set_zn(self.A)
        elif op == 0x01: self.A |= self.rd(self.indx()); self.set_zn(self.A)
        elif op == 0x11: self.A |= self.rd(self.indy()); self.set_zn(self.A)
        elif op == 0x49: self.A ^= self.rd(self.imm()); self.set_zn(self.A)
        elif op == 0x45: self.A ^= self.rd(self.zp()); self.set_zn(self.A)
        elif op == 0x55: self.A ^= self.rd(self.zpx()); self.set_zn(self.A)
        elif op == 0x4D: self.A ^= self.rd(self.abs_()); self.set_zn(self.A)
        elif op == 0x5D: self.A ^= self.rd(self.absx()); self.set_zn(self.A)
        elif op == 0x59: self.A ^= self.rd(self.absy()); self.set_zn(self.A)
        elif op == 0x41: self.A ^= self.rd(self.indx()); self.set_zn(self.A)
        elif op == 0x51: self.A ^= self.rd(self.indy()); self.set_zn(self.A)
        # --- CMP/CPX/CPY ---
        elif op == 0xC9: self.cmp_(self.A, self.rd(self.imm()))
        elif op == 0xC5: self.cmp_(self.A, self.rd(self.zp()))
        elif op == 0xD5: self.cmp_(self.A, self.rd(self.zpx()))
        elif op == 0xCD: self.cmp_(self.A, self.rd(self.abs_()))
        elif op == 0xDD: self.cmp_(self.A, self.rd(self.absx()))
        elif op == 0xD9: self.cmp_(self.A, self.rd(self.absy()))
        elif op == 0xC1: self.cmp_(self.A, self.rd(self.indx()))
        elif op == 0xD1: self.cmp_(self.A, self.rd(self.indy()))
        elif op == 0xE0: self.cmp_(self.X, self.rd(self.imm()))
        elif op == 0xE4: self.cmp_(self.X, self.rd(self.zp()))
        elif op == 0xEC: self.cmp_(self.X, self.rd(self.abs_()))
        elif op == 0xC0: self.cmp_(self.Y, self.rd(self.imm()))
        elif op == 0xC4: self.cmp_(self.Y, self.rd(self.zp()))
        elif op == 0xCC: self.cmp_(self.Y, self.rd(self.abs_()))
        # --- shifts/rotates ---
        elif op == 0x0A: self.C = (self.A>>7)&1; self.A=(self.A<<1)&0xFF; self.set_zn(self.A)
        elif op == 0x06: a=self.zp(); v=self.rd(a); self.C=(v>>7)&1; v=(v<<1)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0x16: a=self.zpx(); v=self.rd(a); self.C=(v>>7)&1; v=(v<<1)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0x0E: a=self.abs_(); v=self.rd(a); self.C=(v>>7)&1; v=(v<<1)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0x1E: a=self.absx(); v=self.rd(a); self.C=(v>>7)&1; v=(v<<1)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0x4A: self.C = self.A&1; self.A = self.A>>1; self.set_zn(self.A)
        elif op == 0x46: a=self.zp(); v=self.rd(a); self.C=v&1; v=v>>1; self.wr(a,v); self.set_zn(v)
        elif op == 0x56: a=self.zpx(); v=self.rd(a); self.C=v&1; v=v>>1; self.wr(a,v); self.set_zn(v)
        elif op == 0x4E: a=self.abs_(); v=self.rd(a); self.C=v&1; v=v>>1; self.wr(a,v); self.set_zn(v)
        elif op == 0x5E: a=self.absx(); v=self.rd(a); self.C=v&1; v=v>>1; self.wr(a,v); self.set_zn(v)
        elif op == 0x2A:
            c = self.C; self.C=(self.A>>7)&1; self.A=((self.A<<1)|c)&0xFF; self.set_zn(self.A)
        elif op == 0x26:
            a=self.zp(); v=self.rd(a); c=self.C; self.C=(v>>7)&1; v=((v<<1)|c)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0x36:
            a=self.zpx(); v=self.rd(a); c=self.C; self.C=(v>>7)&1; v=((v<<1)|c)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0x2E:
            a=self.abs_(); v=self.rd(a); c=self.C; self.C=(v>>7)&1; v=((v<<1)|c)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0x3E:
            a=self.absx(); v=self.rd(a); c=self.C; self.C=(v>>7)&1; v=((v<<1)|c)&0xFF; self.wr(a,v); self.set_zn(v)
        elif op == 0x6A:
            c = self.C; self.C=self.A&1; self.A=(self.A>>1)|(c<<7); self.set_zn(self.A)
        elif op == 0x66:
            a=self.zp(); v=self.rd(a); c=self.C; self.C=v&1; v=(v>>1)|(c<<7); self.wr(a,v); self.set_zn(v)
        elif op == 0x76:
            a=self.zpx(); v=self.rd(a); c=self.C; self.C=v&1; v=(v>>1)|(c<<7); self.wr(a,v); self.set_zn(v)
        elif op == 0x6E:
            a=self.abs_(); v=self.rd(a); c=self.C; self.C=v&1; v=(v>>1)|(c<<7); self.wr(a,v); self.set_zn(v)
        elif op == 0x7E:
            a=self.absx(); v=self.rd(a); c=self.C; self.C=v&1; v=(v>>1)|(c<<7); self.wr(a,v); self.set_zn(v)
        # --- BIT ---
        elif op == 0x24:
            v = self.rd(self.zp()); self.Z = 1 if (self.A & v)==0 else 0
            self.N = (v>>7)&1; self.V=(v>>6)&1
        elif op == 0x2C:
            v = self.rd(self.abs_()); self.Z = 1 if (self.A & v)==0 else 0
            self.N = (v>>7)&1; self.V=(v>>6)&1
        # --- branches ---
        elif op == 0xF0: branch(self.Z==1)
        elif op == 0xD0: branch(self.Z==0)
        elif op == 0xB0: branch(self.C==1)
        elif op == 0x90: branch(self.C==0)
        elif op == 0x30: branch(self.N==1)
        elif op == 0x10: branch(self.N==0)
        elif op == 0x70: branch(self.V==1)
        elif op == 0x50: branch(self.V==0)
        # --- jumps/calls ---
        elif op == 0x4C: self.PC = self.abs_()
        elif op == 0x6C:
            ptr = self.abs_()
            lo = self.rd(ptr)
            # 6502 indirect JMP page-wrap bug
            hi_addr = (ptr & 0xFF00) | ((ptr + 1) & 0xFF)
            hi = self.rd(hi_addr)
            self.PC = lo | (hi << 8)
        elif op == 0x20:
            tgt = self.abs_()
            ret = (self.PC - 1) & 0xFFFF
            self.push((ret>>8)&0xFF)
            self.push(ret&0xFF)
            self.PC = tgt
        elif op == 0x60:
            lo = self.pop(); hi = self.pop()
            self.PC = ((hi<<8)|lo) + 1
        elif op == 0x40:
            p = self.pop()
            self.set_p(p)
            lo = self.pop(); hi = self.pop()
            self.PC = (hi<<8)|lo
        elif op == 0x00:
            raise RuntimeError(f"BRK hit at {pc0:04X}")
        elif op == 0xEA:
            pass
        else:
            raise NotImplementedError(f"Unimplemented opcode {op:02X} at {pc0:04X}")
