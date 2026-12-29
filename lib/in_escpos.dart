// In phiếu trực tiếp ESC/POS (RAW) ra máy in nhiệt — nét như
// hoá đơn thật, không mờ như in PDF bị driver raster hoá
// (anh báo phiếu mờ 29.12.2026, chốt in trực tiếp như app POS).
// Cách làm theo app Lưu đơn HTHSHOP (in_truc_tiep.dart, bản
// windows-45 in nét): font A 48 ký tự/dòng khổ 80mm, giãn dòng
// ESC 3 30, đậm ESC E, cắt giấy GS V, gửi RAW qua Windows
// spooler (OpenPrinter/WritePrinter trong winspool.drv).
// Khác app POS (bỏ dấu Séc, toàn ASCII): phiếu đổi tiền giữ
// nguyên dấu Séc bằng bảng mã CP852 (ESC t 18) + mã hoá từng
// ký tự sang CP852, kèm FS . tắt chế độ Hán tự của máy in
// (không tắt thì máy ghép cặp byte CP852 thành chữ Trung Quốc).
// Máy in không nhận / gửi lỗi thì bên gọi tự về in PDF như cũ.
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

import 'in_phieu.dart';
import 'mo_hinh.dart';

/// Bề rộng phiếu font A khổ 80mm: 48 ký tự/dòng.
const int rongPhieuEscPos = 48;

/// Bề rộng font B (điều khoản cỡ 6.5 so với thân 8.5): 64 ký tự.
const int rongPhieuEscPosNho = 64;

const int _esc = 0x1B;
const int _fs = 0x1C;
const int _gs = 0x1D;

/// Bảng mã CP852 cho ký tự có dấu (Séc + vài ký tự hay gặp).
/// ASCII giữ nguyên mã; ký tự không có trong CP852 thì thay
/// bằng ký tự gần nhất (— thành -, € thành EUR...).
const Map<String, int> _cp852 = {
  'á': 0xA0,
  'í': 0xA1,
  'é': 0x82,
  'ý': 0xEC,
  'ó': 0xA2,
  'ú': 0xA3,
  'ů': 0x85,
  'ě': 0xD8,
  'š': 0xE7,
  'č': 0x9F,
  'ř': 0xFD,
  'ž': 0xA7,
  'ď': 0xD4,
  'ť': 0x9C,
  'ň': 0xE5,
  'Á': 0xB5,
  'Í': 0xD6,
  'É': 0x90,
  'Ý': 0xED,
  'Ó': 0xE0,
  'Ú': 0xE9,
  'Ů': 0xDE,
  'Ě': 0xB7,
  'Š': 0xE6,
  'Č': 0xAC,
  'Ř': 0xFC,
  'Ž': 0xA6,
  'Ď': 0xD2,
  'Ť': 0x9B,
  'Ň': 0xD5,
  'ä': 0x84,
  'ö': 0x94,
  'ü': 0x81,
  'Ä': 0x8E,
  'Ö': 0x99,
  'Ü': 0x9A,
  'ß': 0xE1,
  'à': 0x85,
  'è': 0x8A,
  'ê': 0x88,
  'ô': 0x93,
  'û': 0x96,
  'ç': 0x87,
  'ñ': 0xA4,
};

/// Mã hoá 1 chuỗi sang bytes CP852 để gửi máy in.
List<int> maHoaCp852(String chu) {
  final out = <int>[];
  for (final kyTu in chu.runes) {
    final ch = String.fromCharCode(kyTu);
    if (kyTu < 0x80) {
      out.add(kyTu);
    } else if (_cp852.containsKey(ch)) {
      out.add(_cp852[ch]!);
    } else if (ch == '€') {
      out.addAll('EUR'.codeUnits);
    } else if (ch == '—' || ch == '–') {
      out.add(0x2D); // -
    } else if (ch == '„' || ch == '“' || ch == '”') {
      out.add(0x22); // "
    } else if (ch == '‘' || ch == '’') {
      out.add(0x27); // '
    } else if (ch == '•') {
      out.add(0x2A); // *
    } else {
      out.add(0x3F); // ?
    }
  }
  return out;
}

