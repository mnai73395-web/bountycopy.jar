"""Bake a visible copy of the map into the place file, so Studio shows it in Edit mode.

    python tools/bake_preview.py <dump.json> [<dump.json> ...]   -> build/map_preview.xml

The dumps come from tools/preview/run.mjs (the real MapBuilder Luau, run outside Studio).
The copy is Workspace.MapPreview: plain anchored parts, stud textures and sign texts only (no
scripts, prompts or attributes). Main deletes it on Play and builds the working map.
pack_rbxlx.py includes build/map_preview.xml when it exists.
"""
import json
import os
import sys
from xml.sax.saxutils import escape

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "build", "map_preview.xml")

MATERIAL = {"Plastic": 256, "SmoothPlastic": 272, "Neon": 288, "Wood": 512, "Metal": 1088, "Glass": 1568,
            "Ice": 1536, "ForceField": 1584, "Grass": 1280, "Sand": 1296, "Slate": 800, "Foil": 1040}
SHAPE = {"Ball": 0, "Block": 1, "Cylinder": 2}
FACE = {"Right": 0, "Top": 1, "Back": 2, "Left": 3, "Bottom": 4, "Front": 5}
STUD = "rbxassetid://3014551673"

n = [0]


def ref():
    n[0] += 1
    return f"RBXP{n[0]:08X}"


def color3uint8(c):
    r, g, b = (max(0, min(255, round(v * 255))) for v in c)
    return (0xFF << 24) | (r << 16) | (g << 8) | b


def cframe(name, c):
    keys = ["X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22"]
    return f'<CoordinateFrame name="{name}">' + "".join(f"<{k}>{v}</{k}>" for k, v in zip(keys, c)) + "</CoordinateFrame>"


def v3(name, v):
    return f'<Vector3 name="{name}"><X>{v[0]}</X><Y>{v[1]}</Y><Z>{v[2]}</Z></Vector3>'


def part_xml(p):
    sh = p["sh"]
    cls = "WedgePart" if sh == "Wedge" else ("CornerWedgePart" if sh == "CornerWedge" else "Part")
    props = [
        f'<string name="Name">{escape(p["n"])}</string>',
        '<bool name="Anchored">true</bool>',
        '<bool name="CanCollide">true</bool>',
        cframe("CFrame", p["cf"]),
        v3("size", p["s"]),
        f'<Color3uint8 name="Color3uint8">{color3uint8(p["c"])}</Color3uint8>',
        f'<token name="Material">{MATERIAL.get(p["m"], 256)}</token>',
        f'<float name="Transparency">{p["t"]}</float>',
        '<token name="TopSurface">0</token>',
        '<token name="BottomSurface">0</token>',
    ]
    if cls == "Part":
        props.append(f'<token name="shape">{SHAPE.get(sh, 1)}</token>')
    children = ""
    for face in p["st"]:
        children += (f'<Item class="Texture" referent="{ref()}"><Properties>'
                     f'<string name="Name">Studs</string>'
                     f'<Content name="Texture"><url>{STUD}</url></Content>'
                     f'<token name="Face">{FACE.get(face, 1)}</token>'
                     f'<float name="StudsPerTileU">2</float><float name="StudsPerTileV">2</float>'
                     f'<float name="Transparency">0.55</float>'
                     f"</Properties></Item>")
    return f'<Item class="{cls}" referent="{ref()}"><Properties>{"".join(props)}</Properties>{children}</Item>'


def label_xml(g):
    lines = g["lines"]
    if not lines:
        return ""
    text = "\n".join(l["text"] for l in lines)
    col = lines[0]["c"]
    c = g["cf"]
    if g["k"] == "BillboardGui":
        pos = [c[0] + g["off"][0], c[1] + g["off"][1], c[2] + g["off"][2]]
        w, h = g["wh"]
        anchor_cf = pos + [1, 0, 0, 0, 1, 0, 0, 0, 1]
        gui = (f'<Item class="BillboardGui" referent="{ref()}"><Properties>'
               f'<string name="Name">Label</string>'
               f'<UDim2 name="Size"><XS>{w}</XS><XO>0</XO><YS>{h}</YS><YO>0</YO></UDim2>'
               f'<float name="MaxDistance">400</float><float name="LightInfluence">0</float>'
               f"</Properties>")
    else:
        anchor_cf = c
        ps = g["ps"]
        gui = (f'<Item class="SurfaceGui" referent="{ref()}"><Properties>'
               f'<string name="Name">Label</string>'
               f'<token name="Face">{FACE.get(g["face"], 5)}</token>'
               f'<token name="SizingMode">1</token><float name="PixelsPerStud">40</float>'
               f'<float name="LightInfluence">0</float>'
               f"</Properties>")
    label = (f'<Item class="TextLabel" referent="{ref()}"><Properties>'
             f'<string name="Name">Text</string>'
             f'<float name="BackgroundTransparency">1</float>'
             f'<UDim2 name="Size"><XS>1</XS><XO>0</XO><YS>1</YS><YO>0</YO></UDim2>'
             f'<string name="Text">{escape(text)}</string>'
             f'<Color3 name="TextColor3"><R>{col[0]}</R><G>{col[1]}</G><B>{col[2]}</B></Color3>'
             f'<bool name="TextScaled">true</bool>'
             f'<float name="TextStrokeTransparency">0</float>'
             f"</Properties></Item>")
    size = g["ps"] if g["k"] == "SurfaceGui" else [1, 1, 1]
    return (f'<Item class="Part" referent="{ref()}"><Properties>'
            f'<string name="Name">LabelAnchor</string><bool name="Anchored">true</bool><bool name="CanCollide">false</bool>'
            f'{cframe("CFrame", anchor_cf)}{v3("size", [s + 0.02 for s in size])}'
            f'<float name="Transparency">1</float></Properties>{gui}{label}</Item></Item>')


def main():
    dumps = sys.argv[1:]
    items = []
    count = 0
    for d in dumps:
        data = json.load(open(d))
        for p in data["parts"]:
            items.append(part_xml(p))
            count += 1
        for g in data.get("guis", []):
            items.append(label_xml(g))
    folder = (f'<Item class="Folder" referent="{ref()}"><Properties><string name="Name">MapPreview</string></Properties>'
              + "".join(items) + "</Item>")
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    open(OUT, "w", encoding="utf8").write(folder)
    print("wrote", os.path.relpath(OUT), count, "parts", os.path.getsize(OUT) // 1024, "KB")


if __name__ == "__main__":
    main()
