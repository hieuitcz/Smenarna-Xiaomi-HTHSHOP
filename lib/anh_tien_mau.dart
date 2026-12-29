// Ảnh tiền mẫu thật / giả: popup so sánh tiền cũ với tiền mới từng
// mệnh giá + cách nhận biết tiền giả. Ảnh mẫu chính thức từ ECB /
// Cục Dự trữ Liên bang Mỹ / Ngân hàng Anh, đóng gói sẵn trong app
// để nhân viên xem offline. Dùng chung ở màn đổi tiền (nút kiểm tra
// nổi bật cạnh nút Lưu) và trong popup Hướng dẫn.
import 'package:flutter/material.dart';

import 'ios_theme.dart';

/// Một mệnh giá: ảnh tiền cũ + chú thích và ảnh tiền mới + chú thích.
/// Ảnh GBP cũ gộp mặt trước + mặt sau trong cùng 1 file nên chỉ
/// hiện nửa trên (mặt trước).
class MenhGiaAnh {
  const MenhGiaAnh(
    this.ten,
    this.anhCu,
    this.chuThichCu,
    this.anhMoi,
    this.chuThichMoi, {
    this.nuaTrenCu = false,
  });
  final String ten;
  final String anhCu;
  final String chuThichCu;
  final String anhMoi;
  final String chuThichMoi;
  final bool nuaTrenCu;
}

/// Các mệnh giá có ảnh so sánh tiền cũ / tiền mới (ảnh mẫu chính
/// thức từ ECB / uscurrency.gov / Ngân hàng Anh).
const List<MenhGiaAnh> cacMenhGiaAnh = [
  MenhGiaAnh(
    '5€',
    'assets/tien-cu/eur-5-cu.jpg',
    'Series đầu (2002) — màu xám',
    'assets/tien-cu/eur-5-moi.jpg',
    'Series Europa — màu xám',
  ),
  MenhGiaAnh(
    '10€',
    'assets/tien-cu/eur-10-cu.jpg',
    'Series đầu (2002) — màu đỏ',
    'assets/tien-cu/eur-10-moi.jpg',
    'Series Europa — màu đỏ',
  ),
  MenhGiaAnh(
    '20€',
    'assets/tien-cu/eur-20-cu.jpg',
    'Series đầu (2002) — màu xanh dương',
    'assets/tien-cu/eur-20-moi.jpg',
    'Series Europa — màu xanh dương',
  ),
  MenhGiaAnh(
    '50€',
    'assets/tien-cu/eur-50-cu.jpg',
    'Series đầu (2002) — màu cam',
    'assets/tien-cu/eur-50-moi.jpg',
    'Series Europa — màu cam',
  ),
  MenhGiaAnh(
    '100€',
    'assets/tien-cu/eur-100-cu.jpg',
    'Series đầu (2002) — màu xanh lá',
    'assets/tien-cu/eur-100-moi.jpg',
    'Series Europa — màu xanh lá',
  ),
  MenhGiaAnh(
    '200€',
    'assets/tien-cu/eur-200-cu.jpg',
    'Series đầu (2002) — màu vàng nâu',
    'assets/tien-cu/eur-200-moi.jpg',
    'Series Europa — màu vàng nâu',
  ),
  MenhGiaAnh(
    '1\$',
    'assets/tien-cu/usd-1-cu.jpg',
    'Mẫu cũ (Series 1963–1995)',
    'assets/tien-cu/usd-1-moi.jpg',
    'Mẫu hiện hành',
  ),
  MenhGiaAnh(
    '5\$',
    'assets/tien-cu/usd-5-cu.jpg',
    'Mẫu cũ (1999–2006)',
    'assets/tien-cu/usd-5-moi.jpg',
    'Mẫu mới (2008) — có dải bảo mật',
  ),
  MenhGiaAnh(
    '10\$',
    'assets/tien-cu/usd-10-cu.jpg',
    'Mẫu cũ (1999–2006)',
    'assets/tien-cu/usd-10-moi.jpg',
    'Mẫu mới (2006) — có dải bảo mật',
  ),
  MenhGiaAnh(
    '20\$',
    'assets/tien-cu/usd-20-cu.jpg',
    'Mẫu cũ (1996–2004)',
    'assets/tien-cu/usd-20-moi.jpg',
    'Mẫu mới (2004) — có dải bảo mật',
  ),
  MenhGiaAnh(
    '50\$',
    'assets/tien-cu/usd-50-cu.jpg',
    'Mẫu cũ (1997–2004)',
    'assets/tien-cu/usd-50-moi.jpg',
    'Mẫu mới (2004) — có dải bảo mật',
  ),
  MenhGiaAnh(
    '100\$',
    'assets/tien-cu/usd-100-cu.jpg',
    'Mẫu cũ (1996–2013)',
    'assets/tien-cu/usd-100-moi.jpg',
    'Mẫu mới (2013) — có dải 3D xanh',
  ),
  MenhGiaAnh(
    '5£',
    'assets/tien-cu/gbp-5-cu.jpg',
    'Tiền giấy cũ (Series E, Elizabeth Fry)',
    'assets/tien-cu/gbp-5-moi.jpg',
    'Polymer mới (2016, Churchill)',
    nuaTrenCu: true,
  ),
  MenhGiaAnh(
    '10£',
    'assets/tien-cu/gbp-10-cu.jpg',
    'Tiền giấy cũ (Series E, Charles Darwin)',
    'assets/tien-cu/gbp-10-moi.jpg',
    'Polymer mới (2017, Jane Austen)',
    nuaTrenCu: true,
  ),
  MenhGiaAnh(
    '20£',
    'assets/tien-cu/gbp-20-cu.jpg',
    'Tiền giấy cũ (Series F, Adam Smith)',
    'assets/tien-cu/gbp-20-moi.jpg',
    'Polymer mới (2020, J.M.W. Turner)',
    nuaTrenCu: true,
  ),
  MenhGiaAnh(
    '50£',
    'assets/tien-cu/gbp-50-cu.jpg',
    'Tiền giấy cũ (Series F, Boulton & Watt)',
    'assets/tien-cu/gbp-50-moi.jpg',
    'Polymer mới (2021, Alan Turing)',
    nuaTrenCu: true,
  ),
];

