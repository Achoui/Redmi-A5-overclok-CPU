#!/usr/bin/env python3
"""SML magic64 v3: BIG 2210 MHz + LITTLE 1820 MHz.

Amplia v2 (solo big). Ademas de redirigir el descriptor activo del big
(0x19598 -> 0x18450), redirige el del little (0x18470 -> 0x19c60), cuya
tabla p0 de fabrica (bin=1, igual que nuestro chip) es 614.4 .. 1820 MHz
(10 OPP, 1820 @ 965.625 mV) con sus blobs de config.

Se parchean, para cada descriptor, los addends de reloc y los punteros ya
relocalizados (cubre ambos ordenes posibles reloc/shellcode).
"""
import hashlib
import pickle
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PATCHED = ROOT / "repos-ref" / "unisoc_chipram_signcheck_exploit" / "Patch-Post-Verification" / "bin" / "patched.bin"
PRISTINE = ROOT / "oc-cpu-serenity" / "backups" / "sml-pristine.bin"
OUT = ROOT / "oc-cpu-serenity" / "out" / "sml_magic2210_1820_serenity.img"
RELA_PKL = ROOT / "oc-cpu-serenity" / "out" / "rela.pkl"

L0 = 0xB0000000
PAYLOAD_SIZE = 0x20240
MAGIC_START = 0x210 + PAYLOAD_SIZE
PATCH_AREA = MAGIC_START + 0x70
PATCH_SPACE = 0x80

REDIRECTS = [
    (0x19598, 0x18450),   # BIG:    activo 1820 -> fabrica ver4/bin1 2210@1040
    (0x18470, 0x19c60),   # LITTLE: activo 1612 -> fabrica ver4/bin1 1820@965.625
]


def main():
    b = bytearray(PATCHED.read_bytes())
    p = PRISTINE.read_bytes()
    assert len(b) == 0x100100
    assert struct.unpack_from("<I", b, 0x30)[0] == 0x20340
    assert b[0x210:0x210 + PAYLOAD_SIZE] == p[0x200:0x200 + PAYLOAD_SIZE]
    assert all(x == 0 for x in b[0x100000:0x100100])

    best = pickle.loads(RELA_PKL.read_bytes())

    buf = bytearray()
    for old, new in REDIRECTS:
        recs = [(o, ro, ra) for o, ro, ra in best if ra == old]
        print("descriptor 0x%x -> 0x%x (%d refs)" % (old, new, len(recs)))
        for off, ro, ra in recs:
            fo_add = off + 16                    # campo addend en fichero
            addr_add = L0 + (fo_add - 0x200)
            buf += struct.pack("<III", addr_add, 1, new)
            print("   addend file 0x%x @ 0x%08x = 0x%08x" % (fo_add, addr_add, new))
        for off, ro, ra in recs:
            addr_ptr = L0 + ro
            buf += struct.pack("<III", addr_ptr, 1, L0 + new)
            print("   ptr    r_off 0x%05x @ 0x%08x = 0x%08x" % (ro, addr_ptr, L0 + new))
    buf += struct.pack("<I", 0)
    assert len(buf) <= PATCH_SPACE, "patch_data no cabe: %d" % len(buf)
    assert all(x == 0 for x in b[PATCH_AREA:PATCH_AREA + PATCH_SPACE])
    b[PATCH_AREA:PATCH_AREA + len(buf)] = buf
    print("patch_data: %d bytes" % len(buf))

    out = bytes(b[:0x100000])
    OUT.write_bytes(out)
    print("escrito %s (%d bytes)" % (OUT, len(out)))
    print("md5    %s" % hashlib.md5(out).hexdigest())
    print("sha256 %s" % hashlib.sha256(out).hexdigest())


if __name__ == "__main__":
    main()