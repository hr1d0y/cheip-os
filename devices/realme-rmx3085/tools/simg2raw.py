#!/usr/bin/env python3
"""Android sparse image -> raw image (what mtkclient writes to userdata)."""
import struct, sys

def main(src, dst):
    with open(src, "rb") as f, open(dst, "wb") as o:
        magic, major, minor, fhs, chs, blksz, blocks, chunks, _ = struct.unpack("<IHHHHIIII", f.read(28))
        if magic != 0xED26FF3A:
            sys.exit("not a sparse image")
        f.seek(fhs)
        for _ in range(chunks):
            ctype, _, nblk, total = struct.unpack("<HHII", f.read(chs))
            data = total - chs
            n = nblk * blksz
            if ctype == 0xCAC1:  # raw
                o.write(f.read(data))
            elif ctype == 0xCAC2:  # fill
                fill = f.read(4)
                o.write(fill * (n // 4))
            elif ctype == 0xCAC3:  # don't care
                o.seek(n, 1)
            elif ctype == 0xCAC4:  # crc
                f.read(data)
        o.truncate(blocks * blksz)

if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
