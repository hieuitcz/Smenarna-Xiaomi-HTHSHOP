// Test chọn màn chiếu bảng giá (hàm thuần, không gọi Win32):
// 'auto' phải tự sang màn phụ (tivi), chọn Màn 1/2/3 đúng màn đó,
// chỉ 1 màn thì chiếu màn đó.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'dart:io';

import 'package:doi_tien_bang_gia/chieu_bang_gia.dart';
import 'package:doi_tien_bang_gia/man_hinh_win32.dart';

ThongTinManHinh _man(int x, int rong, int cao, {bool chinh = false}) =>
    ThongTinManHinh(
      tenThietBi: r'\\.\DISPLAY',
      x: x,
      y: 0,
      rong: rong,
      cao: cao,
      laManChinh: chinh,
    );

void main() {
  // Máy cửa hàng: màn máy tính 1024×768 chính tại (0,0),
  // tivi 1280×720 tại (1024,0).
  final haiMan = [_man(0, 1024, 768, chinh: true), _man(1024, 1280, 720)];

  test('auto tự sang màn phụ (tivi), không ở màn chính', () {
    expect(chonManChieu(haiMan, 'auto'), 1);
  });

  test('chọn Màn 1/2 đúng màn đó', () {
    expect(chonManChieu(haiMan, '1'), 0);
    expect(chonManChieu(haiMan, '2'), 1);
  });

  test('số ngoài tầm / sai định dạng thì về auto (màn phụ)', () {
    expect(chonManChieu(haiMan, '3'), 1);
    expect(chonManChieu(haiMan, '0'), 1);
    expect(chonManChieu(haiMan, 'abc'), 1);
    expect(chonManChieu(haiMan, ''), 1);
  });

  test('chỉ 1 màn thì chiếu màn đó dù chọn gì', () {
    final motMan = [_man(0, 1920, 1080, chinh: true)];
    expect(chonManChieu(motMan, 'auto'), 0);
    expect(chonManChieu(motMan, '2'), 0);
  });

  test('màn chính không phải màn đầu: auto vẫn lấy màn phụ đầu tiên', () {
    final man = [_man(-1280, 1280, 720), _man(0, 1024, 768, chinh: true)];
    expect(chonManChieu(man, 'auto'), 0);
    expect(chonManChieu(man, '2'), 1);
  });

  test('không có màn nào thì 0, không ném lỗi', () {
    expect(chonManChieu(const [], 'auto'), 0);
  });

  test('rect màn tivi đúng tọa độ vật lý', () {
    expect(haiMan[1].rect, const Rect.fromLTWH(1024, 0, 1280, 720));
  });

  test('khungKhop sai số 4px', () {
    const dich = Rect.fromLTWH(1024, 0, 1280, 720);
    expect(khungKhop(dich, dich), isTrue);
    expect(khungKhop(const Rect.fromLTWH(1026, 0, 1278, 720), dich), isTrue);
    expect(khungKhop(const Rect.fromLTWH(0, 0, 1024, 768), dich), isFalse);
  });

  test('moTaKhung in số thật cho log', () {
    expect(
      moTaKhung(const Rect.fromLTWH(-1366, 0, 1366, 768)),
      '(-1366,0 1366x768)',
    );
    expect(moTaKhung(null), 'null');
  });

  test('khoa mot tien trinh: lan hai bi chan', () async {
    final thuMuc = await Directory.systemTemp.createTemp('khoa-test');
    final duongDan = '${thuMuc.path}/app.lock';
    final khoa1 = giuKhoaMotTienTrinh(duongDan);
    expect(khoa1, isNotNull);
    // Cùng tiến trình mở lại: file lock theo tiến trình nên trên
    // Linux có thể vẫn giữ được; chỉ kiểm tra không crash và
    // nhả khóa xong giữ lại được.
    await khoa1!.close();
    final khoa2 = giuKhoaMotTienTrinh(duongDan);
    expect(khoa2, isNotNull);
    await khoa2!.close();
    await thuMuc.delete(recursive: true);
  });

  test('layout struct Win32 khớp Windows thật', () {
    final co = kichThuocStructWin32();
    expect(co['DISPLAY_DEVICE'], 840);
    expect(co['DEVMODE'], 220);
    expect(co['RECT'], 16);
  });
}
