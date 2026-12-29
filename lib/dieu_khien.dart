// Điều khiển trung tâm: giữ dữ liệu, vai trò trong phiên, và mọi
// phép tính / kiểm tra quyền. Không có chữ "admin" trong app:
// vai trò cao nhất hiển thị là CHỦ.
//
// Quy tắc quỹ:
// - MUA (quầy mua ngoại tệ của khách): quỹ Kč giảm theo tổng Kč trả
//   khách, quỹ ngoại tệ tăng theo từng dòng.
// - BÁN (quầy bán ngoại tệ cho khách): quỹ ngoại tệ giảm theo từng
//   dòng, quỹ Kč tăng theo số Kč khách đưa (đã trừ tiền trả lại).
import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'dinh_dang.dart';
import 'chieu_bang_gia.dart';
import 'kho_du_lieu.dart';
import 'mo_hinh.dart';

/// Kết quả báo cáo 1 ngày (dùng cho màn Chốt ca + xuất file).
class BaoCaoNgay {
  final DateTime ngay;
  final int muaVao; // Tổng Kč đã trả khi MUA.
  final int banRa; // Tổng Kč đã thu khi BÁN.
  final double lai; // Lãi chênh lệch (chỉ tính trên dòng BÁN).
  final int soGiaoDich;
  final Map<String, ({int muaVao, int banRa, double lai})> theoTien;
  final bool daChotCa;

  const BaoCaoNgay({
    required this.ngay,
    required this.muaVao,
    required this.banRa,
    required this.lai,
    required this.soGiaoDich,
    required this.theoTien,
    required this.daChotCa,
  });
}

class DieuKhien {
  final KhoDuLieu kho;
  DuLieu duLieu = DuLieu.macDinh();

  /// Nhân viên dùng full quyền như chủ (anh chốt 29/12/2026):
  /// không khóa PIN, không phân quyền — luôn true. Giữ biến này để
  /// các màn cũ không phải sửa từng chỗ; giao diện không hiện chữ
  /// phân quyền nào.
  bool laChu = true;

  /// Điều khiển cửa sổ chiếu bảng giá tivi.
  final DieuKhienChieu chieu = DieuKhienChieu();

  DieuKhien({required this.kho});

  Future<void> tai() async {
    duLieu = await kho.docDuLieu();
    await _suaLechThoiLai();
  }

  /// Sửa 1 lần duy nhất quỹ Kč bị cộng thừa tiền thối ở các đơn BÁN
  /// cũ (trước bản sửa quỹ, BÁN cộng cả tiền khách đưa thay vì chỉ
  /// cộng tiền bán): trừ phần thừa ra khỏi quỹ và ghi 1 dòng lịch
  /// sử để đối chiếu. Đơn mới sau bản sửa đã cộng đúng nên không
  /// còn phát sinh lệch nữa.
  Future<void> _suaLechThoiLai() async {
    if (duLieu.daSuaLechThoiLai) return;
    duLieu.daSuaLechThoiLai = true;
    var lech = 0.0;
    for (final g in duLieu.giaoDich) {
      lech += g.traLai;
    }
    if (lech > 0) {
      final coKc = duLieu.quy['Kc'] ?? 0;
      final tru = lech > coKc ? coKc : lech;
      duLieu.quy['Kc'] = coKc - tru;
      duLieu.quyLichSu.add(
        QuyNhapXuat(
          ngay: DateTime.now(),
          loaiTien: 'Kc',
          soTien: tru,
          chieu: 'RUT',
          lyDo: 'Điều chỉnh tiền thối đã cộng thừa trước đây',
          nguoi: 'Hệ thống',
        ),
      );
    }
    await luu();
  }

  Future<void> luu() async => kho.luuDuLieu(duLieu);

  // ---------- PIN chủ (chỉ lưu hash SHA-256, không lưu PIN gốc) ----------

  static String bamPin(String pin) =>
      sha256.convert(utf8.encode('doi-tien-pin:$pin')).toString();

  bool get daDatPinChu => duLieu.pinHashChu != null;

  bool kiemTraPin(String pin) =>
      duLieu.pinHashChu != null && bamPin(pin) == duLieu.pinHashChu;

