"""Prepare a compatibility-only copy; never launch it or alter the source app."""
from pathlib import Path
import ctypes
import hashlib
import json
import plistlib
import shutil
import struct
import subprocess
import sys
import platform

if sys.flags.optimize:
    raise SystemExit('Run without -O: validation assertions must remain enabled.')
if sys.argv[1:] not in ([], ['--check']):
    raise SystemExit('Usage: python3 prepare_copy.py [--check]')
if sys.platform != 'darwin' or platform.machine() != 'arm64':
    raise SystemExit('This procedure was validated only on Apple Silicon macOS.')

ROOT = Path(__file__).resolve().parent
SOURCE = Path('/Applications/Logic Pro.app')
DEST = ROOT / 'Logic Pro 11 Compatibility.app'
MANIFEST = json.loads((ROOT / 'manifest.json').read_text())

def digest(data):
    return hashlib.sha256(data).hexdigest()

def run(*args):
    subprocess.run(args, check=True)

meta = plistlib.loads((SOURCE / 'Contents/Info.plist').read_bytes())
assert meta['CFBundleShortVersionString'] == '11.2.2'
assert str(meta['CFBundleVersion']) == '6387'
target = MANIFEST['target']
original = (SOURCE / target['binary_rel']).read_bytes()
assert digest(original) == 'b7a4e954e202a605af48dc10f963de075def2ecdf4d1c239a7e5022eb3f125da'
assert digest((ROOT / 'BNNSCompat.c').read_bytes()) == '6e7c972cf2be1149b09c3a30e11e922e83afbc3baf521cc3b1baad552f1d82e8'
lib = ctypes.CDLL(MANIFEST['runtime']['accelerate'])
for name in MANIFEST['runtime']['required_modern_symbols']:
    getattr(lib, name)
magic, count = struct.unpack_from('>II', original)
assert magic == 0xcafebabe and count == 2
slices = {}
for i in range(count):
    cpu, subtype, offset, size, alignment = struct.unpack_from('>IIIII', original, 8 + i * 20)
    assert offset + size <= len(original)
    slices[cpu] = (offset, size)
patched = bytearray(original)
for arch, entries in MANIFEST['patches'].items():
    base, size = slices[int(MANIFEST['fat_arches'][arch]['cpu_type'], 0)]
    for entry in entries:
        offset = int(entry['offset'], 0)
        if entry.get('kind') == 'loader_path':
            old = MANIFEST['adapter']['legacy_loader_path'].encode() + b'\0'
            new = (MANIFEST['adapter']['install_name'].encode() + b'\0').ljust(len(old), b'\0')
        else:
            old, new = bytes.fromhex(entry['old']), bytes.fromhex(entry['new'])
        assert len(old) == len(new) and offset + len(old) <= size
        assert original[base + offset:base + offset + len(old)] == old
        patched[base + offset:base + offset + len(old)] = new
assert digest(patched) == '646cd2dc6f1c14621333e35ca51074e8d5005cfe7144c9608ceffe4038d7376a'
assert not DEST.exists(), 'Refusing to overwrite an existing copy'
if '--check' in sys.argv:
    print('Original framework, adapter source, runtime symbols and all patch bytes match.')
    print('No application files were modified.')
    raise SystemExit(0)
sdk = subprocess.check_output(['/usr/bin/xcrun', '--sdk', 'macosx', '--show-sdk-path'], text=True).strip()
clang = subprocess.check_output(['/usr/bin/xcrun', '--find', 'clang'], text=True).strip()
run(clang, '-isysroot', sdk, '-std=c11', '-O2', '-Wall', '-Wextra',
    '-fvisibility=hidden', '-arch', 'arm64', '-arch', 'x86_64', '-dynamiclib',
    '-Wl,-install_name,@loader_path/BNNSCompat.dylib',
    '-o', str(ROOT / 'BNNSCompat.dylib'), str(ROOT / 'BNNSCompat.c'))
run('/usr/bin/ditto', str(SOURCE), str(DEST))
(DEST / target['binary_rel']).write_bytes(patched)
shim = DEST / target['shim_rel']
shutil.copy2(ROOT / 'BNNSCompat.dylib', shim)
for item in [shim, DEST / target['framework_rel']]:
    run('/usr/bin/codesign', '--force', '--sign', '-', str(item))
    run('/usr/bin/codesign', '--verify', '--verbose=2', str(item))
assert (SOURCE / target['binary_rel']).read_bytes() == original
(ROOT / 'local-build-receipt.json').write_text(json.dumps({
    'source': str(SOURCE), 'copy': str(DEST),
    'original_framework_sha256': digest(original),
    'adapter_source_sha256': digest((ROOT / 'BNNSCompat.c').read_bytes()),
    'note': 'Locally compiled compatibility copy. No upstream installer executed. Trial/licensing files untouched. This newly prepared copy has not been launched.'
}, indent=2) + '\n')
print('Prepared:', DEST)
print('Original framework verified unchanged. Application has not been launched.')
