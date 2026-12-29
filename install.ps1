# One-command installer for anytok CLI & MCP Server on Windows (x86_64)
# Usage: irm https://raw.githubusercontent.com/tidert/anytok/main/install.ps1 | iex
$ErrorActionPreference = "Stop"

$Repo = "tidert/anytok"
$Version = if ($env:ANYTOK_VERSION) { $env:ANYTOK_VERSION } else { "latest" }
$Asset = "anytok-windows-x86_64.exe"

if ($Version -eq "latest") {
    $BaseUrl = "https://github.com/$Repo/releases/latest/download"
} else {
    $Tag = if ($Version.StartsWith("v")) { $Version } else { "v$Version" }
    $BaseUrl = "https://github.com/$Repo/releases/download/$Tag"
}

$InstallDir = if ($env:ANYTOK_INSTALL_DIR) { $env:ANYTOK_INSTALL_DIR } else { Join-Path $HOME ".anytok\bin" }
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null

$TmpExe = Join-Path ([System.IO.Path]::GetTempPath()) ("anytok-" + [Guid]::NewGuid().ToString() + ".exe")
$DestExe = Join-Path $InstallDir "anytok.exe"

Write-Host "Downloading $Asset from $BaseUrl..."
Invoke-WebRequest -Uri "$BaseUrl/$Asset" -OutFile $TmpExe -UseBasicParsing

try {
    $Sums = (Invoke-WebRequest -Uri "$BaseUrl/SHA256SUMS.txt" -UseBasicParsing).Content
    foreach ($Line in ($Sums -split "`n")) {
        if ($Line -match "^([0-9a-fA-F]{64})\s+\*?$([Regex]::Escape($Asset))\s*$") {
            $Expected = $Matches[1].ToLowerInvariant()
            $Actual = (Get-FileHash -Path $TmpExe -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($Actual -ne $Expected) {
                Remove-Item -Force $TmpExe -ErrorAction SilentlyContinue
                throw "SHA-256 checksum mismatch for $Asset (expected $Expected, got $Actual)"
            }
            break
        }
    }
} catch {
    if ($_.Exception.Message -like "*checksum mismatch*") { throw }
}

Move-Item -Force $TmpExe $DestExe

$UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
if (-not $UserPath) { $UserPath = "" }
if (($UserPath -split ";") -notcontains $InstallDir) {
    $NewPath = if ($UserPath) { "$UserPath;$InstallDir" } else { $InstallDir }
    [Environment]::SetEnvironmentVariable("Path", $NewPath, "User")
    $env:Path = "$env:Path;$InstallDir"
    Write-Host "Added $InstallDir to your User PATH."
}

Write-Host "Installed anytok to $DestExe"
& $DestExe --version