  /// Đặt / đổi PIN chủ. PIN 4–6 chữ số. Trả về null nếu ok,
  /// ngược lại trả về thông báo lỗi để hiện cho người dùng.
  Future<String?> datPinChu(String pinMoi) async {
    if (pinMoi.length < 4 || pinMoi.length > 6) {
      return 'PIN phải có 4 đến 6 chữ số.';
    }
    if (int.tryParse(pinMoi) == null) {
      return 'PIN chỉ được gồm chữ số.';
    }
    duLieu.pinHashChu = bamPin(pinMoi);
    await luu();
    return null;
  }

  /// Đăng nhập chủ bằng PIN. Đúng thì giữ vai trò chủ trong phiên.
  bool dangNhapChu(String pin) {
    if (kiemTraPin(pin)) {
      laChu = true;
      return true;
    }
    return false;
  }

  /// Không còn phân quyền nên thoát cũng vẫn full quyền.
  void thoatChu() {
    laChu = true;
  }

  // ---------- Tỷ giá ----------

  double tyGiaCua(String tien, String loai) {
    final tyGia = duLieu.tyGia[tien];
    if (tyGia == null) return 0;
    return loai == 'MUA' ? tyGia.mua : tyGia.ban;
  }

  /// Lưu tỷ giá mới. CHỈ CHỦ mới được — kiểm tra lại quyền ở đây,
  /// không chỉ ở lúc mở màn hình. Trả về lỗi hoặc null nếu ok.
  Future<String?> luuTyGia(Map<String, TyGiaTien> moi) async {
    for (final tien in duLieu.cacMaTien) {
      final tyGia = moi[tien];
      if (tyGia == null || tyGia.mua <= 0 || tyGia.ban <= 0) {
        return 'Tỷ giá $tien phải lớn hơn 0.';
      }
      if (tyGia.ban <= tyGia.mua) {
        return 'Giá bán $tien phải lớn hơn giá mua.';
      }
    }
    duLieu.tyGia = {...duLieu.tyGia, ...moi};
    duLieu.lichSuTyGia.add(
      LichSuTyGia(
        ngay: DateTime.now(),
        nguoi: duLieu.nhanVien,
        tyGia: Map<String, TyGiaTien>.from(moi),
      ),
    );
    await luu();
    return null;
  }

  // ---------- Giao dịch ----------

  /// Số phiếu tiếp theo trong năm hiện tại.
  int soPhieuTiepTheo() {
    final nam = DateTime.now().year;
    var lonNhat = 0;
    for (final g in duLieu.giaoDich) {
      if (g.ngay.year == nam && g.so > lonNhat) lonNhat = g.so;
    }
    return lonNhat + 1;
  }

  /// Kiểm tra quỹ có đủ để làm giao dịch này không.
  /// Trả về null nếu đủ, ngược lại trả về câu báo rõ số còn thiếu.
  String? kiemTraQuy(GiaoDich giaoDich) {
    if (giaoDich.dong.isEmpty) return 'Chưa có dòng tiền nào.';
    if (giaoDich.loai == 'MUA') {
      final canKc = giaoDich.tongKc;
      final coKc = (duLieu.quy['Kc'] ?? 0).round();
      if (coKc < canKc) {
        return 'Quỹ Kč chỉ còn ${dinhDangKc(coKc)}, thiếu '
            '${dinhDangKc(canKc - coKc)}. Nhập thêm quỹ Kč rồi làm lại.';
      }
    } else {
      for (final d in giaoDich.dong) {
        final co = duLieu.quy[d.tien] ?? 0;
        if (co < d.soTien) {
          return 'Quỹ ${d.tien} chỉ còn ${dinhDangNgoaiTe(co, d.tien)}, '
              'thiếu ${dinhDangNgoaiTe(d.soTien - co, d.tien)}. '
              'Nhập thêm quỹ ${d.tien} rồi làm lại.';
        }
      }
      if (giaoDich.khachDua != null && giaoDich.khachDua! < giaoDich.tongKc) {
        return 'Khách đưa chưa đủ ${dinhDangKc(giaoDich.tongKc)}.';
      }
    }
    return null;
  }

