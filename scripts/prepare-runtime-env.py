#!/usr/bin/env python3
"""Import only the ElevenLabs key into a private runtime file; stdout is its path."""
import os
from pathlib import Path
import sys
import tempfile

source = Path(sys.argv[1]).resolve()
key = None
for line in source.read_text().splitlines():
    line = line.strip().removeprefix("export ")
    if not line or line.startswith("#") or "=" not in line:
        continue
    name, value = line.split("=", 1)
    if name.strip() != "ELEVENLABS_API_KEY":
        continue
    value = value.strip()
    if value[:1] in ("'", '"') and value[-1:] == value[:1]:
        value = value[1:-1]
    else:
        value = value.split(" #", 1)[0].strip()
    key = value or None
    break
if key is None:
    print(source)
    sys.exit(0)
folder = Path.home() / "Library/Application Support/ICRIP"
folder.mkdir(parents=True, exist_ok=True, mode=0o700)
folder.chmod(0o700)
destination = folder / ".env.local"
fd, temporary = tempfile.mkstemp(prefix=".env-import-", dir=folder)
try:
    with os.fdopen(fd, "w") as stream:
        stream.write("ELEVENLABS_API_KEY=" + key + "\n")
    os.chmod(temporary, 0o600)
    os.replace(temporary, destination)
finally:
    if os.path.exists(temporary):
        os.unlink(temporary)
print(destination)
