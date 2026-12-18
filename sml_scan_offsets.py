#!/usr/bin/env python3
"""Busca instrucciones que lean/escriban offsets concretos en el SML."""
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


def main():
    pat = sys.argv[1] if len(sys.argv) > 1 else r"#0x4[8c]"
    what = sys.argv[2] if len(sys.argv) > 2 else "both"
    raw, mem = load()
    md = Cs(CS_ARCH_ARM64, CS_MODE_ARM)
    code = bytes(mem[BASE:])
    insns = list(md.disasm(code, 0))
    hits = []
    for i, ins in enumerate(insns):
        if not re.search(pat, ins.op_str):
            continue
        if what == "ldr" and ins.mnemonic not in ("ldr", "ldrb", "ldrh"):
            continue
        if what == "str" and ins.mnemonic not in ("str", "strb", "strh"):
            continue
        hits.append(i)
    print("hits:", len(hits))
    for i in hits:
        lo = max(0, i - 6)
        hi = min(len(insns), i + 7)
        # localizar inicio de funcion hacia atras
        start = lo
        for j in range(i, max(0, i - 200), -1):
            if insns[j].mnemonic == "stp" and "x29, x30" in insns[j].op_str and "[sp, #-" in insns[j].op_str:
                start = j
                break
        print("=== hit 0x%05x (func approx 0x%05x) ===" % (insns[i].address, insns[start].address))
        for j in range(start, min(len(insns), i + 8)):
            ins = insns[j]
            mark = " >>" if j == i else "   "
            print("%s0x%05x: %-8s %s" % (mark, ins.address, ins.mnemonic, ins.op_str))
        print()


if __name__ == "__main__":
    main()
