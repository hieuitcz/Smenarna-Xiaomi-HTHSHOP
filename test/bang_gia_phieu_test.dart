// Test bảng giá tivi + phiếu in mẫu FORTIA + nhập dữ liệu cũ.
import 'dart:convert';
import 'dart:io';

import 'package:doi_tien_bang_gia/bang_gia_logic.dart';
import 'package:doi_tien_bang_gia/in_escpos.dart';
import 'package:doi_tien_bang_gia/in_phieu.dart';
import 'package:doi_tien_bang_gia/kho_du_lieu.dart';
import 'package:doi_tien_bang_gia/mo_hinh.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Phiếu mẫu FORTIA: định dạng tiền/ngày/giờ/tiêu đề', () {
    expect(dinhDangTienPhieu(1100), '1 100,00');
    expect(dinhDangTienPhieu(22), '22,00');
    expect(dinhDangTienPhieu(0), '0,00');
    expect(dinhDangSoLuongPhieu(50), '50');
    expect(dinhDangSoLuongPhieu(50.5), '50,50');
    expect(ngayPhieu(DateTime(2026, 12, 27)), '27.12.2026');
    expect(gioPhieu(DateTime(2026, 12, 27, 11, 3, 2)), '11:03:02');
    expect(tieuDePhieu('MUA'), 'Nákupní odpočet / Receipt - buy');
    expect(tieuDePhieu('BAN'), 'Prodejní odpočet / Receipt - sell');
  });

  test('Phiếu mẫu ảnh: 50 EUR x 22,00 = 1 100,00, zaokr. 0,00', () {
    final giaoDich = GiaoDich(
      so: 32,
      ngay: DateTime(2026, 12, 27, 11, 3, 2),
      loai: 'MUA',
      dong: const [
        DongGiaoDich(tien: 'EUR', soTien: 50, tyGia: 22, tyGiaMua: 22),
      ],
      nhanVien: 'Monika',
    );
    expect(giaoDich.tongKc, 1100);
    expect(tinhZaokrouhleni(giaoDich), 0);
  });

  test('Thông tin phiếu mặc định đúng ảnh mẫu', () {
    final tt = ThongTinPhieu();
    expect(tt.congTy, 'HTH SHOP s.r.o.');
    expect(tt.diaChiCongTy, 'Mezibranská 1482/11');
    expect(tt.maSoThue, '05105846');
    expect(tt.chiNhanh, 'Směnárna HTH SHOP s.r.o.');
    expect(tt.diaChiChiNhanh, 'Celetná 558/12');
    expect(tt.email, 'jangnara2012@gmail.com');
    expect(tt.dienThoai, '+420 774 442 868');
  });

  test('Bảng giá lấy tỉ giá EUR/USD/GBP/CHF từ dữ liệu Đổi tiền', () {
    final duLieu = DuLieu.macDinh();
    duLieu.tyGia['EUR'] = const TyGiaTien(mua: 23, ban: 24.44);
    final bang = AppSettings.tuDuLieu(duLieu);
    expect(bang.currencies.map((c) => c.code), ['EUR', 'USD', 'GBP', 'CHF']);
    expect(bang.currencies.first.buy, 23);
    expect(bang.currencies.first.sell, 24.44);
    expect(bang.currencies.last.name, 'Švýcarský frank');
    expect(bang.companyName, 'HTH SHOP s.r.o.');
    expect(bang.companyId, '05105846');
  });

  test('Bảng giá không loại tiền vẫn hiện 4 loại mặc định, không đen', () {
    final duLieu = DuLieu.macDinh();
    duLieu.loaiTien = [];
    final bang = AppSettings.tuDuLieu(duLieu);
    expect(bang.currencies.map((c) => c.code), ['EUR', 'USD', 'GBP', 'CHF']);
  });

  test('Cài đặt bảng giá + phiếu lưu/đọc JSON không mất', () {
    final duLieu = DuLieu.macDinh();
    duLieu.thongTinPhieu.congTy = 'CONG TY ABC';
    duLieu.bangGia.manChieu = '2';
    duLieu.bangGia.tuDongChieu = true;
    duLieu.thongTinPhieu.chiNhanh = 'Směnárna ABC';
    final docLai = DuLieu.fromJson(
      jsonDecode(jsonEncode(duLieu.toJson())) as Map<String, dynamic>,
    );
    expect(docLai.thongTinPhieu.congTy, 'CONG TY ABC');
    expect(AppSettings.tuDuLieu(docLai).companyName, 'CONG TY ABC');
    expect(docLai.bangGia.manChieu, '2');
    expect(docLai.bangGia.tuDongChieu, isTrue);
    expect(docLai.thongTinPhieu.chiNhanh, 'Směnárna ABC');
    expect(docLai.tyGia['CHF']!.mua, 25.02);
  });

  test('Lần mở đầu nhập dữ liệu app Đổi tiền cũ, file cũ giữ nguyên', () async {
    final goc = await Directory.systemTemp.createTemp('dtbg-test');
    final thuMucMoi = Directory('${goc.path}/Doi Tien Bang Gia');
    final thuMucCu = Directory('${goc.path}/Doi tien HTHSHOP');
    await thuMucCu.create(recursive: true);
    final cu = DuLieu.macDinh();
    cu.tyGia['EUR'] = const TyGiaTien(mua: 21, ban: 26);
    cu.quy['Kc'] = 5000;
    final tepCu = File('${thuMucCu.path}/doi-tien.json');
    await tepCu.writeAsString(jsonEncode(cu.toJson()));
    final noiDungCu = await tepCu.readAsString();

    final kho = KhoDuLieu(thuMucGhiDe: thuMucMoi);
    final duLieu = await kho.docDuLieu();
    expect(duLieu.tyGia['EUR']!.mua, 21);
    expect(duLieu.quy['Kc'], 5000);
    // File mới đã được tạo, file cũ không bị đụng.
    expect(
      await File('${thuMucMoi.path}/doi-tien-bang-gia.json').exists(),
      isTrue,
    );
    expect(await tepCu.readAsString(), noiDungCu);
    await goc.delete(recursive: true);
  });

  test('Cashier: phiếu trống tên thì lấy tên nhân viên trong Cài đặt', () {
    final duLieu = DuLieu.macDinh()..nhanVien = 'Monika';
    GiaoDich phieu(String nhanVien) => GiaoDich(
      so: 1,
      ngay: DateTime(2026, 12, 29),
      loai: 'MUA',
      dong: const [
        DongGiaoDich(tien: 'EUR', soTien: 50, tyGia: 22, tyGiaMua: 22),
      ],
      nhanVien: nhanVien,
    );
    expect(tenCashier(duLieu, phieu('')), 'Monika');
    expect(tenCashier(duLieu, phieu('Hiếu Lê')), 'Hiếu Lê');
  });

  test(
    'Phiếu đủ điều khoản dài: chia trang 297mm, không 1 trang vô hạn',
    () async {
      final duLieu = DuLieu.macDinh()..nhanVien = 'Monika';
      final pdf = await vePhieuPdf(
        duLieu,
        GiaoDich(
          so: 32,
          ngay: DateTime(2026, 12, 27, 11, 3, 2),
          loai: 'MUA',
          dong: const [
            DongGiaoDich(tien: 'EUR', soTien: 50, tyGia: 22, tyGiaMua: 22),
          ],
          nhanVien: '',
        ),
      );
      // Mỗi trang 1 MediaBox; phiếu ~455mm phải ra 2 trang 297mm để
      // máy in nhiệt in tiếp phần tiếng Anh + cashier, không cắt.
      final soTrang = 'MediaBox'.allMatches(String.fromCharCodes(pdf)).length;
      expect(soTrang, greaterThanOrEqualTo(2));
    },
  );

  test('ESC/POS: phiếu đủ Séc + Anh + cashier, dòng vừa bề rộng font', () {
    final duLieu = DuLieu.macDinh()..nhanVien = 'Monika';
    final dong = dongPhieuEscPos(
      duLieu,
      GiaoDich(
        so: 32,
        ngay: DateTime(2026, 12, 27, 11, 3, 2),
        loai: 'MUA',
        dong: const [
          DongGiaoDich(tien: 'EUR', soTien: 50, tyGia: 22, tyGiaMua: 22),
        ],
        nhanVien: '',
      ),
    );
    for (final d in dong) {
      expect(
        d.noiDung.length,
        lessThanOrEqualTo(d.nho ? rongPhieuEscPosNho : rongPhieuEscPos),
        reason: d.noiDung,
      );
    }
    // Điều khoản cỡ 6.5 (font B), căn đều 2 mép: dòng đầu đoạn
    // dài đủ 64 ký tự, không đậm.
    final dongDieuKhoan = dong.firstWhere(
      (d) => d.noiDung.startsWith('1.') && d.noiDung.contains('Zákazník'),
    );
    expect(dongDieuKhoan.noiDung.length, rongPhieuEscPosNho);
    expect(dongDieuKhoan.nho, isTrue);
    expect(dongDieuKhoan.dam, isFalse);
    expect(canDeuHaiBen('a bb ccc', 12).length, 12);
    expect(canDeuHaiBen('mot', 20), 'mot');
    // Gộp khoảng trắng căn đều để kiểm tra nội dung chữ.
    final chu = dong
        .map((d) => d.noiDung)
        .join('\n')
        .replaceAll(RegExp(r' +'), ' ');
    expect(chu, contains('Nákupní odpočet / Receipt - buy'));
    expect(chu, contains('číslo / No.: 32'));
    // Tiêu đề + số hoá đơn to gấp đôi thân phiếu (anh chốt
    // 29.12.2026); chỉ dòng số hoá đơn đậm.
    final dongTieuDe = dong.firstWhere(
      (d) => d.noiDung == 'Nákupní odpočet / Receipt - buy',
    );
    final dongSo = dong.firstWhere((d) => d.noiDung == 'číslo / No.: 32');
    expect(dongTieuDe.caoGapDoi, isTrue);
    expect(dongTieuDe.dam, isFalse);
    expect(dongSo.caoGapDoi, isTrue);
    expect(dongSo.dam, isTrue);
    expect(chu, contains('1 EUR'));
    expect(chu, contains('1 100,00'));
    expect(chu, contains('Více na webu: www.cnb.cz/exchange'));
    expect(chu, contains('1. The Customer may withdraw'));
    expect(chu, contains('6. The Customer withdraws'));
    expect(chu, contains('More on the website: www.cnb.cz/exchange'));
    expect(chu, contains('vystavil / cashier: Monika'));
    // Thứ tự: Séc trước, Anh sau, cashier cuối cùng.
    expect(
      chu.indexOf('Více na webu'),
      lessThan(chu.indexOf('1. The Customer')),
    );
    expect(
      chu.indexOf('More on the website'),
      lessThan(chu.indexOf('vystavil / cashier')),
    );
  });

  test('ESC/POS: mã CP852 dấu Séc + lệnh khởi tạo/cắt giấy', () {
    expect(maHoaCp852('č'), [0x9F]);
    expect(maHoaCp852('ěščřžýáíéů'), [
      0xD8,
      0xE7,
      0x9F,
      0xFD,
      0xA7,
      0xEC,
      0xA0,
      0xA1,
      0x82,
      0x85,
    ]);
    final bytes = escPosTuDongPhieu(const [DongPhieu('čistá částka')]);
    // ESC @, FS . (tắt Hán tự), ESC t 18 (CP852).
    expect(bytes.sublist(0, 7), [0x1B, 0x40, 0x1C, 0x2E, 0x1B, 0x74, 18]);
    expect(bytes.sublist(bytes.length - 4), [0x1D, 0x56, 65, 0]);
  });
}
