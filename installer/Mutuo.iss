; Inno Setup script for the Mutuo desktop app.
;
; Build the PyInstaller bundle first (build_installer.ps1 does this), then:
;   iscc installer\Mutuo.iss
;
; Installs the onedir bundle into {autopf}\Mutuo and creates
; Start Menu + desktop shortcuts. User data (profiles) is NOT installed —
; it lives in %APPDATA%\Mutuo, so updates never touch it.

#define MyAppName "Mutuo"
#define MyAppVersion "0.8.0"
#define MyAppPublisher "Mutuo"
#define MyAppExeName "Mutuo.exe"

[Setup]
; NOTE: the changes made in this installer will not be persisted on the
; machine unless the user runs it elevated (per-machine install).
AppId={{8E4C1B2A-7D3F-4A6E-9C1B-5F0A2D3E4C5D}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\Mutuo
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
OutputDir=output
OutputBaseFilename=Mutuo-Setup-{#MyAppVersion}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesInstallIn64BitMode=x64compatible
; The app's window is a WebView2 (pywebview), which needs the WebView2
; Runtime. It ships with Windows 11 and is delivered by Windows Update on
; current Windows 10, so the installer does not check for it or offer the
; bootstrapper. If it is missing (LTSC, stripped images) Mutuo.exe reports
; it at launch with a link to the download page (desktop.py,
; _webview2_runtime_version).
PrivilegesRequired=admin
PrivilegesRequiredOverridesAllowed=dialog

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
; Opt-in so an existing .torrent handler is never taken over silently.
; (Tasks are install-only by nature — the stock uninstaller shows no task
; page, so no uninstaller-side flag is needed or available.)
Name: "torrentassoc"; Description: "Associate .torrent files with Mutuo"; GroupDescription: "File associations:"; Flags: unchecked

[Files]
Source: "..\dist\Mutuo\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent

[Code]
// .torrent association (HKCU, so a per-user install needs no elevation):
//   Mutuo.TorrentFile  — file class, double-click -> Mutuo.exe --open <file>
//   Applications\Mutuo.exe\shell\open  — "Open with" entry for .torrent
//   .torrent\UserChoice — the association Windows actually honours
procedure SetTorrentAssociation(DoInstall: Boolean);
var
  Cmd: String;
  ProgId: String;
begin
  if DoInstall then
  begin
    Cmd := '"' + ExpandConstant('{app}\{#MyAppExeName}') + '" --open "%1"';
    RegWriteStringValue(HKCU, 'Software\Classes\Mutuo.TorrentFile', '', 'Mutuo torrent file');
    RegWriteStringValue(HKCU, 'Software\Classes\Mutuo.TorrentFile\DefaultIcon', '',
      ExpandConstant('{app}\{#MyAppExeName}') + ',0');
    RegWriteStringValue(HKCU, 'Software\Classes\Mutuo.TorrentFile\shell\open\command', '', Cmd);
    RegWriteStringValue(HKCU, 'Software\Classes\Applications\Mutuo.exe\shell\open\command', '',
      '"%1" --open "%2"');
    RegWriteStringValue(HKCU, 'Software\Classes\.torrent', '', 'Mutuo.TorrentFile');
    RegWriteDWordValue(HKCU, 'Software\Classes\.torrent\UserChoice', 'IsSupportedClass', 1);
    RegWriteStringValue(HKCU, 'Software\Classes\.torrent\UserChoice', 'ProgId', 'Mutuo.TorrentFile');
  end
  else
  begin
    RegDeleteKeyIncludingSubkeys(HKCU, 'Software\Classes\Mutuo.TorrentFile');
    RegDeleteKeyIncludingSubkeys(HKCU, 'Software\Classes\Applications\Mutuo.exe');
    // only undo what we set — never touch another app's association
    if RegQueryStringValue(HKCU, 'Software\Classes\.torrent\UserChoice', 'ProgId', ProgId) then
      if UpperCase(ProgId) = 'MUTUO.TORRENTFILE' then
        RegDeleteKeyIncludingSubkeys(HKCU, 'Software\Classes\.torrent\UserChoice');
    if RegQueryStringValue(HKCU, 'Software\Classes\.torrent', '', ProgId) then
      if UpperCase(ProgId) = 'MUTUO.TORRENTFILE' then
        RegDeleteValue(HKCU, 'Software\Classes\.torrent', '');
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if (CurStep = ssPostInstall) and IsTaskSelected('torrentassoc') then
    SetTorrentAssociation(True);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Answer: Integer;
begin
  if CurUninstallStep <> usUninstall then
    Exit;
  // the stock uninstaller has no task page, so the data-delete option is a
  // Yes/No confirmation (only offered when the data dir exists)
  if DirExists(ExpandConstant('{userappdata}\Mutuo')) then
  begin
    Answer := MsgBox(
      'Also delete all user data (profiles, downloads, settings) stored in' + #13#10 +
      ExpandConstant('{userappdata}\Mutuo') + '?',
      mbConfirmation, MB_YESNO);
    if Answer = IDYES then
      DelTree(ExpandConstant('{userappdata}\Mutuo'), True, True, True);
  end;
  if IsTaskSelected('torrentassoc') then
    SetTorrentAssociation(False);
end;
