// Mô hình dữ liệu app đổi tiền — lưu local thành 1 file JSON
// doi-tien.json trong AppData. Không dùng mạng, không dùng Firebase.
import 'dinh_dang.dart';

/// Tỷ giá 1 loại tiền: mua vào (quầy mua của khách) và bán ra.
class TyGiaTien {
  final double mua;
  final double ban;
  const TyGiaTien({required this.mua, required this.ban});

  Map<String, dynamic> toJson() => {'mua': mua, 'ban': ban};

  factory TyGiaTien.fromJson(Map<String, dynamic> json) => TyGiaTien(
    mua: (json['mua'] as num?)?.toDouble() ?? 0,
    ban: (json['ban'] as num?)?.toDouble() ?? 0,
  );
}

/// Tỷ giá mặc định lúc mới cài (đúng bảng anh Hiếu đang chạy).
Map<String, TyGiaTien> tyGiaMacDinh() => {
  'EUR': const TyGiaTien(mua: 22, ban: 27),
  'USD': const TyGiaTien(mua: 19, ban: 25),
  'GBP': const TyGiaTien(mua: 24, ban: 29),
  // CHF cho bảng giá tivi (giá bảng TONY POTRAVINY 26.12.2026).
  'CHF': const TyGiaTien(mua: 25.02, ban: 26.45),
};

/// 1 loại tiền app đang dùng: mã, tên hiện trên bảng, số lượng
/// (1 hoặc 100), cờ. Thứ tự trong danh sách = thứ tự trên bảng
/// tivi / màn Tỷ giá. Thêm/xóa/đổi thứ tự trong màn Tỷ giá.
class LoaiTien {
  String ma;
  String ten;
  int soLuong;
  String co;

  LoaiTien({
    required this.ma,
    required this.ten,
    this.soLuong = 1,
    this.co = 'none',
  });

  Map<String, dynamic> toJson() => {
    'ma': ma,
    'ten': ten,
    'soLuong': soLuong,
    'co': co,
  };

  factory LoaiTien.fromJson(Map<String, dynamic> json) => LoaiTien(
    ma: (json['ma'] as String? ?? '').toUpperCase(),
    ten: json['ten'] as String? ?? '',
    soLuong: (json['soLuong'] as num?)?.toInt() ?? 1,
    co: json['co'] as String? ?? 'none',
  );
}

/// 4 loại tiền mặc định (đúng bảng anh đang chạy).
List<LoaiTien> loaiTienMacDinh() => [
  LoaiTien(ma: 'EUR', ten: 'Euro', co: 'eu'),
  LoaiTien(ma: 'USD', ten: 'Americký dolar', co: 'us'),
  LoaiTien(ma: 'GBP', ten: 'Anglická libra', co: 'uk'),
  LoaiTien(ma: 'CHF', ten: 'Švýcarský frank', co: 'ch'),
];

/// Quỹ tiền mặt mặc định lúc mới cài: 0 hết.
/// Chủ nhập số quỹ thật bằng nút Nhập quỹ trong app.
/// Không điền số mẫu — số quỹ bịa trong bản cũ làm chủ tưởng là số thật.
Map<String, double> quyMacDinh() => {
  'Kc': 0,
  'EUR': 0,
  'USD': 0,
  'GBP': 0,
  'CHF': 0,
};

/// 1 dòng trong 1 giao dịch (1 loại tiền).
class DongGiaoDich {
  /// Mã tiền: EUR / USD / GBP.
  final String tien;

  /// Số ngoại tệ khách đưa (MUA) hoặc khách mua (BÁN).
  final double soTien;

  /// Tỷ giá đã áp dụng cho dòng này (mua hoặc bán tùy chiều).
  final double tyGia;

  /// Tỷ giá mua của loại tiền này lúc giao dịch (để tính lãi khi BÁN:
  /// lãi = số tiền × (tỷ giá bán − tỷ giá mua)).
  final double tyGiaMua;

  /// Dòng này là tiền cũ (series cũ): lúc MUA tỷ giá mua đã trừ 2
  /// (vd USD 19 → 17). Chỉ có ở dòng MUA — dòng BÁN luôn là tiền mới.
  final bool tienCu;

