# -*- coding: utf-8 -*-
"""
parse_cpu_dvfs.py — Extrae y decodifica las tablas DVFS de CPU (y GPU de referencia)
de un vendor_boot GKI v4, un .dtb crudo o cualquier binario que contenga un FDT.

Uso:  python parse_cpu_dvfs.py <archivo1> [archivo2 ...]
"""
import hashlib
import struct
import sys


def align4(n):
    return (n + 3) & ~3


def find_fdt(data):
    """Devuelve (fdt_bytes, descripcion_origen) o (None, motivo)."""
    if data[:4] == b"\xd0\x0d\xfe\xed":
        return data, "dtb crudo"
    if data[:8] == b"VNDRBOOT":
        page = struct.unpack_from("<I", data, 12)[0]
        rd_size = struct.unpack_from("<I", data, 24)[0]
        dtb_size, dtb_addr = struct.unpack_from("<IQ", data, 2100)
        off = page + ((rd_size + page - 1) // page) * page
        blob = data[off:off + dtb_size]
        if blob[:4] == b"\xd0\x0d\xfe\xed":
            return blob, f"vendor_boot: dtb @0x{off:x} size={dtb_size}"
        return blob[64:64 + dtb_size], f"vendor_boot: dtb @0x{off:x} +64 wrapper, size={dtb_size}"
    # busqueda generica del magic FDT
    idx = data.find(b"\xd0\x0d\xfe\xed")
    if idx >= 0:
        total = struct.unpack_from(">I", data, idx + 4)[0]
        return data[idx:idx + total], f"magic FDT @0x{idx:x} total={total}"
    return None, "no se encontro FDT"


def parse_fdt(fdt):
    """Recorre el FDT. Devuelve lista de (path, nombre, offset_valor, len_valor)."""
    (magic, total, off_struct, off_strings, _rsv, _ver, _last, _cpu,
     sz_strings, sz_struct) = struct.unpack(">10I", fdt[:40])
    if magic != 0xD00DFEED:
        raise ValueError("FDT magic invalido")
    strings = fdt[off_strings:off_strings + sz_strings]

    def getstr(off):
        end = strings.find(b"\0", off)
        return strings[off:end].decode("utf-8", "replace") if end >= 0 else "<mal>"

    stack, props = [], []
    pos, end_s = off_struct, off_struct + sz_struct
    while pos + 4 <= end_s:
        tok = struct.unpack_from(">I", fdt, pos)[0]
        pos += 4
        if tok == 1:  # BEGIN_NODE
            e = fdt.find(b"\0", pos, end_s)
            stack.append(fdt[pos:e].decode("utf-8", "replace"))
            pos = align4(e + 1)
        elif tok == 2:  # END_NODE
            if stack:
                stack.pop()
        elif tok == 3:  # PROP
            plen, nameoff = struct.unpack_from(">II", fdt, pos)
            pos += 8
            name = getstr(nameoff)
            props.append(("/" + "/".join(stack), name, pos, plen))
            pos = align4(pos + plen)
        elif tok == 9:  # END
            break
        # tokens 4 (NOP) y 5 se ignoran
    return props


def words_be(b):
    n = len(b) // 4
    if n == 0:
        return ()
    return struct.unpack(">" + "I" * n, b)


def rows(w, ncols):
    return [w[i:i + ncols] for i in range(0, len(w) - len(w) % ncols, ncols)]


CPU_PATH_KEY = "cpudvfs"
GPU_NODE_KEY = "gpu@"


def dump(path):
    with open(path, "rb") as f:
        data = f.read()
    print("=" * 100)
    print(f"FILE {path}")
    print(f"  size={len(data)} sha256={hashlib.sha256(data).hexdigest()[:16]} magic={data[:8]!r}")
    fdt, src = find_fdt(data)
    if fdt is None:
        print("  ERROR:", src)
        return
    print(f"  origen: {src}")
    props = parse_fdt(fdt)

    # 1) inventario de variantes de tablas (nombres de propiedades)
    variantes = sorted({p[1] for p in props
                        if "_tbl_" in p[1] or p[1].startswith("operating-points-")})
    print(f"  variantes de tablas presentes ({len(variantes)}):")
    for v in variantes:
        print(f"    - {v}")

    # 2) cpudvfs: tablas de cluster (freq, volt, mpll_idx, flag) y props extra
    print("  --- cpudvfs-dev (tablas de cluster, 4 palabras por fila) ---")
    for ppath, pname, voff, plen in props:
        if CPU_PATH_KEY in ppath:
            if "_tbl_" in pname and plen % 4 == 0:
                w = words_be(fdt[voff:voff + plen])
                print(f"  {ppath}\n      {pname} len={plen} filas={plen//16}")
                for r in rows(w, 4):
                    print(f"        freq={r[0]/1e6:8.3f} MHz  volt={r[1]/1000:7.3f} V  idx={r[2]:2d}  flag={r[3]}")
            elif pname in ("dvfs_bin", "nvmem-cells", "temp-threshold", "compatible", "dvfs-params"):
                val = fdt[voff:voff + plen]
                print(f"  {ppath}\n      {pname} len={plen}: {val[:64].hex() if plen > 64 else val.hex()}")

    # 3) opp-table0 / opp-table1 (pares freq, volt)
    print("  --- opp-table0 / opp-table1 (pares freq, volt) ---")
    for ppath, pname, voff, plen in props:
        if ppath in ("/opp-table0", "/opp-table1") and pname.startswith("operating-points"):
            w = words_be(fdt[voff:voff + plen])
            print(f"  {ppath}\n      {pname} len={plen} pares={plen//8}")
            for r in rows(w, 2):
                print(f"        {r[0]/1e6:8.3f} MHz @ {r[1]/1000:7.3f} V")

    # 4) GPU de referencia
    print("  --- GPU (referencia) ---")
    for ppath, pname, voff, plen in props:
        if GPU_NODE_KEY in ppath and pname in ("operating-points", "sprd,dvfs-lists",
                                               "sprd,dvfs-range-max", "sprd,dvfs-scene-extreme"):
            w = words_be(fdt[voff:voff + plen])
            if plen % 4 == 0 and plen <= 400:
                print(f"  {ppath}\n      {pname} len={plen}: {w}")
            else:
                print(f"  {ppath}\n      {pname} len={plen}: <demasiado largo para mostrar>")


if __name__ == "__main__":
    for p in sys.argv[1:]:
        dump(p)
