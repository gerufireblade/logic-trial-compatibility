"""Download a reviewed source file as data. Never execute the upstream installer."""
from pathlib import Path
import hashlib
import io
import urllib.request
import zipfile

URL = 'https://github.com/NewtonPuff/logic-pro-11-macos-27-bnns-fix/releases/download/logic-11.2.2-macos27/Logic11-BNNS-Patcher-release.zip'
ARCHIVE_SHA256 = '7fb4e27890a659e3e4f2188b820180a4a7a8e121cb91419be5dbe62f93969a3a'
SOURCE_SHA256 = '6e7c972cf2be1149b09c3a30e11e922e83afbc3baf521cc3b1baad552f1d82e8'
DEST = Path(__file__).resolve().parent / 'BNNSCompat.c'
if DEST.exists():
    raise SystemExit('BNNSCompat.c already exists. Review it rather than overwriting it.')
with urllib.request.urlopen(URL, timeout=30) as response:
    archive = response.read(2_000_001)
if len(archive) > 2_000_000 or hashlib.sha256(archive).hexdigest() != ARCHIVE_SHA256:
    raise SystemExit('Archive size or SHA-256 mismatch; refusing to extract. Do not bypass this check.')
with zipfile.ZipFile(io.BytesIO(archive)) as z:
    member = z.getinfo('Logic11-BNNS-Patcher-release/BNNSCompat.c')
    if member.file_size > 200_000:
        raise SystemExit('Unexpected source size.')
    source = z.read(member)
if hashlib.sha256(source).hexdigest() != SOURCE_SHA256:
    raise SystemExit('Adapter source SHA-256 mismatch; refusing to write it.')
with DEST.open('xb') as output:
    output.write(source)
print('Downloaded verified source only:', DEST)
print('Review the C source before compiling. No downloaded code has been executed.')