  const DongGiaoDich({
    required this.tien,
    required this.soTien,
    required this.tyGia,
    required this.tyGiaMua,
    this.tienCu = false,
  });

  /// Thành tiền dòng này (Kč), làm tròn 1 Kč.
  int get thanhTien => tinhThanhTien(soTien, tyGia);

  /// Lãi chênh lệch của dòng này (chỉ dòng BÁN mới có lãi).
  double get lai => tyGia > tyGiaMua ? soTien * (tyGia - tyGiaMua) : 0;

  Map<String, dynamic> toJson() => {
    'tien': tien,
    'soTien': soTien,
    'tyGia': tyGia,
    'tyGiaMua': tyGiaMua,
    'tienCu': tienCu,
  };

  factory DongGiaoDich.fromJson(Map<String, dynamic> json) => DongGiaoDich(
    tien: json['tien'] as String? ?? 'EUR',
    soTien: (json['soTien'] as num?)?.toDouble() ?? 0,
    tyGia: (json['tyGia'] as num?)?.toDouble() ?? 0,
    tyGiaMua: (json['tyGiaMua'] as num?)?.toDouble() ?? 0,
    tienCu: json['tienCu'] as bool? ?? false,
  );
}

/// 1 giao dịch đổi tiền (1 phiếu / odpočet). Số phiếu tự tăng theo năm.
class GiaoDich {
  /// Số phiếu trong năm (1, 2, 3...; in ra dạng "2026-001").
  final int so;

  /// Ngày giờ giao dịch.
  final DateTime ngay;

  /// Chiều: 'MUA' (quầy mua ngoại tệ của khách) hoặc 'BAN'.
  final String loai;

  /// Các dòng tiền (tối đa 10 dòng).
  final List<DongGiaoDich> dong;

  /// Phí dịch vụ (Kč). Mặc định 0 (0% commission).
  final double phi;

  /// Khi BÁN: số Kč khách đưa (Placeno Kč). Null = khách trả đúng.
  final int? khachDua;

  /// Tên nhân viên làm giao dịch.
  final String nhanVien;

  /// Thông tin khách (chỉ điền khi giao dịch trên 1 000 EUR).
  final String tenKhach;
  final String loaiGiayTo;
  final String soGiayTo;
  final String hanGiayTo;
  final String quocGia;

  /// Đã chốt ca ngày này chưa (chốt rồi thì không sửa/xóa nữa).
  final bool daChotCa;

  const GiaoDich({
    required this.so,
    required this.ngay,
    required this.loai,
    required this.dong,
    this.phi = 0,
    this.khachDua,
    required this.nhanVien,
    this.tenKhach = '',
    this.loaiGiayTo = '',
    this.soGiayTo = '',
    this.hanGiayTo = '',
    this.quocGia = '',
    this.daChotCa = false,
  });

  /// Số phiếu in trên giấy: "2026-001".
  String get soHieu => '${ngay.year}-${so.toString().padLeft(3, '0')}';

  /// Tổng thành tiền (Kč).
  int get tongKc {
    var tong = 0;
    for (final d in dong) {
      tong += d.thanhTien;
    }
    return tong + phi.round();
  }

  /// Tiền trả lại khách khi BÁN (0 khi MUA hoặc khách trả đúng).
  int get traLai {
    if (loai != 'BAN' || khachDua == null) return 0;
    return tinhTraLai(khachDua!, tongKc);
  }

  /// Tổng số ngoại tệ khách nhận khi BÁN, theo từng loại tiền.
  Map<String, double> get ngoaiTeNhan {
    final ketQua = <String, double>{};
    if (loai != 'BAN') return ketQua;
    for (final d in dong) {
      ketQua[d.tien] = (ketQua[d.tien] ?? 0) + d.soTien;
    }
    return ketQua;
  }

  /// Lãi chênh lệch của giao dịch này (chỉ tính trên các dòng BÁN).
  double get lai {
    var tong = 0.0;
    if (loai == 'BAN') {
      for (final d in dong) {
        tong += d.lai;
      }
    }
    return tong;
  }

