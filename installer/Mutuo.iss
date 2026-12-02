; Inno Setup script for the Mutuo desktop app.
;
; Build the PyInstaller bundle first (build_installer.ps1 does this), then:
;   iscc installer\Mutuo.iss
;
; Installs the onedir bundle into {autopf}\Mutuo and creates
; Start Menu + desktop shortcuts. User data (profiles) is NOT installed —
; it lives in %APPDATA%\Mutuo, so updates never touch it.

#define MyAppName "Mutuo"
#define MyAppVersion "0.7.0"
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
Name: "torrentassoc"; Description: "Associate .torrent files with Mutuo"; GroupDescription: "File associations:"; Flags: unchecked installonly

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
var
  UninstallDelDataPage: TNewPage;
  UninstallDelDataCheck: TNewCheckBox;

procedure SetTorrentAssociation(DoInstall: Boolean);
var
  Cmd: String;
  ProgId: String;
begin
  if DoInstall then
  begin
    Cmd := '"' + ExpandConstant('{app}\{#MyAppExeName}') + '" --open "%1"';
    RegSetValue(HKCU, 'Software\Classes\Mutuo.TorrentFile', '', 'Mutuo torrent file', svString);
    RegSetValue(HKCU, 'Software\Classes\Mutuo.TorrentFile\DefaultIcon', '',
      ExpandConstant('{app}\{#MyAppExeName}') + ',0', svString);
    RegSetValue(HKCU, 'Software\Classes\Mutuo.TorrentFile\shell\open\command', '', Cmd, svString);
    RegSetValue(HKCU, 'Software\Classes\Applications\Mutuo.exe\shell\open\command', '',
      '"%1" --open "%2"', svString);
    RegSetValue(HKCU, 'Software\Classes\.torrent', '', 'Mutuo.TorrentFile', svString);
    RegSetDwordValue(HKCU, 'Software\Classes\.torrent\UserChoice', 'IsSupportedClass', 1);
    RegSetValue(HKCU, 'Software\Classes\.torrent\UserChoice', 'ProgId', 'Mutuo.TorrentFile', svString);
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
begin
  if CurUninstallStep <> usUninstall then
    Exit;
  // the stock uninstaller has no task page, so the data-delete option is a
  // checkbox on a custom page (only offered when the data dir exists)
  if (UninstallDelDataCheck <> nil) and UninstallDelDataCheck.Checked then
    DelTree(ExpandConstant('{userappdata}\Mutuo'), True, True, True);
  if IsTaskSelected('torrentassoc') then
    SetTorrentAssociation(False);
end;

procedure InitializeUninstallDialog;
begin
  if not DirExists(ExpandConstant('{userappdata}\Mutuo')) then
    Exit;
  UninstallDelDataPage := WizardForm.CreatePage(usReady,
    'Delete user data',
    'Profiles, downloads and settings are stored in ' +
    ExpandConstant('{userappdata}\Mutuo'));
  UninstallDelDataPage.HideBackButton := True;
  UninstallDelDataCheck := TNewCheckBox.Create(UninstallDelDataPage);
  UninstallDelDataCheck.Parent := UninstallDelDataPage.Surface;
  UninstallDelDataCheck.SetBounds(6, 10, WizardForm.Surface.Width - 12, 40);
  UninstallDelDataCheck.Caption := 'Also delete all user data (profiles, downloads, settings)';
end;
