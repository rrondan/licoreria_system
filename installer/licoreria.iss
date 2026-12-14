; The installer of the store's PC (ADR-0031). Build it with installer/build.ps1,
; which makes the release build first.
;
; It never touches the data: Documentos\LicoreriaSystem is the app's, and neither
; an update nor an uninstall writes or deletes anything there.

#define ReleaseDir "..\build\windows\x64\runner\Release"
#define ExeName "licoreria_system.exe"

; From the executable itself, so that both always say the same: "0.9.0+1" in
; pubspec.yaml is 0.9.0 here.
#define FullVersion GetStringFileInfo(ReleaseDir + "\" + ExeName, "ProductVersion")
#if FullVersion == ""
  #error There is no release build: run installer/build.ps1
#endif
#define AppVersion Copy(FullVersion, 1, Pos("+", FullVersion + "+") - 1)

; What ties an update to what is installed. Never change it.
#define AppGuid "92A46AB9-A200-4F5C-BE75-0B6AB767E25C"

[Setup]
AppId={{{#AppGuid}}
AppName=Licorería
AppVersion={#AppVersion}
AppPublisher=LicoreriaSystem
VersionInfoVersion={#AppVersion}
UninstallDisplayName=Licorería
UninstallDisplayIcon={app}\{#ExeName}
SetupIconFile=..\windows\runner\resources\app_icon.ico

; Only for the Windows user who installs it, with no administrator password, now
; or in an update. The data is also that user's.
PrivilegesRequired=lowest
DefaultDirName={userpf}\LicoreriaSystem
DisableDirPage=yes
DisableProgramGroupPage=yes
ShowLanguageDialog=no

ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0

; The app's own mutex (windows/runner/main.cpp). With the app open, both the
; installer and the uninstaller ask to close it. They never close it themselves:
; there can be a sale on the screen.
AppMutex=LicoreriaSystem.Instance
CloseApplications=no

Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
OutputDir=..\build\installer
OutputBaseFilename=instalar-licoreria-{#AppVersion}

[Languages]
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"

[Messages]
ConfirmUninstall=¿Desinstalar %1?%n%nLas ventas, los productos y las copias de seguridad no se borran: se quedan en Documentos\LicoreriaSystem.
UninstalledAll=%1 se desinstaló.%n%nTus datos siguen en Documentos\LicoreriaSystem.

[CustomMessages]
NewerInstalled=En esta PC ya hay una versión más nueva de Licorería (%1). Este instalador es de la versión %2.%n%nNo se cambió nada. Usa el instalador más nuevo.

[InstallDelete]
; What an earlier version had and this one does not. Only the program's folder.
Type: filesandordirs; Name: "{app}\data"
Type: files; Name: "{app}\*.dll"

[Files]
Source: "{#ReleaseDir}\{#ExeName}"; DestDir: "{app}"; Flags: ignoreversion
; By name, so that the installer cannot be built without them: the app does not
; open on a PC that lacks them.
Source: "{#ReleaseDir}\msvcp140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ReleaseDir}\vcruntime140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ReleaseDir}\vcruntime140_1.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ReleaseDir}\sqlite3.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ReleaseDir}\*.dll"; DestDir: "{app}"; Excludes: "msvcp140.dll,vcruntime140.dll,vcruntime140_1.dll,sqlite3.dll"; Flags: ignoreversion
Source: "{#ReleaseDir}\data\*"; DestDir: "{app}\data"; Flags: ignoreversion recursesubdirs createallsubdirs
; The licence of the bundled font asks to go with it.
Source: "..\assets\fonts\archivo\OFL.txt"; DestDir: "{app}\licenses"; DestName: "Archivo-OFL.txt"; Flags: ignoreversion

[Icons]
Name: "{userprograms}\Licorería"; Filename: "{app}\{#ExeName}"
Name: "{userdesktop}\Licorería"; Filename: "{app}\{#ExeName}"

[Run]
Filename: "{app}\{#ExeName}"; Description: "{cm:LaunchProgram,Licorería}"; Flags: nowait postinstall skipifsilent

[Code]
{ An older app would open a database that a newer one has already changed. }
function InitializeSetup(): Boolean;
var
  Installed: String;
  InstalledVersion, ThisVersion: Int64;
begin
  Result := True;
  if not RegQueryStringValue(HKCU,
      'Software\Microsoft\Windows\CurrentVersion\Uninstall\{{#AppGuid}}_is1',
      'DisplayVersion', Installed) then
    Exit;
  if StrToVersion(Installed, InstalledVersion)
      and StrToVersion('{#AppVersion}', ThisVersion)
      and (ComparePackedVersion(InstalledVersion, ThisVersion) > 0) then
  begin
    Log('A newer version is installed: ' + Installed);
    SuppressibleMsgBox(
      FmtMessage(CustomMessage('NewerInstalled'), [Installed, '{#AppVersion}']),
      mbError, MB_OK, IDOK);
    Result := False;
  end;
end;
