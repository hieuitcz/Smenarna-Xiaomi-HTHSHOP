// Chiếu bảng giá lên tivi Xiaomi theo cơ chế slide quảng cáo
// (app slide ảnh đang chạy ok trên máy này): cửa sổ thứ hai của
// chính app đổi tiền, chạy như tiến trình phụ --bang-gia, hiện
// 1 ảnh bảng giá duy nhất (bố cục Slide Bảng Giá) toàn màn hình,
// mờ dần chuyển sang chính bảng đó mỗi 10 giây như slide đổi
// hình để tivi không tắt hình tĩnh. Bỏ hẳn cơ chế chiếu cũ
// (watchdog/GDI/WARP/thở sáng-tối của bản Směnárna thường).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

import 'bang_gia_logic.dart';
import 'man_hinh_win32.dart';
import 'mo_hinh.dart';
import 'rate_board.dart';

/// Tham số dòng lệnh mở cửa sổ bảng giá.
const String thamSoBangGia = '--bang-gia';

/// Ghi 1 dòng log bảng giá cạnh file dữ liệu (bang-gia.log),
/// tự cắt khi quá 200KB. Dùng để chẩn đoán máy thật: tiến trình
/// phụ khởi động/dời màn/thoát mã mấy, watchdog sửa mấy lần.
void ghiLogBangGia(String duongDanDuLieu, String dong) {
  try {
    final thuMuc = duongDanDuLieu.isEmpty
        ? Directory.systemTemp.path
        : File(duongDanDuLieu).parent.path;
    final tep = File('$thuMuc/bang-gia.log');
    if (tep.existsSync() && tep.lengthSync() > 200 * 1024) {
      tep.writeAsStringSync('');
    }
    tep.writeAsStringSync('${DateTime.now()} $dong\n', mode: FileMode.append);
  } catch (_) {}
}

/// In khung cửa sổ dạng số thật cho log (Rect.toString() trên máy
/// thật ra "Instance of 'Rect'" — log Xiaomi 29.12.2026).
String moTaKhung(Rect? khung) => khung == null
    ? 'null'
    : '(${khung.left.round()},${khung.top.round()} '
          '${khung.width.round()}x${khung.height.round()})';

/// Khóa 1 tiến trình duy nhất bằng file lock của hệ điều hành:
/// giữ được khóa thì trả handle (phải giữ suốt đời tiến trình),
/// tiến trình khác đang giữ thì trả null. Khóa tự nhả khi tiến
/// trình chết, không kẹt khóa cũ. Chặn 2 app chính chạy trùng
/// (khởi động cùng Windows + mở tay) cùng mở bảng giá tranh nhau
/// 1 màn tivi — log Xiaomi mở lại sau 21s mà bộ đếm vẫn (lan 0),
/// không có dòng thoát ở giữa: dấu hiệu tiến trình thứ hai mở.
RandomAccessFile? giuKhoaMotTienTrinh(String duongDanKhoa) {
  try {
    final tep = File(duongDanKhoa);
    tep.parent.createSync(recursive: true);
    final handle = tep.openSync(mode: FileMode.append);
    try {
      handle.lockSync(FileLock.exclusive);
    } catch (_) {
      handle.closeSync();
      return null;
    }
    handle.writeStringSync('$pid\n');
    handle.flushSync();
    return handle;
  } catch (_) {
    return null;
  }
}

/// Điều khiển tiến trình chiếu bảng giá từ màn chính.
class DieuKhienChieu {
  Process? _tienTrinh;
  bool _muonChieu = false;
  int _soLanMoLai = 0;
  String _duongDan = '';

  bool get dangChieu => _muonChieu;

  /// Mở cửa sổ bảng giá (đang mở rồi thì thôi). Trả lỗi hoặc null.
  Future<String?> bat(String duongDanDuLieu, {String lyDo = 'nut-bam'}) async {
    _duongDan = duongDanDuLieu;
    if (_tienTrinh != null && _muonChieu) {
      // Đang chiếu rồi: không mở thêm, không đặt lại bộ đếm.
      ghiLogBangGia(
        _duongDan,
        'Bat bang gia khi dang chieu (lyDo=$lyDo), bo qua',
      );
      return null;
    }
    if (_tienTrinh != null) {
      // Vừa bấm tắt, tiến trình cũ chưa thoát hẳn: chờ thoát rồi
      // mới mở, không để 2 cửa sổ bảng giá tranh nhau.
      try {
        await _tienTrinh!.exitCode.timeout(const Duration(seconds: 3));
      } catch (_) {}
      _tienTrinh = null;
    }
    _muonChieu = true;
    _soLanMoLai = 0;
    ghiLogBangGia(_duongDan, 'Bat bang gia lyDo=$lyDo pid=$pid');
    return _mo();
  }

