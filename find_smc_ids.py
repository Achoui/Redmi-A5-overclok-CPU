#!/usr/bin/env python3
"""Busca los IDs SMC (0x820006xx) en sprd_sip_svc.ko y la funcion que los usa."""
import sys
from pathlib import Path

from capstone import Cs, CS_ARCH_ARM64, CS_MODE_ARM
from elftools.elf.elffile import ELFFile

KO = Path(__file__).resolve().parents[1] / "out" / "ramdisk" / "sprd_sip_svc.ko"


def main():
    with open(KO, "rb") as f:
        elf = ELFFile(f)
        text = elf.get_section_by_name(".text")
        data = text.data()
        base = text["sh_addr"]
        syms = []
        sym = elf.get_section_by_name(".symtab")
        for s in sym.iter_symbols():
            if s["st_shndx"] != "SHN_UNDEF" and s.name and s["st_size"]:
                syms.append((s["st_value"], s["st_value"] + s["st_size"], s.name))
        syms.sort()

        md = Cs(CS_ARCH_ARM64, CS_MODE_ARM)
        md.detail = False
        insns = list(md.disasm(data, base))
        # localizar "movz/mov w0, #0x6xx" seguido de "movk w0, #0x8200, lsl #16"
        for i, ins in enumerate(insns):
            if ins.mnemonic in ("movz", "mov") and ins.op_str[:3] in ("w0,", "w0 "):
                try:
                    val = int(ins.op_str.split("#")[1].split(",")[0], 16)
                except (IndexError, ValueError):
                    continue
                if not (0x600 <= val <= 0x6FF):
                    continue
                window = insns[i:i + 24]
                txt = " ".join(x.mnemonic + " " + x.op_str for x in window)
                if "0x8200" in txt:
                    fn = "?"
                    for a, b, n in syms:
                        if a <= ins.address < b:
                            fn = n
                            break
                    print(f"0x{ins.address:06x}  SMC 0x8200{val:04x}  en {fn}")
                    print("   ", " | ".join(x.mnemonic + " " + x.op_str for x in window[:8]))


if __name__ == "__main__":
    main()
