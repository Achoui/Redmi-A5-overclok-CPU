# -*- coding: utf-8 -*-
"""
dump_fdt_tree.py — Localiza TODOS los FDT de un vendor_boot y vuelca su arbol de nodos.
Filtra por palabras clave para encontrar donde vive el DVFS de CPU en el serenity.

Uso: python dump_fdt_tree.py <archivo> [filtro1 filtro2 ...]
"""
import struct
import sys


def align4(n):
    return (n + 3) & ~3


def find_all_fdt(data):
    """Devuelve lista de (offset, total, fdt_bytes)."""
    res = []
    pos = 0
    while True:
        idx = data.find(b"\xd0\x0d\xfe\xed", pos)
        if idx < 0:
            break
        total = struct.unpack_from(">I", data, idx + 4)[0]
        if 40 <= total <= len(data) - idx:
            res.append((idx, total, data[idx:idx + total]))
            pos = idx + total
        else:
            pos = idx + 4
    return res


def parse_fdt(fdt):
    (magic, total, off_struct, off_strings, _rsv, _ver, _last, _cpu,
     sz_strings, sz_struct) = struct.unpack(">10I", fdt[:40])
    strings = fdt[off_strings:off_strings + sz_strings]

    def getstr(off):
        end = strings.find(b"\0", off)
        return strings[off:end].decode("utf-8", "replace") if end >= 0 else "?"

    stack, nodes, props = [], [], []
    pos, end_s = off_struct, off_struct + sz_struct
    while pos + 4 <= end_s:
        tok = struct.unpack_from(">I", fdt, pos)[0]
        pos += 4
        if tok == 1:
            e = fdt.find(b"\0", pos, end_s)
            stack.append(fdt[pos:e].decode("utf-8", "replace"))
            nodes.append("/" + "/".join(stack))
            pos = align4(e + 1)
        elif tok == 2:
            if stack:
                stack.pop()
        elif tok == 3:
            plen, nameoff = struct.unpack_from(">II", fdt, pos)
            pos += 8
            props.append(("/" + "/".join(stack), getstr(nameoff), plen))
            pos = align4(pos + plen)
        elif tok == 9:
            break
    return nodes, props


def main():
    path = sys.argv[1]
    filtros = [f.lower() for f in sys.argv[2:]]
    data = open(path, "rb").read()
    print(f"FILE {path} size={len(data)}")

    # cabecera vendor_boot
    if data[:8] == b"VNDRBOOT":
        page = struct.unpack_from("<I", data, 12)[0]
        rd = struct.unpack_from("<I", data, 24)[0]
        dtb_size, dtb_addr = struct.unpack_from("<IQ", data, 2100)
        off = page + ((rd + page - 1) // page) * page
        print(f"vendor_boot v4: page={page} ramdisk={rd} dtb_size={dtb_size} dtb_off=0x{off:x}")

    fdts = find_all_fdt(data)
    print(f"FDTs encontrados: {len(fdts)}")
    for i, (off, total, fdt) in enumerate(fdts):
        print(f"\n{'='*90}\nFDT #{i} @0x{off:x} total={total} {'<< dentro de la region DTB' if data[:8]==b'VNDRBOOT' and off>=off and off < off+dtb_size else ''}")
        try:
            nodes, props = parse_fdt(fdt)
        except Exception as e:
            print("  parse error:", e)
            continue
        print(f"  nodos={len(nodes)} props={len(props)}")
        # volcar nodos que casen con filtros (o todos si no hay)
        for n in nodes:
            nl = n.lower()
            if not filtros or any(f in nl for f in filtros):
                print(f"  NODO {n}")
        # props relevantes
        for ppath, pname, plen in props:
            pl = (ppath + " " + pname).lower()
            if filtros and any(f in pl for f in filtros):
                print(f"  PROP {ppath} :: {pname} (len={plen})")


if __name__ == "__main__":
    main()