  Future<String?> _mo() async {
    if (_tienTrinh != null) return null;
    try {
      final tienTrinh = await Process.start(
        Platform.resolvedExecutable,
        [thamSoBangGia, '--du-lieu=$_duongDan'],
      );
      _tienTrinh = tienTrinh;
      final lucMo = DateTime.now();
      ghiLogBangGia(
        _duongDan,
        'Mo tien trinh bang gia (lan $_soLanMoLai) pidCon=${tienTrinh.pid}',
      );
      unawaited(
        tienTrinh.exitCode.then((maThoat) async {
          // Luôn ghi log thoát kể cả khi bấm tắt tay (trước đây
          // tat() xoá handle nên thoát không có dòng nào trong log).
          final laTienTrinhHienTai = identical(_tienTrinh, tienTrinh);
          if (laTienTrinhHienTai) _tienTrinh = null;
          final songGiay = DateTime.now().difference(lucMo).inSeconds;
          ghiLogBangGia(
            _duongDan,
            'Tien trinh bang gia thoat ma=$maThoat sau ${songGiay}s, '
            'muonChieu=$_muonChieu, daMoLai=$_soLanMoLai',
          );
          if (!laTienTrinhHienTai || !_muonChieu) return;
          // Sống lâu (>60s) rồi mới chết: crash thật hiếm, đặt lại
          // bộ đếm. Chết nhanh lặp lại: chờ giãn dần 2/5/10/20/30s,
          // tối đa 5 lần — không mở lại dồn dập gây hiện-tắt-hiện.
          if (songGiay > 60) _soLanMoLai = 0;
          if (_soLanMoLai < 5) {
            _soLanMoLai++;
            final choGiay = [2, 5, 10, 20, 30][_soLanMoLai - 1];
            await Future.delayed(Duration(seconds: choGiay));
            if (_muonChieu) await _mo();
          } else {
            _muonChieu = false;
            ghiLogBangGia(_duongDan, 'Dung mo lai: qua 5 lan crash nhanh');
          }
        }),
      );
      return null;
    } catch (e) {
      _muonChieu = false;
      return 'Không mở được cửa sổ bảng giá: $e';
    }
  }

  /// Tắt cửa sổ bảng giá.
  void tat() {
    _muonChieu = false;
    if (_tienTrinh != null) {
      ghiLogBangGia(_duongDan, 'Tat bang gia (nut bam) pid=$pid');
    }
    _tienTrinh?.kill();
    // Không xoá _tienTrinh ở đây: exitCode sẽ ghi log thoát rồi
    // mới xoá; bat() ngay sau đó thấy còn tiến trình thì chờ
    // thoát hẳn mới mở lại, tránh 2 cửa sổ bảng giá cùng lúc.
  }
}

// ---------- Khởi động cùng Windows (registry HKCU\...\Run) ----------

const String _tenGiaTriKhoiDong = 'SmenarnaXiaomiHTHSHOP';
const String _khoaRun = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';

Future<bool> _chayReg(List<String> thamSo) async {
  try {
    final ketQua = await Process.run('reg', thamSo);
    return ketQua.exitCode == 0;
  } catch (_) {
    return false;
  }
}

/// true khi app đang bật khởi động cùng Windows.
Future<bool> dangKhoiDongCungWindows() =>
    _chayReg(['query', _khoaRun, '/v', _tenGiaTriKhoiDong]);

/// Bật/tắt khởi động cùng Windows cho exe hiện tại. Tắt khi chưa
/// có sẵn cũng coi như xong (reg delete trả lỗi khi value không
/// tồn tại).
Future<bool> datKhoiDongCungWindows(bool bat) async {
  if (bat) {
    return _chayReg([
      'add',
      _khoaRun,
      '/v',
      _tenGiaTriKhoiDong,
      '/t',
      'REG_SZ',
      '/d',
      '"${Platform.resolvedExecutable}"',
      '/f',
    ]);
  }
  if (!await dangKhoiDongCungWindows()) return true;
  return _chayReg(['delete', _khoaRun, '/v', _tenGiaTriKhoiDong, '/f']);
}

// ---------- Cửa sổ bảng giá (tiến trình phụ) ----------

