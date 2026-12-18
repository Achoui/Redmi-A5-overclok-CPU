#!/usr/bin/env python3
"""Editor FDT minimo (big-endian) para parchear el DTB del vendor_boot.

Permite leer, modificar/anadir propiedades y nodos, y volver a serializar el
arbol. No preserva FDT_NOP ni el orden exacto de los strings, pero produce un
DTB valido que el kernel puede parsear.
"""
import struct


class Node:
    def __init__(self, name):
        self.name = name
        self.props = []          # list[(name, bytes)]
        self.children = []

    def get(self, name):
        for n, v in self.props:
            if n == name:
                return v
        return None

    def set(self, name, value):
        for i, (n, _v) in enumerate(self.props):
            if n == name:
                self.props[i] = (name, value)
                return
        self.props.append((name, value))

    def remove(self, name):
        self.props = [(n, v) for n, v in self.props if n != name]

    def child(self, name):
        for c in self.children:
            if c.name == name:
                return c
        return None

    def add_child(self, name):
        c = Node(name)
        self.children.append(c)
        return c

    def walk(self, prefix=""):
        path = prefix + "/" + self.name if self.name else ""
        yield path or "/", self
        for c in self.children:
            yield from c.walk(path)


class Fdt:
    def __init__(self, root):
        self.root = root

    @classmethod
    def parse(cls, data):
        magic, total, off_struct, off_strings, off_rsv, version, last_comp, boot_cpu, sz_strings, sz_struct = struct.unpack_from(">10I", data, 0)
        if magic != 0xD00DFEED:
            raise ValueError("no es un FDT")
        strings = data[off_strings:off_strings + sz_strings]

        def getstr(off):
            end = strings.find(b"\0", off)
            return strings[off:end].decode("utf-8", "replace")

        root = None
        stack = []
        pos = off_struct
        end = off_struct + sz_struct
        while pos < end:
            tok = struct.unpack_from(">I", data, pos)[0]
            pos += 4
            if tok == 1:  # BEGIN_NODE
                e = data.find(b"\0", pos, end)
                name = data[pos:e].decode("utf-8", "replace")
                node = Node(name)
                if stack:
                    stack[-1].children.append(node)
                else:
                    root = node
                stack.append(node)
                pos = (e + 1 + 3) & ~3
            elif tok == 2:  # END_NODE
                if stack:
                    stack.pop()
            elif tok == 3:  # PROP
                plen, nameoff = struct.unpack_from(">II", data, pos)
                pos += 8
                value = data[pos:pos + plen]
                pos = (pos + plen + 3) & ~3
                if stack:
                    stack[-1].props.append((getstr(nameoff), value))
            elif tok == 4:  # NOP
                continue
            elif tok == 9:  # END
                break
            else:
                raise ValueError("token FDT desconocido 0x%x en 0x%x" % (tok, pos - 4))
        if root is None:
            raise ValueError("FDT sin nodo raiz")
        return cls(root)

    @classmethod
    def from_file(cls, path):
        return cls.parse(open(path, "rb").read())

    def node(self, path):
        cur = self.root
        if path in ("/", ""):
            return cur
        for part in path.strip("/").split("/"):
            cur = cur.child(part)
            if cur is None:
                return None
        return cur

    def add_node(self, path, name):
        parent = self.node(path)
        if parent is None:
            raise KeyError("no existe el padre %s" % path)
        c = parent.child(name)
        if c is None:
            c = parent.add_child(name)
        return c

    def serialize(self):
        # strings block
        strings = bytearray()
        nameoff = {}

        def intern(name):
            if name in nameoff:
                return nameoff[name]
            off = len(strings)
            nameoff[name] = off
            strings.extend(name.encode("utf-8") + b"\0")
            return off

        def emit(node, out):
            out += struct.pack(">I", 1)  # BEGIN_NODE
            out += node.name.encode("utf-8") + b"\0"
            while len(out) % 4:
                out += b"\0"
            for name, value in node.props:
                out += struct.pack(">III", 3, len(value), intern(name))
                out += value
                while len(out) % 4:
                    out += b"\0"
            for child in node.children:
                emit(child, out)
            out += struct.pack(">I", 2)  # END_NODE

        struct_block = bytearray()
        emit(self.root, struct_block)
        struct_block += struct.pack(">I", 9)  # END
        while len(struct_block) % 4:
            struct_block += b"\0"

        off_rsv = 40
        rsv = struct.pack(">QQ", 0, 0)
        off_struct = off_rsv + len(rsv)
        off_strings = off_struct + len(struct_block)
        total = off_strings + len(strings)
        header = struct.pack(
            ">10I", 0xD00DFEED, total, off_struct, off_strings, off_rsv,
            17, 16, 0, len(strings), len(struct_block))
        return header + rsv + bytes(struct_block) + bytes(strings)


def be32(v):
    return struct.pack(">I", v)


def be64(v):
    return struct.pack(">Q", v)


def cstr(s):
    return s.encode("utf-8") + b"\0"