/// 1 dòng phiếu ESC/POS: nội dung đã xếp cột sẵn 48 ký tự.
class DongPhieu {
  final String noiDung;
  final bool dam;
  final bool caoGapDoi;

  /// true = font B nhỏ (điều khoản cỡ 6.5, thân phiếu 8.5).
  final bool nho;
  const DongPhieu(
    this.noiDung, {
    this.dam = false,
    this.caoGapDoi = false,
    this.nho = false,
  });
}

String _canGiua(String s, [int rong = rongPhieuEscPos]) {
  if (s.length >= rong) return s;
  final trai = (rong - s.length) ~/ 2;
  return '${' ' * trai}$s';
}

String _traiPhai(String trai, String phai) {
  final khoang = rongPhieuEscPos - trai.length - phai.length;
  if (khoang < 1) return '$trai $phai';
  return '$trai${' ' * khoang}$phai';
}

/// Xếp 4 cột bảng giao dịch: kód | množství | kurz | gross.
String _cotBang(String c1, String c2, String c3, String c4) {
  String phai(String s, int rong) =>
      s.length >= rong ? s : '${' ' * (rong - s.length)}$s';
  final trai = c1.length >= 15 ? c1 : c1 + ' ' * (15 - c1.length);
  return '$trai${phai(c2, 11)}${phai(c3, 9)}${phai(c4, 13)}';
}

/// Ngắt đoạn văn thành dòng <= [rong] ký tự theo từ.
List<String> ngatDong48(String doan, [int rong = rongPhieuEscPos]) {
  final dong = <String>[];
  var hienTai = '';
  for (final tu in doan.split(' ')) {
    if (hienTai.isEmpty) {
      hienTai = tu;
    } else if (hienTai.length + 1 + tu.length <= rong) {
      hienTai = '$hienTai $tu';
    } else {
      dong.add(hienTai);
      hienTai = tu;
    }
  }
  if (hienTai.isNotEmpty) dong.add(hienTai);
  return dong;
}

/// Căn đều 2 mép 1 dòng: giãn khoảng trắng giữa các từ cho đủ
/// [rong] ký tự (dòng cuối đoạn không căn, giữ nguyên).
String canDeuHaiBen(String dong, int rong) {
  final tu = dong.split(' ').where((t) => t.isNotEmpty).toList();
  if (tu.length < 2) return dong;
  final tongChu = tu.fold<int>(0, (tong, t) => tong + t.length);
  final khoangTrong = rong - tongChu;
  if (khoangTrong < tu.length - 1) return dong;
  final moiKhoang = khoangTrong ~/ (tu.length - 1);
  var du = khoangTrong % (tu.length - 1);
  final out = StringBuffer(tu.first);
  for (var i = 1; i < tu.length; i++) {
    var soKhoang = moiKhoang;
    if (du > 0) {
      soKhoang++;
      du--;
    }
    out.write('${' ' * soKhoang}${tu[i]}');
  }
  return out.toString();
}

