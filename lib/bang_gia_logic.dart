// Logic bảng giá tivi — port từ Slide Bảng Giá 1.0.21 (bản anh đã
// duyệt trên máy thật), rút gọn: tỉ giá lấy trực tiếp từ dữ liệu
// Đổi tiền (mọi loại tiền đang dùng), chữ trên bảng lấy từ
// CaiDatBangGia trong Cài đặt.
import 'mo_hinh.dart';

/// 1 loại tiền trên bảng: tên, mã, số lượng, giá mua/bán, cờ.
class CurrencyRate {
  final String name;
  final String code;
  final int amount;
  final double buy;
  final double sell;
  final String flag;

  const CurrencyRate({
    required this.name,
    required this.code,
    this.amount = 1,
    required this.buy,
    required this.sell,
    this.flag = 'none',
  });
}

/// Hiện tỉ giá kiểu Séc: 2 số thập phân, dấu phẩy ("23,00").
String formatRate(double value) =>
    value.toStringAsFixed(2).replaceAll('.', ',');

/// Ngày hiện trên bảng: dd.MM.yyyy theo ngày hiện tại của máy.
String formatBoardDate(DateTime date) {
  final d = date.day.toString().padLeft(2, '0');
  final m = date.month.toString().padLeft(2, '0');
  return '$d.$m.${date.year}';
}

/// Loại tiền có sẵn để chọn khi thêm (như Slide Bảng Giá):
/// chọn là tự điền tên/mã/số lượng/cờ, số lượng vẫn nhập tay sửa
/// được (JPY/HUF mặc định 100).
class MauLoaiTien {
  final String code;
  final String name;
  final int amount;
  final String flag;
  const MauLoaiTien(this.code, this.name, this.amount, this.flag);
}

const List<MauLoaiTien> mauLoaiTien = [
  MauLoaiTien('EUR', 'Euro', 1, 'eu'),
  MauLoaiTien('USD', 'Americký dolar', 1, 'us'),
  MauLoaiTien('GBP', 'Anglická libra', 1, 'uk'),
  MauLoaiTien('CHF', 'Švýcarský frank', 1, 'ch'),
  MauLoaiTien('AUD', 'Australský dolar', 1, 'au'),
  MauLoaiTien('CAD', 'Kanadský dolar', 1, 'ca'),
  MauLoaiTien('JPY', 'Japonský jen', 100, 'jp'),
  MauLoaiTien('PLN', 'Polský zlotý', 1, 'pl'),
  MauLoaiTien('HUF', 'Maďarský forint', 100, 'hu'),
  MauLoaiTien('UAH', 'Ukrajinská hřivna', 1, 'ua'),
  MauLoaiTien('RON', 'Rumunský leu', 1, 'ro'),
  MauLoaiTien('TRY', 'Turecká lira', 1, 'tr'),
  MauLoaiTien('CNY', 'Čínský jüan', 1, 'cn'),
  MauLoaiTien('DKK', 'Dánská koruna', 1, 'dk'),
  MauLoaiTien('SEK', 'Švédská koruna', 1, 'se'),
  MauLoaiTien('NOK', 'Norská koruna', 1, 'no'),
];

/// Mẫu theo mã (không phân biệt hoa/thường), không có thì null.
MauLoaiTien? mauTheoMa(String code) {
  for (final m in mauLoaiTien) {
    if (m.code == code.toUpperCase()) return m;
  }
  return null;
}

/// Dữ liệu hiện trên bảng giá (rate_board.dart vẽ từ đây).
class AppSettings {
  final String companyName;
  final String companyId;
  final String website;
  final String headerLeft;
  final String headerRight;
  final String footerCz;
  final String footerEn;
  final List<CurrencyRate> currencies;

  const AppSettings({
    required this.companyName,
    required this.companyId,
    required this.website,
    required this.headerLeft,
    required this.headerRight,
    required this.footerCz,
    required this.footerEn,
    required this.currencies,
  });

  /// Dựng từ dữ liệu Đổi tiền: chữ từ Cài đặt bảng giá, tỉ giá
  /// mua/bán trực tiếp từ bảng tỉ giá của app.
  factory AppSettings.tuDuLieu(DuLieu duLieu) {
    final bg = duLieu.bangGia;
    return AppSettings(
      // Tên công ty + IČ dùng chung với đầu phiếu in (một chỗ nhập).
      // Bảng tivi chỉ hiện tên công ty, không tiền tố "Směnárna"
      // (anh chốt 29.12.2026 khi xem tivi thật).
      companyName: duLieu.thongTinPhieu.congTy.trim(),
      companyId: duLieu.thongTinPhieu.maSoThue,
      website: bg.trangWeb,
      headerLeft: bg.chuTrai,
      headerRight: bg.chuPhai,
      footerCz: bg.chuCuoiSec,
      footerEn: bg.chuCuoiAnh,
      // Không có loại tiền nào (dữ liệu lỗi/rỗng) thì hiện 4 loại
      // mặc định, không bao giờ bảng trống/đen trơn trên tivi.
      currencies: duLieu.loaiTien.isEmpty
          ? const [
              CurrencyRate(
                name: 'Euro',
                code: 'EUR',
                buy: 0,
                sell: 0,
                flag: 'eu',
              ),
              CurrencyRate(
                name: 'Americký dolar',
                code: 'USD',
                buy: 0,
                sell: 0,
                flag: 'us',
              ),
              CurrencyRate(
                name: 'Anglická libra',
                code: 'GBP',
                buy: 0,
                sell: 0,
                flag: 'uk',
              ),
              CurrencyRate(
                name: 'Švýcarský frank',
                code: 'CHF',
                buy: 0,
                sell: 0,
                flag: 'ch',
              ),
            ]
          : [
              for (final tien in duLieu.loaiTien)
                CurrencyRate(
                  name: tien.ten.isEmpty ? tien.ma : tien.ten,
                  code: tien.ma,
                  amount: tien.soLuong < 1 ? 1 : tien.soLuong,
                  buy: duLieu.tyGia[tien.ma]?.mua ?? 0,
                  sell: duLieu.tyGia[tien.ma]?.ban ?? 0,
                  flag: tien.co,
                ),
            ],
    );
  }
}
