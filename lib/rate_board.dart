// Bảng tỉ giá vẽ trực tiếp trong app (không còn ảnh tĩnh): mọi chữ
// trên bảng (tên công ty, IČ, trang web, chữ trái/phải, footer) và
// danh sách loại tiền lấy từ Cài đặt, ngày tự theo ngày hiện tại của
// máy. Phần nào để trống trong Cài đặt thì tự ẩn trên bảng.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'bang_gia_logic.dart';

const _maroon = Color(0xFF80141C);
const _navy = Color(0xFF101236);
const _cyan = Color(0xFF46BEDC);
const _headerBg = Color(0xFFEEF0F8);

/// Kẻ dọc phân cột của bảng (trắng mờ) — khớp kẻ ngang giữa các dòng.
const _columnBorder = BorderSide(color: Color(0xFFDCDCE6), width: 2);

/// 1 ô cột của bảng: kẻ dọc ở viền trái (trừ cột đầu) để bảng
/// thành ô kẻ rõ ràng: tên | mã | mua | bán.
class _BoardCell extends StatelessWidget {
  final double? width;
  final bool first;
  final Widget child;
  const _BoardCell({this.width, this.first = false, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      decoration: first
          ? null
          : const BoxDecoration(border: Border(left: _columnBorder)),
      child: child,
    );
  }
}

/// Bảng tỉ giá toàn màn hình, thiết kế ở khổ 1920×1080 rồi co giãn
/// vừa màn hình chiếu, giữ đúng tỉ lệ 16:9. Thêm nhiều loại tiền thì
/// các dòng tự thấp lại (chia đều phần còn lại), cỡ chữ co theo.
class RateBoard extends StatelessWidget {
  final AppSettings settings;
  final DateTime date;
  const RateBoard({super.key, required this.settings, required this.date});

