# Builds BetterJoyRemastered (Release, x64) and packs it into a zip ready for a GitHub release.
#
#   .\make-release.ps1 -Version v1.0.1
#
# Result: release\BetterJoyRemastered-v1.0.1.zip
# Run it from "Developer PowerShell for VS 2022" (Start menu) so that msbuild is available.

param(
    [string]$Version = "dev"
)

$ErrorActionPreference = "Stop"

$root  = $PSScriptRoot
$name  = "BetterJoyRemastered-$Version"
$out   = Join-Path $root "release"
$stage = Join-Path $out $name
$zip   = Join-Path $out "$name.zip"
$bin   = Join-Path $root "BetterJoyForCemu\bin\x64\Release"

if (-not (Get-Command msbuild -ErrorAction SilentlyContinue)) {
    throw "msbuild was not found. Open 'Developer PowerShell for VS 2022' from the Start menu and run this again."
}

if (Test-Path $out) { Remove-Item $out -Recurse -Force }
New-Item -ItemType Directory -Path $stage | Out-Null

Write-Host "Restoring packages..."
msbuild "$root\BetterJoy.sln" -t:Restore -p:RestorePackagesConfig=true -v:minimal
if ($LASTEXITCODE -ne 0) { throw "Restoring packages failed." }

Write-Host "Building Release x64..."
msbuild "$root\BetterJoy.sln" -t:Rebuild -p:Configuration=Release -p:Platform=x64 -v:minimal
if ($LASTEXITCODE -ne 0) { throw "The build failed." }

if (-not (Test-Path (Join-Path $bin "BetterJoyForCemu.exe"))) {
    throw "The build finished but BetterJoyForCemu.exe was not found in $bin"
}

Write-Host "Packing..."
Copy-Item "$bin\*" $stage -Recurse

# leave out debug files and anything the app creates while running (your own calibration and settings)
Get-ChildItem $stage -Recurse -Filter *.pdb | Remove-Item -Force
Remove-Item (Join-Path $stage "settings") -Force -ErrorAction SilentlyContinue
Remove-Item (Join-Path $stage "3rdPartyControllers") -Force -ErrorAction SilentlyContinue

# the ViGEmBus driver installers people need before the app works
if (-not (Test-Path (Join-Path $stage "Drivers"))) {
    Copy-Item (Join-Path $root "BetterJoyForCemu\Drivers") (Join-Path $stage "Drivers") -Recurse
}

foreach ($f in "LICENSE", "README.md") {
    if (Test-Path (Join-Path $root $f)) { Copy-Item (Join-Path $root $f) $stage }
}

Compress-Archive -Path $stage -DestinationPath $zip -Force

Write-Host ""
Write-Host "Done: $zip"
