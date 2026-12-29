// Các hàm định dạng + tính toán thuần (không phụ thuộc Flutter),
// dùng chung cho màn hình, phiếu in PDF và báo cáo. Có test riêng.
// Số tiền viết theo kiểu Séc: nhóm hàng nghìn bằng dấu cách,
// ngày dạng "21. 11. 2026".

/// 4 loại tiền mặc định lúc mới cài. Danh sách thật đang dùng nằm
/// trong DuLieu.loaiTien (thêm/xóa/đổi thứ tự được).
const List<String> cacTien = ['USD', 'EUR', 'GBP', 'CHF'];

/// Hiện tỉ giá gọn: 22 -> "22", 25.02 -> "25,02", 23.5 -> "23,5".
String dinhDangTyGia(double gia) {
  var s = gia.toStringAsFixed(2);
  if (s.contains('.')) {
    s = s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }
  return s.replaceAll('.', ',');
}

/// Tiền cũ (series cũ) lúc quầy MUA vào thì tỷ giá mua giảm đúng 2 Kč
/// (vd USD mua 19 → tiền cũ 17, EUR 22 → 20, GBP 24 → 22).
/// Chỉ áp cho MUA — lúc BÁN quầy luôn đưa tiền mới nên không có
/// giảm này. Giá mua/bán gốc giữ y nguyên.
const double giamGiaTienCu = 2;

/// Tỷ giá mua áp cho tiền cũ: tỷ giá mua trừ 2, không xuống dưới 0.
double tyGiaMuaTienCu(double tyGiaMua) =>
    tyGiaMua - giamGiaTienCu < 0 ? 0 : tyGiaMua - giamGiaTienCu;

/// Tên đầy đủ từng loại tiền (Séc — Anh).
const Map<String, String> tenTien = {
  'EUR': 'Euro — Đồng Euro',
  'USD': 'Americký dolar — Đô la Mỹ',
  'GBP': 'Anglická libra — Bảng Anh',
  'CHF': 'Švýcarský frank — Franc Thụy Sĩ',
};

/// Ảnh cờ từng loại tiền, đóng gói sẵn trong app (xem offline).
/// Windows không hiện được cờ emoji nên bảng tỷ giá dùng ảnh PNG nhỏ.
const Map<String, String> anhCo = {
  'USD': 'assets/co/us.png',
  'EUR': 'assets/co/eu.png',
  'GBP': 'assets/co/gb.png',
  'Kč': 'assets/co/cz.png',
};

/// Làm tròn về số Kč nguyên gần nhất (làm tròn 1 Kč).
int lamTronKc(double so) => so.round();

/// Thành tiền 1 dòng: số ngoại tệ × tỷ giá, làm tròn 1 Kč.
/// MUA: số ngoại tệ × tỷ giá mua; BÁN: số ngoại tệ × tỷ giá bán.
int tinhThanhTien(double soTien, double tyGia) => (soTien * tyGia).round();

/// Tiền trả lại khách khi BÁN: khách đưa − khách trả. Không âm.
int tinhTraLai(int khachDua, int khachTra) {
  final traLai = khachDua - khachTra;
  return traLai < 0 ? 0 : traLai;
}

/// Nhóm hàng nghìn bằng dấu cách, kiểu Séc: 1250 -> "1 250".
String nhomHangNghin(int so) {
  final am = so < 0;
  final chuoi = so.abs().toString();
  final boDem = StringBuffer();
  for (var i = 0; i < chuoi.length; i++) {
    if (i > 0 && (chuoi.length - i) % 3 == 0) boDem.write(' ');
    boDem.write(chuoi[i]);
  }
  return am ? '-${boDem.toString()}' : boDem.toString();
}

/// Số tiền Kč nguyên: 6800 -> "6 800 Kč".
String dinhDangKc(num so) => '${nhomHangNghin(so.round())} Kč';

/// Số ngoại tệ: 100 EUR -> "100 EUR". Số lẻ hiện 2 chữ số thập phân.
String dinhDangNgoaiTe(double soTien, String tien) {
  if (soTien == soTien.truncateToDouble()) {
    return '${nhomHangNghin(soTien.toInt())} $tien';
  }
  final nguyen = nhomHangNghin(soTien.truncate());
  final le = ((soTien - soTien.truncate()) * 100).round();
  return '$nguyen,${le.toString().padLeft(2, '0')} $tien';
}

/// Đọc số tiền người dùng nhập: chấp nhận dấu cách nhóm nghìn và
/// dấu phẩy thập phân kiểu Séc ("1 000", "100,5", "100.5").
/// Trả về null khi nhập sai.
double? docSoTien(String nhap) {
  final sach = nhap.replaceAll(RegExp(r'\s'), '').replaceAll(',', '.');
  if (sach.isEmpty) return null;
  return double.tryParse(sach);
}

/// Định dạng ngày kiểu Séc: "21. 11. 2026".
String dinhDangNgaySec(DateTime ngay) =>
    '${ngay.day}. ${ngay.month}. ${ngay.year}';

/// Giờ dạng "10:15".
String dinhDangGio(DateTime ngay) =>
    '${ngay.hour.toString().padLeft(2, '0')}:${ngay.minute.toString().padLeft(2, '0')}';

/// Ngày + giờ: "21. 11. 2026 10:15".
String dinhDangNgayGio(DateTime ngay) =>
    '${dinhDangNgaySec(ngay)} ${dinhDangGio(ngay)}';

/// Ngày dạng ISO ngắn để làm khóa (chốt ca, lọc theo ngày): "2026-11-21".
String khoaNgay(DateTime ngay) =>
    '${ngay.year}-${ngay.month.toString().padLeft(2, '0')}-${ngay.day.toString().padLeft(2, '0')}';
