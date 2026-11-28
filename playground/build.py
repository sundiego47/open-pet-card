"""Build the self-contained Studio place from the public checker and examples."""
from pathlib import Path
import sys
import xml.etree.ElementTree as ET

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent

place = ET.Element("roblox", version="4")


def item(parent, cls, name, **properties):
    node = ET.SubElement(parent, "Item", {"class": cls})
    props = ET.SubElement(node, "Properties")
    ET.SubElement(props, "string", name="Name").text = name
    for key, (kind, value) in properties.items():
        ET.SubElement(props, kind, name=key).text = value
    return node


def script(parent, cls, name, path):
    return item(parent, cls, name, Source=("ProtectedString", path.read_text(encoding="utf-8")))


item(place, "Workspace", "Workspace")
item(place, "Players", "Players", CharacterAutoLoads=("bool", "false"))
starter = item(place, "StarterPlayer", "StarterPlayer")
scripts = item(starter, "StarterPlayerScripts", "StarterPlayerScripts")
app = script(scripts, "LocalScript", "PetPlayground", HERE / "Playground.client.luau")
script(app, "ModuleScript", "OPC", ROOT / "tools/opc.luau")
script(app, "ModuleScript", "Json", ROOT / "tools/json.luau")
script(app, "ModuleScript", "Stage", HERE / "Stage.luau")
item(app, "StringValue", "Catalog", Value=("string", (ROOT / "examples/pennyfriends.cards.json").read_text(encoding="utf-8")))

out = Path(sys.argv[1]) if len(sys.argv) > 1 else HERE / "OpenPetPlayground.rbxlx"
ET.indent(place, space="  ")
ET.ElementTree(place).write(out, encoding="utf-8", xml_declaration=True)
print(out)