  @override
  Widget build(BuildContext context) {
    final rows = settings.currencies;
    return ColoredBox(
      color: _headerBg,
      child: Center(
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: 1920,
              height: 1080,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(),
                  _tableHeader(),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < rows.length; i++)
                          Expanded(child: _row(rows[i], alternate: i.isOdd)),
                      ],
                    ),
                  ),
                  _footer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final left = settings.headerLeft.trim();
    final company = settings.companyName.trim();
    final right = settings.headerRight.trim();
    final companyId = settings.companyId.trim();
    final website = settings.website.trim();
    if (left.isEmpty &&
        company.isEmpty &&
        right.isEmpty &&
        companyId.isEmpty &&
        website.isEmpty) {
      return const SizedBox.shrink();
    }
    const style = TextStyle(
      fontSize: 48,
      fontWeight: FontWeight.bold,
      color: _maroon,
    );
    const subStyle = TextStyle(
      fontSize: 44,
      fontWeight: FontWeight.bold,
      color: _maroon,
    );
    return Container(
      color: _headerBg,
      padding: const EdgeInsets.fromLTRB(60, 30, 60, 18),
      child: Column(
        children: [
          if (left.isNotEmpty || company.isNotEmpty || right.isNotEmpty)
            Row(
              children: [
                Expanded(
                  child: _ScaledText(
                    left,
                    alignment: Alignment.centerLeft,
                    style: style,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: _ScaledText(
                    company,
                    alignment: Alignment.center,
                    style: style.copyWith(fontSize: 64),
                  ),
                ),
                Expanded(
                  child: _ScaledText(
                    right,
                    alignment: Alignment.centerRight,
                    style: style,
                  ),
                ),
              ],
            ),
          if (companyId.isNotEmpty || website.isNotEmpty) ...[
            const SizedBox(height: 8),
            // 3 cột khớp hàng 1: trái để trống, IČ căn giữa ngay
            // dưới tên công ty, trang web căn phải.
            Row(
              children: [
                const Expanded(child: SizedBox.shrink()),
                Expanded(
                  flex: 2,
                  child: _ScaledText(
                    companyId.isEmpty ? '' : 'IČ / Company ID: $companyId',
                    alignment: Alignment.center,
                    style: subStyle,
                  ),
                ),
                Expanded(
                  child: _ScaledText(
                    website,
                    alignment: Alignment.centerRight,
                    style: subStyle,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _tableHeader() {
    // 28 de ca 3 o tieu de cung mot co chu, khong o nao bi thu nho lech.
    const cyan = TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.bold,
      color: _cyan,
    );
    return Container(
      height: 76,
      color: _navy,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 900,
            child: _BoardCell(
              first: true,
              child: Padding(
                padding: const EdgeInsets.only(left: 24),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _ScaledText(
                    'Kurzovní lístek / exchange rate: ${formatBoardDate(date)}',
                    alignment: Alignment.centerLeft,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const _BoardCell(
            width: 330,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Center(
                child: _ScaledText(
                  'kód měny',
                  alignment: Alignment.center,
                  style: cyan,
                ),
              ),
            ),
          ),
          const _BoardCell(
            width: 345,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Center(
                child: _ScaledText(
                  'my nakupujeme / we buy',
                  alignment: Alignment.center,
                  style: cyan,
                ),
              ),
            ),
          ),
          const _BoardCell(
            width: 345,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Center(
                child: _ScaledText(
                  'my prodáváme / we sell',
                  alignment: Alignment.center,
                  style: cyan,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(CurrencyRate row, {required bool alternate}) {
    final top = alternate ? const Color(0xFF8C080E) : const Color(0xFFA5080E);
    final bottom = alternate
        ? const Color(0xFF5F0509)
        : const Color(0xFF6E0509);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ),
        border: const Border(
          top: BorderSide(color: Color(0xFFDCDCE6), width: 2),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Cỡ chữ/ cờ co theo chiều cao dòng: 4 loại thì như cũ
          // (~52), thêm nhiều loại thì nhỏ dần nhưng vẫn vừa dòng.
          final h = constraints.maxHeight;
          // Càng ít loại tiền dòng càng cao, chữ càng to theo.
          final fontSize = (h * 0.40).clamp(20.0, 50.0);
          final white = TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          );
          final flagHeight = (h * 0.72).clamp(24.0, 94.0);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _BoardCell(
                width: 900,
                first: true,
                child: Row(
                  children: [
                    SizedBox(
                      width: 180,
                      child: Center(child: _Flag(row.flag, height: flagHeight)),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 20),
                        child: _ScaledText(
                          row.name,
                          alignment: Alignment.centerLeft,
                          style: white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Ô kód měny: tiêu đề 1 ô, dưới tách 2 cột con
              // số lượng | mã tiền, kẻ dọc ở giữa.
              _BoardCell(
                width: 330,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 140,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            '${row.amount}',
                            textAlign: TextAlign.right,
                            style: white.copyWith(fontSize: fontSize * 0.88),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        decoration: const BoxDecoration(
                          border: Border(
                            left: BorderSide(
                              color: Color(0x66FFFFFF),
                              width: 2,
                            ),
                          ),
                        ),
                        child: Center(
                          child: _ScaledText(
                            '${row.code} ->>',
                            alignment: Alignment.center,
                            style: white.copyWith(fontSize: fontSize * 0.88),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _BoardCell(
                width: 345,
                child: Padding(
                  padding: const EdgeInsets.only(left: 30),
                  child: _ScaledText(
                    '${formatRate(row.buy)} CZK',
                    alignment: Alignment.centerLeft,
                    style: white,
                  ),
                ),
              ),
              _BoardCell(
                width: 345,
                child: Padding(
                  padding: const EdgeInsets.only(left: 30),
                  child: _ScaledText(
                    '${formatRate(row.sell)} CZK',
                    alignment: Alignment.centerLeft,
                    style: white,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _footer() {
    final cz = settings.footerCz.trim();
    final en = settings.footerEn.trim();
    if (cz.isEmpty && en.isEmpty) return const SizedBox.shrink();
    const style = TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.bold,
      color: Colors.white,
    );
    return Container(
      color: const Color(0xFFD61818),
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 10),
      // Chữ footer dài hơn mặc định thì tự thu nhỏ cho vừa, không tràn.
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 300),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 1872,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (cz.isNotEmpty) Text(cz, style: style),
                if (cz.isNotEmpty && en.isNotEmpty) const SizedBox(height: 10),
                if (en.isNotEmpty) Text(en, style: style),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Chữ 1 dòng, dài quá thì tự thu nhỏ (không tràn/tràn dòng).
class _ScaledText extends StatelessWidget {
  final String text;
  final Alignment alignment;
  final TextStyle style;
  const _ScaledText(this.text, {required this.alignment, required this.style});

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(text, maxLines: 1, style: style),
    );
  }
}

/// Cờ vẽ đơn giản bằng CustomPaint (không dùng emoji cờ vì Windows
/// hiện emoji cờ thành 2 chữ cái). Mã 'none'/lạ thì không vẽ gì.
class _Flag extends StatelessWidget {
  final String kind;
  final double height;
  const _Flag(this.kind, {this.height = 94});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: height * 3 / 2,
      height: height,
      child: CustomPaint(painter: _FlagPainter(kind)),
    );
  }
}

class _FlagPainter extends CustomPainter {
  final String kind;
  const _FlagPainter(this.kind);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;
    Paint fill(Color c) => Paint()..color = c;

    void stripes(List<Color> colors, {bool vertical = false}) {
      final n = colors.length;
      for (var i = 0; i < n; i++) {
        canvas.drawRect(
          vertical
              ? Rect.fromLTWH(i * w / n, 0, w / n, h)
              : Rect.fromLTWH(0, i * h / n, w, h / n),
          fill(colors[i]),
        );
      }
    }

    void star(Offset center, double r, Color color) {
      final path = Path();
      for (var i = 0; i < 10; i++) {
        final a = math.pi * i / 5 - math.pi / 2;
        final rad = i.isEven ? r : r * 0.45;
        final point = Offset(
          center.dx + math.cos(a) * rad,
          center.dy + math.sin(a) * rad,
        );
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(path, fill(color));
    }

    void drawUk(Rect r) {
      canvas.save();
      canvas.clipRect(r);
      canvas.drawRect(r, fill(const Color(0xFF012169)));
      final white = Paint()
        ..color = Colors.white
        ..strokeWidth = r.height * 0.15;
      canvas.drawLine(r.topLeft, r.bottomRight, white);
      canvas.drawLine(r.bottomLeft, r.topRight, white);
      final red = Paint()
        ..color = const Color(0xFFC8102E)
        ..strokeWidth = r.height * 0.055;
      canvas.drawLine(r.topLeft, r.bottomRight, red);
      canvas.drawLine(r.bottomLeft, r.topRight, red);
      canvas.drawRect(
        Rect.fromLTWH(
          r.center.dx - r.width * 0.16,
          r.top,
          r.width * 0.32,
          r.height,
        ),
        fill(Colors.white),
      );
      canvas.drawRect(
        Rect.fromLTWH(
          r.left,
          r.center.dy - r.height * 0.14,
          r.width,
          r.height * 0.28,
        ),
        fill(Colors.white),
      );
      canvas.drawRect(
        Rect.fromLTWH(
          r.center.dx - r.width * 0.10,
          r.top,
          r.width * 0.20,
          r.height,
        ),
        fill(const Color(0xFFC8102E)),
      );
      canvas.drawRect(
        Rect.fromLTWH(
          r.left,
          r.center.dy - r.height * 0.09,
          r.width,
          r.height * 0.18,
        ),
        fill(const Color(0xFFC8102E)),
      );
      canvas.restore();
    }

    // Chữ thập Bắc Âu: thanh dọc lệch trái, thanh ngang giữa.
    void nordicCross(Color bg, Color cross, {Color? inner}) {
      canvas.drawRect(rect, fill(bg));
      final cx = w * 0.36;
      final outer = inner == null ? 0.16 : 0.24;
      canvas.drawRect(
        Rect.fromLTWH(cx - w * outer / 2, 0, w * outer, h),
        fill(cross),
      );
      canvas.drawRect(
        Rect.fromLTWH(0, h / 2 - h * outer / 2, w, h * outer),
        fill(cross),
      );
      if (inner != null) {
        canvas.drawRect(
          Rect.fromLTWH(cx - w * 0.07, 0, w * 0.14, h),
          fill(inner),
        );
        canvas.drawRect(
          Rect.fromLTWH(0, h / 2 - h * 0.07, w, h * 0.14),
          fill(inner),
        );
      }
    }

    switch (kind) {
      case 'eu':
        canvas.drawRect(rect, fill(const Color(0xFF003399)));
        for (var i = 0; i < 12; i++) {
          final a = 2 * math.pi * i / 12 - math.pi / 2;
          canvas.drawCircle(
            Offset(
              w / 2 + math.cos(a) * w * 0.30,
              h / 2 + math.sin(a) * h * 0.32,
            ),
            h * 0.053,
            fill(const Color(0xFFFFCC00)),
          );
        }
      case 'us':
        for (var i = 0; i < 7; i++) {
          canvas.drawRect(
            Rect.fromLTWH(0, i * h / 7, w, h / 7),
            fill(i.isEven ? const Color(0xFFB32234) : Colors.white),
          );
        }
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w * 0.45, h * 4 / 7),
          fill(const Color(0xFF0A3161)),
        );
        for (var r = 0; r < 4; r++) {
          for (var c = 0; c < 5; c++) {
            canvas.drawCircle(
              Offset(w * 0.07 + c * w * 0.085, h * 0.08 + r * h * 0.13),
              h * 0.032,
              fill(Colors.white),
            );
          }
        }
      case 'uk':
        drawUk(rect);
      case 'ch':
        canvas.drawRect(rect, fill(const Color(0xFFDA291C)));
        canvas.drawRect(
          Rect.fromLTWH(w / 2 - w * 0.13, h * 0.18, w * 0.26, h * 0.64),
          fill(Colors.white),
        );
        canvas.drawRect(
          Rect.fromLTWH(w * 0.22, h / 2 - h * 0.12, w * 0.56, h * 0.24),
          fill(Colors.white),
        );
      case 'au':
        canvas.drawRect(rect, fill(const Color(0xFF00247D)));
        drawUk(Rect.fromLTWH(0, 0, w * 0.5, h * 0.5));
        star(Offset(w * 0.25, h * 0.75), h * 0.11, Colors.white);
        for (final p in const [
          Offset(0.75, 0.18),
          Offset(0.68, 0.42),
          Offset(0.82, 0.55),
          Offset(0.72, 0.78),
          Offset(0.88, 0.82),
        ]) {
          star(Offset(w * p.dx, h * p.dy), h * 0.055, Colors.white);
        }
      case 'ca':
        canvas.drawRect(rect, fill(Colors.white));
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w * 0.25, h),
          fill(const Color(0xFFFF0000)),
        );
        canvas.drawRect(
          Rect.fromLTWH(w * 0.75, 0, w * 0.25, h),
          fill(const Color(0xFFFF0000)),
        );
        // Lá phong vẽ đơn giản dạng sao đỏ ở giữa.
        star(Offset(w / 2, h / 2), h * 0.30, const Color(0xFFFF0000));
      case 'jp':
        canvas.drawRect(rect, fill(Colors.white));
        canvas.drawCircle(
          Offset(w / 2, h / 2),
          h * 0.30,
          fill(const Color(0xFFBC002D)),
        );
      case 'pl':
        stripes(const [Colors.white, Color(0xFFDC143C)]);
      case 'hu':
        stripes(const [Color(0xFFCE2939), Colors.white, Color(0xFF477050)]);
      case 'ua':
        stripes(const [Color(0xFF005BBB), Color(0xFFFFD500)]);
      case 'ro':
        stripes(const [
          Color(0xFF002B7F),
          Color(0xFFFCD116),
          Color(0xFFCE1126),
        ], vertical: true);
      case 'tr':
        canvas.drawRect(rect, fill(const Color(0xFFE30A17)));
        canvas.drawCircle(
          Offset(w * 0.42, h / 2),
          h * 0.30,
          fill(Colors.white),
        );
        canvas.drawCircle(
          Offset(w * 0.50, h / 2),
          h * 0.24,
          fill(const Color(0xFFE30A17)),
        );
        star(Offset(w * 0.72, h / 2), h * 0.13, Colors.white);
      case 'cn':
        canvas.drawRect(rect, fill(const Color(0xFFDE2910)));
        star(Offset(w * 0.20, h * 0.25), h * 0.14, const Color(0xFFFFDE00));
        for (final p in const [
          Offset(0.40, 0.10),
          Offset(0.46, 0.24),
          Offset(0.46, 0.40),
          Offset(0.40, 0.52),
        ]) {
          star(Offset(w * p.dx, h * p.dy), h * 0.055, const Color(0xFFFFDE00));
        }
      case 'dk':
        nordicCross(const Color(0xFFC8102E), Colors.white);
      case 'se':
        nordicCross(const Color(0xFF006AA7), const Color(0xFFFECC00));
      case 'no':
        nordicCross(
          const Color(0xFFBA0C2F),
          Colors.white,
          inner: const Color(0xFF00205B),
        );
      default: // 'none' hoặc mã lạ: không vẽ cờ
        break;
    }
  }

  @override
  bool shouldRepaint(_FlagPainter old) => old.kind != kind;
}
