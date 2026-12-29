// Màn hình + đặt cửa sổ bằng Win32 THẬT qua FFI — port từ app
// Slide Bảng Giá 1.0.21 (đã chiếu đúng tivi trên máy thật).
//
// Vì sao không dùng screen_retriever + window_manager setPosition/
// setFullScreen: screen_retriever trả tọa độ đã qua lớp chuyển đổi
// (trên máy cửa hàng màn 2 "tại (341,0)" trong khi thực tế bắt đầu
// ở x=1024), còn setFullScreen ghim cửa sổ vào màn nó đang đứng
// (màn máy tính) — bảng giá hiện luôn ở màn máy tính, không sang
// tivi. Ở đây đọc rect màn hình (EnumDisplayDevices/
// EnumDisplaySettings) và dời cửa sổ (MoveWindow) bằng cùng 1 hệ
// tọa độ vật lý của Windows, không qua lớp chuyển đổi nào.
//
// Khác Slide Bảng Giá (1 cửa sổ): app này có 2 tiến trình (màn
// chính Đổi tiền + tiến trình phụ bảng giá), cả hai cùng tên lớp
// cửa sổ Flutter. Vì vậy tìm cửa sổ theo PID của chính tiến trình
// này (EnumWindows + GetWindowThreadProcessId), không tìm theo tên
// lớp/tiêu đề kẻo dời nhầm cửa sổ màn chính.
//
// Tự viết binding FFI tối thiểu thay package win32 (import win32
// crash lúc nạp trên Linux/test). DynamicLibrary nạp LAZY: chỉ mở
// user32.dll khi hàm Win32 đầu tiên chạy trên Windows; trên máy
// khác mọi hàm public trả rỗng/false, hàm thuần vẫn test được.
// Layout struct đối chiếu win32-5.15.0 (DISPLAY_DEVICE 840 byte,
// DEVMODE 220 byte, RECT 16 byte).
import 'dart:ffi';
import 'dart:io';
import 'dart:ui';

import 'package:ffi/ffi.dart';

/// Tên lớp cửa sổ của Flutter trên Windows
/// (windows/runner/win32_window.cpp: kWindowClassName).
const String tenLopCuaSoFlutter = 'FLUTTER_RUNNER_WIN32_WINDOW';

const int _displayDeviceAttachedToDesktop = 0x00000001;
const int _displayDevicePrimaryDevice = 0x00000004;
const int _enumCurrentSettings = 0xFFFFFFFF;
const int _swShow = 5;

// ------------------------------------------------------------------
// Phần thuần (test được trên mọi máy)
// ------------------------------------------------------------------

/// 1 màn hình theo Win32 thật: rect vật lý (pixel) trong không gian
/// ảo của Windows + có phải màn chính không.
class ThongTinManHinh {
  final String tenThietBi;
  final int x;
  final int y;
  final int rong;
  final int cao;
  final bool laManChinh;

  const ThongTinManHinh({
    required this.tenThietBi,
    required this.x,
    required this.y,
    required this.rong,
    required this.cao,
    required this.laManChinh,
  });

  Rect get rect => Rect.fromLTWH(
    x.toDouble(),
    y.toDouble(),
    rong.toDouble(),
    cao.toDouble(),
  );
}

/// Chọn màn CHIẾU theo cài đặt:
/// 'auto' -> màn đầu tiên KHÔNG phải màn chính (tivi/màn phụ);
/// '1'/'2'/'3' -> màn số đó (đánh từ 1);
/// chỉ 1 màn -> màn đó; số ngoài tầm/sai định dạng -> về 'auto'.
int chonManChieu(List<ThongTinManHinh> cacMan, String cheDo) {
  if (cacMan.isEmpty) return 0;
  if (cacMan.length == 1) return 0;
  if (cheDo != 'auto') {
    final so = int.tryParse(cheDo);
    if (so != null && so >= 1 && so <= cacMan.length) return so - 1;
  }
  for (var i = 0; i < cacMan.length; i++) {
    if (!cacMan[i].laManChinh) return i;
  }
  return 1;
}

/// true khi cửa sổ đang nằm đúng khung đích (sai số [saiSo] px).
bool khungKhop(Rect thucTe, Rect dich, {int saiSo = 4}) {
  return (thucTe.left - dich.left).abs() <= saiSo &&
      (thucTe.top - dich.top).abs() <= saiSo &&
      (thucTe.width - dich.width).abs() <= saiSo &&
      (thucTe.height - dich.height).abs() <= saiSo;
}

