// Màn đổi tiền — theo mockup man-doi-tien-mua/ban.png (v3, gọn):
// nút MUA/BÁN to trên cùng, ô khách hàng thu gọn 1 dòng,
// bảng nhiều dòng (tối đa 10), bảng tỷ giá bên phải để bấm thêm tiền,
// tổng + khách nhận/trả to rõ, chỉ 2 nút Xóa và Lưu + In phiếu.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'anh_tien_mau.dart';
import 'dieu_khien.dart';
import 'dinh_dang.dart';
import 'ho_tro_ui.dart';
import 'in_tu_dong.dart';
import 'ios_theme.dart';
import 'mo_hinh.dart';

/// 1 dòng nhập trên màn đổi tiền (controller riêng từng dòng).
class DongNhap {
  String tien;

  /// Dòng này là tiền cũ (series cũ): chỉ có ở chiều MUA, lúc bật
  /// thì tỷ giá dòng này = tỷ giá mua − 2. Đổi sang BÁN thì tắt.
  bool tienCu = false;
  final TextEditingController soTien;
  final TextEditingController tyGia;

  DongNhap({required this.tien, required String tyGiaMacDinh})
    : soTien = TextEditingController(),
      tyGia = TextEditingController(text: tyGiaMacDinh);

  void huy() {
    soTien.dispose();
    tyGia.dispose();
  }
}

class ManDoiTien extends StatefulWidget {
  final DieuKhien dieuKhien;
  final String loaiBanDau; // 'MUA' hoặc 'BAN'

  const ManDoiTien({
    super.key,
    required this.dieuKhien,
    required this.loaiBanDau,
  });

  @override
  State<ManDoiTien> createState() => _ManDoiTienState();
}

class _ManDoiTienState extends State<ManDoiTien> {
  late String _loai;
  final List<DongNhap> _dong = [];
  int _dongDangChon = -1;
  bool _moKhachHang = false;
  bool _dangLuu = false;

