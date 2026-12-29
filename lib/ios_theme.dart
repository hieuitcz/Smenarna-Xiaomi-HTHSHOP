// Hệ thiết kế iOS — giống AppTheme.swift của app ChamCongHieuIT:
// indigo #4554D9, blue #1F7AF5, teal #0DC4A8, gradient thương hiệu
// indigo → blue → teal theo đường chéo, nền trang xám nhạt #F2F2F7,
// thẻ trắng bo 20 + bóng đen 5% + viền đen 7%.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'dinh_dang.dart';

const iosIndigo = Color(0xFF4554D9);
const iosBlue = Color(0xFF1F7AF5);
const iosTeal = Color(0xFF0DC4A8);
const iosTealDark = Color(0xFF0A9C86);
const iosPageBg = Color(0xFFF2F2F7);
const iosLabel = Color(0xFF1C1C1E);
const iosSecondary = Color(0xFF6E6E73);
const iosBorder = Color(0x12000000); // đen 7%
const iosRed = Color(0xFFFF3B30);
const iosOrange = Color(0xFFFF9500);
const iosPink = Color(0xFFFF2D55);

const iosBrandGradient = LinearGradient(
  colors: [iosIndigo, iosBlue, iosTeal],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const iosSoftBrandGradient = LinearGradient(
  colors: [Color(0x244554D9), Color(0x140DC4A8)], // indigo 14% → teal 8%
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

/// Ảnh cờ nhỏ đặt trước mã tiền trên bảng tỷ giá (vd cờ Mỹ + USD).
/// Trả về ô trống nếu mã tiền không có cờ.
Widget coTien(String ma, {double cao = 18}) {
  final duongDan = anhCo[ma];
  if (duongDan == null) return const SizedBox.shrink();
  return ClipRRect(
    borderRadius: BorderRadius.circular(3),
    child: Image.asset(
      duongDan,
      height: cao,
      width: cao * 4 / 3,
      fit: BoxFit.cover,
    ),
  );
}

// Màu trạng thái ca — giống WorkStatus.tintColor bên iOS.
Color statusTint(String status) {
  switch (status) {
    case 'work':
      return iosTeal;
    case 'paidLeave':
      return iosBlue;
    case 'unpaidLeave':
      return iosOrange;
    case 'holiday':
      return iosPink;
    default:
      return iosTeal;
  }
}

/// Thẻ trắng kiểu iOS (appCard): bo góc 20, bóng đen 5% (blur 12, y 5),
/// viền 1px đen 7%.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: iosBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Tiêu đề mục (AppSectionHeader): icon + chữ semibold màu xám phụ.
class AppSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  const AppSectionHeader({super.key, required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: iosSecondary),
        const SizedBox(width: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: iosSecondary,
          ),
        ),
      ],
    );
  }
}

/// Ô icon vuông bo góc (IconTile): nền màu tint 12%, icon màu tint.
class IconTile extends StatelessWidget {
  final IconData icon;
  final Color tint;
  const IconTile({super.key, required this.icon, required this.tint});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, size: 16, color: tint),
    );
  }
}

/// 1 chỉ số trong thẻ tổng quan gradient (MetricItem): icon + số đậm + nhãn.
class MetricData {
  final IconData icon;
  final String value;
  final String title;
  const MetricData({
    required this.icon,
    required this.value,
    required this.title,
  });
}

class GradientSummaryCard extends StatelessWidget {
  final List<MetricData> metrics;
  const GradientSummaryCard({super.key, required this.metrics});

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < metrics.length; i++) {
      if (i > 0) {
        children.add(const SizedBox(width: 12));
        children.add(
          Container(
            width: 1,
            height: 52,
            color: Colors.white.withValues(alpha: 0.24),
          ),
        );
        children.add(const SizedBox(width: 12));
      }
      final m = metrics[i];
      children.add(
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                m.icon,
                size: 15,
                color: Colors.white.withValues(alpha: 0.82),
              ),
              const SizedBox(height: 8),
              Text(
                m.value,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                m.title,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: iosBrandGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: iosIndigo.withValues(alpha: 0.2),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: children,
      ),
    );
  }
}