/// Popup chọn mệnh giá để xem ảnh so sánh tiền cũ / tiền mới.
/// Bấm 1 nút mệnh giá thì mở popup so sánh của mệnh giá đó.
Future<void> showChonMenhGiaAnh(BuildContext context) async {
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
                  'Chọn mệnh giá để xem ảnh',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: iosLabel,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Bấm vào 1 mệnh giá — hiện ảnh tiền cũ và tiền mới cạnh nhau để so sánh với tờ tiền khách đưa.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: iosSecondary),
                ),
                _tieuDeNhom('Euro'),
                _wrapNhom(ctx, const [
                  '5€',
                  '10€',
                  '20€',
                  '50€',
                  '100€',
                  '200€',
                ]),
                _tieuDeNhom('Đô la Mỹ'),
                _wrapNhom(ctx, const [
                  '1\$',
                  '5\$',
                  '10\$',
                  '20\$',
                  '50\$',
                  '100\$',
                ]),
                _tieuDeNhom('Bảng Anh'),
                _wrapNhom(ctx, const ['5£', '10£', '20£', '50£']),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: 'Đóng',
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

/// Popup so sánh 1 mệnh giá: tiền cũ bên trái (nhãn cam), tiền mới
/// bên phải (nhãn xanh lá), kèm chú thích + cách nhận biết tiền giả.
Future<void> showAnhTienCu(BuildContext context, MenhGiaAnh mg) async {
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
                Text(
                  mg.ten,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: iosLabel,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Ảnh mẫu chính thức từ ngân hàng trung ương (có chữ SPECIMEN mờ).',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: iosSecondary),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _oAnh(
                        mg.anhCu,
                        'TIỀN CŨ',
                        mg.chuThichCu,
                        const Color(0xFFF59E0B),
                        nuaTren: mg.nuaTrenCu,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _oAnh(
                        mg.anhMoi,
                        'TIỀN MỚI',
                        mg.chuThichMoi,
                        const Color(0xFF16A34A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (mg.ten == '1\$')
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Tờ 1 USD không đổi mẫu từ năm 1963 nên ảnh cũ và mới giống nhau.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: iosSecondary),
                    ),
                  ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7E6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nhận biết tiền giả — kiểm tra nhanh:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: iosLabel,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        '• Sờ: giấy tiền thật hơi nhám, không trơn bóng.',
                        style: TextStyle(fontSize: 14, color: iosSecondary),
                      ),
                      SizedBox(height: 4),
                      Text(
                        '• Soi: giơ lên ánh sáng, thấy hình chìm + sợi bảo mật.',
                        style: TextStyle(fontSize: 14, color: iosSecondary),
                      ),
                      SizedBox(height: 4),
                      Text(
                        '• Nghiêng: mực đổi màu, dải bảo mật lấp lánh.',
                        style: TextStyle(fontSize: 14, color: iosSecondary),
                      ),
                      SizedBox(height: 4),
                      Text(
                        '• Nghi ngờ thì không nhận, gọi chủ.',
                        style: TextStyle(fontSize: 14, color: iosSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Tiền cũ mua thấp hơn 2 Kč so với tiền mới. Lúc MUA, bật nút gạt "Tiền cũ" ở đúng dòng tiền đó.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: iosSecondary),
                ),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: 'Đóng',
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

/// Nút chọn mệnh giá (dùng trong popup Hướng dẫn và popup chọn
/// mệnh giá): bấm thì mở popup so sánh của mệnh giá đó.
/// Chỉ chữ (dạng 5€ / 5$ / 5£), không ảnh nhỏ, không ký hiệu đằng trước.
Widget nutMenhGia(BuildContext ctx, MenhGiaAnh mg) {
  return GestureDetector(
    onTap: () => showAnhTienCu(ctx, mg),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: iosBlue.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: iosBlue.withValues(alpha: 0.4)),
      ),
      child: Text(
        mg.ten,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: iosBlue,
        ),
      ),
    ),
  );
}