  final _khachDua = TextEditingController();
  final _tenKhach = TextEditingController();
  final _loaiGiayTo = TextEditingController();
  final _soGiayTo = TextEditingController();
  final _hanGiayTo = TextEditingController();
  final _quocGia = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loai = widget.loaiBanDau;
  }

  @override
  void dispose() {
    for (final d in _dong) {
      d.huy();
    }
    _khachDua.dispose();
    _tenKhach.dispose();
    _loaiGiayTo.dispose();
    _soGiayTo.dispose();
    _hanGiayTo.dispose();
    _quocGia.dispose();
    super.dispose();
  }

  DieuKhien get _dk => widget.dieuKhien;

  double _tyGiaCua(String tien) => _dk.tyGiaCua(tien, _loai);

  /// Bấm 1 dòng ở bảng tỷ giá bên phải: thêm tiền đó vào bảng.
  /// 1 loại tiền có tối đa 2 dòng (mới + cũ) ở chiều MUA — vd khách
  /// đưa 50 EUR mới + 40 EUR cũ thì nhập 2 dòng EUR. Bấm lần 2
  /// thì dòng mới tự là tiền cũ (tỷ giá mua − 2). Chiều BÁN chỉ 1 dòng.
  void _themDong(String tien) {
    final cungTien = _dong.where((d) => d.tien == tien).toList();
    if (_loai == 'BAN' && cungTien.isNotEmpty) {
      hienThongBao(context, 'Đã có dòng $tien rồi — sửa số tiền ở dòng đó.');
      return;
    }
    if (_loai == 'MUA' && cungTien.length >= 2) {
      hienThongBao(context, 'Đã có đủ 2 dòng $tien (mới + cũ) rồi.');
      return;
    }
    if (_dong.length >= 10) {
      hienThongBao(context, '1 phiếu tối đa 10 dòng tiền.', loi: true);
      return;
    }
    // Dòng thứ 2 cùng loại tiền (đã có 1 dòng mới) thì mặc định
    // là tiền cũ; đã có 1 dòng cũ thì dòng mới là tiền mới.
    final laTienCu = _loai == 'MUA' && cungTien.any((d) => !d.tienCu);
    setState(() {
      final dongMoi = DongNhap(
        tien: tien,
        tyGiaMacDinh: _tyGiaCua(tien).round().toString(),
      );
      if (laTienCu) {
        dongMoi.tienCu = true;
        dongMoi.tyGia.text = tyGiaMuaTienCu(_tyGiaCua(tien)).round().toString();
      }
      _dong.add(dongMoi);
      _dongDangChon = _dong.length - 1;
    });
  }

  /// Đổi chiều MUA/BÁN: điền lại tỷ giá từng dòng theo chiều mới.
  /// Tiền cũ chỉ có ở chiều MUA — đổi sang BÁN thì tắt nút gạt.
  void _doiLoai(String loaiMoi) {
    if (loaiMoi == _loai) return;
    setState(() {
      _loai = loaiMoi;
      for (final d in _dong) {
        d.tienCu = false;
        d.tyGia.text = _dk.tyGiaCua(d.tien, _loai).round().toString();
      }
    });
  }

  /// Thành tiền từng dòng (đọc từ ô nhập, sai thì tính là 0).
  int _thanhTienDong(DongNhap d) {
    final soTien = docSoTien(d.soTien.text) ?? 0;
    final tyGia = docSoTien(d.tyGia.text) ?? 0;
    if (soTien <= 0 || tyGia <= 0) return 0;
    return tinhThanhTien(soTien, tyGia);
  }

  int get _tongKc {
    var tong = 0;
    for (final d in _dong) {
      tong += _thanhTienDong(d);
    }
    return tong;
  }

  /// Giá trị quy đổi ra EUR (để cảnh báo trên 1 000 EUR).
  double get _giaTriEur {
    var tong = 0.0;
    final tyGiaEur = _dk.tyGiaCua('EUR', 'MUA');
    for (final d in _dong) {
      final soTien = docSoTien(d.soTien.text) ?? 0;
      if (d.tien == 'EUR') {
        tong += soTien;
      } else if (tyGiaEur > 0) {
        tong += _thanhTienDong(d) / tyGiaEur;
      }
    }
    return tong;
  }

  int? get _khachDuaSo {
    final so = docSoTien(_khachDua.text);
    return so?.round();
  }

  /// Kiểm tra các dòng nhập có hợp lệ không, trả về lỗi hoặc null.
  String? _kiemTraNhap() {
    if (_dong.isEmpty)
      return 'Chưa có dòng tiền nào — bấm 1 dòng ở bảng tỷ giá bên phải để thêm.';
    for (final d in _dong) {
      final soTien = docSoTien(d.soTien.text);
      if (soTien == null || soTien <= 0) {
        return 'Số tiền dòng ${d.tien} chưa đúng.';
      }
      final tyGia = docSoTien(d.tyGia.text);
      if (tyGia == null || tyGia <= 0) {
        return 'Tỷ giá dòng ${d.tien} chưa đúng.';
      }
    }
    if (_loai == 'BAN' &&
        _khachDua.text.trim().isNotEmpty &&
        (_khachDuaSo == null || _khachDuaSo! < _tongKc)) {
      return 'Khách đưa chưa đủ ${dinhDangKc(_tongKc)}.';
    }
    return null;
  }

  /// Lưu giao dịch + in phiếu. Quỹ kiểm tra lại trong DieuKhien.
  Future<void> _luu() async {
    if (_dangLuu) return;
    final loiNhap = _kiemTraNhap();
    if (loiNhap != null) {
      hienThongBao(context, loiNhap, loi: true);
      return;
    }
    setState(() => _dangLuu = true);
    final giaoDich = GiaoDich(
      so: _dk.soPhieuTiepTheo(),
      ngay: DateTime.now(),
      loai: _loai,
      dong: _dong
          .map(
            (d) => DongGiaoDich(
              tien: d.tien,
              soTien: docSoTien(d.soTien.text) ?? 0,
              tyGia: docSoTien(d.tyGia.text) ?? 0,
              tyGiaMua: _dk.tyGiaCua(d.tien, 'MUA'),
              tienCu: _loai == 'MUA' && d.tienCu,
            ),
          )
          .toList(),
      khachDua: _loai == 'BAN' ? _khachDuaSo : null,
      nhanVien: _dk.duLieu.nhanVien,
      tenKhach: _tenKhach.text.trim(),
      loaiGiayTo: _loaiGiayTo.text.trim(),
      soGiayTo: _soGiayTo.text.trim(),
      hanGiayTo: _hanGiayTo.text.trim(),
      quocGia: _quocGia.text.trim(),
    );
    final loi = await _dk.luuGiaoDich(giaoDich);
    if (!mounted) return;
    if (loi != null) {
      setState(() => _dangLuu = false);
      hienThongBao(context, loi, loi: true);
      return;
    }
    // Đã lưu + cập nhật quỹ xong, giờ in phiếu tự động (không mở hộp
    // thoại hệ thống). In lỗi thì giao dịch vẫn đã lưu — nhân viên bấm
    // vào giao dịch trong Lịch sử để in lại.
    var inLoi = '';
    var daIn = true;
    try {
      daIn = await inPhieuTuDong(
        context: context,
        dieuKhien: _dk,
        giaoDich: giaoDich,
      );
    } catch (e) {
      inLoi = 'In phiếu lỗi: $e';
    }
    if (!mounted) return;
    setState(() => _dangLuu = false);
    if (inLoi.isNotEmpty) {
      hienThongBao(
        context,
        'Đã lưu phiếu ${giaoDich.soHieu}. $inLoi',
        loi: true,
      );
    } else if (daIn) {
      hienThongBao(context, 'Đã lưu phiếu ${giaoDich.soHieu}.');
    }
    // daIn == false mà không có inLoi: inPdfTuDong đã tự báo lý do
    // (vd chưa chọn máy in), không báo thêm để khỏi đè thông báo đó.
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final duLieu = _dk.duLieu;
    final soPhieu = _dk.soPhieuTiepTheo();
    final canKhachHang = _giaTriEur >= 1000 && _tenKhach.text.isEmpty;
    return Scaffold(
      backgroundColor: iosPageBg,
      appBar: AppBar(
        backgroundColor: iosPageBg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, color: iosIndigo),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Đổi tiền',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: iosLabel,
              ),
            ),
            Text(
              'Nhân viên: ${duLieu.nhanVien.isEmpty ? 'chưa đặt tên' : duLieu.nhanVien} • Phiếu số $soPhieu',
              style: const TextStyle(fontSize: 12, color: iosSecondary),
            ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Chip(
              label: Text(
                '● Đang làm việc',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: iosTealDark,
                ),
              ),
              backgroundColor: Color(0xFFE0F5F1),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          children: [
            // Nút MUA / BÁN to để nhân viên chọn.
            Row(
              children: [
                Expanded(
                  child: _nutChieu(
                    'MUA',
                    'MUA — WE BUY',
                    'Khách đưa ngoại tệ, nhận Kč',
                    iosIndigo,
                    iosBlue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _nutChieu(
                    'BAN',
                    'BÁN — WE SELL',
                    'Khách đưa Kč, nhận ngoại tệ',
                    iosTeal,
                    iosTeal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Ô khách hàng thu gọn 1 dòng.
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  InkWell(
                    onTap: () => setState(() => _moKhachHang = !_moKhachHang),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Khách hàng — chỉ điền khi trên 1 000 EUR',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: iosLabel,
                              ),
                            ),
                          ),
                          Text(
                            _moKhachHang ? 'Thu lại ‹' : 'Bấm để mở ›',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: iosBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_moKhachHang) ...[
                    const Divider(height: 8),
                    const SizedBox(height: 8),
                    _oNhap('Tên / Jméno', _tenKhach),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _oNhap(
                            'Loại giấy tờ / Druh dokladu',
                            _loaiGiayTo,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _oNhap('Số giấy tờ / Číslo', _soGiayTo),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _oNhap(
                            'Hạn / Platnost (vd 7.11.2028)',
                            _hanGiayTo,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: _oNhap('Quốc gia / Stát', _quocGia)),
                      ],
                    ),
                    const SizedBox(height: 6),
                  ],
                  if (canKhachHang)
                    const Padding(
                      padding: EdgeInsets.only(top: 4, bottom: 6),
                      child: Text(
                        'Giao dịch trên 1 000 EUR — nên điền tên và giấy tờ của khách.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: iosRed,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Bảng đổi tiền (trái).
                Expanded(
                  flex: 3,
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Bảng đổi tiền',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: iosLabel,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _loai == 'MUA'
                              ? 'Phiếu mua • tối đa 10 dòng'
                              : 'Phiếu bán • tối đa 10 dòng',
                          style: const TextStyle(
                            fontSize: 12,
                            color: iosSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _hangTieuDe(),
                        const Divider(height: 8),
                        if (_dong.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 18),
                            child: Center(
                              child: Text(
                                'Chưa có dòng nào.\nBấm 1 dòng ở bảng tỷ giá bên phải để thêm tiền.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: iosSecondary),
                              ),
                            ),
                          ),
                        for (var i = 0; i < _dong.length; i++)
                          _hangDong(i, _dong[i]),
                        const Divider(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Tổng • Phí 0%',
                              style: TextStyle(fontSize: 15, color: iosLabel),
                            ),
                            Text(
                              dinhDangKc(_tongKc),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: iosLabel,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        // Thanh kết quả to.
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            gradient: iosBrandGradient,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  _loai == 'MUA' ? 'Khách nhận' : 'Khách trả',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                dinhDangKc(_tongKc),
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_loai == 'BAN') ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Khách đưa',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: iosLabel,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 160,
                                child: CupertinoTextField(
                                  controller: _khachDua,
                                  keyboardType: TextInputType.number,
                                  placeholder: 'vd 3000',
                                  onChanged: (_) => setState(() {}),
                                  decoration: BoxDecoration(
                                    color: iosPageBg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: iosLabel,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F5F1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Trả lại khách',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: iosTealDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  dinhDangKc(
                                    _khachDuaSo == null
                                        ? 0
                                        : tinhTraLai(_khachDuaSo!, _tongKc),
                                  ),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: iosTealDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: iosIndigo.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Khách nhận ngoại tệ',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: iosLabel,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _dong
                                        .map(
                                          (d) => dinhDangNgoaiTe(
                                            docSoTien(d.soTien.text) ?? 0,
                                            d.tien,
                                          ),
                                        )
                                        .join(' + '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: iosLabel,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Bảng tỷ giá bên phải — bấm để thêm tiền.
                Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Tỷ giá — bấm 1 dòng để thêm tiền',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: iosLabel,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _hangTyGia(
                              'Měna',
                              'NÁKUP',
                              'PRODEJ',
                              'Zůstatek',
                              laTieuDe: true,
                            ),
                            const Divider(height: 8),
                            for (final tien in duLieu.cacMaTien)
                              InkWell(
                                onTap: () => _themDong(tien),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                  ),
                                  child: _hangTyGia(
                                    tien,
                                    dinhDangTyGia(duLieu.tyGia[tien]?.mua ?? 0),
                                    dinhDangTyGia(duLieu.tyGia[tien]?.ban ?? 0),
                                    nhomHangNghin(
                                      (duLieu.quy[tien] ?? 0).round(),
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 6),
                            const Center(
                              child: Text(
                                '0% COMMISSION • BEZ POPLATKU',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: iosTealDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _loai == 'MUA'
                                  ? 'Quỹ Kč còn'
                                  : 'Quỹ ngoại tệ còn',
                              style: const TextStyle(
                                fontSize: 14,
                                color: iosSecondary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _loai == 'MUA'
                                    ? dinhDangKc(duLieu.quy['Kc'] ?? 0)
                                    : _dong.isEmpty
                                    ? '—'
                                    : _dong
                                          .map(
                                            (d) => dinhDangNgoaiTe(
                                              duLieu.quy[d.tien] ?? 0,
                                              d.tien,
                                            ),
                                          )
                                          .join(' • '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: iosLabel,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Nút kiểm tra tiền thật / giả — nổi bật màu vàng cam,
            // đặt ngay trên các nút làm việc để nhân viên thấy ngay
            // khi đang đổi tiền cho khách.
            InkWell(
              onTap: () => showChonMenhGiaAnh(context),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.25),
                      blurRadius: 14,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Row(
                  children: [
                    Icon(Icons.shield_outlined, color: Colors.white, size: 26),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kiểm tra tiền thật / giả',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Bấm để xem ảnh tiền mẫu cũ & mới từng mệnh giá',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFFFFF7E6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: Colors.white),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: TintedButton(
                    label: 'Xóa dòng',
                    icon: Icons.delete_outline,
                    tint: iosRed,
                    onPressed: _dongDangChon < 0 || _dong.isEmpty
                        ? null
                        : () {
                            setState(() {
                              _dong[_dongDangChon].huy();
                              _dong.removeAt(_dongDangChon);
                              _dongDangChon = -1;
                            });
                          },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 1,
                  child: TintedButton(
                    label: 'Xóa hết',
                    icon: Icons.clear,
                    tint: iosSecondary,
                    onPressed: _dong.isEmpty
                        ? null
                        : () {
                            setState(() {
                              for (final d in _dong) {
                                d.huy();
                              }
                              _dong.clear();
                              _dongDangChon = -1;
                            });
                          },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: PrimaryButton(
                    label: _dangLuu ? 'Đang lưu…' : 'Lưu + In phiếu',
                    icon: Icons.print_outlined,
                    onPressed: (_dong.isEmpty || _dangLuu) ? null : _luu,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _nutChieu(
    String loai,
    String tieuDe,
    String phuDe,
    Color mau1,
    Color mau2,
  ) {
    final dangChon = _loai == loai;
    return InkWell(
      onTap: () => _doiLoai(loai),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          gradient: dangChon ? LinearGradient(colors: [mau1, mau2]) : null,
          color: dangChon ? null : Colors.white,
          border: dangChon ? null : Border.all(color: mau1, width: 1.5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              tieuDe,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: dangChon ? Colors.white : mau1,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              phuDe,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: dangChon
                    ? Colors.white.withValues(alpha: 0.85)
                    : mau1.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _oNhap(String nhan, TextEditingController dieuKhien) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          nhan,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: iosSecondary,
          ),
        ),
        const SizedBox(height: 4),
        CupertinoTextField(
          controller: dieuKhien,
          onChanged: (_) => setState(() {}),
          decoration: BoxDecoration(
            color: iosPageBg,
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          style: const TextStyle(fontSize: 15, color: iosLabel),
        ),
      ],
    );
  }

  Widget _hangTieuDe() {
    const kieu = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: iosSecondary,
    );
    return const Row(
      children: [
        Expanded(flex: 2, child: Text('Tiền', style: kieu)),
        Expanded(flex: 3, child: Text('Số tiền', style: kieu)),
        Expanded(flex: 2, child: Text('Tỷ giá', style: kieu)),
        Expanded(
          flex: 3,
          child: Text('Thành tiền', textAlign: TextAlign.right, style: kieu),
        ),
        SizedBox(width: 28),
      ],
    );
  }

  Widget _hangDong(int i, DongNhap d) {
    final dangChon = _dongDangChon == i;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _dongDangChon = i),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: dangChon ? iosIndigo.withValues(alpha: 0.07) : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButton<String>(
                    value: d.tien,
                    underline: const SizedBox.shrink(),
                    isExpanded: true,
                    items: _dk.duLieu.cacMaTien
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(
                              t,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (moi) {
                      if (moi == null || moi == d.tien) return;
                      // Chỉ chặn khi đã có dòng cùng loại tiền VÀ cùng
                      // mới/cũ — vd đã có EUR mới thì vẫn đổi sang EUR cũ được.
                      if (_dong.any(
                        (x) => x != d && x.tien == moi && x.tienCu == d.tienCu,
                      )) {
                        hienThongBao(
                          context,
                          'Đã có dòng $moi${d.tienCu ? ' (tiền cũ)' : ''} rồi.',
                        );
                        return;
                      }
                      setState(() {
                        d.tien = moi;
                        final gia = _tyGiaCua(moi);
                        // Đang gạt tiền cũ ở chiều MUA thì giữ giá mua cũ.
                        d.tyGia.text =
                            (d.tienCu && _loai == 'MUA'
                                    ? tyGiaMuaTienCu(gia)
                                    : gia)
                                .round()
                                .toString();
                      });
                    },
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: CupertinoTextField(
                      controller: d.soTien,
                      keyboardType: TextInputType.number,
                      placeholder: '0',
                      onChanged: (_) => setState(() {}),
                      decoration: BoxDecoration(
                        color: iosPageBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      style: const TextStyle(fontSize: 15, color: iosLabel),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: CupertinoTextField(
                      controller: d.tyGia,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: BoxDecoration(
                        color: iosPageBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      style: const TextStyle(fontSize: 15, color: iosLabel),
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    dinhDangKc(_thanhTienDong(d)),
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: iosLabel,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18, color: iosSecondary),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    setState(() {
                      d.huy();
                      _dong.removeAt(i);
                      _dongDangChon = -1;
                    });
                  },
                ),
              ],
            ),
          ),
        ),
        // Nút gạt tiền cũ — chỉ có ở chiều MUA (BÁN luôn đưa tiền mới).
        if (_loai == 'MUA')
          Padding(
            padding: const EdgeInsets.only(left: 2, top: 2, bottom: 4),
            child: Row(
              children: [
                CupertinoSwitch(
                  value: d.tienCu,
                  activeColor: iosIndigo,
                  onChanged: (moi) {
                    setState(() {
                      d.tienCu = moi;
                      final mua = _dk.tyGiaCua(d.tien, 'MUA');
                      d.tyGia.text = (moi ? tyGiaMuaTienCu(mua) : mua)
                          .round()
                          .toString();
                    });
                  },
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    d.tienCu
                        ? 'Tiền cũ: mua ${tyGiaMuaTienCu(_dk.tyGiaCua(d.tien, 'MUA')).round()} thay vì ${_dk.tyGiaCua(d.tien, 'MUA').round()}'
                        : 'Tiền cũ (−2 Kč)',
                    style: const TextStyle(fontSize: 13, color: iosSecondary),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _hangTyGia(
    String a,
    String b,
    String c,
    String d, {
    bool laTieuDe = false,
  }) {
    final kieu = TextStyle(
      fontSize: laTieuDe ? 12 : 15,
      fontWeight: laTieuDe ? FontWeight.w600 : FontWeight.bold,
      color: laTieuDe ? iosSecondary : iosLabel,
    );
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: anhCo.containsKey(a)
              ? Row(
                  children: [
                    coTien(a),
                    const SizedBox(width: 8),
                    Flexible(child: Text(a, style: kieu)),
                  ],
                )
              : Text(a, style: kieu),
        ),
        Expanded(
          child: Text(b, textAlign: TextAlign.right, style: kieu),
        ),
        Expanded(
          child: Text(c, textAlign: TextAlign.right, style: kieu),
        ),
        Expanded(
          child: Text(d, textAlign: TextAlign.right, style: kieu),
        ),
      ],
    );
  }
}
