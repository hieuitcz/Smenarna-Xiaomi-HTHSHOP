// Test số học + quỹ + quyền của app đổi tiền.
// Chạy: flutter test
import 'dart:convert';
import 'dart:io';

import 'package:doi_tien_bang_gia/dieu_khien.dart';
import 'package:doi_tien_bang_gia/dinh_dang.dart';
import 'package:doi_tien_bang_gia/kho_du_lieu.dart';
import 'package:doi_tien_bang_gia/mo_hinh.dart';
import 'package:flutter_test/flutter_test.dart';

GiaoDich _giaoDichMua() => GiaoDich(
  so: 1,
  ngay: DateTime(2026, 11, 21, 10, 0),
  loai: 'MUA',
  dong: const [
    DongGiaoDich(tien: 'EUR', soTien: 200, tyGia: 22, tyGiaMua: 22),
    DongGiaoDich(tien: 'GBP', soTien: 100, tyGia: 24, tyGiaMua: 24),
  ],
  nhanVien: 'Hiếu Lê',
);

GiaoDich _giaoDichBan() => GiaoDich(
  so: 2,
  ngay: DateTime(2026, 11, 21, 10, 5),
  loai: 'BAN',
  dong: const [DongGiaoDich(tien: 'EUR', soTien: 100, tyGia: 27, tyGiaMua: 22)],
  khachDua: 3000,
  nhanVien: 'Hiếu Lê',
);

