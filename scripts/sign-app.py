#!/usr/bin/env python3
"""Pin a valid Keychain code-signing identity across ICRIP rebuilds.

Stores only the public certificate fingerprint; never exports private keys,
changes trust settings, or falls back to ad-hoc signing.
"""
import os
from pathlib import Path
import re
import subprocess
import sys


def run(args):
    try:
        result = subprocess.run(args, capture_output=True, text=True, timeout=300)
    except subprocess.TimeoutExpired:
        raise RuntimeError("Signing timed out. Unlock your Mac and check for a Keychain prompt, then rebuild.") from None
    if result.returncode:
        raise RuntimeError("Signing failed: " + result.stderr.strip())
    return result.stdout


def sign(app):
    folder = Path.home() / "Library/Application Support/ICRIP/Signing"
    identity_file = folder / "identity-sha1"
    configured = os.environ.get("ICRIP_SIGNING_IDENTITY", "").strip().upper()
    saved = identity_file.read_text().strip().upper() if identity_file.exists() else ""
    if configured and saved and configured != saved:
        raise RuntimeError("The requested certificate differs from ICRIP's saved identity. Changing it requires granting macOS permissions again. Keep the existing identity or explicitly remove identity-sha1 before migrating.")
    identities = re.findall(r'^\s*\d+\) ([A-F0-9]{40}) "', run(["/usr/bin/security", "find-identity", "-v", "-p", "codesigning"]), re.MULTILINE)
    identity = saved or configured
    if not identity:
        if len(identities) != 1:
            raise RuntimeError("Set ICRIP_SIGNING_IDENTITY to the SHA-1 of a valid Keychain code-signing certificate (security find-identity -v -p codesigning). A persistent certificate is required to preserve macOS permissions.")
        identity = identities[0]
    if not re.fullmatch(r"[A-F0-9]{40}", identity) or identity not in identities:
        raise RuntimeError("ICRIP's signing certificate is unavailable or expired. Restore the saved identity in Keychain; the build will not silently change the app's identity.")
    requirement = '=designated => identifier "co.icrip.desktop" and certificate leaf = H"' + identity + '"'
    run(["/usr/bin/codesign", "--force", "--sign", identity,
         "--identifier", "co.icrip.desktop", "--requirements", requirement, "--timestamp=none", str(app)])
    run(["/usr/bin/codesign", "--verify", "--deep", "--strict", str(app)])
    folder.mkdir(parents=True, exist_ok=True, mode=0o700)
    folder.chmod(0o700)
    if not saved:
        with os.fdopen(os.open(identity_file, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w") as stream:
            stream.write(identity + "\n")
    print("Signed ICRIP with a persistent Keychain certificate; verified certificate and bundle identity.")


if __name__ == "__main__":
    try:
        sign(Path(sys.argv[1]).resolve())
    except (RuntimeError, OSError, ValueError) as error:
        print(str(error), file=sys.stderr)
        sys.exit(1)
