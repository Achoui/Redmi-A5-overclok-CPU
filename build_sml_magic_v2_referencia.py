#!/usr/bin/env python3
"""Construye el SML magic64 v2 (post-verificacion) para serenity -> BIG 2210 MHz.

Idea (ver analisis):
  - La tabla de seleccion de DVFS del SML (virt 0x16ea8) mapea
        key = (ver<<24) | (cluster<<20) | (bin<<16) | (temp & 0xffff)
    al descriptor de tablas.
  - En este movil, BIG usa key 0x0211feee (ver=2, cluster=1, bin=1, temp=-274)
    -> descriptor 0x19598 -> tabla 768..1820 MHz @750..870 mV (7 OPP).
  - Existe un descriptor de fabrica ver=4/bin=1 (0x18450) cuya tabla p0 es
    768..2210 MHz @750..1040 mV (10 OPP) con sus propios blobs de config, y
    cuya tabla little (p2) es identica a la activa actual.
  - Redirigimos las referencias al descriptor 0x19598 hacia 0x18450.

Como el payload firmado NO se toca (magic64 anade codigo tras el payload y
copia el payload 0x10 bytes atras en runtime), la firma original sigue siendo
valida. El shellcode aplica los parches antes de saltar al entry del SML.

Parcheamos DOS veces lo mismo para cubrir ambos ordenes posibles (relocs antes
o despues del shellcode):
  a) addend de las relocaciones R_AARCH64_RELATIVE que apuntan a 0x19598
     -> 0x18450  (si el SML se relocaliza despues del shellcode)
  b) punteros ya relocalizados en runtime (L0 + r_offset)
     -> L0 + 0x18450 (si el loader relocaliza antes del shellcode)

L0 = 0xB0000000 (reserved-memory sml-mem@b0000000; alineado a pagina, que es
lo que asume el shellcode de magic64).
"""
import hashlib
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PATCHED = ROOT / "repos-ref" / "unisoc_chipram_signcheck_exploit" / "Patch-Post-Verification" / "bin" / "patched.bin"
PRISTINE = ROOT / "oc-cpu-serenity" / "backups" / "sml-pristine.bin"
OUT = ROOT / "oc-cpu-serenity" / "out" / "sml_magic2210c_serenity.img"
RELA_PKL = ROOT / "oc-cpu-serenity" / "out" / "rela.pkl"

L0 = 0xB0000000
PAYLOAD_SIZE = 0x20240
MAGIC_START = 0x210 + PAYLOAD_SIZE      # 0x20450 (fichero)
PATCH_AREA = MAGIC_START + 0x70         # 0x204c0 (fichero)
PATCH_SPACE = 0x80

OLD_DESC = 0x19598   # descriptor activo actual (BIG 1820)
NEW_DESC = 0x18450   # descriptor de fabrica ver4/bin1 (BIG 2210@1040)


def main():
    b = bytearray(PATCHED.read_bytes())
    p = PRISTINE.read_bytes()
    assert len(b) == 0x100100, hex(len(b))
    assert struct.unpack_from("<I", b, 0x30)[0] == 0x20340
    assert b[0x210:0x210 + PAYLOAD_SIZE] == p[0x200:0x200 + PAYLOAD_SIZE], "payload no identico!"
    assert all(x == 0 for x in b[0x100000:0x100100]), "cola no es padding cero"

    import pickle
    best = pickle.loads(RELA_PKL.read_bytes())
    recs = [(off, ro, ra) for off, ro, ra in best]

    # (a) addend fields de records con addend == OLD_DESC
    addend_offs = [off + 16 for off, ro, ra in recs if ra == OLD_DESC]
    # (b) r_offset (puntero final) de esos mismos records
    ptr_offs = [ro for off, ro, ra in recs if ra == OLD_DESC]
    print("records con addend 0x%x: %d" % (OLD_DESC, len(addend_offs)))
    for off, ro, ra in recs:
        if ra == OLD_DESC:
            print("  addend field file 0x%x -> VA 0x%x ; r_offset 0x%x -> VA 0x%x" %
                  (off + 16, L0 + (off + 16 - 0x200), ro, L0 + ro))

    entries = []
    for fo in addend_offs:
        entries.append((L0 + (fo - 0x200), 1, [NEW_DESC]))
    for ro in ptr_offs:
        entries.append((L0 + ro, 1, [L0 + NEW_DESC]))

    buf = bytearray()
    for addr, cnt, vals in entries:
        buf += struct.pack("<II", addr, cnt)
        for v in vals:
            buf += struct.pack("<I", v)
        print("  patch *0x%08x = 0x%08x" % (addr, vals[0]))
    buf += struct.pack("<I", 0)  # terminador
    assert len(buf) <= PATCH_SPACE, len(buf)
    assert all(x == 0 for x in b[PATCH_AREA:PATCH_AREA + PATCH_SPACE])
    b[PATCH_AREA:PATCH_AREA + len(buf)] = buf
    print("patch_data: %d bytes en file 0x%x" % (len(buf), PATCH_AREA))

    # recortar padding cero final para caber en la particion de 1 MiB
    out = bytes(b[:0x100000])
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(out)
    print("escrito %s (%d bytes = 0x%x)" % (OUT, len(out), len(out)))
    print("md5    %s" % hashlib.md5(out).hexdigest())
    print("sha256 %s" % hashlib.sha256(out).hexdigest())


if __name__ == "__main__":
    main()
