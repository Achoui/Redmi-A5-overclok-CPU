#!/usr/bin/env python3
"""Lista lecturas/escrituras de un offset de struct en el SML, agrupadas por funcion."""
import re
import struct
import sys

from capstone import Cs, CS_ARCH_ARM64, CS_MODE_ARM

SML = r"SerenityUnlock-Tool\sml-pristine.bin"
BASE = 0x200
SIZE = 0x20240


def load():
    raw = open(SML, "rb").read()
    mem = bytearray(raw[:SIZE])
    for off in range(0x1e460, 0x20428, 24):
        ro, typ, add = struct.unpack_from("<QQQ", raw, off)
        if typ == 0x403 and ro < SIZE and add < SIZE:
            struct.pack_into("<Q", mem, ro, add)
    return raw, mem


def func_start(insns, idx):
    for j in range(idx, max(0, idx - 400), -1):
        ins = insns[j]
        if ins.mnemonic == "stp" and "x29, x30" in ins.op_str and "[sp, #-" in ins.op_str:
            return j
        if ins.mnemonic == "sub" and ins.op_str.startswith("sp, sp, #") and j + 1 < len(insns) and insns[j + 1].mnemonic == "mov" and insns[j + 1].op_str == "x29, sp":
            return j
    return max(0, idx - 40)


def main():
    off = sys.argv[1] if len(sys.argv) > 1 else "0x48"
    raw, mem = load()
    md = Cs(CS_ARCH_ARM64, CS_MODE_ARM)
    code = bytes(mem[BASE:])
    insns = list(md.disasm(code, 0))
    pat = re.compile(r"\[x\d+, #%s\]" % off)
    seen = set()
    for i, ins in enumerate(insns):
        if ins.mnemonic not in ("ldr", "ldrb", "ldrh", "str", "strb", "strh"):
            continue
        if not pat.search(ins.op_str):
            continue
        s = func_start(insns, i)
        if s in seen:
            continue
        seen.add(s)
        print("=== funcion 0x%05x (hit 0x%05x: %s %s) ===" % (insns[s].address, ins.address, ins.mnemonic, ins.op_str))
        for j in range(s, min(len(insns), s + 120)):
            x = insns[j]
            mark = " >>" if j == i else "   "
            print("%s0x%05x: %-8s %s" % (mark, x.address, x.mnemonic, x.op_str))
            if x.mnemonic == "ret" and j > i:
                break
        print()


if __name__ == "__main__":
    main()
