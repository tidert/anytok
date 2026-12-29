"use strict";

const fs = require("node:fs");
const path = require("node:path");

const PLATFORM_PACKAGES = {
  "linux-x64": ["anytok-linux-x64-gnu"],
  "linux-arm64": ["anytok-linux-arm64-gnu"],
  "darwin-arm64": ["anytok-darwin-arm64"],
  "darwin-x64": ["anytok-darwin-x64"],
  "win32-x64": ["anytok-win32-x64-msvc", "anytok-win32-x64-gnu"],
};

function loadNativeAddon() {
  const platformArch = `${process.platform}-${process.arch}`;
  const localCandidates = [
    `anytok.${platformArch}-gnu.node`,
    `anytok.${platformArch}-musl.node`,
    `anytok.${platformArch}-msvc.node`,
    `anytok.${platformArch}.node`,
    "anytok.node",
  ];
  for (const file of localCandidates) {
    const full = path.join(__dirname, file);
    if (fs.existsSync(full)) {
      return require(full);
    }
  }

  const pkgCandidates = PLATFORM_PACKAGES[platformArch] || [];
  let lastErr = null;
  for (const pkgName of pkgCandidates) {
    try {
      return require(pkgName);
    } catch (err) {
      lastErr = err;
    }
  }

  const detail = lastErr ? ` (${lastErr.message})` : "";
  throw new Error(
    `Failed to locate native anytok N-API addon for ${platformArch}${detail}`
  );
}

module.exports = loadNativeAddon();
