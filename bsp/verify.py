"""Validate the bare-metal ELF layout before running it on the board."""
import os
import subprocess
import sys

prefix = os.getenv('CROSS_COMPILE', 'microblazeel-elf-')
elf = sys.argv[1]


def output(tool, *args):
    return subprocess.check_output([prefix + tool, *args, elf],
                                   env=dict(os.environ, LC_ALL='C'), text=True)


def require(condition, reason):
    if not condition:
        raise SystemExit('ELF check failed: ' + reason)


headers = output('readelf', '-Whl')
print(headers)
fields = dict(line.strip().split(':', 1) for line in headers.splitlines()
              if ':' in line)
for key, value in [('Class', 'ELF32'), ('Data', 'little endian'),
                   ('Machine', 'MicroBlaze'), ('Type', 'EXEC')]:
    require(value in fields[key], key)
require(int(fields['Entry point address'], 0) == 0, 'reset entry')
ranges = []
for line in headers.splitlines():
    parts = line.split()
    if parts[:1] == ['LOAD']:
        virt, base, filesz, memsz = (int(x, 16) for x in parts[2:6])
        end = base + memsz
        require(virt == base and filesz <= memsz, 'physical mapping')
        require(end <= 0x4000 or 0x80000000 <= base < end <= 0x84000000,
                'segment outside LMB or below-pool DDR')
        ranges.append((base, end))
ranges.sort()
require(all(a[1] <= b[0] for a, b in zip(ranges, ranges[1:])), 'overlap')
require({0, 0x80000000} <= {a for a, b in ranges}, 'vectors or DDR absent')
symbols = {name: int(addr, 16) for addr, kind, name in
           (row.split() for row in output('nm', '--defined-only').splitlines()
            if len(row.split()) == 3)}
require(0x80000000 <= symbols['_heap_start'] < symbols['_heap_end']
        <= symbols['_stack_end'] < symbols['_stack'] <= 0x84000000,
        'heap, stack or TLSF collision')
require(symbols['_start'] == 0 and '_interrupt_handler' in symbols,
        'missing startup symbols')
print('PASS: MicroBlaze ELF, vectors, load ranges, heap and stack')