  /// Giá trị quy đổi ra EUR (để cảnh báo trên 1 000 EUR phải ghi
  /// thông tin khách). Dùng tỷ giá mua EUR lúc giao dịch, nếu không
  /// có thì dùng 22.
  double get giaTriEur {
    var tong = 0.0;
    for (final d in dong) {
      if (d.tien == 'EUR') {
        tong += d.soTien;
      } else {
        // Quy đổi qua Kč rồi sang EUR theo tỷ giá mua EUR.
        tong += d.thanhTien / 22;
      }
    }
    return tong;
  }

  GiaoDich copyWith({bool? daChotCa}) => GiaoDich(
    so: so,
    ngay: ngay,
    loai: loai,
    dong: dong,
    phi: phi,
    khachDua: khachDua,
    nhanVien: nhanVien,
    tenKhach: tenKhach,
    loaiGiayTo: loaiGiayTo,
    soGiayTo: soGiayTo,
    hanGiayTo: hanGiayTo,
    quocGia: quocGia,
    daChotCa: daChotCa ?? this.daChotCa,
  );

  Map<String, dynamic> toJson() => {
    'so': so,
    'ngay': ngay.toIso8601String(),
    'loai': loai,
    'dong': dong.map((d) => d.toJson()).toList(),
    'phi': phi,
    'khachDua': khachDua,
    'nhanVien': nhanVien,
    'tenKhach': tenKhach,
    'loaiGiayTo': loaiGiayTo,
    'soGiayTo': soGiayTo,
    'hanGiayTo': hanGiayTo,
    'quocGia': quocGia,
    'daChotCa': daChotCa,
  };

  factory GiaoDich.fromJson(Map<String, dynamic> json) => GiaoDich(
    so: (json['so'] as num?)?.toInt() ?? 0,
    ngay: DateTime.tryParse(json['ngay'] as String? ?? '') ?? DateTime.now(),
    loai: json['loai'] as String? ?? 'MUA',
    dong: ((json['dong'] as List?) ?? [])
        .map((e) => DongGiaoDich.fromJson(e as Map<String, dynamic>))
        .toList(),
    phi: (json['phi'] as num?)?.toDouble() ?? 0,
    khachDua: (json['khachDua'] as num?)?.toInt(),
    nhanVien: json['nhanVien'] as String? ?? '',
    tenKhach: json['tenKhach'] as String? ?? '',
    loaiGiayTo: json['loaiGiayTo'] as String? ?? '',
    soGiayTo: json['soGiayTo'] as String? ?? '',
    hanGiayTo: json['hanGiayTo'] as String? ?? '',
    quocGia: json['quocGia'] as String? ?? '',
    daChotCa: json['daChotCa'] as bool? ?? false,
  );
}

/// 1 lần nhập/rút quỹ tiền mặt (ghi rõ người làm + lý do).
class QuyNhapXuat {
  final DateTime ngay;
  final String loaiTien; // 'Kc', 'EUR', 'USD', 'GBP'
  final double soTien;
  final String chieu; // 'NHAP' hoặc 'RUT'
  final String lyDo;
  final String nguoi;

  const QuyNhapXuat({
    required this.ngay,
    required this.loaiTien,
    required this.soTien,
    required this.chieu,
    required this.lyDo,
    required this.nguoi,
  });

  Map<String, dynamic> toJson() => {
    'ngay': ngay.toIso8601String(),
    'loaiTien': loaiTien,
    'soTien': soTien,
    'chieu': chieu,
    'lyDo': lyDo,
    'nguoi': nguoi,
  };

  factory QuyNhapXuat.fromJson(Map<String, dynamic> json) => QuyNhapXuat(
    ngay: DateTime.tryParse(json['ngay'] as String? ?? '') ?? DateTime.now(),
    loaiTien: json['loaiTien'] as String? ?? 'Kc',
    soTien: (json['soTien'] as num?)?.toDouble() ?? 0,
    chieu: json['chieu'] as String? ?? 'NHAP',
    lyDo: json['lyDo'] as String? ?? '',
    nguoi: json['nguoi'] as String? ?? '',
  );
}

