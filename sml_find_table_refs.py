# -*- coding: utf-8 -*-
"""
sml_find_table_refs.py — Busca referencias a las tablas DVFS del SML.

Uso: python sml_find_table_refs.py <sml.bin>
"""
import re
import struct
import sys

from capstone import Cs, CS_ARCH_ARM64, CS_MODE_ARM

path = sys.argv[1]
d = open(path, "rb").read()

TABLES = {
    0x176f8: "cluster1 10 entradas (2210)",
    0x17f80: "cluster1 9 entradas (1950)",
    0x183c8: "cluster1 ACTIVA 7 entradas (1820)",
    0x18c40: "cluster0 10 entradas (1820)",
    0x18ec8: "cluster0 alta 5 entradas (1820)",
    0x194c8: "2210/1040",
    0x1a3d8: "2210/1050",
}

print("=== punteros u64 a las tablas ===")
for off in range(0, len(d) - 8, 8):
    v = struct.unpack_from("<Q", d, off)[0]
    if v in TABLES:
        print(f"  0x{off:05x}: 0x{v:x}  {TABLES[v]}")

print("\n=== referencias adrp/add o adrp/ldr en el codigo ===")
md = Cs(CS_ARCH_ARM64, CS_MODE_ARM)
code_lo, code_hi = 0x200, 0x11500
cur = {}
for ins in md.disasm(d[code_lo:code_hi], code_lo):
    if ins.mnemonic == "adrp":
        m = re.match(r"(x\d+), #0x([0-9a-f]+)", ins.op_str)
        if m:
            cur[m.group(1)] = int(m.group(2), 16)
    elif ins.mnemonic in ("add", "ldr", "ldrb", "ldrh", "str"):
        m = re.match(r"(x\d+), \[(x\d+)(?:, #0x([0-9a-f]+))?\]", ins.op_str)
        if m and m.group(2) in cur:
            tgt = cur[m.group(2)] + (int(m.group(3), 16) if m.group(3) else 0)
            if tgt in TABLES:
                print(f"  0x{ins.address:05x}: {ins.mnemonic:4s} {ins.op_str}  -> 0x{tgt:x} {TABLES[tgt]}")
        m = re.match(r"(x\d+), (x\d+), #0x([0-9a-f]+)", ins.op_str)
        if m and m.group(2) in cur:
            tgt = cur[m.group(2)] + int(m.group(3), 16)
            if tgt in TABLES:
                print(f"  0x{ins.address:05x}: {ins.mnemonic:4s} {ins.op_str}  -> 0x{tgt:x} {TABLES[tgt]}")