  /// Lưu giao dịch: kiểm tra quỹ, cập nhật quỹ đúng chiều, ghi vào
  /// danh sách rồi lưu file. Trả về lỗi hoặc null nếu ok.
  Future<String?> luuGiaoDich(GiaoDich giaoDich) async {
    final loi = kiemTraQuy(giaoDich);
    if (loi != null) return loi;
    if (giaoDich.loai == 'MUA') {
      duLieu.quy['Kc'] = (duLieu.quy['Kc'] ?? 0) - giaoDich.tongKc;
      for (final d in giaoDich.dong) {
        duLieu.quy[d.tien] = (duLieu.quy[d.tien] ?? 0) + d.soTien;
      }
    } else {
      for (final d in giaoDich.dong) {
        duLieu.quy[d.tien] = (duLieu.quy[d.tien] ?? 0) - d.soTien;
      }
      // Chỉ cộng tiền bán (tongKc) — tiền khách đưa thừa đã thối
      // lại cho khách nên không vào quỹ.
      duLieu.quy['Kc'] = (duLieu.quy['Kc'] ?? 0) + giaoDich.tongKc;
    }
    duLieu.giaoDich.add(giaoDich);
    await luu();
    return null;
  }

  /// Xóa đơn do nhân viên làm nhầm số tiền, CHỈ CHỦ mới được.
  /// Trả quỹ về đúng như trước đơn đó (đảo ngược y hệt lúc lưu):
  /// MUA thì lấy lại Kč đã trả khách, trừ ngoại tệ đã nhận;
  /// BÁN thì trả lại Kč đã thu (cả tiền khách đưa), cộng lại
  /// ngoại tệ đã bán. Không xóa được khi:
  /// - đơn đã chốt ca (báo cáo ngày đã khóa),
  /// - hoàn quỹ làm quỹ âm (vd mua 100 EUR rồi bán hết 100 EUR
  ///   thì không xóa được đơn mua nữa — ngoại tệ đã đi rồi).
  /// Trả về lỗi hoặc null nếu ok.
  Future<String?> xoaGiaoDich(GiaoDich giaoDich) async {
    // Lấy đơn đang lưu trong dữ liệu (bản mới nhất), không tin
    // cờ daChotCa trên đối tượng gọi truyền vào — đối tượng đó
    // có thể là bản cũ từ trước khi chốt ca.
    final trung = duLieu.giaoDich
        .where(
          (g) =>
              g.so == giaoDich.so &&
              khoaNgay(g.ngay) == khoaNgay(giaoDich.ngay),
        )
        .toList();
    if (trung.isEmpty) {
      return 'Không tìm thấy đơn ${giaoDich.soHieu}.';
    }
    final hienTai = trung.first;
    if (hienTai.daChotCa) {
      return 'Đơn ${hienTai.soHieu} đã chốt ca, không xóa được.';
    }
    if (hienTai.loai == 'MUA') {
      for (final d in hienTai.dong) {
        final co = duLieu.quy[d.tien] ?? 0;
        if (co < d.soTien) {
          return 'Không xóa được: quỹ ${d.tien} chỉ còn '
              '${dinhDangNgoaiTe(co, d.tien)}, không đủ hoàn '
              '${dinhDangNgoaiTe(d.soTien, d.tien)} của đơn này.';
        }
      }
    } else {
      // Xóa đơn BÁN: hoàn lại đúng tiền bán (tongKc) — tiền thối
      // không nằm trong quỹ nên không hoàn.
      final thuKc = hienTai.tongKc;
      final coKc = duLieu.quy['Kc'] ?? 0;
      if (coKc < thuKc) {
        return 'Không xóa được: quỹ Kč chỉ còn ${dinhDangKc(coKc.round())}, '
            'không đủ hoàn ${dinhDangKc(thuKc)} của đơn này.';
      }
    }
    // Đảo ngược đúng như lúc lưu (luuGiaoDich).
    if (hienTai.loai == 'MUA') {
      duLieu.quy['Kc'] = (duLieu.quy['Kc'] ?? 0) + hienTai.tongKc;
      for (final d in hienTai.dong) {
        duLieu.quy[d.tien] = (duLieu.quy[d.tien] ?? 0) - d.soTien;
      }
    } else {
      for (final d in hienTai.dong) {
        duLieu.quy[d.tien] = (duLieu.quy[d.tien] ?? 0) + d.soTien;
      }
      duLieu.quy['Kc'] = (duLieu.quy['Kc'] ?? 0) - hienTai.tongKc;
    }
    duLieu.giaoDich.removeWhere(
      (g) => g.so == hienTai.so && khoaNgay(g.ngay) == khoaNgay(hienTai.ngay),
    );
    await luu();
    return null;
  }