/// Kích thước (byte) các struct Win32 — test kiểm chứng layout khớp
/// Windows thật. Chỉ tính toán, không chạm DLL.
Map<String, int> kichThuocStructWin32() => {
  'DISPLAY_DEVICE': sizeOf<_DisplayDevice>(),
  'DEVMODE': sizeOf<_DevMode>(),
  'RECT': sizeOf<_Rect>(),
};

// ------------------------------------------------------------------
// Struct Win32 (layout đối chiếu win32-5.15.0 structs.g.dart)
// ------------------------------------------------------------------

/// DISPLAY_DEVICEW — 840 byte.
base class _DisplayDevice extends Struct {
  @Uint32()
  external int cb;

  @Array(32)
  external Array<Uint16> deviceName;

  @Array(128)
  external Array<Uint16> deviceString;

  @Uint32()
  external int stateFlags;

  @Array(128)
  external Array<Uint16> deviceId;

  @Array(128)
  external Array<Uint16> deviceKey;
}

/// Phần hợp (union) trong DEVMODE: dmPosition (POINTL) + 2 DWORD.
base class _DevModePosition extends Struct {
  @Int32()
  external int x;

  @Int32()
  external int y;

  @Uint32()
  external int displayOrientation;

  @Uint32()
  external int displayFixedOutput;
}

/// DEVMODEW — 220 byte.
base class _DevMode extends Struct {
  @Array(32)
  external Array<Uint16> deviceName;

  @Uint16()
  external int specVersion;

  @Uint16()
  external int driverVersion;

  @Uint16()
  external int size;

  @Uint16()
  external int driverExtra;

  @Uint32()
  external int fields;

  external _DevModePosition position;

  @Uint16()
  external int color;

  @Uint16()
  external int duplex;

  @Int16()
  external int yResolution;

  @Uint16()
  external int ttOption;

  @Uint16()
  external int collate;

  @Array(32)
  external Array<Uint16> formName;

  @Uint16()
  external int logPixels;

  @Uint32()
  external int bitsPerPel;

  @Uint32()
  external int pelsWidth;

  @Uint32()
  external int pelsHeight;

  @Uint32()
  external int displayFlags;

  @Uint32()
  external int displayFrequency;

  @Uint32()
  external int icmMethod;

  @Uint32()
  external int icmIntent;

  @Uint32()
  external int mediaType;

  @Uint32()
  external int ditherType;

  @Uint32()
  external int reserved1;

  @Uint32()
  external int reserved2;

  @Uint32()
  external int panningWidth;

  @Uint32()
  external int panningHeight;
}

/// RECT — 16 byte.
base class _Rect extends Struct {
  @Int32()
  external int left;

  @Int32()
  external int top;

  @Int32()
  external int right;

  @Int32()
  external int bottom;
}

// ------------------------------------------------------------------
// Nạp DLL LAZY — biến top-level khởi tạo lười, chỉ mở khi hàm Win32
// đầu tiên chạy trên Windows.
// ------------------------------------------------------------------

final DynamicLibrary _user32 = DynamicLibrary.open('user32.dll');
final DynamicLibrary _kernel32 = DynamicLibrary.open('kernel32.dll');

final int Function(
  Pointer<Utf16> lpDevice,
  int iDevNum,
  Pointer<_DisplayDevice> lpDisplayDevice,
  int dwFlags,
)
_enumDisplayDevices = _user32
    .lookupFunction<
      Int32 Function(Pointer<Utf16>, Uint32, Pointer<_DisplayDevice>, Uint32),
      int Function(Pointer<Utf16>, int, Pointer<_DisplayDevice>, int)
    >('EnumDisplayDevicesW');

final int Function(
  Pointer<Utf16> lpszDeviceName,
  int iModeNum,
  Pointer<_DevMode> lpDevMode,
)
_enumDisplaySettings = _user32
    .lookupFunction<
      Int32 Function(Pointer<Utf16>, Uint32, Pointer<_DevMode>),
      int Function(Pointer<Utf16>, int, Pointer<_DevMode>)
    >('EnumDisplaySettingsW');

typedef _EnumWindowsProcNative = Int32 Function(IntPtr hWnd, IntPtr lParam);

final int Function(
  Pointer<NativeFunction<_EnumWindowsProcNative>> lpEnumFunc,
  int lParam,
)
_enumWindows = _user32
    .lookupFunction<
      Int32 Function(Pointer<NativeFunction<_EnumWindowsProcNative>>, IntPtr),
      int Function(Pointer<NativeFunction<_EnumWindowsProcNative>>, int)
    >('EnumWindows');

