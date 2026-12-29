#!/usr/bin/env python3
"""Stages multi-platform npm packages (`anytok` + 5 `anytok-<platform>` binary packages) into `dist/npm/`."""

import json
import os
import shutil
import sys

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
NODE_PKG_DIR = os.path.join(REPO_ROOT, "packages", "anytok-node")
DIST_DIR = os.path.join(REPO_ROOT, "dist")
NPM_OUT = os.path.join(DIST_DIR, "npm")

PLATFORMS = [
    ("anytok-linux-x64-gnu", "anytok.linux-x64-gnu.node", ["linux"], ["x64"], ["glibc"]),
    ("anytok-linux-arm64-gnu", "anytok.linux-arm64-gnu.node", ["linux"], ["arm64"], ["glibc"]),
    ("anytok-darwin-arm64", "anytok.darwin-arm64.node", ["darwin"], ["arm64"], None),
    ("anytok-darwin-x64", "anytok.darwin-x64.node", ["darwin"], ["x64"], None),
    ("anytok-win32-x64-msvc", "anytok.win32-x64-msvc.node", ["win32"], ["x64"], None),
]


def main():
    with open(os.path.join(NODE_PKG_DIR, "package.json"), "r", encoding="utf-8") as f:
        root_pkg = json.load(f)
    version = root_pkg["version"]

    if os.path.exists(NPM_OUT):
        shutil.rmtree(NPM_OUT)
    os.makedirs(NPM_OUT, exist_ok=True)

    for pkg_name, addon_file, os_list, cpu_list, libc_list in PLATFORMS:
        src_addon = os.path.join(DIST_DIR, addon_file)
        if not os.path.exists(src_addon):
            print(f"ERROR: missing {src_addon}", file=sys.stderr)
            sys.exit(1)
        pdir = os.path.join(NPM_OUT, pkg_name)
        os.makedirs(pdir, exist_ok=True)
        shutil.copy2(src_addon, os.path.join(pdir, addon_file))
        shutil.copy2(os.path.join(REPO_ROOT, "LICENSE"), os.path.join(pdir, "LICENSE"))
        meta = {
            "name": pkg_name,
            "version": version,
            "description": f"Native {pkg_name} N-API binary for anytok",
            "license": "MIT",
            "repository": root_pkg["repository"],
            "homepage": root_pkg["homepage"],
            "main": addon_file,
            "files": [addon_file],
            "os": os_list,
            "cpu": cpu_list,
            "engines": {"node": ">= 16"},
        }
        if libc_list:
            meta["libc"] = libc_list
        with open(os.path.join(pdir, "package.json"), "w", encoding="utf-8") as f:
            json.dump(meta, f, indent=2)
            f.write("\n")

    # Stage root `anytok` wrapper package (pure JS/TS + optionalDependencies, ~8 KB!)
    main_dir = os.path.join(NPM_OUT, "anytok")
    os.makedirs(main_dir, exist_ok=True)
    for fname in ("package.json", "index.js", "index.mjs", "index.d.ts"):
        shutil.copy2(os.path.join(NODE_PKG_DIR, fname), os.path.join(main_dir, fname))
    for fname in ("README.md", "LICENSE"):
        shutil.copy2(os.path.join(REPO_ROOT, fname), os.path.join(main_dir, fname))

    print(f"Staged 6 npm packages (v{version}) under {NPM_OUT}")


if __name__ == "__main__":
    main()
