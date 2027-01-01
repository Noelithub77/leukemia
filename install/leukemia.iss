; The Windows setup program. Built by .github/workflows/check.yml with Inno Setup.
#ifndef Version
  #define Version "0.1-dev"
#endif

[Setup]
AppId={{6C1B7C2E-5B0E-4C1C-9E51-8051C4122F00}
AppName=Leukemia
AppVersion={#Version}
AppPublisher=Leukemia
AppPublisherURL=https://github.com/Noelithub77/leukemia
AppSupportURL=https://leukemia.allpyq.in
DefaultDirName={localappdata}\Programs\leukemia
DisableProgramGroupPage=yes
DisableDirPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
ChangesEnvironment=yes
OutputDir=..\build
OutputBaseFilename=leukemia-setup
SetupIconFile=..\apps\broteus\broteus.ico
UninstallDisplayIcon={app}\bin\broteus.ico
WizardStyle=modern
; Kept in the temporary folder, to see why an installation went wrong.
SetupLogging=yes
Compression=lzma2

[Types]
Name: "full"; Description: "beil and broteus"
Name: "custom"; Description: "Choose"; Flags: iscustom

[Components]
Name: "beil"; Description: "beil, 8051 IDE and debugger"; Types: full
Name: "broteus"; Description: "broteus, circuit simulator"; Types: full

[Tasks]
Name: "sdcc"; Description: "SDCC compiler, needed to build labs"; Check: not HasSdcc
Name: "ffmpeg"; Description: "ffmpeg, for recording video"; Check: not HasFfmpeg
Name: "desktop"; Description: "Desktop icons"; Flags: unchecked

[Files]
Source: "..\build\pack\leukemia\bin\beil*"; DestDir: "{app}\bin"; Components: beil; Flags: ignoreversion
Source: "..\build\pack\leukemia\bin\broteus*"; DestDir: "{app}\bin"; Components: broteus; Flags: ignoreversion
Source: "..\build\pack\leukemia\bin\broteus.ico"; DestDir: "{app}\bin"; Flags: ignoreversion
Source: "..\build\pack\leukemia\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\build\pack\leukemia\licenses\*"; DestDir: "{app}\licenses"; Flags: ignoreversion
Source: "..\build\pack\leukemia\templates\*"; DestDir: "{localappdata}\leukemia\templates"; Flags: ignoreversion recursesubdirs
; Labs are copied once, so changes survive an update, and stay when the programs are removed.
Source: "..\build\pack\leukemia\templates\*"; DestDir: "{localappdata}\leukemia\labs"; Flags: onlyifdoesntexist uninsneveruninstall recursesubdirs

[Icons]
Name: "{autoprograms}\beil"; Filename: "{app}\bin\beilw.exe"; WorkingDir: "{localappdata}\leukemia"; IconFilename: "{app}\bin\beil.ico"; Components: beil
Name: "{autoprograms}\broteus"; Filename: "{app}\bin\broteusw.exe"; WorkingDir: "{localappdata}\leukemia"; IconFilename: "{app}\bin\broteus.ico"; Components: broteus
Name: "{autodesktop}\beil"; Filename: "{app}\bin\beilw.exe"; WorkingDir: "{localappdata}\leukemia"; IconFilename: "{app}\bin\beil.ico"; Components: beil; Tasks: desktop
Name: "{autodesktop}\broteus"; Filename: "{app}\bin\broteusw.exe"; WorkingDir: "{localappdata}\leukemia"; IconFilename: "{app}\bin\broteus.ico"; Components: broteus; Tasks: desktop

[Registry]
Root: HKCU; Subkey: "Environment"; ValueType: expandsz; ValueName: "Path"; ValueData: "{olddata};{app}\bin"; Check: NeedsPath

[Run]
Filename: "winget"; Parameters: "install --id Gyan.FFmpeg -e --silent --accept-package-agreements --accept-source-agreements"; StatusMsg: "Installing ffmpeg..."; Tasks: ffmpeg; Flags: runhidden skipifdoesntexist
Filename: "{app}\bin\broteusw.exe"; Description: "Open broteus"; WorkingDir: "{localappdata}\leukemia"; Components: broteus; Flags: postinstall nowait skipifsilent

[Code]
function HasSdcc: Boolean;
begin
  Result := FileExists(ExpandConstant('{commonpf64}\SDCC\bin\sdcc.exe')) or FileExists(ExpandConstant('{commonpf32}\SDCC\bin\sdcc.exe')) or (FileSearch('sdcc.exe', GetEnv('PATH')) <> '');
end;

function HasFfmpeg: Boolean;
begin
  Result := FileSearch('ffmpeg.exe', GetEnv('PATH')) <> '';
end;

function NeedsPath: Boolean;
var Old: string;
begin
  if not RegQueryStringValue(HKCU, 'Environment', 'Path', Old) then Old := '';
  Result := Pos(';' + Uppercase(ExpandConstant('{app}\bin')) + ';', ';' + Uppercase(Old) + ';') = 0;
end;

{ SDCC's own installer, checked before it runs. It asks for permission by itself. }
procedure CurStepChanged(CurStep: TSetupStep);
var Code: Integer;
begin
  if (CurStep <> ssPostInstall) or not WizardIsTaskSelected('sdcc') then Exit;
  WizardForm.StatusLabel.Caption := 'Installing the SDCC compiler...';
  try
    DownloadTemporaryFile('https://downloads.sourceforge.net/project/sdcc/sdcc-win64/4.6.0/sdcc-4.6.0-x64-setup.exe', 'sdcc-setup.exe', '0a165e155a052fcf7c29ea703ee77d5a8eb578eba58279e79e885618dc4b2e1a', nil);
    if ShellExec('runas', ExpandConstant('{tmp}\sdcc-setup.exe'), '/S', '', SW_SHOW, ewWaitUntilTerminated, Code) then Exit;
  except
    Log(GetExceptionMessage);
  end;
  SuppressibleMsgBox('SDCC could not be installed. Get it from sdcc.sourceforge.net to build labs.', mbInformation, MB_OK, IDOK);
end;
