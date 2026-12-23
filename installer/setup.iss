; Installer Bilibili WM Remover (Inno Setup 6).
; Build:  ISCC /DAppVersion=1.2.3 installer\setup.iss   (setelah flutter build windows)

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#define AppName "Bilibili WM Remover"
#define AppExe "bilibili_wm_remover.exe"

[Setup]
AppId={{7E1B3C52-9A0D-4F6B-8C1E-2D5A9F4B6E31}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=Bayu-Pasifik
AppPublisherURL=https://github.com/Bayu-Pasifik/bilibili_wm_remover
; Per pengguna: tanpa admin, dan folder tetap bisa ditulis untuk update otomatis.
PrivilegesRequired=lowest
DefaultDirName={localappdata}\Programs\{#AppName}
DisableDirPage=yes
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExe}
OutputDir=..\build\installer
OutputBaseFilename=bilibili_wm_remover-setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
; AppUserModelID harus sama dengan yang dipakai notifikasi di aplikasi.
Name: "{userprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"; AppUserModelID: "{#AppName}"
Name: "{userdesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; Update otomatis bisa menambah file yang tidak tercatat installer.
Type: filesandordirs; Name: "{app}\data"
Type: files; Name: "{app}\*.dll"