final int Function(int hWnd, Pointer<Uint32> lpdwProcessId)
_getWindowThreadProcessId = _user32
    .lookupFunction<
      Uint32 Function(IntPtr, Pointer<Uint32>),
      int Function(int, Pointer<Uint32>)
    >('GetWindowThreadProcessId');

final int Function(int hWnd, Pointer<Utf16> lpClassName, int nMaxCount)
_getClassName = _user32
    .lookupFunction<
      Int32 Function(IntPtr, Pointer<Utf16>, Int32),
      int Function(int, Pointer<Utf16>, int)
    >('GetClassNameW');

final int Function() _getCurrentProcessId = _kernel32
    .lookupFunction<Uint32 Function(), int Function()>('GetCurrentProcessId');

final int Function(
  int hWnd,
  int x,
  int y,
  int nWidth,
  int nHeight,
  int bRepaint,
)
_moveWindow = _user32
    .lookupFunction<
      Int32 Function(IntPtr, Int32, Int32, Int32, Int32, Int32),
      int Function(int, int, int, int, int, int)
    >('MoveWindow');

final int Function(int hWnd, Pointer<_Rect> lpRect) _getWindowRect = _user32
    .lookupFunction<
      Int32 Function(IntPtr, Pointer<_Rect>),
      int Function(int, Pointer<_Rect>)
    >('GetWindowRect');

final int Function(int hWnd, int nCmdShow) _showWindow = _user32
    .lookupFunction<Int32 Function(IntPtr, Int32), int Function(int, int)>(
      'ShowWindow',
    );

final int Function(
  int hWnd,
  int hWndInsertAfter,
  int x,
  int y,
  int cx,
  int cy,
  int uFlags,
)
_setWindowPos = _user32
    .lookupFunction<
      Int32 Function(IntPtr, IntPtr, Int32, Int32, Int32, Int32, Uint32),
      int Function(int, int, int, int, int, int, int)
    >('SetWindowPos');

String _docUtf16Array(Array<Uint16> array, int maxLength) {
  final codes = <int>[];
  for (var i = 0; i < maxLength; i++) {
    final code = array[i];
    if (code == 0) break;
    codes.add(code);
  }
  return String.fromCharCodes(codes);
}

/// Liệt kê màn hình thật bằng EnumDisplayDevices +
/// EnumDisplaySettings: rect vật lý + màn chính. Chỉ lấy màn đang
/// gắn với desktop. Lỗi / không phải Windows thì trả rỗng.
Future<List<ThongTinManHinh>> docDanhSachManHinh() async {
  if (!Platform.isWindows) return const [];
  final cacMan = <ThongTinManHinh>[];
  try {
    for (var i = 0; i < 16; i++) {
      final device = calloc<_DisplayDevice>();
      try {
        device.ref.cb = sizeOf<_DisplayDevice>();
        if (_enumDisplayDevices(nullptr, i, device, 0) == 0) break;
        final flags = device.ref.stateFlags;
        if ((flags & _displayDeviceAttachedToDesktop) == 0) continue;
        final name = _docUtf16Array(device.ref.deviceName, 32);
        final laManChinh = (flags & _displayDevicePrimaryDevice) != 0;
        final mode = calloc<_DevMode>();
        try {
          mode.ref.size = sizeOf<_DevMode>();
          final namePtr = name.toNativeUtf16();
          try {
            if (_enumDisplaySettings(namePtr, _enumCurrentSettings, mode) ==
                0) {
              continue;
            }
          } finally {
            calloc.free(namePtr);
          }
          cacMan.add(
            ThongTinManHinh(
              tenThietBi: name,
              x: mode.ref.position.x,
              y: mode.ref.position.y,
              rong: mode.ref.pelsWidth,
              cao: mode.ref.pelsHeight,
              laManChinh: laManChinh,
            ),
          );
        } finally {
          calloc.free(mode);
        }
      } finally {
        calloc.free(device);
      }
    }
  } catch (_) {
    // Lỗi Win32 thì trả những gì đọc được (có thể rỗng).
  }
  return cacMan;
}

/// HWND tìm được trong lần EnumWindows gần nhất (callback ghi vào).
int _hwndTimThay = 0;

