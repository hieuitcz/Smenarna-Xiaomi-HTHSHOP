// Điểm vào app Đổi tiền by Hiếu Lê.
// Mở app: đọc dữ liệu local trước, cửa sổ tự vừa màn hình ngay từ đầu
// (giống app chấm công), không mở to rồi mới co lại.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'cap_nhat.dart';
import 'chieu_bang_gia.dart';
import 'co_cua_so.dart';
import 'dieu_khien.dart';
import 'dinh_dang.dart';
import 'ho_tro_ui.dart';
import 'ios_theme.dart';
import 'kho_du_lieu.dart';
import 'anh_tien_mau.dart';
import 'man_cai_dat.dart';
import 'mo_hinh.dart';
import 'man_chinh.dart';
import 'man_quy.dart';
import 'man_ty_gia.dart';
import 'phien_ban.dart';

void main(List<String> thamSo) async {
  WidgetsFlutterBinding.ensureInitialized();
  // Tiến trình phụ chiếu bảng giá tivi (nút Chiếu bảng giá mở):
  // chỉ hiện bảng giá toàn màn hình, không mở màn Đổi tiền.
  if (thamSo.contains(thamSoBangGia)) {
    var duongDan = '';
    for (final t in thamSo) {
      if (t.startsWith('--du-lieu=')) duongDan = t.substring(10);
    }
    // Đọc cài đặt màn chiếu từ file dữ liệu (lỗi thì màn phụ tự động).
    var manChieu = 'auto';
    try {
      final kho = KhoDuLieu();
      final duLieu = await kho.docDuLieu();
      manChieu = duLieu.bangGia.manChieu;
      if (duongDan.isEmpty) duongDan = (await kho.tepDuLieu).path;
    } catch (_) {}
    // Chỉ 1 cửa sổ bảng giá duy nhất: tiến trình bảng giá thứ hai
    // (app chính chạy trùng mở thêm) tự thoát ngay, không tranh
    // màn tivi gây hiện-chớp-tắt.
    if (duongDan.isNotEmpty) {
      final khoaBangGia = giuKhoaMotTienTrinh(
        '${File(duongDan).parent.path}/bang-gia.lock',
      );
      if (khoaBangGia == null) {
        ghiLogBangGia(
          duongDan,
          'Tien trinh bang gia thu hai tu thoat (pid=$pid), '
          'da co cua so bang gia dang chieu',
        );
        exit(0);
      }
    }
    // Ghi log lỗi tiến trình phụ cạnh file dữ liệu: hiện 1-2 giây
    // rồi đen (Xiaomi 29.12.2026) mà crash thì còn dấu vết.
    void ghiLog(Object loi, StackTrace? vet) {
      try {
        final thuMuc = duongDan.isEmpty
            ? Directory.systemTemp.path
            : File(duongDan).parent.path;
        File('$thuMuc/bang-gia.log').writeAsStringSync(
          '${DateTime.now()} $loi\n$vet\n',
          mode: FileMode.append,
        );
      } catch (_) {}
    }

    FlutterError.onError = (chiTiet) {
      ghiLog(chiTiet.exception, chiTiet.stack);
      FlutterError.presentError(chiTiet);
    };
    Rect? khungDich;
    try {
      khungDich = await datCuaSoBangGia(manChieu);
    } catch (_) {}
    runZonedGuarded(
      () => runApp(
        ManBangGia(
          duongDanDuLieu: duongDan,
          manChieu: manChieu,
          khungDichDaDat: khungDich,
        ),
      ),
      ghiLog,
    );
    return;
  }
  final kho = KhoDuLieu();
  // Chỉ 1 app chính duy nhất: khởi động cùng Windows + mở tay
  // chạy 2 app thì app thứ hai tự thoát (2 app cùng tự chiếu
  // bảng giá tranh nhau 1 tivi — log Xiaomi 29.12.2026 mở lại
  // sau 21 giây, bộ đếm vẫn lan 0, không dòng thoát ở giữa).
  try {
    final tep = await kho.tepDuLieu;
    final khoaApp = giuKhoaMotTienTrinh('${tep.parent.path}/app.lock');
    if (khoaApp == null) {
      ghiLogBangGia(tep.path, 'App chinh thu hai tu thoat (pid=$pid)');
      exit(0);
    }
  } catch (_) {}
  final dieuKhien = DieuKhien(kho: kho);
  await dieuKhien.tai();
  // Đọc cỡ màn hình trước để cửa sổ mở lên đã vừa màn hình
  // (lỗi thì dùng 800×1024). Cửa sổ chỉ hiện sau khi đặt cỡ xong.
  final coCuaSo = await docCoCuaSoVuaManHinh();
  runApp(UngDung(dieuKhien: dieuKhien));
  await hienCuaSoVuaManHinh(coCuaSo);
  // Cài đặt bật "tự chiếu khi mở app" thì mở luôn bảng giá tivi.
  if (dieuKhien.duLieu.bangGia.tuDongChieu) {
    final tep = await kho.tepDuLieu;
    await dieuKhien.chieu.bat(tep.path, lyDo: 'tu-dong-khi-mo-app');
  }
}