/// 1 lần thay đổi tỷ giá (để xem lại lịch sử).
class LichSuTyGia {
  final DateTime ngay;
  final String nguoi;
  final Map<String, TyGiaTien> tyGia;

  const LichSuTyGia({
    required this.ngay,
    required this.nguoi,
    required this.tyGia,
  });

  Map<String, dynamic> toJson() => {
    'ngay': ngay.toIso8601String(),
    'nguoi': nguoi,
    'tyGia': tyGia.map((k, v) => MapEntry(k, v.toJson())),
  };

  factory LichSuTyGia.fromJson(Map<String, dynamic> json) {
    final map = <String, TyGiaTien>{};
    final raw = json['tyGia'] as Map<String, dynamic>? ?? {};
    raw.forEach((k, v) {
      map[k] = TyGiaTien.fromJson(v as Map<String, dynamic>);
    });
    return LichSuTyGia(
      ngay: DateTime.tryParse(json['ngay'] as String? ?? '') ?? DateTime.now(),
      nguoi: json['nguoi'] as String? ?? '',
      tyGia: map,
    );
  }
}

/// Cài đặt bảng giá chiếu tivi (giao diện như Slide Bảng Giá 1.0.21).
/// Tỉ giá lấy trực tiếp từ [DuLieu.tyGia] EUR/USD/GBP/CHF, không
/// nhập riêng. Phần chữ để trống thì tự ẩn trên bảng.
class CaiDatBangGia {
  // Tên công ty + IČ KHÔNG nhập ở đây: dùng chung một chỗ với
  // ThongTinPhieu (congTy/maSoThue) để bảng tivi và phiếu in
  // không bao giờ lệch nhau.
  String trangWeb;
  String chuTrai; // vd "0 % poplatek"
  String chuPhai; // vd "commission 0 %"
  String chuCuoiSec;
  String chuCuoiAnh;

  /// Màn chiếu: 'auto' = màn phụ đầu tiên, '1'/'2'... = màn số đó.
  String manChieu;

  /// Mở app là tự chiếu bảng giá luôn.
  bool tuDongChieu;

  CaiDatBangGia({
    this.trangWeb = 'www.prahaexchange.cz',
    this.chuTrai = '0 % poplatek',
    this.chuPhai = 'commission 0 %',
    this.chuCuoiSec =
        'Klient má právo odstoupit od smlouvy o směnárenském obchodu do 3 hodin po jeho provedení, a to v provozovně, kde byl obchod proveden. Odstoupení se musí vztahovat na celý rozsah obchodu. Přesahuje-li částka složená klientem hodnotu 1000 EUR, odstoupení se musí vztahovat na část obchodu odpovídající částce 1000 EUR složených klientem. Lhůta pro odstoupení běží pouze během provozní doby uvedené na dokladu o provedení obchodu. Úplnou informaci o právu klienta poskytujeme vždy na dokladu o obchodu nebo na vyžádání.',
    this.chuCuoiAnh =
        "The client can withdraw from the foreign exchange trade contract within 3 hours of its finalisation, in the branch where the trade was transacted. The withdrawal must apply to the entire extent of the contract. If the amount presented by the client exceeds 1000 EUR, the withdrawal applies to the extent to which the sum corresponds to the sum of 1000 EUR paid by the client. The withdrawal period applies only during working hours stated on the final receipt. Full information about client's rights will always be provided on the final receipt or on request.",
    this.manChieu = 'auto',
    this.tuDongChieu = false,
  });

  Map<String, dynamic> toJson() => {
    'trangWeb': trangWeb,
    'chuTrai': chuTrai,
    'chuPhai': chuPhai,
    'chuCuoiSec': chuCuoiSec,
    'chuCuoiAnh': chuCuoiAnh,
    'manChieu': manChieu,
    'tuDongChieu': tuDongChieu,
  };

