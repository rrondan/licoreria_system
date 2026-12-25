# Installs, updates and uninstalls the app for real, and checks that the data
# stays as it was (ADR-0031). For a PC that can be thrown away, such as CI's or
# Windows Sandbox: it refuses to run where there is data or the app is installed.
#
#   powershell -ExecutionPolicy Bypass -File installer/test.ps1 <installer.exe>

param([Parameter(Mandatory)] [string] $Installer)

$ErrorActionPreference = 'Stop'
$Installer = (Resolve-Path $Installer).Path

$name = "Licorer$([char]0xED)a"
$app = "$env:LOCALAPPDATA\Programs\LicoreriaSystem"
$exe = "$app\licoreria_system.exe"
$data = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'LicoreriaSystem'
# Where the chosen printer (ADR-0021) and the license (BR-128) are kept. The
# names in Runner.rc are this folder: if they change, an update forgets the
# printer and loses the license, and the PC cannot sell.
$preferences = "$env:APPDATA\LicoreriaSystem\LicoreriaSystem"
$license = "$preferences\license.txt"
# Not a license, and the app leaves it alone.
$licenseText = 'installer test'
$shortcuts = @(
    (Join-Path ([Environment]::GetFolderPath('Desktop')) "$name.lnk"),
    (Join-Path ([Environment]::GetFolderPath('Programs')) "$name.lnk")
)
$uninstallKeys = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'

function Get-Installed {
    Get-ItemProperty $uninstallKeys -ErrorAction SilentlyContinue |
        Where-Object { $_.PSObject.Properties['DisplayName'] -and $_.DisplayName -eq $name }
}

function Assert-That([bool] $condition, [string] $what) {
    if (-not $condition) { throw "FAILED: $what" }
    "ok: $what"
}

function Wait-Until([scriptblock] $condition, [int] $seconds = 60) {
    $limit = (Get-Date).AddSeconds($seconds)
    while ((Get-Date) -lt $limit) {
        if (& $condition) { return $true }
        Start-Sleep -Milliseconds 500
    }
    return $false
}

function Invoke-Silently([string] $program) {
    $arguments = '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART'
    (Start-Process $program -ArgumentList $arguments -Wait -PassThru).ExitCode
}

# Every file of the data folder with its hash.
function Get-DataState {
    (Get-ChildItem $data -Recurse -File | Sort-Object FullName |
        ForEach-Object { "$($_.FullName) $((Get-FileHash $_.FullName).Hash)" }) -join "`n"
}

function Start-App {
    $process = Start-Process $exe -PassThru
    $ready = Wait-Until { $process.Refresh(); $process.HasExited -or $process.MainWindowHandle -ne 0 }
    if (-not $ready -or $process.HasExited) { throw 'FAILED: the app did not open its window' }
    return $process
}

# A start that fails opens a window too, the one that says so, so a window is not
# enough: such a start leaves "Uncaught error" in the log (ADR-0020 rule 4).
# Checked on its own, apart from "the data is the same", which a failure logged
# before both of its readings would not change.
function Assert-StartedWell {
    $logs = Get-ChildItem "$data\logs" -Filter 'app.log*' -File -ErrorAction SilentlyContinue
    $failure = $logs | Select-String -SimpleMatch 'Uncaught error' | Select-Object -First 1
    if ($failure) { throw "FAILED: the app logged a failure: $($failure.Line)" }
}

function Stop-App($process) {
    [void] $process.CloseMainWindow()
    if (-not $process.WaitForExit(30000)) { throw 'FAILED: the app did not close' }
    Assert-StartedWell
}

if ((Test-Path $data) -or (Test-Path $preferences) -or (Test-Path $app) -or (Get-Installed)) {
    throw "This PC has the app or its data ($data, $preferences): run it on one that can be thrown away."
}

'--- Install'
Assert-That ((Invoke-Silently $Installer) -eq 0) 'it installs'
$version = (Get-Installed).DisplayVersion
Assert-That ($Installer -like "*-$version.exe") "Windows lists it as $version"
foreach ($shortcut in $shortcuts) { Assert-That (Test-Path $shortcut) "there is $shortcut" }
Assert-That (-not (Test-Path $data)) 'installing writes no data'

'--- Use'
$process = Start-App
Assert-That (Wait-Until { Test-Path "$data\licoreria.sqlite" }) 'the app opens and creates its database'
$runtime = $process.Modules | Where-Object { $_.ModuleName -match '^(msvcp|vcruntime)140' }
Assert-That (@($runtime).Count -ge 3) 'the Visual C++ runtime is loaded'
Assert-That (-not ($runtime | Where-Object { $_.FileName -notlike "$app\*" })) 'and it is the one that was installed'
Assert-That ((Invoke-Silently $Installer) -ne 0) 'it does not update while the app is open'
Assert-That (-not $process.HasExited) 'nor closes the app'
$second = Start-Process $exe -PassThru
Assert-That ($second.WaitForExit(30000)) 'a second start ends by itself'
Assert-That (-not $process.HasExited) 'and leaves the first one open'
[void] $process.CloseMainWindow()
$process = Start-App
'ok: it opens again right after closing it'
Stop-App $process
Assert-That (Test-Path $preferences) 'the preferences are in their folder'

'--- Update'
$before = Get-DataState
Set-Content "$preferences\shared_preferences.json" '{"installer.test":"kept"}'
Set-Content $license $licenseText
Set-Content "$app\data\left-over.txt" 'from an earlier version'
Assert-That ((Invoke-Silently $Installer) -eq 0) 'it installs over itself'
Assert-That (-not (Test-Path "$app\data\left-over.txt")) 'what the earlier version left is gone'
Assert-That ((Get-DataState) -eq $before) 'the data is the same'
Stop-App (Start-App)
'ok: the app opens again'
Assert-That ((Get-Content "$preferences\shared_preferences.json" -Raw) -like '*"kept"*') 'the preferences are the same'
Assert-That ((Get-Content $license) -eq $licenseText) 'the license is the same'

'--- An older installer'
$key = (Get-Installed).PSPath
Set-ItemProperty $key DisplayVersion '99.0.0'
Assert-That ((Invoke-Silently $Installer) -ne 0) 'it does not replace a newer version'
Set-ItemProperty $key DisplayVersion $version

'--- Uninstall'
$before = Get-DataState
$uninstaller = (Get-Installed).UninstallString.Trim('"')
Assert-That ((Invoke-Silently $uninstaller) -eq 0) 'it uninstalls'
Assert-That (Wait-Until { -not (Test-Path $app) }) 'the program is gone'
foreach ($shortcut in $shortcuts) { Assert-That (-not (Test-Path $shortcut)) "there is no $shortcut" }
Assert-That (-not (Get-Installed)) 'Windows does not list it'
Assert-That ((Get-DataState) -eq $before) 'the data is the same'
Assert-That ((Test-Path $license) -and (Get-Content $license) -eq $licenseText) 'the license is still there'

'All passed.'
