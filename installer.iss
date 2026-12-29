; Bộ cài đặt Směnárna HTHSHOP (app đổi tiền Směnárna, Flutter Windows).
; Biên dịch bằng Inno Setup 6 trên CI Windows (xem
; .github/workflows/build-windows.yml): iscc installer.iss
; Cài bundle Windows (build\windows\x64\runner\Release) vào
; {autopf}\Smenarna Xiaomi HTHSHOP, tạo shortcut ngoài desktop tên
; "Směnárna HTHSHOP" + shortcut Start Menu, có uninstaller.
; Không cần quyền admin (cài cho user hiện tại).

#define MyAppName "Směnárna Xiaomi HTHSHOP"
; CI truyền /DMyAppVersion="1.0.<số bản>" để version bộ cài đếm theo
; số bản; build tay không truyền thì giữ 1.0.0.
#ifndef MyAppVersion
#define MyAppVersion "1.0.0"
#endif
#define MyAppExeName "smenarna_xiaomi_hthshop.exe"

[Setup]
AppId={{C9A41F72-6B3D-4E85-A207-5D91B6F3E840}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher=Hiếu Lê
DefaultDirName={autopf}\Smenarna Xiaomi HTHSHOP
DefaultGroupName={#MyAppName}
OutputDir=installer-output
OutputBaseFilename=SmenarnaXiaomiHTHSHOP-Setup
SetupIconFile=windows\runner\resources\app_icon.ico
Compression=lzma2
SolidCompression=yes
ArchitecturesInstallIn64BitMode=x64
PrivilegesRequired=lowest
UninstallDisplayName={#MyAppName}
WizardStyle=modern
; Không dùng [Languages] tiếng Việt: Inno Setup 6 không kèm file
; Vietnamese.isl nên biên dịch lỗi "Couldn't open include file".
; Để wizard tiếng Anh mặc định cho chắc.

[Files]
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

; Shortcut lấy icon từ chính file exe (icon mới đã nhúng sẵn trong
; exe) — KHÔNG trỏ sang file app_icon.ico riêng nữa, vì file đó
; không được ghi đè khi cập nhật nên shortcut desktop cứ giữ mãi
; logo Flutter cũ dù cài lại bản mới.
[Icons]
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\Gỡ cài đặt {#MyAppName}"; Filename: "{uninstallexe}"

[Run]
; Không có skipifsilent: cập nhật tự động chạy bộ cài silent (/SILENT)
; thì app vẫn tự mở lại sau khi cài xong.
Filename: "{app}\{#MyAppExeName}"; Description: "Mở {#MyAppName}"; Flags: nowait postinstall
