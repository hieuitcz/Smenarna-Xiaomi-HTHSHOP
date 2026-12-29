// Test thêm/xóa/đổi thứ tự loại tiền: loại mới có tỉ giá, hiện
// trên bảng tivi, dữ liệu cũ (chưa có loaiTien) vẫn đọc được.
import 'dart:convert';
import 'dart:io';

import 'package:doi_tien_bang_gia/bang_gia_logic.dart';
import 'package:doi_tien_bang_gia/dieu_khien.dart';
import 'package:doi_tien_bang_gia/kho_du_lieu.dart';
import 'package:doi_tien_bang_gia/mo_hinh.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mặc định 4 loại EUR/USD/GBP/CHF đúng thứ tự bảng', () {
    final duLieu = DuLieu.macDinh();
    expect(duLieu.cacMaTien, ['EUR', 'USD', 'GBP', 'CHF']);
  });

  test('file cũ chưa có loaiTien vẫn đọc được, mã lạ tự vào danh sách', () {
    final duLieu = DuLieu.fromJson({
      'tyGia': {
        'EUR': {'mua': 23, 'ban': 24.5},
        'PLN': {'mua': 5.5, 'ban': 6.1},
      },
      'quy': {'Kc': 1000},
    });
    expect(duLieu.cacMaTien, containsAll(['EUR', 'USD', 'GBP', 'CHF', 'PLN']));
    expect(duLieu.tyGia['PLN']!.mua, 5.5);
    expect(duLieu.quy['PLN'], 0);
  });

  test('thêm loại tiền: có tỉ giá, lên bảng tivi, lưu/đọc lại còn', () async {
    final tam = await Directory.systemTemp.createTemp('smenarna-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();
    final mau = mauTheoMa('JPY')!;
    expect(mau.amount, 100);
    expect(
      await dk.themLoaiTien(
        LoaiTien(
          ma: mau.code,
          ten: mau.name,
          soLuong: mau.amount,
          co: mau.flag,
        ),
        14.5,
        15.9,
      ),
      isNull,
    );
    expect(dk.duLieu.cacMaTien.last, 'JPY');
    expect(dk.tyGiaCua('JPY', 'MUA'), 14.5);
    final bang = AppSettings.tuDuLieu(dk.duLieu);
    final jpy = bang.currencies.last;
    expect(jpy.code, 'JPY');
    expect(jpy.amount, 100);
    expect(jpy.buy, 14.5);
    // Thêm trùng mã thì báo lỗi.
    expect(
      await dk.themLoaiTien(LoaiTien(ma: 'JPY', ten: 'x'), 1, 2),
      isNotNull,
    );
    // Đọc lại từ file vẫn còn JPY.
    final dk2 = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk2.tai();
    expect(dk2.duLieu.cacMaTien, contains('JPY'));
    await tam.delete(recursive: true);
  });

  test('đổi thứ tự + xóa loại tiền, giữ ít nhất 1 loại', () async {
    final tam = await Directory.systemTemp.createTemp('smenarna-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();
    await dk.doiThuTuLoaiTien(3, -1); // CHF lên trước GBP
    expect(dk.duLieu.cacMaTien, ['EUR', 'USD', 'CHF', 'GBP']);
    expect(await dk.xoaLoaiTien('GBP'), isNull);
    expect(dk.duLieu.cacMaTien, ['EUR', 'USD', 'CHF']);
    // JSON vòng tròn không mất danh sách.
    final docLai = DuLieu.fromJson(
      jsonDecode(jsonEncode(dk.duLieu.toJson())) as Map<String, dynamic>,
    );
    expect(docLai.cacMaTien, ['EUR', 'USD', 'CHF']);
    await tam.delete(recursive: true);
  });

  test('mẫu loại tiền có sẵn đủ 16 loại, JPY/HUF số lượng 100', () {
    expect(mauLoaiTien.length, 16);
    expect(mauTheoMa('huf')!.amount, 100);
    expect(mauTheoMa('XXX'), isNull);
  });
}
