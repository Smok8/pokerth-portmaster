#!/usr/bin/env python3
"""Ensambla pokerth-portmaster-v1.zip determinista desde port/.

port/ ya contiene PokerTH.sh, port.json, gameinfo.xml, README.md,
cover.png, screenshot.png y pokerth/ (binario, libs, qtplugins, qml,
data recortada, gptk, cover, licenses). Zip con fecha fija, orden
estable y permisos fijos: reempaquetar da el mismo MD5.
"""
import hashlib, pathlib, zipfile, sys

ROOT = pathlib.Path(__file__).parent
PORT = ROOT / "port"
OUT = ROOT / (sys.argv[1] if len(sys.argv)>1 else "pokerth-portmaster-v1.zip")
DATE = (2026, 12, 16, 0, 0, 0)
EXEC = {"PokerTH.sh", "pokerth/pokerth_qml-client.aarch64",
        "pokerth/ld-linux-aarch64.so.1"}

files = sorted(p for p in PORT.rglob("*") if p.is_file())
with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for p in files:
        rel = p.relative_to(PORT).as_posix()
        info = zipfile.ZipInfo(rel, DATE)
        info.compress_type = zipfile.ZIP_DEFLATED
        info.external_attr = (0o755 if rel in EXEC or rel.endswith(".so")
                              or ".so." in rel else 0o644) << 16
        z.writestr(info, p.read_bytes())
data = OUT.read_bytes()
print(f"{OUT.name}: {len(data)} bytes, {len(files)} entradas")
print("MD5", hashlib.md5(data).hexdigest())
print("SHA256", hashlib.sha256(data).hexdigest())
