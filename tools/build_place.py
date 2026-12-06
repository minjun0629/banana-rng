#!/usr/bin/env python3
"""Build a self-contained Roblox XML place from the project's Luau source."""
from __future__ import annotations

import argparse
from itertools import count
from pathlib import Path
from xml.etree import ElementTree as ET


def build(project: Path, output: Path) -> None:
    ids = count(1)
    document = ET.Element(
        "roblox",
        attrib={
            "version": "4",
            "xmlns:xmime": "http://www.w3.org/2005/05/xmlmime",
            "xmlns:xsi": "http://www.w3.org/2001/XMLSchema-instance",
            "xsi:noNamespaceSchemaLocation": "http://www.roblox.com/roblox.xsd",
        },
    )
    ET.SubElement(document, "Meta", name="ExplicitAutoJoints").text = "true"
    for marker in ("null", "nil"):
        ET.SubElement(document, "External").text = marker

    def prop(properties: ET.Element, tag: str, name: str, value: object) -> None:
        ET.SubElement(properties, tag, name=name).text = (
            str(value).lower() if isinstance(value, bool) else str(value)
        )

    def add(parent: ET.Element, class_name: str, name: str) -> tuple[ET.Element, ET.Element]:
        obj = ET.SubElement(parent, "Item", attrib={"class": class_name, "referent": f"RBX{next(ids):08X}"})
        props = ET.SubElement(obj, "Properties")
        prop(props, "string", "Name", name)
        return obj, props

    def scripts(parent: ET.Element, directory: Path) -> None:
        for path in sorted(directory.iterdir()):
            if path.is_dir():
                folder, _ = add(parent, "Folder", path.name)
                scripts(folder, path)
            elif path.suffix == ".luau":
                name = path.stem
                class_name = "ModuleScript"
                if name.endswith(".server"):
                    class_name, name = "Script", name.removesuffix(".server")
                elif name.endswith(".client"):
                    class_name, name = "LocalScript", name.removesuffix(".client")
                _, properties = add(parent, class_name, name)
                prop(properties, "ProtectedString", "Source", path.read_text(encoding="utf-8"))

    workspace, workspace_props = add(document, "Workspace", "Workspace")
    prop(workspace_props, "bool", "StreamingEnabled", True)
    prop(workspace_props, "int", "StreamingMinRadius", 64)
    prop(workspace_props, "int", "StreamingTargetRadius", 225)
    prop(workspace_props, "float", "FallenPartsDestroyHeight", -125)
    add(workspace, "Terrain", "Terrain")

    add(document, "Lighting", "Lighting")
    _, starter_gui = add(document, "StarterGui", "StarterGui")
    prop(starter_gui, "bool", "ResetPlayerGuiOnSpawn", False)
    starter, starter_props = add(document, "StarterPlayer", "StarterPlayer")
    prop(starter_props, "float", "CameraMaxZoomDistance", 55)
    starter_scripts, _ = add(starter, "StarterPlayerScripts", "StarterPlayerScripts")
    add(starter, "StarterCharacterScripts", "StarterCharacterScripts")

    replicated, _ = add(document, "ReplicatedStorage", "ReplicatedStorage")
    banana, _ = add(replicated, "Folder", "Banana")
    remotes, _ = add(banana, "Folder", "Remotes")
    for name in ("Action", "Update"):
        add(remotes, "RemoteEvent", name)
    server_service, _ = add(document, "ServerScriptService", "ServerScriptService")
    server, _ = add(server_service, "Folder", "BananaServer")
    server_storage, _ = add(document, "ServerStorage", "ServerStorage")
    add(server_storage, "Folder", "BananaServerAssets")
    add(document, "SoundService", "SoundService")

    scripts(banana, project / "src" / "Shared")
    scripts(server, project / "src" / "Server")
    scripts(starter_scripts, project / "src" / "Client")

    output.parent.mkdir(parents=True, exist_ok=True)
    ET.indent(document, space="  ")
    ET.ElementTree(document).write(output, encoding="utf-8", xml_declaration=False)
    print(f"{output}  {output.stat().st_size:,} bytes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("output", type=Path)
    arguments = parser.parse_args()
    build(Path(__file__).resolve().parent.parent, arguments.output)