  /// Giao dịch trong 1 ngày (mới nhất lên trước).
  List<GiaoDich> giaoDichNgay(DateTime ngay) {
    final khoa = khoaNgay(ngay);
    final danhSach = duLieu.giaoDich
        .where((g) => khoaNgay(g.ngay) == khoa)
        .toList();
    danhSach.sort((a, b) => b.ngay.compareTo(a.ngay));
    return danhSach;
  }

  // ---------- Quỹ: nhập / rút ----------

  /// Nhập hoặc rút quỹ: nhân viên cũng làm được (chủ đưa tiền,
  /// nhân viên tự nhập số). Rút không được làm quỹ âm.
  /// Ghi lại lịch sử. Trả về lỗi hoặc null nếu ok.
  Future<String?> nhapRutQuy({
    required String loaiTien,
    required double soTien,
    required String chieu,
    required String lyDo,
  }) async {
    // Nhập/rút quỹ: nhân viên cũng làm được — chủ đưa tiền, nhân
    // viên tự nhập số lượng vào quỹ. Lịch sử ghi rõ giờ + tên
    // người làm để đối chiếu lúc chốt ca. Rút quá số còn vẫn chặn.
    // (Tỷ giá và chốt ca thì vẫn chỉ chủ mới được.)
    if (soTien <= 0) return 'Số tiền phải lớn hơn 0.';
    if (chieu == 'RUT') {
      final co = duLieu.quy[loaiTien] ?? 0;
      if (co < soTien) {
        final donVi = loaiTien == 'Kc' ? 'Kč' : loaiTien;
        return 'Quỹ $loaiTien chỉ còn ${nhomHangNghin(co.round())} $donVi, '
            'không rút được ${nhomHangNghin(soTien.round())} $donVi.';
      }
      duLieu.quy[loaiTien] = co - soTien;
    } else {
      duLieu.quy[loaiTien] = (duLieu.quy[loaiTien] ?? 0) + soTien;
    }
    duLieu.quyLichSu.add(
      QuyNhapXuat(
        ngay: DateTime.now(),
        loaiTien: loaiTien,
        soTien: soTien,
        chieu: chieu,
        lyDo: lyDo,
        nguoi: duLieu.nhanVien,
      ),
    );
    await luu();
    return null;
  }

  // ---------- Báo cáo + chốt ca (CHỈ CHỦ) ----------

  /// Tính báo cáo 1 ngày. Lãi = tổng (tỷ giá bán − tỷ giá mua) ×
  /// số ngoại tệ đã bán, tính theo tỷ giá lúc giao dịch.
  BaoCaoNgay baoCaoNgay(DateTime ngay) {
    final danhSach = giaoDichNgay(ngay);
    var muaVao = 0;
    var banRa = 0;
    var lai = 0.0;
    var daChot = false;
    final theoTien = <String, ({int muaVao, int banRa, double lai})>{};
    for (final tien in duLieu.cacMaTien) {
      theoTien[tien] = (muaVao: 0, banRa: 0, lai: 0);
    }
    for (final g in danhSach) {
      if (g.daChotCa) daChot = true;
      if (g.loai == 'MUA') {
        muaVao += g.tongKc;
      } else {
        banRa += g.tongKc;
        lai += g.lai;
      }
      for (final d in g.dong) {
        // Loại tiền đã xóa khỏi danh sách vẫn tính báo cáo.
        final cu = theoTien[d.tien] ?? (muaVao: 0, banRa: 0, lai: 0);
        if (g.loai == 'MUA') {
          theoTien[d.tien] = (
            muaVao: cu.muaVao + d.thanhTien,
            banRa: cu.banRa,
            lai: cu.lai,
          );
        } else {
          theoTien[d.tien] = (
            muaVao: cu.muaVao,
            banRa: cu.banRa + d.thanhTien,
            lai: cu.lai + d.lai,
          );
        }
      }
    }
    return BaoCaoNgay(
      ngay: ngay,
      muaVao: muaVao,
      banRa: banRa,
      lai: lai,
      soGiaoDich: danhSach.length,
      theoTien: theoTien,
      daChotCa: daChot,
    );
  }