  factory CaiDatBangGia.fromJson(Map<String, dynamic> json) {
    final macDinh = CaiDatBangGia();
    String chu(String khoa, String duPhong) =>
        json[khoa] is String ? json[khoa] as String : duPhong;
    return CaiDatBangGia(
      trangWeb: chu('trangWeb', macDinh.trangWeb),
      chuTrai: chu('chuTrai', macDinh.chuTrai),
      chuPhai: chu('chuPhai', macDinh.chuPhai),
      chuCuoiSec: chu('chuCuoiSec', macDinh.chuCuoiSec),
      chuCuoiAnh: chu('chuCuoiAnh', macDinh.chuCuoiAnh),
      manChieu: chu('manChieu', 'auto'),
      tuDongChieu: json['tuDongChieu'] as bool? ?? false,
    );
  }
}

/// Thông tin in đầu phiếu (mẫu phiếu FORTIA anh gửi 29.12.2026).
/// Sửa được trong Cài đặt; điền sẵn theo ảnh phiếu mẫu của
/// cửa hàng khác làm ví dụ, chủ tự sửa theo cửa hàng của mình.
class ThongTinPhieu {
  String congTy;
  String diaChiCongTy;
  String thanhPhoCongTy;
  String maSoThue; // IČ/ID
  String chiNhanh;
  String diaChiChiNhanh;
  String thanhPhoChiNhanh;
  String gioMoCua;
  String email;
  String dienThoai;

  ThongTinPhieu({
    this.congTy = 'HTH SHOP s.r.o.',
    this.diaChiCongTy = 'Mezibranská 1482/11',
    this.thanhPhoCongTy = '110 00 Praha 1, Nové Město',
    this.maSoThue = '05105846',
    this.chiNhanh = 'Směnárna HTH SHOP s.r.o.',
    this.diaChiChiNhanh = 'Celetná 558/12',
    this.thanhPhoChiNhanh = '110 00 Praha 1',
    this.gioMoCua = 'Po - Ne / Mon - Sun: 8:00 - 24:00',
    this.email = 'jangnara2012@gmail.com',
    this.dienThoai = '+420 774 442 868',
  });

  Map<String, dynamic> toJson() => {
    'congTy': congTy,
    'diaChiCongTy': diaChiCongTy,
    'thanhPhoCongTy': thanhPhoCongTy,
    'maSoThue': maSoThue,
    'chiNhanh': chiNhanh,
    'diaChiChiNhanh': diaChiChiNhanh,
    'thanhPhoChiNhanh': thanhPhoChiNhanh,
    'gioMoCua': gioMoCua,
    'email': email,
    'dienThoai': dienThoai,
  };

  factory ThongTinPhieu.fromJson(Map<String, dynamic> json) {
    final macDinh = ThongTinPhieu();
    String chu(String khoa, String duPhong) =>
        json[khoa] is String ? json[khoa] as String : duPhong;
    return ThongTinPhieu(
      congTy: chu('congTy', macDinh.congTy),
      diaChiCongTy: chu('diaChiCongTy', macDinh.diaChiCongTy),
      thanhPhoCongTy: chu('thanhPhoCongTy', macDinh.thanhPhoCongTy),
      maSoThue: chu('maSoThue', macDinh.maSoThue),
      chiNhanh: chu('chiNhanh', macDinh.chiNhanh),
      diaChiChiNhanh: chu('diaChiChiNhanh', macDinh.diaChiChiNhanh),
      thanhPhoChiNhanh: chu('thanhPhoChiNhanh', macDinh.thanhPhoChiNhanh),
      gioMoCua: chu('gioMoCua', macDinh.gioMoCua),
      email: chu('email', macDinh.email),
      dienThoai: chu('dienThoai', macDinh.dienThoai),
    );
  }
}

/// Toàn bộ dữ liệu app — 1 file JSON doi-tien-bang-gia.json.
class DuLieu {
  /// Danh sách loại tiền đang dùng (thứ tự = thứ tự hiện).
  List<LoaiTien> loaiTien;
  Map<String, TyGiaTien> tyGia;
  Map<String, double> quy;
  List<GiaoDich> giaoDich;
  List<QuyNhapXuat> quyLichSu;
  List<LichSuTyGia> lichSuTyGia;