/// Dựng các dòng phiếu đúng bố cục/mẫu chữ phiếu PDF hiện tại
/// (mẫu FORTIA): đầu công ty/chi nhánh, tiêu đề, số phiếu,
/// ngày giờ, bảng, poplatek, zaokr., čistá částka, giờ mở cửa,
/// khiếu nại, điều khoản Séc 1–6 + Anh 1–6, cashier cuối.
List<DongPhieu> dongPhieuEscPos(DuLieu duLieu, GiaoDich giaoDich) {
  final tt = duLieu.thongTinPhieu;
  final dong = <DongPhieu>[];
  void them(
    String s, {
    bool dam = false,
    bool caoGapDoi = false,
    bool nho = false,
  }) => dong.add(DongPhieu(s, dam: dam, caoGapDoi: caoGapDoi, nho: nho));
  void trong() => them('');

  // Đoạn khiếu nại/điều khoản cỡ 6.5 (font B, thân phiếu 8.5),
  // không đậm, căn đều 2 mép, giãn dòng 38 thoáng (anh chốt
  // 29.12.2026) — trừ dòng cuối mỗi đoạn.
  void doan(String s) {
    final cacDong = ngatDong48(s, rongPhieuEscPosNho);
    for (var i = 0; i < cacDong.length; i++) {
      final d = i < cacDong.length - 1
          ? canDeuHaiBen(cacDong[i], rongPhieuEscPosNho)
          : cacDong[i];
      them(d, nho: true);
    }
    trong();
  }

  if (tt.congTy.isNotEmpty) them(tt.congTy);
  if (tt.diaChiCongTy.isNotEmpty) them(tt.diaChiCongTy);
  if (tt.thanhPhoCongTy.isNotEmpty) them(tt.thanhPhoCongTy);
  if (tt.maSoThue.isNotEmpty) them('IČ/ID: ${tt.maSoThue}');
  trong();
  if (tt.congTy.isNotEmpty) them('Směnárna ${tt.congTy}');
  if (tt.diaChiChiNhanh.isNotEmpty) them(tt.diaChiChiNhanh);
  if (tt.thanhPhoChiNhanh.isNotEmpty) them(tt.thanhPhoChiNhanh);
  trong();
  them('-' * rongPhieuEscPos);
  // Tiêu đề + số hoá đơn to gấp đôi thân phiếu (anh chốt
  // 29.12.2026); chỉ dòng số hoá đơn đậm, tiêu đề không đậm.
  them(tieuDePhieu(giaoDich.loai), caoGapDoi: true);
  them('číslo / No.: ${giaoDich.so}', dam: true, caoGapDoi: true);
  them('-' * rongPhieuEscPos);
  them('datum / date: ${ngayPhieu(giaoDich.ngay)}');
  them('čas / time: ${gioPhieu(giaoDich.ngay)}');
  trong();
  them(_cotBang('kód ISO', 'množství', 'kurz', 'kurz.hodn.'));
  them(_cotBang('code ISO', 'amount', 'rate', 'gross (CZK)'));
  for (final d in giaoDich.dong) {
    them(
      _cotBang(
        '1 ${d.tien}${d.tienCu ? ' (stará)' : ''}',
        dinhDangSoLuongPhieu(d.soTien),
        dinhDangTienPhieu(d.tyGia),
        dinhDangTienPhieu(d.soTien * d.tyGia),
      ),
    );
  }
  them(_traiPhai('poplatek / commission', dinhDangTienPhieu(giaoDich.phi)));
  them(
    _traiPhai(
      'zaokr. na / rounded to 1 CZK',
      dinhDangTienPhieu(tinhZaokrouhleni(giaoDich)),
    ),
  );
  them('-' * rongPhieuEscPos);
  them(
    _traiPhai(
      'čistá částka / net amount CZK',
      dinhDangTienPhieu(giaoDich.tongKc.toDouble()),
    ),
    dam: true,
  );
  if (giaoDich.loai == 'BAN' && giaoDich.khachDua != null) {
    them(
      _traiPhai(
        'placeno / paid CZK',
        dinhDangTienPhieu(giaoDich.khachDua!.toDouble()),
      ),
    );
    them(
      _traiPhai(
        'vráceno / change CZK',
        dinhDangTienPhieu(giaoDich.traLai.toDouble()),
      ),
    );
  }
  if (giaoDich.tenKhach.isNotEmpty) {
    trong();
    them('Zákazník / Customer: ${giaoDich.tenKhach}');
    if (giaoDich.loaiGiayTo.isNotEmpty) {
      them('Druh dokladu / ID type: ${giaoDich.loaiGiayTo}');
    }
    if (giaoDich.soGiayTo.isNotEmpty) {
      them('Číslo dokladu / ID No.: ${giaoDich.soGiayTo}');
    }
    if (giaoDich.hanGiayTo.isNotEmpty) {
      them('Platnost / Expiry: ${giaoDich.hanGiayTo}');
    }
    if (giaoDich.quocGia.isNotEmpty) {
      them('Stát / Country: ${giaoDich.quocGia}');
    }
  }
  trong();
  them(_canGiua('Provozní doba / business hours:'));
  if (tt.gioMoCua.isNotEmpty) them(_canGiua(tt.gioMoCua));
  if (tt.email.isNotEmpty) them(_canGiua('e-mail: ${tt.email}'));
  if (tt.dienThoai.isNotEmpty) them(_canGiua('tel.: ${tt.dienThoai}'));
  trong();
  doan(khieuNaiSec);
  doan(khieuNaiAnh);
  for (final muc in dieuKhoanSec) {
    doan(muc);
  }
  them(
    _canGiua('Více na webu: www.cnb.cz/exchange', rongPhieuEscPosNho),
    nho: true,
  );
  trong();
  for (final muc in dieuKhoanAnh) {
    doan(muc);
  }
  them(
    _canGiua('More on the website: www.cnb.cz/exchange', rongPhieuEscPosNho),
    nho: true,
  );
  trong();
  them('vystavil / cashier: ${tenCashier(duLieu, giaoDich)}');
  return dong;
}

