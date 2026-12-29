// Hộp thoại dùng chung: thông báo, hỏi PIN chủ, xác nhận.
// Không có chữ "admin" ở bất cứ chỗ nào người dùng thấy.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'dieu_khien.dart';
import 'ios_theme.dart';

/// Hiện thông báo ngắn ở cuối màn hình.
void hienThongBao(BuildContext context, String chu, {bool loi = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(chu),
      backgroundColor: loi ? iosRed : iosIndigo,
      duration: const Duration(seconds: 4),
    ),
  );
}

/// Hỏi xác nhận Yes/No kiểu iOS. Trả về true nếu bấm đồng ý.
Future<bool> hoiXacNhan(
  BuildContext context, {
  required String tieuDe,
  required String noiDung,
  String nutDongY = 'Đồng ý',
}) async {
  final ketQua = await showDialog<bool>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text(tieuDe),
      content: Text(noiDung),
      actions: [
        CupertinoDialogAction(
          child: const Text('Hủy'),
          onPressed: () => Navigator.pop(ctx, false),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          child: Text(nutDongY),
          onPressed: () => Navigator.pop(ctx, true),
        ),
      ],
    ),
  );
  return ketQua ?? false;
}

/// Hỏi PIN chủ để mở phần chỉ chủ xem.
/// - Chưa đặt PIN: cho đặt PIN mới (nhập 2 lần) rồi mở luôn.
/// - Đã có PIN: nhập PIN, đúng thì mở.
/// Trả về true nếu đã xác thực xong.
Future<bool> hoiPinChu(BuildContext context, DieuKhien dieuKhien) async {
  if (!dieuKhien.daDatPinChu) {
    // Chưa đặt PIN lần nào: đặt PIN mới rồi vào luôn.
    final pinMoi = TextEditingController();
    final pinLai = TextEditingController();
    var loi = '';
    final ok = await showIosSheet<bool>(
      context: context,
      title: 'Đặt PIN chủ lần đầu',
      builder: (ctx, setState) {
        // Gửi đi (dùng chung cho nút chính và phím Enter ở ô thứ 2).
        Future<void> gui() async {
          if (pinMoi.text != pinLai.text) {
            setState(() => loi = 'Hai lần nhập PIN không giống nhau.');
            return;
          }
          final loiDat = await dieuKhien.datPinChu(pinMoi.text.trim());
          if (loiDat != null) {
            setState(() => loi = loiDat);
            return;
          }
          dieuKhien.laChu = true;
          if (ctx.mounted) Navigator.pop(ctx, true);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'PIN chủ dùng để mở phần Tỷ giá & Báo cáo và sửa tỷ giá. '
              'Nhân viên không thấy phần này. Nhớ kỹ PIN — chỉ có 4 đến 6 chữ số.',
              style: TextStyle(fontSize: 14, color: iosSecondary),
            ),
            const SizedBox(height: 14),
            SheetField(
              label: 'PIN mới (4–6 số)',
              controller: pinMoi,
              hint: 'Ví dụ 1234',
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              autofocus: true,
              // Enter ở ô đầu thì nhảy xuống ô nhập lại, khỏi dùng chuột.
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => FocusScope.of(ctx).nextFocus(),
            ),
            const SizedBox(height: 10),
            SheetField(
              label: 'Nhập lại PIN mới',
              controller: pinLai,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              // Enter ở ô này là gửi luôn, giống bấm nút chính.
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => gui(),
            ),
            if (loi.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(loi, style: const TextStyle(color: iosRed, fontSize: 14)),
            ],
            const SizedBox(height: 16),
            SheetActions(
              primaryLabel: 'Đặt PIN và mở',
              onPrimary: gui,
              onCancel: () => Navigator.pop(ctx, false),
            ),
          ],
        );
      },
    );
    return ok ?? false;
  }

  final pin = TextEditingController();
  var loi = '';
  final ok = await showIosSheet<bool>(
    context: context,
    title: 'Nhập PIN chủ',
    builder: (ctx, setState) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Chỉ chủ mới mở được phần này.',
          style: TextStyle(fontSize: 14, color: iosSecondary),
        ),
        const SizedBox(height: 14),
        SheetField(
          label: 'PIN chủ',
          controller: pin,
          hint: '4–6 chữ số',
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          autofocus: true,
          // Enter là mở luôn, khỏi bấm nút Mở bằng chuột.
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (dieuKhien.dangNhapChu(pin.text.trim())) {
              Navigator.pop(ctx, true);
            } else {
              setState(() => loi = 'PIN chưa đúng, thử lại.');
            }
          },
        ),
        if (loi.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(loi, style: const TextStyle(color: iosRed, fontSize: 14)),
        ],
        const SizedBox(height: 16),
        SheetActions(
          primaryLabel: 'Mở',
          onPrimary: () {
            if (dieuKhien.dangNhapChu(pin.text.trim())) {
              Navigator.pop(ctx, true);
            } else {
              setState(() => loi = 'PIN chưa đúng, thử lại.');
            }
          },
          onCancel: () => Navigator.pop(ctx, false),
        ),
      ],
    ),
  );
  return ok ?? false;
}