  /// Tên cửa hàng in trên phiếu (sửa được trong Cài đặt).
  String tenCuaHang;

  /// Tên nhân viên đang làm (ghi lên phiếu).
  String nhanVien;

  /// Hash SHA-256 của PIN chủ. Null = chưa đặt PIN.
  String? pinHashChu;

  /// Máy in mặc định đã lưu (url ổn định hơn tên hiển thị).
  String? mayInUrl;
  String? mayInTen;

  /// Đã trừ 1 lần tiền thối cộng thừa vào quỹ Kč ở các đơn BÁN cũ
  /// (trước bản sửa quỹ 2026-11-22, BÁN cộng cả tiền khách đưa thay
  /// vì chỉ cộng tiền bán). File cũ chưa có cờ này (= false).
  bool daSuaLechThoiLai;

  /// Cài đặt bảng giá tivi + thông tin in phiếu.
  CaiDatBangGia bangGia;
  ThongTinPhieu thongTinPhieu;

  DuLieu({
    List<LoaiTien>? loaiTien,
    required this.tyGia,
    required this.quy,
    required this.giaoDich,
    required this.quyLichSu,
    required this.lichSuTyGia,
    required this.tenCuaHang,
    required this.nhanVien,
    this.pinHashChu,
    this.mayInUrl,
    this.mayInTen,
    this.daSuaLechThoiLai = false,
    CaiDatBangGia? bangGia,
    ThongTinPhieu? thongTinPhieu,
  }) : loaiTien = loaiTien ?? loaiTienMacDinh(),
       bangGia = bangGia ?? CaiDatBangGia(),
       thongTinPhieu = thongTinPhieu ?? ThongTinPhieu();

  /// Mã các loại tiền đang dùng, đúng thứ tự hiện.
  List<String> get cacMaTien => [for (final t in loaiTien) t.ma];

  factory DuLieu.macDinh() => DuLieu(
    tyGia: tyGiaMacDinh(),
    quy: quyMacDinh(),
    giaoDich: [],
    quyLichSu: [],
    lichSuTyGia: [],
    // Tên cửa hàng + nhân viên ĐỂ TRỐNG: người cài tự nhập
    // trong Cài đặt (chủ cài cho các cửa hàng thì nhập cho họ).
    // Không điền sẵn tên nào cả.
    tenCuaHang: '',
    nhanVien: '',
  );

  Map<String, dynamic> toJson() => {
    'loaiTien': loaiTien.map((t) => t.toJson()).toList(),
    'tyGia': tyGia.map((k, v) => MapEntry(k, v.toJson())),
    'quy': quy,
    'giaoDich': giaoDich.map((g) => g.toJson()).toList(),
    'quyLichSu': quyLichSu.map((q) => q.toJson()).toList(),
    'lichSuTyGia': lichSuTyGia.map((l) => l.toJson()).toList(),
    'tenCuaHang': tenCuaHang,
    'nhanVien': nhanVien,
    'pinHashChu': pinHashChu,
    'mayInUrl': mayInUrl,
    'mayInTen': mayInTen,
    'daSuaLechThoiLai': daSuaLechThoiLai,
    'bangGia': bangGia.toJson(),
    'thongTinPhieu': thongTinPhieu.toJson(),
  };