void main() {
  test('Thành tiền MUA: 200 EUR x 22 + 100 GBP x 24 = 6 800 Kč', () {
    expect(tinhThanhTien(200, 22), 4400);
    expect(tinhThanhTien(100, 24), 2400);
    expect(_giaoDichMua().tongKc, 6800);
  });

  test('BÁN: 100 EUR x 27 = 2 700 Kč, khách đưa 3 000 trả lại 300', () {
    final g = _giaoDichBan();
    expect(g.tongKc, 2700);
    expect(g.traLai, 300);
    expect(tinhTraLai(3000, 2700), 300);
    expect(tinhTraLai(2000, 2700), 0);
  });

  test('Lãi BÁN: 100 EUR x (27 - 22) = 500 Kč; MUA không có lãi', () {
    expect(_giaoDichBan().lai, 500);
    expect(_giaoDichMua().lai, 0);
  });

  test('Đọc số tiền kiểu Séc', () {
    expect(docSoTien('1 000'), 1000);
    expect(docSoTien('100,5'), 100.5);
    expect(docSoTien('abc'), isNull);
  });

  test('Định dạng tiền kiểu Séc', () {
    expect(dinhDangKc(6800), '6 800 Kč');
    expect(dinhDangNgoaiTe(100, 'EUR'), '100 EUR');
  });

  test('DuLieu mới tạo: quỹ 0 hết, không điền sẵn số nào', () {
    final duLieu = DuLieu.macDinh();
    expect(duLieu.quy['Kc'], 0);
    expect(duLieu.quy['EUR'], 0);
    expect(duLieu.quy['USD'], 0);
    expect(duLieu.quy['GBP'], 0);
  });

  test('Quỹ mặc định bằng 0, không còn số mẫu', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();
    expect(dk.duLieu.quy['Kc'], 0);
    expect(dk.duLieu.quy['EUR'], 0);
    expect(dk.duLieu.quy['USD'], 0);
    expect(dk.duLieu.quy['GBP'], 0);
    await tam.delete(recursive: true);
  });

  test('File cũ đúng số quỹ mẫu + chưa giao dịch thì đọc lại về 0', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    final cu = DuLieu.macDinh();
    cu.quy = {'Kc': 186500, 'EUR': 1850, 'USD': 1240, 'GBP': 620};
    await File(
      '${tam.path}/doi-tien.json',
    ).writeAsString(jsonEncode(cu.toJson()));
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();
    expect(dk.duLieu.quy['Kc'], 0);
    expect(dk.duLieu.quy['EUR'], 0);
    expect(dk.duLieu.quy['USD'], 0);
    expect(dk.duLieu.quy['GBP'], 0);
    await tam.delete(recursive: true);
  });

  test(
    'File cũ đúng số quỹ mẫu nhưng đã có giao dịch thì giữ nguyên',
    () async {
      final tam = await Directory.systemTemp.createTemp('doi-tien-test');
      final cu = DuLieu.macDinh();
      cu.quy = {'Kc': 186500, 'EUR': 1850, 'USD': 1240, 'GBP': 620};
      cu.giaoDich = [_giaoDichMua()];
      await File(
        '${tam.path}/doi-tien.json',
      ).writeAsString(jsonEncode(cu.toJson()));
      final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
      await dk.tai();
      expect(dk.duLieu.quy['Kc'], 186500);
      expect(dk.duLieu.quy['EUR'], 1850);
      await tam.delete(recursive: true);
    },
  );

  test('Mở file cũ: trừ 1 lần tiền thối đã cộng thừa vào quỹ Kč', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    // File cũ ghi theo cách tính trước đây: đơn BÁN 100 EUR, khách
    // đưa 3 000, quỹ Kč đã cộng cả 3 000 thay vì chỉ 2 700.
    final cu = DuLieu.macDinh();
    cu.quy = {'Kc': 3000, 'EUR': 400, 'USD': 0, 'GBP': 0};
    cu.giaoDich = [_giaoDichBan()];
    await File(
      '${tam.path}/doi-tien.json',
    ).writeAsString(jsonEncode(cu.toJson()));
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();
    // Trừ đúng 300 tiền thối, quỹ còn 2 700; ghi 1 dòng lịch sử.
    expect(dk.duLieu.quy['Kc'], 2700);
    expect(dk.duLieu.quy['EUR'], 400);
    expect(dk.duLieu.daSuaLechThoiLai, isTrue);
    expect(dk.duLieu.quyLichSu.length, 1);
    expect(dk.duLieu.quyLichSu.first.chieu, 'RUT');
    expect(dk.duLieu.quyLichSu.first.soTien, 300);
    expect(dk.duLieu.quyLichSu.first.lyDo, contains('thối'));
    // Mở lại lần nữa không trừ thêm lần 2.
    await dk.tai();
    expect(dk.duLieu.quy['Kc'], 2700);
    expect(dk.duLieu.quyLichSu.length, 1);
    await tam.delete(recursive: true);
  });

  test('Quỹ cập nhật đúng chiều khi MUA và BÁN', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();

    // Quỹ bắt đầu 0 nên phải nhập quỹ thật trước mới đổi được tiền.
    await dk.datPinChu('1234');
    expect(dk.dangNhapChu('1234'), isTrue);
    expect(
      await dk.nhapRutQuy(
        loaiTien: 'Kc',
        soTien: 10000,
        chieu: 'NHAP',
        lyDo: 'test',
      ),
      isNull,
    );
    expect(
      await dk.nhapRutQuy(
        loaiTien: 'EUR',
        soTien: 500,
        chieu: 'NHAP',
        lyDo: 'test',
      ),
      isNull,
    );
    expect(
      await dk.nhapRutQuy(
        loaiTien: 'GBP',
        soTien: 500,
        chieu: 'NHAP',
        lyDo: 'test',
      ),
      isNull,
    );

    var loi = await dk.luuGiaoDich(_giaoDichMua());
    expect(loi, isNull);
    expect(dk.duLieu.quy['Kc'], 10000 - 6800);
    expect(dk.duLieu.quy['EUR'], 500 + 200);
    expect(dk.duLieu.quy['GBP'], 500 + 100);

    loi = await dk.luuGiaoDich(_giaoDichBan());
    expect(loi, isNull);
    expect(dk.duLieu.quy['EUR'], 500 + 200 - 100);
    // BÁN chỉ cộng tiền bán 2 700, không cộng tiền khách đưa 3 000.
    expect(dk.duLieu.quy['Kc'], 10000 - 6800 + 2700);
    await tam.delete(recursive: true);
  });

  test('Quỹ không đủ thì báo thiếu và không lưu', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();
    final giaoDichLon = GiaoDich(
      so: 1,
      ngay: DateTime.now(),
      loai: 'BAN',
      dong: const [
        DongGiaoDich(tien: 'EUR', soTien: 99999, tyGia: 27, tyGiaMua: 22),
      ],
      nhanVien: 'Hiếu Lê',
    );
    final loi = await dk.luuGiaoDich(giaoDichLon);
    expect(loi, isNotNull);
    expect(loi, contains('thiếu'));
    expect(dk.duLieu.giaoDich, isEmpty);
    expect(dk.duLieu.quy['EUR'], 0);
    await tam.delete(recursive: true);
  });

  test('Rút quỹ quá số còn thì không cho rút', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();
    // Nhân viên cũng nhập/rút quỹ được (chủ đưa tiền, nhân viên
    // tự nhập số) — nhưng rút quá số còn thì vẫn chặn.
    expect(
      await dk.nhapRutQuy(
        loaiTien: 'GBP',
        soTien: 100,
        chieu: 'NHAP',
        lyDo: 'test',
      ),
      isNull,
    );
    expect(dk.duLieu.quy['GBP'], 100);
    final loi = await dk.nhapRutQuy(
      loaiTien: 'GBP',
      soTien: 99999,
      chieu: 'RUT',
      lyDo: 'test',
    );
    expect(loi, isNotNull);
    expect(dk.duLieu.quy['GBP'], 100);
    await tam.delete(recursive: true);
  });

  test('Nhân viên nhập/rút quỹ được, lịch sử ghi tên người làm', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();
    // Nhân viên full quyền, không khóa PIN.
    expect(dk.laChu, isTrue);
    await dk.luuNhanVien('Hiếu Lê');
    expect(
      await dk.nhapRutQuy(
        loaiTien: 'Kc',
        soTien: 50000,
        chieu: 'NHAP',
        lyDo: 'Nạp đầu ca',
      ),
      isNull,
    );
    expect(
      await dk.nhapRutQuy(
        loaiTien: 'Kc',
        soTien: 20000,
        chieu: 'RUT',
        lyDo: 'Nộp chủ',
      ),
      isNull,
    );
    expect(dk.duLieu.quy['Kc'], 30000);
    // Lịch sử ghi đủ 2 dòng, kèm tên nhân viên để chủ đối chiếu.
    expect(dk.duLieu.quyLichSu.length, 2);
    expect(dk.duLieu.quyLichSu[0].nguoi, 'Hiếu Lê');
    expect(dk.duLieu.quyLichSu[1].chieu, 'RUT');
    // Full quyền: tỷ giá và chốt ca làm được luôn.
    expect(await dk.luuTyGia(tyGiaMacDinh()), isNull);
    await tam.delete(recursive: true);
  });

  test('Rút tất cả quỹ: rút hết 4 loại về 0, ghi đủ 4 dòng lịch sử', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();
    await dk.datPinChu('1234');
    expect(dk.dangNhapChu('1234'), isTrue);
    // Nạp quỹ 4 loại (USD để 0 để kiểm tra loại 0 bị bỏ qua).
    for (final (tien, so) in [
      ('Kc', 50000.0),
      ('EUR', 800.0),
      ('GBP', 300.0),
    ]) {
      expect(
        await dk.nhapRutQuy(
          loaiTien: tien,
          soTien: so,
          chieu: 'NHAP',
          lyDo: 'test',
        ),
        isNull,
      );
    }
    // Rút tất cả: rút lần lượt từng loại còn > 0 về đúng số quỹ
    // (đúng logic nút "Rút tất cả" trên màn Quỹ).
    for (final tien in ['Kc', 'EUR', 'USD', 'GBP']) {
      final so = dk.duLieu.quy[tien] ?? 0;
      if (so <= 0) continue;
      expect(
        await dk.nhapRutQuy(
          loaiTien: tien,
          soTien: so,
          chieu: 'RUT',
          lyDo: 'Rut tat ca',
        ),
        isNull,
      );
    }
    expect(dk.duLieu.quy['Kc'], 0);
    expect(dk.duLieu.quy['EUR'], 0);
    expect(dk.duLieu.quy['USD'], 0);
    expect(dk.duLieu.quy['GBP'], 0);
    // 3 dòng nhập + 3 dòng rút (USD 0 nên không có dòng rút).
    final rut = dk.duLieu.quyLichSu.where((q) => q.chieu == 'RUT').toList();
    expect(rut.length, 3);
    expect(rut.map((q) => q.loaiTien).toSet(), {'Kc', 'EUR', 'GBP'});
    await tam.delete(recursive: true);
  });

  test('Xóa đơn MUA nhầm: quỹ trở lại như trước', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();
    await dk.nhapRutQuy(
      loaiTien: 'Kc',
      soTien: 10000,
      chieu: 'NHAP',
      lyDo: 'test',
    );
    await dk.nhapRutQuy(
      loaiTien: 'EUR',
      soTien: 500,
      chieu: 'NHAP',
      lyDo: 'test',
    );
    final mua = _giaoDichMua();
    expect(await dk.luuGiaoDich(mua), isNull);
    expect(dk.duLieu.quy['Kc'], 10000 - 6800);
    expect(dk.duLieu.quy['EUR'], 500 + 200);
    // Full quyền: xóa được luôn, quỹ về đúng như trước đơn.
    expect(await dk.xoaGiaoDich(mua), isNull);
    expect(dk.duLieu.quy['Kc'], 10000);
    expect(dk.duLieu.quy['EUR'], 500);
    expect(dk.duLieu.quy['GBP'], 0);
    expect(dk.giaoDichNgay(DateTime(2026, 11, 21)), isEmpty);
    await tam.delete(recursive: true);
  });

  test('Xóa đơn BÁN nhầm: trả lại ngoại tệ, lấy lại Kč', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();
    await dk.nhapRutQuy(
      loaiTien: 'Kc',
      soTien: 10000,
      chieu: 'NHAP',
      lyDo: 'test',
    );
    await dk.nhapRutQuy(
      loaiTien: 'EUR',
      soTien: 500,
      chieu: 'NHAP',
      lyDo: 'test',
    );
    final ban = _giaoDichBan(); // 100 EUR, khách đưa 3000
    expect(await dk.luuGiaoDich(ban), isNull);
    expect(dk.duLieu.quy['EUR'], 400);
    // Quỹ Kč chỉ cộng tiền bán 2 700 (khách đưa 3 000, thối 300).
    expect(dk.duLieu.quy['Kc'], 12700);
    await dk.datPinChu('1234');
    expect(dk.dangNhapChu('1234'), isTrue);
    expect(await dk.xoaGiaoDich(ban), isNull);
    expect(dk.duLieu.quy['EUR'], 500);
    expect(dk.duLieu.quy['Kc'], 10000);
    expect(dk.giaoDichNgay(DateTime(2026, 11, 21)), isEmpty);
    await tam.delete(recursive: true);
  });

  test('Xóa đơn bị chặn: đã chốt ca, hoặc quỹ không đủ hoàn', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();
    await dk.nhapRutQuy(
      loaiTien: 'Kc',
      soTien: 10000,
      chieu: 'NHAP',
      lyDo: 'test',
    );
    final mua = _giaoDichMua();
    expect(await dk.luuGiaoDich(mua), isNull);
    // Mua 200 EUR rồi bán hết 200 EUR thì không xóa được đơn mua
    // nữa — ngoại tệ đã đi rồi, hoàn quỹ sẽ làm quỹ âm.
    final banHet = GiaoDich(
      so: 2,
      ngay: DateTime(2026, 11, 21, 11, 0),
      loai: 'BAN',
      dong: const [
        DongGiaoDich(tien: 'EUR', soTien: 200, tyGia: 27, tyGiaMua: 22),
      ],
      khachDua: 5400,
      nhanVien: 'Hiếu Lê',
    );
    expect(await dk.luuGiaoDich(banHet), isNull);
    expect(dk.duLieu.quy['EUR'], 0);
    await dk.datPinChu('1234');
    expect(dk.dangNhapChu('1234'), isTrue);
    final loi = await dk.xoaGiaoDich(mua);
    expect(loi, isNotNull);
    expect(dk.duLieu.quy['EUR'], 0);
    expect(dk.giaoDichNgay(DateTime(2026, 11, 21)).length, 2);
    // Đơn đã chốt ca cũng không xóa được.
    expect(await dk.chotCa(DateTime(2026, 11, 21)), isNull);
    expect(await dk.xoaGiaoDich(banHet), isNotNull);
    await tam.delete(recursive: true);
  });

  test(
    'Tên cửa hàng + nhân viên mặc định để trống, người cài tự nhập',
    () async {
      final tam = await Directory.systemTemp.createTemp('doi-tien-test');
      final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
      await dk.tai();
      // Máy mới cài: không điền sẵn tên nào cả.
      expect(dk.duLieu.tenCuaHang, '');
      expect(dk.duLieu.nhanVien, '');
      // Người cài (hoặc chủ cài cho cửa hàng) nhập trong Cài đặt.
      await dk.luuTenCuaHang('Směnárna — Legerova 27');
      await dk.luuNhanVien('Hiếu Lê');
      expect(dk.duLieu.tenCuaHang, 'Směnárna — Legerova 27');
      expect(dk.duLieu.nhanVien, 'Hiếu Lê');
      // Lưu rồi đọc lại vẫn giữ tên đã nhập.
      final dk2 = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
      await dk2.tai();
      expect(dk2.duLieu.tenCuaHang, 'Směnárna — Legerova 27');
      expect(dk2.duLieu.nhanVien, 'Hiếu Lê');
      await tam.delete(recursive: true);
    },
  );

  test('Tỷ giá và chốt ca: nhân viên full quyền, không cần PIN', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();

    // Không đặt PIN vẫn sửa tỷ giá được ngay.
    expect(await dk.luuTyGia(tyGiaMacDinh()), isNull);
    expect(await dk.datPinChu('1234'), isNull);
    expect(dk.kiemTraPin('1234'), isTrue);
    expect(dk.kiemTraPin('0000'), isFalse);
    expect(dk.dangNhapChu('1234'), isTrue);
    final moi = tyGiaMacDinh();
    moi['EUR'] = const TyGiaTien(mua: 23, ban: 28);
    expect(await dk.luuTyGia(moi), isNull);
    expect(dk.duLieu.tyGia['EUR']!.mua, 23);

    // PIN sai định dạng thì từ chối.
    expect(await dk.datPinChu('12'), isNotNull);
    expect(await dk.datPinChu('abcdef'), isNotNull);
    await tam.delete(recursive: true);
  });

  test('Full quyền: không khóa PIN, thoát cũng vẫn full quyền', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();

    // Mới cài: chưa đặt PIN nhưng đã full quyền.
    expect(dk.daDatPinChu, isFalse);
    expect(dk.laChu, isTrue);

    // Thoát cũng vẫn full quyền, sửa tỷ giá được luôn.
    dk.thoatChu();
    expect(dk.laChu, isTrue);
    expect(await dk.luuTyGia(tyGiaMacDinh()), isNull);
    // Nhập/rút quỹ thì nhân viên vẫn làm được (chủ đưa tiền,
    // nhân viên tự nhập số).
    expect(
      await dk.nhapRutQuy(
        loaiTien: 'Kc',
        soTien: 100,
        chieu: 'NHAP',
        lyDo: 'test',
      ),
      isNull,
    );
    expect(dk.duLieu.quy['Kc'], 100);
    await tam.delete(recursive: true);
  });

  test('Báo cáo ngày: mua vào, bán ra, lãi, số giao dịch', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();
    // Nhập quỹ trước vì quỹ mặc định là 0.
    await dk.datPinChu('1234');
    expect(dk.dangNhapChu('1234'), isTrue);
    await dk.nhapRutQuy(
      loaiTien: 'Kc',
      soTien: 10000,
      chieu: 'NHAP',
      lyDo: 'test',
    );
    await dk.nhapRutQuy(
      loaiTien: 'EUR',
      soTien: 500,
      chieu: 'NHAP',
      lyDo: 'test',
    );
    await dk.luuGiaoDich(_giaoDichMua());
    await dk.luuGiaoDich(_giaoDichBan());
    final baoCao = dk.baoCaoNgay(DateTime(2026, 11, 21));
    expect(baoCao.muaVao, 6800);
    expect(baoCao.banRa, 2700);
    expect(baoCao.lai, 500);
    expect(baoCao.soGiaoDich, 2);
    expect(baoCao.theoTien['EUR']!.muaVao, 4400);
    expect(baoCao.theoTien['EUR']!.banRa, 2700);
    await tam.delete(recursive: true);
  });

  test(
    'Tiền cũ MUA: tỷ giá mua trừ 2 (USD 19 → 17, EUR 22 → 20, GBP 24 → 22)',
    () {
      expect(tyGiaMuaTienCu(19), 17);
      expect(tyGiaMuaTienCu(22), 20);
      expect(tyGiaMuaTienCu(24), 22);
      expect(tyGiaMuaTienCu(1), 0); // không xuống dưới 0
      // 100 USD tiền cũ × 17 = 1 700 Kč (thay vì 1 900 Kč tiền mới).
      const dongCu = DongGiaoDich(
        tien: 'USD',
        soTien: 100,
        tyGia: 17,
        tyGiaMua: 19,
        tienCu: true,
      );
      expect(dongCu.thanhTien, 1700);
      expect(dongCu.tienCu, isTrue);
      // JSON giữ được cờ tiền cũ; file cũ thiếu cờ thì mặc định là mới.
      final docLai = DongGiaoDich.fromJson(dongCu.toJson());
      expect(docLai.tienCu, isTrue);
      expect(docLai.tyGia, 17);
      final docCu = DongGiaoDich.fromJson({
        'tien': 'EUR',
        'soTien': 50,
        'tyGia': 22,
        'tyGiaMua': 22,
      });
      expect(docCu.tienCu, isFalse);
    },
  );

  test(
    'MUA 2 dòng cùng tiền (mới + cũ): 50 EUR × 22 + 40 EUR cũ × 20 = 1 900 Kč',
    () {
      final gd = GiaoDich(
        so: 3,
        ngay: DateTime(2026, 11, 21, 10, 10),
        loai: 'MUA',
        dong: const [
          DongGiaoDich(tien: 'EUR', soTien: 50, tyGia: 22, tyGiaMua: 22),
          DongGiaoDich(
            tien: 'EUR',
            soTien: 40,
            tyGia: 20,
            tyGiaMua: 22,
            tienCu: true,
          ),
        ],
        nhanVien: 'Hiếu Lê',
      );
      expect(gd.tongKc, 1900);
      expect(gd.dong[1].tienCu, isTrue);
    },
  );

  test('JSON: lưu rồi đọc lại không mất dữ liệu', () async {
    final tam = await Directory.systemTemp.createTemp('doi-tien-test');
    final dk = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk.tai();
    await dk.datPinChu('1234');
    expect(dk.dangNhapChu('1234'), isTrue);
    await dk.nhapRutQuy(
      loaiTien: 'Kc',
      soTien: 10000,
      chieu: 'NHAP',
      lyDo: 'test',
    );
    await dk.luuGiaoDich(_giaoDichMua());
    final dk2 = DieuKhien(kho: KhoDuLieu(thuMucGhiDe: tam));
    await dk2.tai();
    expect(dk2.duLieu.giaoDich.length, 1);
    expect(dk2.duLieu.giaoDich.first.tongKc, 6800);
    expect(dk2.duLieu.quy['Kc'], 10000 - 6800);
    await tam.delete(recursive: true);
  });
}
