#!/usr/bin/env python3
"""Build the PortMaster zip: <portmaster template> + VCSNative + libs.armhf, with exec bits."""
import os, stat, sys, zipfile
tmpl, binary, libs, out = sys.argv[1:5]
def add(z, src, arc, mode):
    zi = zipfile.ZipInfo(arc.replace(os.sep, "/")); zi.external_attr = (stat.S_IFREG | mode) << 16
    zi.compress_type = zipfile.ZIP_DEFLATED
    with open(src, "rb") as f: z.writestr(zi, f.read())
with zipfile.ZipFile(out, "w") as z:
    for root, _, files in os.walk(tmpl):
        for f in sorted(files):
            src = os.path.join(root, f); arc = os.path.relpath(src, tmpl)
            add(z, src, arc, 0o755 if f.endswith(".sh") else 0o644)
    add(z, binary, "jashgtavcs/VCSNative", 0o755)
    if os.path.isdir(libs):
        for f in sorted(os.listdir(libs)): add(z, os.path.join(libs, f), "jashgtavcs/libs.armhf/" + f, 0o755)
print("wrote", out, os.path.getsize(out) // 1048576, "MiB")