class UngDung extends StatelessWidget {
  final DieuKhien dieuKhien;

  const UngDung({super.key, required this.dieuKhien});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Směnárna HTHSHOP',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: iosIndigo),
        scaffoldBackgroundColor: iosPageBg,
        fontFamily: 'Lexend',
        useMaterial3: true,
      ),
      home: ManHinhChinh(dieuKhien: dieuKhien),
    );
  }
}

/// Khung chính: thanh tiêu đề trên + tab dưới.
/// Nhân viên chỉ thấy 2 tab Đổi tiền / Quỹ & Lịch sử; tab Tỷ giá &
/// Báo cáo và tab Cài đặt chỉ hiện khi đã là chủ (mở bằng Ctrl+H +
/// PIN chủ).
class ManHinhChinh extends StatefulWidget {
  final DieuKhien dieuKhien;

  const ManHinhChinh({super.key, required this.dieuKhien});

  @override
  State<ManHinhChinh> createState() => _ManHinhChinhState();
}

class _ManHinhChinhState extends State<ManHinhChinh>
    with SingleTickerProviderStateMixin {
  int _tab = 0;

  // Chặn bấm Ctrl+H dồn khi hộp PIN đang mở (không xếp chồng hộp thoại).
  bool _dangHoiPin = false;

  // Trạng thái kiểm tra cập nhật (giống app chấm công).
  bool _daKiemTraCapNhat = false;
  bool _dangKiemTraCapNhat = false;
  bool _dangHienBangCapNhat = false;

  @override
  void initState() {
    super.initState();
    // Bắt Ctrl+H ở cấp bàn phím (không qua Focus): cách cũ dùng
    // Shortcuts + Focus(autofocus) bị mất focus sau khi hộp PIN đóng
    // (ô PIN autofocus cướp focus, đóng hộp không trả lại) nên bấm
    // Ctrl+H lần sau không còn tác dụng. Handler này nhận phím dù
    // focus đang ở ô nhập tiền hay ở đâu, bấm lúc nào cũng được.
    HardwareKeyboard.instance.addHandler(_xuLyPhimTatChu);
    // Kiểm tra bản mới ngầm khi mở app: có bản mới thì hiện bảng báo,
    // không có / mất mạng thì im lặng, không làm phiền.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _kiemTraCapNhat(tuDong: true);
    });
  }

  /// Trả true = đã xử lý, phím không chạy tiếp xuống Shortcuts.
  bool _xuLyPhimTatChu(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    if (event.logicalKey != LogicalKeyboardKey.keyH) return false;
    if (!HardwareKeyboard.instance.isControlPressed) return false;
    if (_dangHoiPin) return true;
    _bamPhimTatChu();
    return true;
  }

  // Vòng lan tỏa của nút ⓘ nhấp nháy liên tục (giống app chấm công).
  late final AnimationController _pulseCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_xuLyPhimTatChu);
    _pulseCtrl.dispose();
    super.dispose();
  }

  DieuKhien get _dk => widget.dieuKhien;

  void _lamMoi() {
    // Vừa thoát chủ mà đang ở tab Tỷ giá hoặc Cài đặt (đã ẩn) thì
    // về tab Đổi tiền, không để kẹt ở tab không còn hiện.
    if (!_dk.laChu && _tab >= 2) _tab = 0;
    if (mounted) setState(() {});
  }

  Future<void> _taiLai() async {
    await _dk.tai();
    _lamMoi();
  }

  /// Ctrl+H: phím tắt mở/đóng phần chủ (giống app chấm công Gio-Lam).
  /// - Chưa phải chủ: hỏi PIN chủ (chưa có PIN thì đặt PIN lần đầu) —
  ///   đúng thì vào chủ và mở thẳng tab Cài đặt; sai thì vẫn nhân viên.
  /// - Đã là chủ: thoát thẳng về nhân viên, tab Cài đặt ẩn lại,
  ///   về tab Đổi tiền.
  Future<void> _bamPhimTatChu() async {
    if (_dk.laChu) {
      _dk.thoatChu();
      _tab = 0;
      _lamMoi();
      return;
    }
    if (_dangHoiPin) return;
    _dangHoiPin = true;
    final ok = await hoiPinChu(context, _dk);
    _dangHoiPin = false;
    if (ok && mounted) setState(() => _tab = 3);
  }

  // Kiểm tra bản mới trên GitHub Releases. tuDong=true: kiểm tra ngầm
  // lúc mở app, chỉ hiện bảng khi có bản mới thật, mất mạng thì im
  // lặng. tuDong=false: bấm tay ở nút ⓘ hoặc Cài đặt, báo rõ kết quả.
  Future<void> _kiemTraCapNhat({required bool tuDong}) async {
    if (tuDong) {
      if (_daKiemTraCapNhat) return;
      _daKiemTraCapNhat = true;
    } else {
      if (_dangKiemTraCapNhat) return;
      setState(() => _dangKiemTraCapNhat = true);
    }
    UpdateInfo? info;
    var loi = false;
    Object? loiChiTiet;
    try {
      info = await checkForUpdate(
        currentBuild: soBanHienTai,
        prefix: kWindowsPrefix,
      );
    } catch (e) {
      loi = true;
      loiChiTiet = e;
    }
    if (!mounted) return;
    if (!tuDong) setState(() => _dangKiemTraCapNhat = false);
    if (loi) {
      // Bấm tay thì hiện luôn lỗi thật để biết nguyên nhân
      // (vd không tìm được máy chủ, hết giờ chờ, GitHub trả 403).
      // Kèm theo số chứng chỉ hệ thống đã nạp để biết app có đọc
      // được kho ROOT của máy đó không (0 = chưa nạp được).
      if (!tuDong) {
        final certInfo = Platform.isWindows
            ? ' (đã nạp $loadedWindowsRootCertCount chứng chỉ hệ thống)'
            : '';
        hienThongBao(
          context,
          'Không kiểm tra được, thử lại sau. ($loiChiTiet)$certInfo',
          loi: true,
        );
      }
      return;
    }
    if (info == null) {
      if (!tuDong) hienThongBao(context, 'Đã là bản mới nhất.');
      return;
    }
    if (_dangHienBangCapNhat) return;
    _dangHienBangCapNhat = true;
    await _hienBangCapNhat(info);
    _dangHienBangCapNhat = false;
  }

  // Bảng báo có bản mới (kiểu sheet iOS như hộp PIN): tải bộ cài rồi
  // chạy silent, app tự mở lại sau khi cài xong.
  Future<void> _hienBangCapNhat(UpdateInfo info) async {
    if (!mounted) return;
    var dangTai = false;
    var tienDo = 0.0;
    var loi = '';
    await showIosSheet<void>(
      context: context,
      title: 'Có bản mới',
      builder: (ctx, setState) {
        final children = <Widget>[
          Text(
            'Bản ${displayVersion(info.number)} đã có sẵn, bản hiện tại là $phienBanApp.',
            style: const TextStyle(fontSize: 15, color: iosLabel),
          ),
          const SizedBox(height: 6),
          const Text(
            'Bấm Cập nhật ngay để tải bộ cài và cài đặt, app sẽ tự mở lại sau khi cài xong.',
            style: TextStyle(fontSize: 14, color: iosSecondary),
          ),
          const SizedBox(height: 16),
        ];
        if (dangTai) {
          children.addAll([
            LinearProgressIndicator(value: tienDo),
            const SizedBox(height: 8),
            Text(
              'Đang tải... ${(tienDo * 100).round()}%',
              style: const TextStyle(fontSize: 14, color: iosSecondary),
            ),
            const SizedBox(height: 16),
          ]);
        }
        if (loi.isNotEmpty) {
          children.addAll([
            Text(loi, style: const TextStyle(fontSize: 14, color: iosRed)),
            const SizedBox(height: 16),
          ]);
        }
        children.add(
          Row(
            children: [
              TextButton(
                onPressed: dangTai ? null : () => Navigator.of(ctx).pop(),
                child: const Text(
                  'Để sau',
                  style: TextStyle(
                    color: iosSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PrimaryButton(
                  label: 'Cập nhật ngay',
                  icon: Icons.system_update,
                  onPressed: dangTai
                      ? null
                      : () async {
                          setState(() {
                            dangTai = true;
                            tienDo = 0;
                            loi = '';
                          });
                          File? daTai;
                          try {
                            final dir = await getTemporaryDirectory();
                            daTai = await downloadUpdateFile(
                              info.downloadUrl,
                              dir,
                              fileName: updateDownloadFileName(info),
                              onProgress: (nhan, tong) {
                                if (ctx.mounted && tong > 0) {
                                  setState(() => tienDo = nhan / tong);
                                }
                              },
                            );
                          } catch (e) {
                            if (ctx.mounted) {
                              setState(() {
                                dangTai = false;
                                loi =
                                    'Tải không được ($e), kiểm tra mạng rồi thử lại.';
                              });
                            }
                            return;
                          }
                          if (!ctx.mounted) return;
                          if (!await isValidWindowsExe(daTai)) {
                            if (ctx.mounted) {
                              setState(() {
                                dangTai = false;
                                loi = 'File tải về bị lỗi, thử lại sau.';
                              });
                            }
                            return;
                          }
                          setState(() => tienDo = 1);
                          try {
                            await launchInstallerAndExit(daTai.path);
                          } catch (_) {
                            if (ctx.mounted) {
                              setState(() {
                                dangTai = false;
                                loi =
                                    'Không chạy được bộ cài tự động. File đã tải về ở:\n${daTai!.path}\nMở thư mục đó rồi chạy file .exe bằng tay.';
                              });
                            }
                            try {
                              await Process.start('explorer', [
                                '/select,${daTai.path}',
                              ]);
                            } catch (_) {}
                          }
                        },
                ),
              ),
            ],
          ),
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        );
      },
    );
  }

  // Nút ⓘ hỗ trợ: icon indigo đặc trong vòng tròn tint + vòng lan tỏa
  // nhấp nháy liên tục cho dễ nhận biết (giống app chấm công).
  Widget _nutThongTin() {
    return AnimatedBuilder(
      animation: _pulseCtrl,
      builder: (context, child) {
        final t = _pulseCtrl.value; // 0..1, lên xuống liên tục
        return GestureDetector(
          onTap: _showAboutDialog,
          child: SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.scale(
                  scale: 1.0 + t * 0.6,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: iosIndigo.withValues(alpha: 0.25 * (1 - t)),
                    ),
                  ),
                ),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: iosIndigo.withValues(alpha: 0.12),
                  ),
                  child: const Icon(Icons.info, color: iosIndigo, size: 22),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- Giới thiệu: ai cũng xem được (nút ⓘ ở góc trên bên phải) ---
  // Phần Giới thiệu giống app chấm công: tên người phát triển + 3 hàng
  // liên hệ bấm được (Facebook / Điện thoại / Email) + hàng Phiên bản
  // + hướng dẫn nhanh. Không nhắc tới Ctrl+H, mã PIN chủ hay Cài đặt
  // — nhân viên cũng xem được popup này.
  Future<void> _openLink(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Widget _hangLienHe({
    required IconData icon,
    required Color tint,
    required String label,
    required String value,
    required String url,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openLink(url),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            IconTile(icon: icon, tint: tint),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontSize: 15, color: iosLabel),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(color: iosSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 14, color: iosSecondary),
          ],
        ),
      ),
    );
  }

  List<Widget> _cacHangLienHe() {
    final hang = [
      _hangLienHe(
        icon: Icons.public,
        tint: iosBlue,
        label: 'Facebook',
        value: 'facebook.com/lehieuit',
        url: 'https://www.facebook.com/lehieuit',
      ),
      _hangLienHe(
        icon: Icons.phone,
        tint: iosTeal,
        label: 'Điện thoại',
        value: '+420 773 155 611',
        url: 'tel:+420773155611',
      ),
      _hangLienHe(
        icon: Icons.email,
        tint: iosIndigo,
        label: 'Email',
        value: 'lehieuit91@gmail.com',
        url: 'mailto:lehieuit91@gmail.com',
      ),
    ];
    final ra = <Widget>[];
    for (var i = 0; i < hang.length; i++) {
      ra.add(hang[i]);
      if (i < hang.length - 1) {
        ra.add(const Divider(height: 1, color: iosBorder));
      }
    }
    return ra;
  }

  // Popup Giới thiệu kiểu iOS: Dialog bo 28, maxWidth 560,
  // có thanh kéo như sheet iOS (giống app chấm công).
  Future<void> _showAboutDialog() async {
    await showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Thanh kéo như sheet iOS.
                  Center(
                    child: Container(
                      width: 36,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  // Logo + tên + phiên bản trên 1 hàng.
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          gradient: iosBrandGradient,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: iosIndigo.withValues(alpha: 0.25),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.currency_exchange,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Směnárna ${_dk.duLieu.thongTinPhieu.congTy}',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: iosLabel,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Phiên bản $phienBanApp',
                              style: const TextStyle(
                                fontSize: 13,
                                color: iosSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  // Thẻ tác giả + liên hệ nền xám, các hàng ngăn bằng kẻ mờ.
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: iosPageBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        const Text(
                          'Hiếu Lê',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: iosLabel,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Người phát triển ứng dụng',
                          style: TextStyle(color: iosSecondary, fontSize: 13),
                        ),
                        const SizedBox(height: 6),
                        ..._cacHangLienHe(),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // 2 nút song song (giống app chấm công): ai cũng bấm
                  // Cập nhật được ngay cả khi app không tự báo có bản mới.
                  Row(
                    children: [
                      Expanded(
                        child: PrimaryButton(
                          label: 'Hướng dẫn',
                          icon: Icons.menu_book,
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showGuideDialog();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PrimaryButton(
                          label: 'Cập nhật',
                          icon: Icons.system_update,
                          onPressed: () {
                            Navigator.pop(ctx);
                            _kiemTraCapNhat(tuDong: false);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text(
                      'Đóng',
                      style: TextStyle(
                        color: iosSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Popup Hướng dẫn kiểu iOS (giống app chấm công): tiêu đề căn giữa,
  // các mục ngắn gọn cho nhân viên đọc nhanh, nút Đã hiểu gradient
  // toàn chiều rộng.
  Future<void> _showGuideDialog() async {
    await showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Hướng dẫn sử dụng',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: iosLabel,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '• Bấm MUA khi khách đưa ngoại tệ, nhận Kč; bấm BÁN khi khách đưa Kč, nhận ngoại tệ.',
                    style: TextStyle(fontSize: 14, color: iosSecondary),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Xem lại giao dịch trong ngày và in lại phiếu ở tab Quỹ & Lịch sử.',
                    style: TextStyle(fontSize: 14, color: iosSecondary),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Quỹ tiền mặt từng loại xem ở tab Quỹ & Lịch sử.',
                    style: TextStyle(fontSize: 14, color: iosSecondary),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Tiền cũ — khách đưa tiền cũ thì làm sao?',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: iosLabel,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '• Tiền cũ là tiền mẫu cũ (series cũ, đời cũ — vẫn còn dùng được nhưng ngân hàng không in nữa). Quầy vẫn nhận mua, nhưng giá thấp hơn 2 Kč.',
                    style: TextStyle(fontSize: 14, color: iosSecondary),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Lúc MUA, bật nút gạt "Tiền cũ" ở đúng dòng tiền đó trước khi bấm Lưu. Phiếu in sẽ ghi "(tiền cũ)".',
                    style: TextStyle(fontSize: 14, color: iosSecondary),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Chỉ lúc mua vào mới có tiền cũ. Lúc bán ra, quầy luôn đưa tiền mới cho khách.',
                    style: TextStyle(fontSize: 14, color: iosSecondary),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Tiền đã cũ, nhàu, rách nhẹ, mờ, mất góc hoặc không nhìn rõ số thì KHÔNG nhận, bảo khách đổi tờ khác.',
                    style: TextStyle(fontSize: 14, color: iosSecondary),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Bấm vào mệnh giá để xem ảnh so sánh tiền cũ với tiền mới:',
                    style: TextStyle(fontSize: 14, color: iosSecondary),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final mg in cacMenhGiaAnh) nutMenhGia(ctx, mg),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Tiền giả hay tiền thật?',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: iosLabel,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '• Sờ giấy: tiền thật giấy ráp tay, không trơn bóng như giấy thường.',
                    style: TextStyle(fontSize: 14, color: iosSecondary),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Soi lên đèn: thấy hình mờ và sợi chỉ bảo mật chạy dọc tờ tiền.',
                    style: TextStyle(fontSize: 14, color: iosSecondary),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Nghiêng tờ tiền: mực đổi màu, hình óng ánh thay đổi theo góc nhìn.',
                    style: TextStyle(fontSize: 14, color: iosSecondary),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Thấy nghi ngờ thì đừng nhận, gọi chủ ra kiểm tra.',
                    style: TextStyle(fontSize: 14, color: iosSecondary),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Máy soi tiền',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: iosLabel,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '• Cửa hàng có máy soi tiền (đèn UV) để kiểm tra nhanh.',
                    style: TextStyle(fontSize: 14, color: iosSecondary),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Bật máy, đặt tờ tiền vào khay, xem hình mờ và sợi phát quang có hiện rõ không.',
                    style: TextStyle(fontSize: 14, color: iosSecondary),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Kiểm tra xong thì TẮT máy đi, đừng để máy chạy suốt.',
                    style: TextStyle(fontSize: 14, color: iosSecondary),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: 'Đã hiểu',
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final duLieu = _dk.duLieu;
    final homNay = DateTime.now();
    // Nhân viên full quyền (anh chốt 29/12/2026): hiện đủ 4 tab,
    // không khóa PIN.
    final cacMan = <Widget>[
      ManChinh(dieuKhien: _dk, lamMoi: _lamMoi),
      ManQuy(dieuKhien: _dk, lamMoi: _lamMoi),
      ManTyGia(dieuKhien: _dk, lamMoi: _lamMoi),
      ManCaiDat(
        dieuKhien: _dk,
        lamMoi: _lamMoi,
        taiLai: _taiLai,
        kiemTraCapNhat: () => _kiemTraCapNhat(tuDong: false),
      ),
    ];
    // Chặn chỉ số tab kẹt ở tab đã ẩn (phòng khi vừa thoát chủ).
    final tabHien = _tab < cacMan.length ? _tab : 0;
    // Ctrl+H bắt ở cấp bàn phím trong initState (không dùng Shortcuts
    // + Focus nữa — Focus bị mất sau khi hộp PIN đóng).
    return _khungChinh(duLieu, homNay, cacMan, tabHien);
  }

  Widget _khungChinh(
    DuLieu duLieu,
    DateTime homNay,
    List<Widget> cacMan,
    int tabHien,
  ) {
    return Scaffold(
      backgroundColor: iosPageBg,
      body: Column(
        children: [
          // Thanh tiêu đề: tên app + cửa hàng + ngày giờ + vai trò.
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            decoration: const BoxDecoration(
              color: iosPageBg,
              border: Border(bottom: BorderSide(color: iosBorder)),
            ),
            child: Row(
              children: [
                Expanded(
                  // Tiêu đề đầu app: chỉ tên quầy "Směnárna — Tên cửa
                  // hàng", không hiện "Đổi tiền by Hiếu Lê" nữa.
                  child: Text(
                    duLieu.thongTinPhieu.congTy.trim().isEmpty
                        ? 'Směnárna'
                        : 'Směnárna ${duLieu.thongTinPhieu.congTy.trim()}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: iosLabel,
                      fontFamily: 'Lexend',
                    ),
                  ),
                ),
                Text(
                  '${dinhDangNgaySec(homNay)} • ${dinhDangGio(homNay)} • '
                  'Nhân viên: ${duLieu.nhanVien.isEmpty ? 'chưa đặt tên' : duLieu.nhanVien}',
                  style: const TextStyle(fontSize: 12, color: iosSecondary),
                ),
                const SizedBox(width: 10),
                // Nút chiếu bảng giá lên tivi (ai cũng bấm được).
                TintedButton(
                  label: _dk.chieu.dangChieu
                      ? 'Tắt bảng giá'
                      : 'Chiếu bảng giá',
                  icon: Icons.tv_outlined,
                  tint: iosIndigo,
                  onPressed: () async {
                    final loi = await _dk.batTatChieuBangGia();
                    if (!mounted) return;
                    if (loi != null) hienThongBao(context, loi, loi: true);
                    setState(() {});
                  },
                ),
                const SizedBox(width: 6),
                // Nút ⓘ tròn ở góc trên bên phải (giống app chấm công):
                // ai cũng bấm được, mở popup Giới thiệu.
                _nutThongTin(),
              ],
            ),
          ),
          Expanded(
            child: IndexedStack(index: tabHien, children: cacMan),
          ),
          // Thanh tab dưới kiểu iOS (như mockup).
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: iosBorder)),
            ),
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                _nutTab(
                  0,
                  Icons.currency_exchange_outlined,
                  'Đổi tiền',
                  'MUA / BÁN',
                ),
                _nutTab(
                  1,
                  Icons.account_balance_wallet_outlined,
                  'Quỹ & Lịch sử',
                  'Tiền mặt • Giao dịch',
                ),
                _nutTab(
                  2,
                  Icons.bar_chart_outlined,
                  'Tỷ giá & Báo cáo',
                  'Tỉ giá • Chốt ca',
                ),
                _nutTab(
                  3,
                  Icons.settings_outlined,
                  'Cài đặt',
                  'Cửa hàng • Bảng giá',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _nutTab(int chiSo, IconData icon, String nhan, String phu) {
    final dangChon = _tab == chiSo;
    final mau = dangChon ? iosIndigo : iosSecondary;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tab = chiSo),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: mau),
            const SizedBox(height: 2),
            Text(
              nhan,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: mau,
              ),
            ),
            Text(
              phu,
              style: const TextStyle(fontSize: 10, color: iosSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
