#!/usr/bin/env python3
"""Pack one device tree overlay into an Android DT table image (the
format of the dtbo partition, magic d7b7ab1e).  Usage: mkdtbo.py in.dtbo out.img"""
import struct, sys

dt = open(sys.argv[1], "rb").read()
HDR, ENT = 32, 32
off = HDR + ENT
total = off + len(dt)
hdr = struct.pack(">8I", 0xD7B7AB1E, total, HDR, ENT, 1, HDR, 2048, 0)
ent = struct.pack(">8I", len(dt), off, 0, 0, 0, 0, 0, 0)
open(sys.argv[2], "wb").write(hdr + ent + dt)
print(f"{sys.argv[2]}: {total} bytes")