Widget _tieuDeNhom(String text) => Padding(
  padding: const EdgeInsets.only(top: 14, bottom: 6),
  child: Text(
    text,
    style: const TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.bold,
      color: iosLabel,
    ),
  ),
);

Widget _wrapNhom(BuildContext ctx, List<String> cacTen) {
  return Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final ten in cacTen)
        nutMenhGia(ctx, cacMenhGiaAnh.firstWhere((mg) => mg.ten == ten)),
    ],
  );
}

/// Một ảnh tiền + nhãn màu (TIỀN CŨ cam / TIỀN MỚI xanh lá) +
/// chú thích mô tả. Ảnh GBP cũ gộp mặt trước + mặt sau trong cùng
/// 1 file nên chỉ hiện nửa trên (mặt trước).
Widget _oAnh(
  String asset,
  String nhan,
  String chuThich,
  Color mauNhan, {
  bool nuaTren = false,
}) {
  final anh = Image.asset(asset, fit: BoxFit.contain);
  final hienThi = nuaTren
      ? ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: 0.52,
            child: anh,
          ),
        )
      : anh;
  return Column(
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: mauNhan,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          nhan,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      const SizedBox(height: 8),
      Container(
        decoration: BoxDecoration(
          color: iosPageBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: iosBorder),
        ),
        padding: const EdgeInsets.all(6),
        child: hienThi,
      ),
      const SizedBox(height: 6),
      Text(
        chuThich,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, color: iosSecondary),
      ),
    ],
  );
}
