// In tự động, dùng chung cho cả 3 chỗ in trong app (lưu phiếu,
// in lại phiếu, xuất PDF báo cáo).
// Quy tắc: KHÔNG BAO GIỜ mở hộp thoại chọn máy in của hệ thống
// (Printing.layoutPdf) mỗi lần in nữa.
// - Đã có máy in mặc định (còn trong danh sách): in thẳng bằng
//   directPrintPdf.
// - Chưa có: hiện sheet chọn máy in trong app (giống sheet chọn máy
//   in ở Cài đặt), lưu lựa chọn làm mặc định rồi in thẳng.
// - User hủy chọn hoặc máy không có máy in nào: báo rõ và KHÔNG in.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import 'dieu_khien.dart';
import 'ho_tro_ui.dart';
import 'in_escpos.dart';
import 'in_phieu.dart';
import 'mo_hinh.dart';
import 'ios_theme.dart';

/// Hiện sheet chọn máy in trong app (tái dùng đúng giao diện sheet
/// như _chonMayIn ở Cài đặt). Trả về máy in đã chọn, null nếu user
/// hủy hoặc máy không có máy in nào (đã tự báo lý do).
Future<Printer?> _hoiChonMayIn(BuildContext context) async {
  List<Printer> danhSach = [];
  try {
    danhSach = await Printing.listPrinters();
  } catch (e) {
    if (!context.mounted) return null;
    hienThongBao(context, 'Không lấy được danh sách máy in: $e', loi: true);
    return null;
  }
  if (!context.mounted) return null;
  if (danhSach.isEmpty) {
    hienThongBao(
      context,
      'Máy tính chưa có máy in nào — nhờ chủ chọn máy in.',
      loi: true,
    );
    return null;
  }
  final chon = await showIosSheet<Printer>(
    context: context,
    title: 'Chọn máy in',
    builder: (ctx, setState) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Chọn 1 lần, app sẽ lưu làm máy in mặc định và các lần sau '
          'in thẳng, không hỏi lại.',
          style: TextStyle(fontSize: 14, color: iosSecondary),
        ),
        const SizedBox(height: 10),
        for (final mayIn in danhSach)
          SheetOption(
            icon: Icons.print_outlined,
            tint: iosIndigo,
            title: mayIn.name,
            subtitle: mayIn.url,
            onTap: () => Navigator.pop(ctx, mayIn),
          ),
      ],
    ),
  );
  if (chon == null) {
    if (context.mounted) {
      hienThongBao(context, 'Chưa chọn máy in — nhờ chủ chọn máy in.');
    }
  }
  return chon;
}

/// In 1 file PDF mà không mở hộp thoại hệ thống.
/// Trả về true nếu đã gửi in. False thì lý do đã được báo bằng
/// thông báo trong app (chưa chọn máy in / in lỗi...), nơi gọi
/// không cần báo thêm để khỏi đè thông báo đó.
Future<bool> inPdfTuDong({
  required BuildContext context,
  required DieuKhien dieuKhien,
  required Future<Uint8List> Function(PdfPageFormat format) taoPdf,
  required String tenTaiLieu,
}) async {
  // Máy in mặc định đã lưu nhưng không còn trong danh sách thì coi
  // như chưa có — hỏi chọn lại, không tự ý in ra máy khác.
  var mayIn = await timMayInMacDinh(dieuKhien.duLieu.mayInUrl);
  if (mayIn == null) {
    if (!context.mounted) return false;
    final chon = await _hoiChonMayIn(context);
    // chon == null: _hoiChonMayIn đã tự báo lý do (hủy chọn / không
    // có máy in), ở đây chỉ dừng lại, không in, không mở hộp thoại
    // hệ thống.
    if (chon == null) {
      return false;
    }
    await dieuKhien.luuMayInMacDinh(chon.url, chon.name);
    mayIn = chon;
  }
  try {
    final ok = await Printing.directPrintPdf(
      printer: mayIn,
      onLayout: taoPdf,
      name: tenTaiLieu,
    );
    // (inPhieuTuDong ở dưới ưu tiên ESC/POS, lỗi mới về đường này)
    if (!ok && context.mounted) {
      hienThongBao(context, 'In không thành công, thử lại.', loi: true);
    }
    return ok;
  } catch (e) {
    if (context.mounted) {
      hienThongBao(context, 'In lỗi: $e', loi: true);
    }
    return false;
  }
}

/// In phiếu giao dịch: ưu tiên ESC/POS trực tiếp cho nét (như
/// app POS), máy in không nhận / gửi lỗi thì tự về in PDF như cũ.
/// Chưa chọn máy in mặc định thì đi đường PDF để app hỏi chọn 1
/// lần rồi lưu lại (lần sau in ESC/POS thẳng).
Future<bool> inPhieuTuDong({
  required BuildContext context,
  required DieuKhien dieuKhien,
  required GiaoDich giaoDich,
}) async {
  try {
    final mayIn = await timMayInMacDinh(dieuKhien.duLieu.mayInUrl);
    if (mayIn != null) {
      final ok = inEscPosTrucTiep(
        tenMayIn: mayIn.name,
        duLieu: escPosTuDongPhieu(dongPhieuEscPos(dieuKhien.duLieu, giaoDich)),
      );
      if (ok) return true;
    }
  } catch (_) {
    // Rơi xuống in PDF bên dưới.
  }
  if (!context.mounted) return false;
  return inPdfTuDong(
    context: context,
    dieuKhien: dieuKhien,
    taoPdf: (format) => vePhieuPdf(dieuKhien.duLieu, giaoDich),
    tenTaiLieu: 'Phieu ${giaoDich.soHieu}',
  );
}