/// Callback EnumWindows: chỉ nhận cửa sổ thuộc chính tiến trình này
/// (PID truyền qua lParam) và đúng tên lớp Flutter. Trả 0 để dừng
/// khi đã thấy, 1 để đi tiếp.
int _callbackEnumWindows(int hWnd, int pidDich) {
  try {
    final pidPtr = calloc<Uint32>();
    try {
      _getWindowThreadProcessId(hWnd, pidPtr);
      if (pidPtr.value != pidDich) return 1;
    } finally {
      calloc.free(pidPtr);
    }
    final buf = calloc<Uint16>(64);
    try {
      final dai = _getClassName(hWnd, buf.cast<Utf16>(), 64);
      if (dai <= 0) return 1;
      final tenLop = String.fromCharCodes(buf.asTypedList(dai));
      if (tenLop != tenLopCuaSoFlutter) return 1;
    } finally {
      calloc.free(buf);
    }
    _hwndTimThay = hWnd;
    return 0;
  } catch (_) {
    return 1;
  }
}

/// Tìm cửa sổ của CHÍNH tiến trình này (không phải cửa sổ màn chính
/// của tiến trình kia). Thử lại vài lần vì lúc mới mở cửa sổ có thể
/// chưa kịp xuất hiện. Không thấy thì trả 0.
Future<int> timCuaSoCuaTienTrinhNay() async {
  if (!Platform.isWindows) return 0;
  try {
    final pid = _getCurrentProcessId();
    final callback = Pointer.fromFunction<_EnumWindowsProcNative>(
      _callbackEnumWindows,
      0,
    );
    for (var lan = 0; lan < 10; lan++) {
      _hwndTimThay = 0;
      _enumWindows(callback, pid);
      if (_hwndTimThay != 0) return _hwndTimThay;
      await Future.delayed(const Duration(milliseconds: 150));
    }
  } catch (_) {}
  return 0;
}

/// Rect thật của cửa sổ tiến trình này (GetWindowRect).
Future<Rect?> docKhungCuaSo() async {
  if (!Platform.isWindows) return null;
  try {
    final hwnd = await timCuaSoCuaTienTrinhNay();
    if (hwnd == 0) return null;
    final rect = calloc<_Rect>();
    try {
      if (_getWindowRect(hwnd, rect) == 0) return null;
      return Rect.fromLTRB(
        rect.ref.left.toDouble(),
        rect.ref.top.toDouble(),
        rect.ref.right.toDouble(),
        rect.ref.bottom.toDouble(),
      );
    } finally {
      calloc.free(rect);
    }
  } catch (_) {
    return null;
  }
}

/// Dời cửa sổ tiến trình này tới đúng khung [dich] bằng MoveWindow
/// (cùng hệ tọa độ Win32 với rect màn hình), hiện lên + đưa lên
/// trước, đọc lại GetWindowRect kiểm chứng, chưa khớp thì dời lại
/// 1 lần. Trả true khi cửa sổ đang ở đúng khung đích.
Future<bool> doiCuaSoToiKhung(Rect dich) async {
  if (!Platform.isWindows) return false;
  try {
    final hwnd = await timCuaSoCuaTienTrinhNay();
    if (hwnd == 0) return false;
    for (var lan = 0; lan < 2; lan++) {
      // Dời MỘT lần thẳng tới khung đích, không nhích cỡ 1px:
      // resize ép Flutter tạo lại bề mặt vẽ + tivi HDMI bắt tay
      // lại tín hiệu, gây chớp đen (Xiaomi 29.12.2026 hiện vài
      // giây tắt rồi hiện lặp). Không SetForeground/Invalidate
      // xoá nền định kỳ vì cùng gây nhấp nháy.
      _moveWindow(
        hwnd,
        dich.left.toInt(),
        dich.top.toInt(),
        dich.width.toInt(),
        dich.height.toInt(),
        1,
      );
      _showWindow(hwnd, _swShow);
      // KHÔNG topmost: cửa sổ không khung phủ khít tuyệt đối màn
      // hình + topmost kích hoạt chế độ fullscreen độc lập của
      // Windows/driver máy POS GoPOS, hình hiện vài giây rồi đen
      // lặp (Xiaomi 29.12.2026, log đúng khung, tiến trình không
      // crash). Slide Bảng Giá chiếu đúng cũng không topmost.
      // HWND_TOP (0), SWP_NOMOVE|SWP_NOSIZE|SWP_NOACTIVATE: đưa
      // lên trước 1 lần, không giành focus màn chính.
      _setWindowPos(hwnd, 0, 0, 0, 0, 0, 0x0002 | 0x0001 | 0x0010);
      await Future.delayed(const Duration(milliseconds: 300));
      final hienTai = await docKhungCuaSo();
      if (hienTai != null && khungKhop(hienTai, dich)) return true;
    }
  } catch (_) {}
  return false;
}