  /// Chốt ca ngày đã chọn: đánh dấu các giao dịch ngày đó đã chốt.
  /// CHỈ CHỦ mới được. Trả về lỗi hoặc null nếu ok.
  Future<String?> chotCa(DateTime ngay) async {
    final danhSach = giaoDichNgay(ngay);
    if (danhSach.isEmpty) return 'Ngày này chưa có giao dịch nào.';
    for (var i = 0; i < duLieu.giaoDich.length; i++) {
      final g = duLieu.giaoDich[i];
      if (khoaNgay(g.ngay) == khoaNgay(ngay) && !g.daChotCa) {
        duLieu.giaoDich[i] = g.copyWith(daChotCa: true);
      }
    }
    await luu();
    return null;
  }

  // ---------- Thêm / xóa / đổi thứ tự loại tiền ----------

  /// Thêm loại tiền mới kèm tỉ giá mua/bán. Trả lỗi hoặc null.
  Future<String?> themLoaiTien(LoaiTien loai, double mua, double ban) async {
    final ma = loai.ma.trim().toUpperCase();
    if (ma.isEmpty) return 'Chưa nhập mã tiền.';
    if (duLieu.cacMaTien.contains(ma)) return 'Đã có loại tiền $ma rồi.';
    if (mua <= 0 || ban <= 0) return 'Tỷ giá $ma phải lớn hơn 0.';
    if (ban <= mua) return 'Giá bán $ma phải lớn hơn giá mua.';
    loai.ma = ma;
    if (loai.ten.trim().isEmpty) loai.ten = ma;
    if (loai.soLuong < 1) loai.soLuong = 1;
    duLieu.loaiTien.add(loai);
    duLieu.tyGia[ma] = TyGiaTien(mua: mua, ban: ban);
    duLieu.quy.putIfAbsent(ma, () => 0);
    await luu();
    return null;
  }

  /// Xóa loại tiền khỏi danh sách (tỉ giá/quỹ/giao dịch cũ giữ
  /// nguyên trong dữ liệu, chỉ không hiện/đổi nữa).
  Future<String?> xoaLoaiTien(String ma) async {
    if (duLieu.loaiTien.length <= 1) {
      return 'Phải giữ ít nhất 1 loại tiền.';
    }
    duLieu.loaiTien.removeWhere((t) => t.ma == ma);
    await luu();
    return null;
  }

  /// Đổi thứ tự loại tiền lên/xuống 1 nấc (thứ tự trên bảng tivi).
  Future<void> doiThuTuLoaiTien(int chiSo, int huong) async {
    final dich = chiSo + huong;
    if (chiSo < 0 ||
        chiSo >= duLieu.loaiTien.length ||
        dich < 0 ||
        dich >= duLieu.loaiTien.length) {
      return;
    }
    final tam = duLieu.loaiTien[chiSo];
    duLieu.loaiTien[chiSo] = duLieu.loaiTien[dich];
    duLieu.loaiTien[dich] = tam;
    await luu();
  }

  // ---------- Cài đặt ----------

  Future<void> luuTenCuaHang(String ten) async {
    duLieu.tenCuaHang = ten.trim().isEmpty ? duLieu.tenCuaHang : ten.trim();
    await luu();
  }

  Future<void> luuNhanVien(String ten) async {
    duLieu.nhanVien = ten.trim().isEmpty ? duLieu.nhanVien : ten.trim();
    await luu();
  }

  Future<void> luuMayInMacDinh(String? url, String? ten) async {
    duLieu.mayInUrl = url;
    duLieu.mayInTen = ten;
    await luu();
  }

  Future<void> luuBangGia(CaiDatBangGia bangGia) async {
    duLieu.bangGia = bangGia;
    await luu();
  }

  Future<void> luuThongTinPhieu(ThongTinPhieu thongTin) async {
    duLieu.thongTinPhieu = thongTin;
    await luu();
  }

  /// Bật/tắt chiếu bảng giá lên tivi. Trả lỗi hoặc null.
  Future<String?> batTatChieuBangGia() async {
    if (chieu.dangChieu) {
      chieu.tat();
      return null;
    }
    final tep = await kho.tepDuLieu;
    return chieu.bat(tep.path);
  }
}
