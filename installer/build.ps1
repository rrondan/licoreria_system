# Builds the installer of the store's PC (ADR-0031): the release build, always
# without demo data, and then Inno Setup 6.
#
#   powershell -ExecutionPolicy Bypass -File installer/build.ps1
#
# It leaves build/installer/instalar-licoreria-<version>.exe. The packages and the
# generated code must be there already (pub get, build_runner).

$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

function Find-Tool([string] $name, [string[]] $places) {
    $command = Get-Command $name -ErrorAction SilentlyContinue
    if ($command) { return $command.Source }
    foreach ($place in $places) { if (Test-Path $place) { return $place } }
    throw "$name was not found."
}

$fvm = Find-Tool 'fvm' @("$env:LOCALAPPDATA\Pub\Cache\bin\fvm.bat")
$iscc = Find-Tool 'ISCC' @(
    "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe",
    "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
)

# No --dart-define, on purpose: a demo build must never reach the store.
& $fvm flutter build windows --release
if ($LASTEXITCODE -ne 0) { throw 'The release build failed.' }

$output = 'build\installer'
if (Test-Path $output) { Remove-Item $output -Recurse -Force }
& $iscc /Qp installer\licoreria.iss
if ($LASTEXITCODE -ne 0) { throw 'Inno Setup failed.' }

Get-ChildItem $output -Filter *.exe | ForEach-Object {
    '{0}  {1:N1} MB  SHA-256 {2}' -f $_.FullName, ($_.Length / 1MB), (Get-FileHash $_.FullName).Hash
}
