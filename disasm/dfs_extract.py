#!/usr/bin/env python3
"""Minimal Acorn DFS .ssd catalog parser + file extractor."""
import sys, os

def main(ssd_path, outdir):
    with open(ssd_path, 'rb') as f:
        data = f.read()

    sec0 = data[0:256]
    sec1 = data[256:512]

    title = (sec0[0:8] + sec1[0:4]).decode('ascii', 'replace').rstrip('\x00')
    cycle = sec1[4]
    nfiles = sec1[5] // 8
    opt_sectors = sec1[6]
    boot_option = (opt_sectors >> 4) & 0x3
    total_sectors = ((opt_sectors & 0x3) << 8) | sec1[7]

    print(f"Title: {title!r}  cycle={cycle:02x}  files={nfiles}  boot_opt={boot_option}  total_sectors={total_sectors}  disc_size={total_sectors*256}")
    print()

    os.makedirs(outdir, exist_ok=True)

    for i in range(nfiles):
        name_entry = sec0[8 + i*8 : 8 + i*8 + 8]
        fname = name_entry[0:7].decode('ascii', 'replace').rstrip()
        dirch = name_entry[7] & 0x7f
        locked = bool(name_entry[7] & 0x80)

        attr_entry = sec1[8 + i*8 : 8 + i*8 + 8]
        load_addr = attr_entry[0] | (attr_entry[1] << 8)
        exec_addr = attr_entry[2] | (attr_entry[3] << 8)
        length    = attr_entry[4] | (attr_entry[5] << 8)
        b6 = attr_entry[6]
        load_addr |= (b6 & 0x0c) << 14   # bits 2-3 -> load bits 16-17
        length    |= (b6 & 0x30) << 12   # bits 4-5 -> length bits 16-17
        exec_addr |= (b6 & 0xc0) << 10   # bits 6-7 -> exec bits 16-17
        if load_addr & 0x30000 == 0x30000:
            load_addr |= 0xfc0000
        if exec_addr & 0x30000 == 0x30000:
            exec_addr |= 0xfc0000
        start_sec = attr_entry[7] | ((b6 & 0x03) << 8)   # bits 0-1 -> start sector bits 8-9

        full_name = f"{dirch}.{fname}" if dirch not in ('', '$') else fname

        offset = start_sec * 256
        chunk = data[offset:offset+length]

        safe_name = full_name.replace('.', '_').replace('!', '_')
        outpath = os.path.join(outdir, safe_name)
        with open(outpath, 'wb') as out:
            out.write(chunk)

        print(f"{full_name:16s} dir={dirch} locked={locked} load={load_addr:#06x} exec={exec_addr:#06x} len={length:#06x} ({length}) start_sector={start_sec} -> {outpath}")

if __name__ == '__main__':
    ssd = sys.argv[1] if len(sys.argv) > 1 else os.environ.get('CRAZEERIDER_DISC') or sys.exit('usage: dfs_extract.py DISC.ssd  (or CRAZEERIDER_DISC=the Crazee Rider Enhanced disc image)')
    outdir = sys.argv[2] if len(sys.argv) > 2 else '/tmp/claude-1000/-home-peter/0b3847d8-80df-4dbd-beaf-8655af2e5110/scratchpad/extracted'
    main(ssd, outdir)
