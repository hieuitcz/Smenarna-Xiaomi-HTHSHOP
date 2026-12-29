// Test vẽ phiếu + báo cáo PDF (dùng font LiberationSans đóng gói).
// Chạy: flutter test
import 'dart:io';

import 'package:doi_tien_bang_gia/dieu_khien.dart';
import 'package:doi_tien_bang_gia/dinh_dang.dart';
import 'package:doi_tien_bang_gia/in_phieu.dart';
import 'package:doi_tien_bang_gia/kho_du_lieu.dart';
import 'package:doi_tien_bang_gia/mo_hinh.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';

void main() {
  // Vẽ PDF dùng rootBundle để tải font — cần binding đã khởi tạo.
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Vẽ phiếu MUA 80mm ra PDF không rỗng', () async {
    final duLieu = DuLieu.macDinh();
    final giaoDich = GiaoDich(
      so: 1,
      ngay: DateTime(2026, 11, 21, 10, 0),
      loai: 'MUA',
      dong: const [
        DongGiaoDich(tien: 'EUR', soTien: 200, tyGia: 22, tyGiaMua: 22),
        DongGiaoDich(tien: 'GBP', soTien: 100, tyGia: 24, tyGiaMua: 24),
      ],
      nhanVien: 'Hiếu Lê',
      tenKhach: 'Josef Duba',
    );
    final pdf = await vePhieuPdf(duLieu, giaoDich);
    expect(pdf.isNotEmpty, isTrue);
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
  });

  test('Vẽ phiếu BÁN 80mm đầy đủ thông tin khách ra PDF không rỗng', () async {
    final duLieu = DuLieu.macDinh();
    final giaoDich = GiaoDich(
      so: 66,
      ngay: DateTime(2026, 11, 21, 10, 5),
      loai: 'BAN',
      dong: const [
        DongGiaoDich(tien: 'EUR', soTien: 100, tyGia: 27, tyGiaMua: 22),
      ],
      khachDua: 3000,
      nhanVien: 'Hiếu Lê',
      tenKhach: 'Nguyễn Văn Rất Dài Tên Khách Hàng',
      loaiGiayTo: 'Občanský průkaz',
      soGiayTo: '123123123',
      hanGiayTo: '7.11.2028',
      quocGia: 'Česká republika',
    );
    final pdf = await vePhieuPdf(duLieu, giaoDich);
    expect(pdf.isNotEmpty, isTrue);
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
  });

  test('Phiếu 80mm: các dòng dài nhất vừa khổ 66mm (không mất chữ phải)', () {
    // Nhãn trái + giá trị phải + khoảng cách 4pt, cỡ 9 (dòng chữ ký 8).
    // Dùng đúng chuỗi phiếu vẽ ra (qua hàm định dạng thật).
    // Khổ trang mới 72mm, lề 3mm mỗi bên → nội dung 66mm.
    expect(rongPhieu80Pt, 66 * PdfPageFormat.mm);
    double rongDong(
      String trai,
      String phai, {
      bool dam = false,
      double coChu = 9,
    }) =>
        uocLuongRongChu(trai, coChu, dam: dam) +
        4 +
        uocLuongRongChu(phai, coChu, dam: dam);
    final ngay = DateTime(2026, 11, 21, 10, 0);
    final dongCanKiem = <double>[
      rongDong('Số phiếu / Doklad:', '2026-001'),
      rongDong('Ngày / Datum:', dinhDangNgayGio(ngay)),
      rongDong('Nhân viên:', 'Hiếu Lê'),
      rongDong('Loại / Druh:', 'MUA / Nákup valut'),
      rongDong('Loại / Druh:', 'BÁN / Prodej valut'),
      rongDong('Khách / Zákazník:', 'Josef Duba'),
      // Tên khách rất dài không cần vừa 1 dòng: giá trị phải trong
      // dongChu bọc bằng Expanded nên tự xuống dòng, không mất chữ.
      // (Phiếu BÁN ở test trên đã vẽ tên dài thật và render ra PDF.)
      rongDong('Tổng / Celkem:', dinhDangKc(6800), dam: true),
      rongDong('Khách nhận / K výplatě:', dinhDangKc(6800), dam: true),
      rongDong('Khách trả / K příjmu:', dinhDangKc(2700), dam: true),
      rongDong('Khách đưa / Placeno:', dinhDangKc(3000)),
      rongDong('Trả lại / K vrácení:', dinhDangKc(300)),
      rongDong('Khách nhận:', dinhDangNgoaiTe(100, 'EUR'), dam: true),
      rongDong('Chữ ký khách / Podpis:', '..................', coChu: 8),
    ];
    for (final rong in dongCanKiem) {
      expect(rong, lessThanOrEqualTo(rongPhieu80Pt));
    }
    // Dòng loại cũ (có "— WE BUY/SELL") chiếm tới ~192pt, vượt cả
    // khổ an toàn mới 66mm = 187,09pt — cộng với khổ trang cũ 80mm
    // (driver in 100% đẩy nội dung sang phải) nên máy cắt mất chữ
    // bên phải. Dòng mới rút gọn còn thừa nhiều hơn.
    final rongDongCu = rongDong('Loại / Druh:', 'MUA — WE BUY / Nákup valut');
    expect(rongDongCu, greaterThan(rongPhieu80Pt));
    expect(
      rongDong('Loại / Druh:', 'MUA / Nákup valut'),
      lessThanOrEqualTo(rongPhieu80Pt - 10),
    );
  });

  test('Vẽ báo cáo ngày A4 + CSV không rỗng', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();
    final baoCao = dk.baoCaoNgay(DateTime(2026, 11, 21));
    final pdf = await veBaoCaoNgayPdf(
      dk.duLieu,
      DateTime(2026, 11, 21),
      baoCao,
    );
    expect(pdf.isNotEmpty, isTrue);
    final csv = veBaoCaoNgayCsv(dk.duLieu, DateTime(2026, 11, 21), baoCao);
    expect(csv.contains('Bao cao ngay'), isTrue);
    expect(csv.contains('So phieu'), isTrue);
    await tam.delete(recursive: true);
  });
}