/// Đặt cửa sổ bảng giá toàn màn hình trên màn đã chọn:
/// 'auto' = màn phụ đầu tiên (tivi, không phải màn chính),
/// '1'/'2'/'3' = màn số đó. Chỉ có 1 màn thì chiếu luôn màn đó.
///
/// Trình tự như Slide Bảng Giá 1.0.21 (đã đúng trên máy thật):
/// chờ cửa sổ sẵn sàng -> bỏ khung -> hiện -> MoveWindow (Win32)
/// tới đúng rect vật lý của màn đích. KHÔNG dùng screen_retriever
/// (tọa độ sai trên máy cửa hàng) và KHÔNG setFullScreen (ghim cửa
/// sổ vào màn máy tính nó đang đứng — lỗi bản 1.0.2).
Future<Rect?> datCuaSoBangGia(String manChieu) async {
  Rect? khungDich;
  await windowManager.ensureInitialized();
  try {
    await windowManager.waitUntilReadyToShow(
      const WindowOptions(
        title: 'Bảng Giá',
        backgroundColor: Color(0xFFEEF0F8),
      ),
    );
    await windowManager.setTitle('Bảng Giá');
    try {
      await windowManager.setAsFrameless();
    } catch (_) {}
    await windowManager.show();
    var daDoi = false;
    if (Platform.isWindows) {
      final cacMan = await docDanhSachManHinh();
      if (cacMan.isNotEmpty) {
        final man = cacMan[chonManChieu(cacMan, manChieu)];
        // Khít đúng rect màn chiếu như slide quảng cáo đang chạy ok.
        khungDich = man.rect;
        daDoi = await doiCuaSoToiKhung(khungDich);
      }
    }
    if (!daDoi) {
      // Không đọc được màn hình Win32: toàn màn hình tại chỗ còn
      // hơn cửa sổ nhỏ lơ lửng.
      try {
        await windowManager.setFullScreen(true);
      } catch (_) {}
    }
    await windowManager.focus();
  } catch (_) {
    try {
      await windowManager.show();
      await windowManager.focus();
    } catch (_) {}
  }
  return khungDich;
}

/// Màn bảng giá toàn màn hình kiểu slide quảng cáo: 1 ảnh bảng
/// giá duy nhất, AnimatedSwitcher mờ dần 1 giây sang chính bảng
/// đó mỗi 10 giây (như slide ảnh đổi hình), đọc lại dữ liệu mỗi
/// giây nên sửa tỉ giá là bảng đổi theo, Esc đóng cửa sổ.
class ManBangGia extends StatefulWidget {
  final String duongDanDuLieu;
  final String manChieu;
  final Rect? khungDichDaDat;
  const ManBangGia({
    super.key,
    required this.duongDanDuLieu,
    this.manChieu = 'auto',
    this.khungDichDaDat,
  });

  @override
  State<ManBangGia> createState() => _ManBangGiaState();
}

class _ManBangGiaState extends State<ManBangGia> {
  DuLieu _duLieu = DuLieu.macDinh();
  String _noiDungCu = '';
  int _lanDoiKhung = 0;
  int _giayDaTroi = 0;
  Timer? _henGio;

  /// Số giây mỗi khung hình như slide ảnh (mặc định 10 giây).
  static const int giayMoiKhung = 10;

  @override
  void initState() {
    super.initState();
    _docLai();
    ghiLogBangGia(
      widget.duongDanDuLieu,
      'Chieu bang gia kieu slide quang cao: dich='
      '${moTaKhung(widget.khungDichDaDat)} manChieu=${widget.manChieu}',
    );
    _henGio = Timer.periodic(const Duration(seconds: 1), (_) {
      _docLai();
      _giayDaTroi++;
      if (_giayDaTroi >= giayMoiKhung) {
        _giayDaTroi = 0;
        if (mounted) setState(() => _lanDoiKhung++);
      }
    });
  }

  @override
  void dispose() {
    _henGio?.cancel();
    super.dispose();
  }

  Future<void> _docLai() async {
    try {
      final noiDung = await File(widget.duongDanDuLieu).readAsString();
      if (noiDung == _noiDungCu) return;
      _noiDungCu = noiDung;
      final duLieu = DuLieu.fromJson(
        jsonDecode(noiDung) as Map<String, dynamic>,
      );
      if (mounted) setState(() => _duLieu = duLieu);
    } catch (_) {
      // File đang ghi dở / chưa có: giữ bảng cũ, giây sau đọc lại.
    }
  }

  @override
  Widget build(BuildContext context) {
    final bangGia = AppSettings.tuDuLieu(_duLieu);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFEEF0F8),
        body: Focus(
          autofocus: true,
          onKeyEvent: (node, event) {
            if (event is KeyDownEvent &&
                event.logicalKey == LogicalKeyboardKey.escape) {
              exit(0);
            }
            return KeyEventResult.ignored;
          },
          child: Container(
            color: const Color(0xFFEEF0F8),
            child: AnimatedSwitcher(
              duration: const Duration(seconds: 1),
              transitionBuilder: (child, animation) =>
                  FadeTransition(opacity: animation, child: child),
              child: RateBoard(
                key: ValueKey(
                  '$_lanDoiKhung-${bangGia.currencies.map((c) => '${c.code}${c.buy}/${c.sell}').join(',')}',
                ),
                settings: bangGia,
                date: DateTime.now(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
