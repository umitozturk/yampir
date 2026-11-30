; Yampir for Windows installer (Inno Setup). Built in CI:
;   ISCC /DAppVersion=0.4.0 /DArch=x64 /DSourceDir=<publish folder> Yampir.iss
; Installs per user (no admin prompt) into %LOCALAPPDATA%\Programs\Yampir.

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef Arch
  #define Arch "x64"
#endif

[Setup]
; Never change AppId: Windows uses it to recognise upgrades.
AppId={{8FD0967E-0F2B-4C51-9454-5F5A2A542531}
AppName=Yampir
AppVersion={#AppVersion}
AppPublisher=Yampir
AppPublisherURL=https://umitozturk.github.io/yampir
AppSupportURL=https://github.com/umitozturk/yampir/issues
DefaultDirName={localappdata}\Programs\Yampir
DisableDirPage=yes
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir=output
OutputBaseFilename=Yampir-Setup-{#Arch}
SetupIconFile=..\Yampir\Assets\AppIcon.ico
UninstallDisplayIcon={app}\Yampir.exe
UninstallDisplayName=Yampir
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
#if Arch == "arm64"
ArchitecturesAllowed=arm64
ArchitecturesInstallIn64BitMode=arm64
#else
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
#endif

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; Flags: unchecked

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
; AppUserModelID must match Program.AppUserModelId (media flyout shows the app's name and icon).
Name: "{userprograms}\Yampir"; Filename: "{app}\Yampir.exe"; AppUserModelID: "Yampir.Yampir"
Name: "{userdesktop}\Yampir"; Filename: "{app}\Yampir.exe"; AppUserModelID: "Yampir.Yampir"; Tasks: desktopicon

[Run]
Filename: "{app}\Yampir.exe"; Description: "Open Yampir"; Flags: nowait postinstall skipifsilent
