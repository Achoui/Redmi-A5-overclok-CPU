#!/usr/bin/env python3
"""Desensambla un rango virtual del SML con referencias a strings y simbolos."""
import argparse
import struct
import sys

from capstone import Cs, CS_ARCH_ARM64, CS_MODE_ARM

SML = r"SerenityUnlock-Tool\sml-pristine.bin"
DHTB = 0x200
BASE = 0x200


def load_image():
    raw = open(SML, "rb").read()
    mem = bytearray(raw[:0x20240])
    return raw, mem


def apply_relocs(raw, mem):
    for off in range(0x1e460, 0x20428, 24):
        ro, typ, add = struct.unpack_from("<QQQ", raw, off)
        if typ == 0x403 and ro < 0x20240 and add < 0x20240:
            struct.pack_into("<Q", mem, ro, add)


def cstr(mem, addr):
    if not (0 <= addr < len(mem)):
        return None
    end = mem.find(b"\0", addr)
    if end < 0:
        end = addr + 64
    try:
        s = mem[addr:end].decode("utf-8")
    except UnicodeDecodeError:
        return None
    if s and all(32 <= ord(c) < 127 or c in "\t\r\n" for c in s):
        return s
    return None


def dump(mem, start, end, base=0):
    md = Cs(CS_ARCH_ARM64, CS_MODE_ARM)
    code = bytes(mem[BASE + start: BASE + end])
    adrp = {}
    for ins in md.disasm(code, start):
        note = ""
        m = None
        ops = ins.op_str
        # adrp xN, #0x...
        if ins.mnemonic == "adrp" and ops.startswith("x"):
            try:
                reg, imm = ops.split(", #")
                adrp[reg] = int(imm, 16)
            except ValueError:
                pass
        if ins.mnemonic == "add" and ops.startswith("x"):
            parts = ops.split(", ")
            if len(parts) == 3 and parts[2].startswith("#"):
                dest, src, imm = parts
                if src in adrp:
                    target = adrp[src] + int(imm[1:], 16)
                    s = cstr(mem, target)
                    if s:
                        note = "  ; 0x%05x %r" % (target, s)
                    elif 0x1000 <= target < len(mem):
                        note = "  ; 0x%05x" % target
        if ins.mnemonic in ("bl", "b") and ops.startswith("#0x"):
            note = "  ; -> 0x%s" % ops[3:]
        print("0x%05x: %-8s %-24s%s" % (ins.address, ins.mnemonic, ops, note))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("start", type=lambda x: int(x, 0))
    ap.add_argument("end", type=lambda x: int(x, 0))
    args = ap.parse_args()
    raw, mem = load_image()
    apply_relocs(raw, mem)
    dump(mem, args.start, args.end)


if __name__ == "__main__":
    main()
