; TrimStab Windows installer (Inno Setup 6). Build: ISCC.exe loadbook.iss
#define AppName "TrimStab"
#define AppVersion "1.3.0"
#define Publisher "John Winsome Munar"
#define Src "..\app\build\windows\x64\runner\Release"

[Setup]
AppId={{6E1C2A7B-4D2F-4F7E-9A51-3B8C0D5E9F21}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#Publisher}
AppPublisherURL=https://captainmunar.com/trimstab/
AppSupportURL=https://captainmunar.com/trimstab/guide.html
AppUpdatesURL=https://captainmunar.com/trimstab/#download
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=..\installer\out
OutputBaseFilename=TrimStab-Setup-{#AppVersion}
SetupIconFile=..\app\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\trimstab.exe
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Shortcuts:"

[Files]
Source: "{#Src}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[InstallDelete]
; the app was called Loadbook before version 1.2.0
Type: files; Name: "{app}\loadbook.exe"
Type: files; Name: "{autoprograms}\Loadbook.lnk"
Type: files; Name: "{autodesktop}\Loadbook.lnk"

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\trimstab.exe"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\trimstab.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\trimstab.exe"; Description: "Open TrimStab now"; Flags: nowait postinstall skipifsilent
