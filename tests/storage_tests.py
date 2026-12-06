#!/usr/bin/env python3
"""Exercise server storage, trade recovery, and ranking with an in-memory Roblox service mock."""

from argparse import ArgumentParser
from os import environ
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--luau", default=environ.get("LUAU_BIN", "luau"), help="path to the Luau CLI")
    args = parser.parse_args()
    tests = Path(__file__).resolve().parent
    server = tests.parent / "src" / "Server"
    source = (tests / "storage_fixture.luau").read_text(encoding="utf-8")
    for module in ("Profiles", "Trade", "Rankings"):
        implementation = (server / f"{module}.luau").read_text(encoding="utf-8")
        source = source.replace(f"-- INCLUDE_{module} --", implementation, 1)
    with TemporaryDirectory(prefix="banana-storage-tests-") as workspace:
        combined = Path(workspace) / "storage_integration.luau"
        combined.write_text(source, encoding="utf-8")
        run([args.luau, str(combined)], check=True)


if __name__ == "__main__":
    main()
