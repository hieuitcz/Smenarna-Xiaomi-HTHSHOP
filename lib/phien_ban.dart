// Số phiên bản app. CI truyền số bản qua
// --dart-define=APP_BUILD_NUMBER khi build (giống app chấm công).
const String _soBan = String.fromEnvironment(
  'APP_BUILD_NUMBER',
  defaultValue: '1',
);

/// Phiên bản app, ví dụ "1.0.12".
String get phienBanApp => '1.0.$_soBan';

/// Số bản hiện tại dạng số (để so với số bản trên GitHub Releases
/// khi kiểm tra cập nhật). Build tay không có APP_BUILD_NUMBER
/// thì là 1.
int get soBanHienTai => int.tryParse(_soBan) ?? 0;