/// Nút chính (PrimaryActionButtonStyle): nền gradient thương hiệu,
/// chữ trắng, bo góc 14, cao ~48. `destructive` thì nền đỏ (vd Xóa).
class PrimaryButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final IconData? icon;
  final String label;
  final bool destructive;
  const PrimaryButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.45 : 1,
      child: Container(
        decoration: BoxDecoration(
          gradient: destructive ? null : iosBrandGradient,
          color: destructive ? iosRed : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: CupertinoButton(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
          onPressed: onPressed,
          // Chu + icon tu co nho lai khi nut hep (vd 2 nut song
          // song tren iPhone): khong bao gio tran chu ra ngoai nut.
          // Vua thi hien nhu cu, khong doi gi.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: Colors.white, size: 18),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Nút phụ (TintedActionButtonStyle): nền màu tint 11%, chữ màu tint.
class TintedButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final IconData? icon;
  final String label;
  final Color tint;
  const TintedButton({
    super.key,
    required this.label,
    required this.tint,
    this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.45 : 1,
      child: Container(
        decoration: BoxDecoration(
          color: tint.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(13),
        ),
        child: CupertinoButton(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
          onPressed: onPressed,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, color: tint, size: 17),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: tint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chuyển tháng (MonthSwitcher): thẻ trắng, 2 nút tròn chevron nền
/// indigo 10%, giữa là "BẢNG CÔNG" nhỏ in hoa + tên tháng đậm.
class MonthSwitcher extends StatelessWidget {
  final String monthLabel;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  const MonthSwitcher({
    super.key,
    required this.monthLabel,
    required this.onPrev,
    required this.onNext,
  });

  Widget _chevron(IconData icon, VoidCallback onPressed) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      onPressed: onPressed,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: iosIndigo.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 16, color: iosIndigo),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          _chevron(Icons.chevron_left, onPrev),
          Expanded(
            child: Column(
              children: [
                const Text(
                  'BẢNG CÔNG',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                    color: iosSecondary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  monthLabel,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: iosLabel,
                  ),
                ),
              ],
            ),
          ),
          _chevron(Icons.chevron_right, onNext),
        ],
      ),
    );
  }
}

/// Mở 1 sheet kiểu iOS (như màn Sửa ngày): bo tròn 28, tay kéo, tiêu đề
/// giữa 20px đậm, nội dung cuộn được, rộng tối đa 480. `builder` nhận
/// (ctx, setState) để cập nhật lỗi/chọn lựa trong sheet. Trả về giá trị
/// Navigator.pop truyền (null nếu đóng bằng nút back).
Future<T?> showIosSheet<T>({
  required BuildContext context,
  required String title,
  required Widget Function(BuildContext ctx, StateSetter setState) builder,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                  const SizedBox(height: 14),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: iosLabel,
                    ),
                  ),
                  const SizedBox(height: 18),
                  builder(ctx, setState),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Nhãn nhóm trong sheet (vd "Liên hệ"): 13px đậm xám.
class SheetLabel extends StatelessWidget {
  final String text;
  const SheetLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: iosSecondary,
      ),
    );
  }
}

/// Ô nhập có nhãn trong sheet iOS: nhãn 13px đậm xám trên, ô nền xám
/// nhạt bo 12. Dùng cho mọi form trong sheet để đồng bộ.
class SheetField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final bool obscureText;
  final int? maxLength;
  final bool autofocus;
  final void Function(String)? onSubmitted;
  final void Function(String)? onChanged;
  final TextInputAction? textInputAction;
  const SheetField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType,
    this.obscureText = false,
    this.maxLength,
    this.autofocus = false,
    this.onSubmitted,
    this.onChanged,
    this.textInputAction,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SheetLabel(label),
        const SizedBox(height: 6),
        CupertinoTextField(
          style: const TextStyle(color: iosLabel),
          controller: controller,
          placeholder: hint,
          keyboardType: keyboardType,
          obscureText: obscureText,
          maxLength: maxLength,
          autofocus: autofocus,
          textInputAction: textInputAction,
          onSubmitted: onSubmitted,
          onChanged: onChanged,
          decoration: BoxDecoration(
            color: iosPageBg,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
      ],
    );
  }
}

/// Hàng nút cuối sheet: Hủy (xám) + nút chính (gradient, giãn hết).
/// `destructive` thì nút chính màu đỏ (vd Xóa, Khôi phục). Không có
/// `onCancel` thì chỉ hiện nút chính full chiều rộng.
class SheetActions extends StatelessWidget {
  final String primaryLabel;
  final VoidCallback onPrimary;
  final VoidCallback? onCancel;
  final bool destructive;
  const SheetActions({
    super.key,
    required this.primaryLabel,
    required this.onPrimary,
    this.onCancel,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final primary = PrimaryButton(
      label: primaryLabel,
      onPressed: onPrimary,
      destructive: destructive,
    );
    if (onCancel == null) return primary;
    return Row(
      children: [
        TextButton(
          onPressed: onCancel,
          child: const Text(
            'Hủy',
            style: TextStyle(color: iosSecondary, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: primary),
      ],
    );
  }
}

/// Giá trị lớn hiển thị trong sheet (vd mã PIN vừa tạo): ô nền xám nhạt
/// bo 12, chữ 22px đậm căn giữa.
class SheetBigValue extends StatelessWidget {
  final String value;
  const SheetBigValue(this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: iosPageBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        value,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: iosLabel,
        ),
      ),
    );
  }
}

/// 1 dòng chọn trong sheet (vd chọn cửa hàng, chọn hành động gán/chuyển):
/// icon vuông tint + tiêu đề + phụ đề + chevron, bấm để chọn.
class SheetOption extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  const SheetOption({
    super.key,
    required this.icon,
    required this.tint,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            IconTile(icon: icon, tint: tint),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: iosLabel,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(fontSize: 13, color: iosSecondary),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 18, color: iosSecondary),
          ],
        ),
      ),
    );
  }
}
