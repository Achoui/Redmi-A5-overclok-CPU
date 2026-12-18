#!/usr/bin/env python3
"""Genera el SML magic64 con las tablas DVFS "od" (BIG 2210 / LITTLE 1820).

Uso:
    python build_sml_magic.py                # big 2210 + little 1820
    python build_sml_magic.py --big-only     # solo big 2210
    python build_sml_magic.py --out otra.img

Entradas (relativas a este script):
    ../imagenes/sml-pristine.bin              SML stock (1 MiB)
    ../magic64/bin/patched.bin                magic64 aplicado al stock (payload intacto)

Salida:
    ../imagenes/sml_magic2210_1820_serenity.img (1 MiB, padding cero recortado)

Qué hace:
  El SML elige la tabla DVFS con una tabla de selección (virtual 0x16ea8) cuya
  clave es (ver<<24)|(cluster<<20)|(bin<<16)|(temp&0xffff) y cuyo puntero (u64)
  apunta a un descriptor de 0x50 bytes. Redirigimos los descriptores activos
  a los descriptores de fábrica "od":
      BIG    0x19598 (1820) -> 0x18450 (2210 @1040 mV)
      LITTLE 0x18470 (1612) -> 0x19c60 (1820 @965.625 mV)
  Para cada descriptor parcheamos DOS veces (por si la relocalización ocurre
  antes o después del stub de magic64):
      a) el campo r_addend de las relocaciones R_AARCH64_RELATIVE
      b) el puntero ya relocalizado en runtime (L0 + r_offset)
  L0 = 0xB0000000 (reserved-memory sml-mem@b0000000).

El payload firmado NO se modifica: la firma del SML sigue siendo válida y el
SPL lo acepta. El stub de magic64 copia el payload 0x10 bytes atrás en RAM,
aplica patch_data y salta al entry real.
"""
import argparse
import hashlib
import struct
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
PRISTINE = HERE.parent / "imagenes" / "sml-pristine.bin"
PATCHED = HERE.parent / "magic64" / "Patch-Post-Verification" / "bin" / "patched.bin"
OUTDIR = HERE.parent / "imagenes"

L0 = 0xB0000000
PAYLOAD_SIZE = 0x20240
MAGIC_START = 0x210 + PAYLOAD_SIZE
PATCH_AREA = MAGIC_START + 0x70
PATCH_SPACE = 0x80

# (descriptor viejo, descriptor nuevo, nombre)
REDIRECTS = [
    (0x19598, 0x18450, "BIG 1820->2210"),
    (0x18470, 0x19c60, "LITTLE 1612->1820"),
]


def parse_rela(data: bytes):
    """Devuelve la lista de (file_off, r_offset, r_addend) de la tabla RELA.

    Los registros son de 24 bytes: {r_offset u64, r_info u64 (0x403), addend u64}.
    Buscamos el mayor bloque contiguo plausible en cualquiera de las 3
    alineaciones de 8 bytes.
    """
    best = []
    for mod in (0, 8, 16):
        run = []
        o = mod
        while o + 24 <= len(data):
            ro, ri, ra = struct.unpack_from("<QQQ", data, o)
            if ri == 0x403 and 0x1000 <= ro < 0x30000 and 0x0 <= ra < 0x30000:
                run.append((o, ro, ra))
                o += 24
            else:
                if len(run) > len(best):
                    best = run
                run = []
                o += 8
        if len(run) > len(best):
            best = run
    return best


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--big-only", action="store_true", help="solo BIG 2210 (little stock)")
    ap.add_argument("--out", default="")
    args = ap.parse_args()

    p = PRISTINE.read_bytes()
    b = bytearray(PATCHED.read_bytes())

    assert len(p) == 0x100000, "sml-pristine.bin debe ser 1 MiB"
    assert len(b) == 0x100100, "patched.bin debe ser 0x100100 bytes"
    assert struct.unpack_from("<I", b, 0x30)[0] == 0x20340, "mImgSize inesperado"
    assert b[0x210:0x210 + PAYLOAD_SIZE] == p[0x200:0x200 + PAYLOAD_SIZE], \
        "el payload de patched.bin no coincide con el SML stock"
    assert all(x == 0 for x in b[0x100000:0x100100]), "la cola no es padding cero"

    recs = parse_rela(p)
    print("registros RELA encontrados: %d" % len(recs))
    if not recs:
        sys.exit("no se encontro la tabla RELA")

    redirects = REDIRECTS[:1] if args.big_only else REDIRECTS
    buf = bytearray()
    for old, new, name in redirects:
        refs = [(o, ro, ra) for (o, ro, ra) in recs if ra == old]
        if not refs:
            sys.exit("descriptor 0x%x sin referencias" % old)
        print("%s: descriptor 0x%x -> 0x%x (%d refs)" % (name, old, new, len(refs)))
        for o, ro, ra in refs:
            fa = o + 16                      # campo r_addend (fichero)
            addr = L0 + (fa - 0x200)
            buf += struct.pack("<III", addr, 1, new)
            print("   addend file 0x%05x @ 0x%08x = 0x%08x" % (fa, addr, new))
        for o, ro, ra in refs:
            addr = L0 + ro
            buf += struct.pack("<III", addr, 1, L0 + new)
            print("   ptr    r_off 0x%05x @ 0x%08x = 0x%08x" % (ro, addr, L0 + new))
    buf += struct.pack("<I", 0)
    if len(buf) > PATCH_SPACE:
        sys.exit("patch_data no cabe (%d > %d)" % (len(buf), PATCH_SPACE))
    assert all(x == 0 for x in b[PATCH_AREA:PATCH_AREA + PATCH_SPACE])
    b[PATCH_AREA:PATCH_AREA + len(buf)] = buf
    print("patch_data: %d bytes" % len(buf))

    out = bytes(b[:0x100000])
    name = args.out or ("sml_magic2210_serenity.img" if args.big_only
                        else "sml_magic2210_1820_serenity.img")
    outpath = OUTDIR / name
    outpath.write_bytes(out)
    print("escrito %s (%d bytes)" % (outpath, len(out)))
    print("md5    %s" % hashlib.md5(out).hexdigest())
    print("sha256 %s" % hashlib.sha256(out).hexdigest())


if __name__ == "__main__":
    main()