  factory DuLieu.fromJson(Map<String, dynamic> json) {
    final duLieu = DuLieu.macDinh();
    final tyGiaRaw = json['tyGia'] as Map<String, dynamic>? ?? {};
    tyGiaRaw.forEach((k, v) {
      // Nhận mọi mã tiền (kể cả loại mới thêm), không lọc cứng 4 loại.
      if (v is Map<String, dynamic>) {
        duLieu.tyGia[k.toUpperCase()] = TyGiaTien.fromJson(v);
      }
    });
    // Danh sách loại tiền: file mới có sẵn; file cũ chưa có thì
    // dựng từ 4 loại mặc định + mã lạ nào có trong tỉ giá.
    final loaiRaw = json['loaiTien'] as List?;
    final coDanhSachLoai = loaiRaw != null && loaiRaw.isNotEmpty;
    if (coDanhSachLoai) {
      duLieu.loaiTien = [
        for (final e in loaiRaw)
          if (e is Map<String, dynamic>) LoaiTien.fromJson(e),
      ].where((t) => t.ma.isNotEmpty).toList();
    }
    if (duLieu.loaiTien.isEmpty) duLieu.loaiTien = loaiTienMacDinh();
    // Chỉ file cũ (chưa có danh sách) mới tự thêm mã lạ trong tỉ
    // giá; file mới đã xóa loại nào thì loại đó ở lại ngoài danh
    // sách dù tỉ giá cũ vẫn còn trong dữ liệu.
    for (final ma in coDanhSachLoai ? const <String>[] : duLieu.tyGia.keys) {
      if (!duLieu.cacMaTien.contains(ma)) {
        duLieu.loaiTien.add(LoaiTien(ma: ma, ten: ma));
      }
    }
    // Loại nào cũng có ô tỉ giá + ô quỹ để dùng ngay.
    for (final t in duLieu.loaiTien) {
      duLieu.tyGia.putIfAbsent(t.ma, () => const TyGiaTien(mua: 0, ban: 0));
      duLieu.quy.putIfAbsent(t.ma, () => 0);
    }
    final quyRaw = json['quy'] as Map<String, dynamic>? ?? {};
    quyRaw.forEach((k, v) {
      duLieu.quy[k] = (v as num?)?.toDouble() ?? 0;
    });
    duLieu.giaoDich = ((json['giaoDich'] as List?) ?? [])
        .map((e) => GiaoDich.fromJson(e as Map<String, dynamic>))
        .toList();
    duLieu.quyLichSu = ((json['quyLichSu'] as List?) ?? [])
        .map((e) => QuyNhapXuat.fromJson(e as Map<String, dynamic>))
        .toList();
    // Dọn số quỹ mẫu của bản cũ (windows-6 trở về trước điền sẵn
    // Kč 186 500 / EUR 1 850 / USD 1 240 / GBP 620): chỉ xóa khi file
    // chưa có giao dịch nào và chưa có lần nhập/rút quỹ nào — lúc đó
    // số quỹ chắc chắn là số mẫu, không phải số thật của chủ.
    // Đã có giao dịch hoặc đã nhập/rút quỹ thì giữ nguyên, không đụng.
    if (duLieu.giaoDich.isEmpty &&
        duLieu.quyLichSu.isEmpty &&
        duLieu.quy['Kc'] == 186500 &&
        duLieu.quy['EUR'] == 1850 &&
        duLieu.quy['USD'] == 1240 &&
        duLieu.quy['GBP'] == 620) {
      duLieu.quy = quyMacDinh();
    }
    duLieu.lichSuTyGia = ((json['lichSuTyGia'] as List?) ?? [])
        .map((e) => LichSuTyGia.fromJson(e as Map<String, dynamic>))
        .toList();
    duLieu.tenCuaHang = json['tenCuaHang'] as String? ?? duLieu.tenCuaHang;
    duLieu.nhanVien = json['nhanVien'] as String? ?? duLieu.nhanVien;
    duLieu.pinHashChu = json['pinHashChu'] as String?;
    duLieu.mayInUrl = json['mayInUrl'] as String?;
    duLieu.mayInTen = json['mayInTen'] as String?;
    duLieu.daSuaLechThoiLai = json['daSuaLechThoiLai'] as bool? ?? false;
    if (json['bangGia'] is Map<String, dynamic>) {
      duLieu.bangGia = CaiDatBangGia.fromJson(
        json['bangGia'] as Map<String, dynamic>,
      );
    }
    if (json['thongTinPhieu'] is Map<String, dynamic>) {
      duLieu.thongTinPhieu = ThongTinPhieu.fromJson(
        json['thongTinPhieu'] as Map<String, dynamic>,
      );
    }
    return duLieu;
  }
}