/// Dựng lệnh ESC/POS từ các dòng phiếu (thuần, test được).
List<int> escPosTuDongPhieu(List<DongPhieu> dong) {
  final out = <int>[];
  out.addAll([_esc, 0x40]); // ESC @: khởi tạo máy in
  // FS .: tắt chế độ Hán tự (Kanji/GB) của máy in. Máy cửa hàng
  // mặc định bật chế độ này nên ghép cặp byte dấu Séc CP852
  // thành chữ Trung Quốc, nuốt mất chữ kề bên (anh in thử
  // 1.0.9 ngày 29.12.2026). App POS không gặp vì bỏ dấu Séc,
  // toàn ASCII. Tắt Hán tự xong mới chọn bảng mã 1 byte.
  out.addAll([_fs, 0x2E]);
  out.addAll([_esc, 0x74, 18]); // ESC t 18: bảng mã CP852 (dấu Séc)
  // ESC 3 38: giãn dòng thoáng như phiếu mẫu (30 thì dòng sát
  // nhau cả phần trên lẫn điều khoản, anh in thử 29.12.2026).
  out.addAll([_esc, 0x33, 38]);
  for (final d in dong) {
    if (d.caoGapDoi) out.addAll([_esc, 0x21, 0x10]); // cao gấp đôi
    if (d.nho) out.addAll([_esc, 0x21, 1]); // ESC ! 1: font B (6.5)
    if (d.dam) out.addAll([_esc, 0x45, 1]); // ESC E 1: đậm
    out.addAll(maHoaCp852(d.noiDung));
    out.addAll([0x0D, 0x0A]);
    if (d.dam) out.addAll([_esc, 0x45, 0]);
    if (d.nho || d.caoGapDoi) out.addAll([_esc, 0x21, 0]);
  }
  out.addAll([_esc, 0x32]); // giãn dòng về mặc định
  out.addAll([0x0A, 0x0A, 0x0A]); // đẩy giấy rồi cắt
  out.addAll([_gs, 0x56, 65, 0]); // GS V 65 0: cắt 1 phần
  return out;
}

// ---------- Gửi RAW qua Windows spooler (winspool.drv) ----------
// Tự viết binding FFI tối thiểu, nạp LAZY như man_hinh_win32.dart
// (không import package win32 để test trên Linux không crash).

typedef _OpenPrinterWNative =
    Int32 Function(Pointer<Utf16>, Pointer<Pointer<Void>>, Pointer<Void>);
typedef _OpenPrinterWDart =
    int Function(Pointer<Utf16>, Pointer<Pointer<Void>>, Pointer<Void>);
typedef _ClosePrinterNative = Int32 Function(Pointer<Void>);
typedef _ClosePrinterDart = int Function(Pointer<Void>);
typedef _StartDocPrinterWNative =
    Uint32 Function(Pointer<Void>, Uint32, Pointer<Void>);
