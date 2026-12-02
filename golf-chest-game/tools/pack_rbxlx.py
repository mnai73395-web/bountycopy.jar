"""Pack src/ into a Roblox place file (build/GolfChest.rbxlx) that opens in Roblox Studio.

    python tools/pack_rbxlx.py

Folders become Folders, `init.luau` becomes the folder's own ModuleScript (like Rojo),
`*.server.luau` -> Script, `*.client.luau` -> LocalScript, other `*.luau` -> ModuleScript.
Only the services that have files are written; Studio fills in the rest.
If you use Rojo instead, default.project.json maps the same folders.
"""
import os
import sys
from xml.sax.saxutils import escape

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(ROOT, "src")
OUT = os.path.join(ROOT, "build", "GolfChest.rbxlx")

ref_counter = [0]


def ref():
    ref_counter[0] += 1
    return f"RBX{ref_counter[0]:08X}"


def cdata(text):
    # a "]]>" inside the source would end the CDATA block early
    return "<![CDATA[" + text.replace("]]>", "]]]]><![CDATA[>") + "]]>"


def script_item(cls, name, source, children_xml=""):
    return (
        f'<Item class="{cls}" referent="{ref()}"><Properties>'
        f'<string name="Name">{escape(name)}</string>'
        f'<ProtectedString name="Source">{cdata(source)}</ProtectedString>'
        f"</Properties>{children_xml}</Item>"
    )


def folder_item(name, children_xml, cls="Folder"):
    return (
        f'<Item class="{cls}" referent="{ref()}"><Properties>'
        f'<string name="Name">{escape(name)}</string>'
        f"</Properties>{children_xml}</Item>"
    )


def classify(filename):
    base = filename[:-5]  # strip .luau
    if base.endswith(".server"):
        return "Script", base[:-7]
    if base.endswith(".client"):
        return "LocalScript", base[:-7]
    return "ModuleScript", base


def build_dir(path):
    """Returns the XML of the children of a directory."""
    xml = []
    for name in sorted(os.listdir(path)):
        p = os.path.join(path, name)
        if os.path.isdir(p):
            init = None
            for cand in ("init.luau", "init.server.luau", "init.client.luau"):
                if os.path.exists(os.path.join(p, cand)):
                    init = cand
            inner = build_dir(p)
            if init:
                cls, _ = classify(init)
                src = open(os.path.join(p, init), encoding="utf8").read()
                xml.append(script_item(cls, name, src, inner))
            else:
                xml.append(folder_item(name, inner))
        elif name.endswith(".luau") and not name.startswith("init."):
            cls, base = classify(name)
            xml.append(script_item(cls, base, open(p, encoding="utf8").read()))
    return "".join(xml)


def main():
    services = []
    for svc in sorted(os.listdir(SRC)):
        p = os.path.join(SRC, svc)
        if not os.path.isdir(p):
            continue
        if svc == "StarterPlayer":
            # StarterPlayer holds StarterPlayerScripts / StarterCharacterScripts as their own classes
            inner = []
            for sub in sorted(os.listdir(p)):
                sp = os.path.join(p, sub)
                if os.path.isdir(sp):
                    inner.append(folder_item(sub, build_dir(sp), cls=sub))
            services.append(folder_item(svc, "".join(inner), cls=svc))
        else:
            services.append(folder_item(svc, build_dir(p), cls=svc))
    preview = os.path.join(ROOT, "build", "map_preview.xml")
    if os.path.exists(preview):
        # a visible copy of the map for Edit mode (made by tools/bake_preview.py)
        services.insert(0, folder_item("Workspace", open(preview, encoding="utf8").read(), cls="Workspace"))
    xml = (
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
        + "".join(services)
        + "</roblox>"
    )
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf8") as f:
        f.write(xml)
    print("wrote", os.path.relpath(OUT, ROOT), len(xml), "bytes,", ref_counter[0], "instances")


if __name__ == "__main__":
    sys.exit(main())