typedef _StartDocPrinterWDart = int Function(Pointer<Void>, int, Pointer<Void>);
typedef _StartPagePrinterNative = Int32 Function(Pointer<Void>);
typedef _StartPagePrinterDart = int Function(Pointer<Void>);
typedef _WritePrinterNative =
    Int32 Function(Pointer<Void>, Pointer<Uint8>, Uint32, Pointer<Uint32>);
typedef _WritePrinterDart =
    int Function(Pointer<Void>, Pointer<Uint8>, int, Pointer<Uint32>);

/// Gửi bytes thô tới máy in qua spooler kiểu RAW. Trả true khi
/// ghi đủ; false khi không phải Windows / mở máy in / ghi lỗi
/// (bên gọi tự về in PDF).
bool inEscPosTrucTiep({required String tenMayIn, required List<int> duLieu}) {
  if (!Platform.isWindows) return false;
  try {
    final winspool = DynamicLibrary.open('winspool.drv');
    final openPrinter = winspool
        .lookupFunction<_OpenPrinterWNative, _OpenPrinterWDart>('OpenPrinterW');
    final closePrinter = winspool
        .lookupFunction<_ClosePrinterNative, _ClosePrinterDart>('ClosePrinter');
    final startDoc = winspool
        .lookupFunction<_StartDocPrinterWNative, _StartDocPrinterWDart>(
          'StartDocPrinterW',
        );
    final startPage = winspool
        .lookupFunction<_StartPagePrinterNative, _StartPagePrinterDart>(
          'StartPagePrinter',
        );
    final endPage = winspool
        .lookupFunction<_StartPagePrinterNative, _StartPagePrinterDart>(
          'EndPagePrinter',
        );
    final endDoc = winspool
        .lookupFunction<_StartPagePrinterNative, _StartPagePrinterDart>(
          'EndDocPrinter',
        );
    final writePrinter = winspool
        .lookupFunction<_WritePrinterNative, _WritePrinterDart>('WritePrinter');

    final tenMayInPtr = tenMayIn.toNativeUtf16();
    final hPrinter = calloc<Pointer<Void>>();
    var thanhCong = false;
    try {
      if (openPrinter(tenMayInPtr, hPrinter, nullptr) == 0) return false;
      final mayIn = hPrinter.value;
      try {
        // DOC_INFO_1W: 3 con trỏ (pDocName, pOutputFile, pDatatype).
        final tenTaiLieuPtr = 'Phieu doi tien'.toNativeUtf16();
        final kieuDuLieuPtr = 'RAW'.toNativeUtf16();
        final thongTin = calloc<Pointer<Utf16>>(3);
        thongTin[0] = tenTaiLieuPtr;
        thongTin[1] = nullptr;
        thongTin[2] = kieuDuLieuPtr;
        try {
          if (startDoc(mayIn, 1, thongTin.cast<Void>()) != 0) {
            try {
              if (startPage(mayIn) != 0) {
                final duLieuPtr = calloc<Uint8>(duLieu.length);
                final daViet = calloc<Uint32>();
                try {
                  duLieuPtr.asTypedList(duLieu.length).setAll(0, duLieu);
                  thanhCong =
                      writePrinter(mayIn, duLieuPtr, duLieu.length, daViet) !=
                          0 &&
                      daViet.value == duLieu.length;
                } finally {
                  calloc.free(daViet);
                  calloc.free(duLieuPtr);
                }
                endPage(mayIn);
              }
            } finally {
              endDoc(mayIn);
            }
          }
        } finally {
          calloc.free(thongTin);
          calloc.free(tenTaiLieuPtr);
          calloc.free(kieuDuLieuPtr);
        }
      } finally {
        closePrinter(mayIn);
      }
    } finally {
      calloc.free(hPrinter);
      calloc.free(tenMayInPtr);
    }
    return thanhCong;
  } catch (_) {
    return false;
  }
}
