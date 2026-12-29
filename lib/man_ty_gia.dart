// Màn Tỷ giá & Báo cáo — theo mockup man-ty-gia-bao-cao.png (v2):
// bảng tỷ giá chủ sửa được + chốt ca hôm nay + lãi từng loại tiền.
// Nhân viên full quyền (anh chốt 29/12/2026): sửa tỉ giá, thêm/
// xóa/đổi thứ tự loại tiền, báo cáo, chốt ca — không khóa PIN.
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'bang_gia_logic.dart';
import 'dieu_khien.dart';
import 'dinh_dang.dart';
import 'ho_tro_ui.dart';
import 'in_phieu.dart';
import 'ios_theme.dart';
import 'mo_hinh.dart';

class ManTyGia extends StatefulWidget {
  final DieuKhien dieuKhien;
  final VoidCallback lamMoi;

  const ManTyGia({super.key, required this.dieuKhien, required this.lamMoi});

  @override
  State<ManTyGia> createState() => _ManTyGiaState();
}

class _ManTyGiaState extends State<ManTyGia> {
  DieuKhien get _dk => widget.dieuKhien;
  DateTime _ngay = DateTime.now();
  final Map<String, TextEditingController> _mua = {};
  final Map<String, TextEditingController> _ban = {};
  bool _dangLuuGia = false;

  // Thêm loại tiền: chọn mẫu có sẵn hoặc Tự nhập.
  String _mauChon = 'tu-nhap';
  final _themMa = TextEditingController();
  final _themTen = TextEditingController();
  final _themSoLuong = TextEditingController(text: '1');
  final _themMua = TextEditingController();
  final _themBan = TextEditingController();
  String _themCo = 'none';

  @override
  void initState() {
    super.initState();
    _napGiaVaoO();
  }

  void _napGiaVaoO() {
    for (final c in [..._mua.values, ..._ban.values]) {
      c.dispose();
    }
    _mua.clear();
    _ban.clear();
    for (final tien in _dk.duLieu.cacMaTien) {
      _mua[tien] = TextEditingController(
        text: dinhDangTyGia(_dk.duLieu.tyGia[tien]?.mua ?? 0),
      );
      _ban[tien] = TextEditingController(
        text: dinhDangTyGia(_dk.duLieu.tyGia[tien]?.ban ?? 0),
      );
    }
  }

  @override
  void dispose() {
    for (final c in [..._mua.values, ..._ban.values]) {
      c.dispose();
    }
    for (final c in [_themMa, _themTen, _themSoLuong, _themMua, _themBan]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Chọn mẫu loại tiền có sẵn: tự điền tên/mã/số lượng/cờ.
  void _chonMau(String? giaTri) {
    if (giaTri == null) return;
    setState(() {
      _mauChon = giaTri;
      final mau = mauTheoMa(giaTri);
      if (mau != null) {
        _themMa.text = mau.code;
        _themTen.text = mau.name;
        _themSoLuong.text = '${mau.amount}';
        _themCo = mau.flag;
      } else {
        _themCo = 'none';
      }
    });
  }

  Future<void> _themLoaiTien() async {
    final mua = docSoTien(_themMua.text);
    final ban = docSoTien(_themBan.text);
    if (mua == null || ban == null) {
      hienThongBao(context, 'Nhập giá mua/bán cho loại tiền mới.', loi: true);
      return;
    }
    final loi = await _dk.themLoaiTien(
      LoaiTien(
        ma: _themMa.text,
        ten: _themTen.text.trim(),
        soLuong: int.tryParse(_themSoLuong.text.trim()) ?? 1,
        co: _themCo,
      ),
      mua,
      ban,
    );
    if (!mounted) return;
    if (loi != null) {
      hienThongBao(context, loi, loi: true);
      return;
    }
    _themMa.clear();
    _themTen.clear();
    _themSoLuong.text = '1';
    _themMua.clear();
    _themBan.clear();
    _mauChon = 'tu-nhap';
    _themCo = 'none';
    _napGiaVaoO();
    widget.lamMoi();
    setState(() {});
    hienThongBao(context, 'Đã thêm loại tiền. Bảng tivi tự hiện theo.');
  }

  Future<void> _xoaLoaiTien(String ma) async {
    final dongY = await hoiXacNhan(
      context,
      tieuDe: 'Xóa loại tiền $ma?',
      noiDung:
          '$ma sẽ không hiện trên bảng tivi và không đổi được nữa. '
          'Giao dịch và quỹ cũ của $ma vẫn giữ nguyên trong dữ liệu.',
      nutDongY: 'Xóa',
    );
    if (!dongY) return;
    final loi = await _dk.xoaLoaiTien(ma);
    if (!mounted) return;
    if (loi != null) {
      hienThongBao(context, loi, loi: true);
      return;
    }
    _napGiaVaoO();
    widget.lamMoi();
    setState(() {});
  }

  Future<void> _luuTyGia() async {
    if (_dangLuuGia) return;
    final moi = <String, TyGiaTien>{};
    for (final tien in _dk.duLieu.cacMaTien) {
      final mua = docSoTien(_mua[tien]!.text);
      final ban = docSoTien(_ban[tien]!.text);
      if (mua == null || ban == null) {
        hienThongBao(context, 'Tỷ giá $tien chưa đúng.', loi: true);
        return;
      }
      moi[tien] = TyGiaTien(mua: mua, ban: ban);
    }
    setState(() => _dangLuuGia = true);
    // luuTyGia kiểm tra lại quyền chủ ở trong hàm.
    final loi = await _dk.luuTyGia(moi);
    if (!mounted) return;
    setState(() => _dangLuuGia = false);
    if (loi != null) {
      hienThongBao(context, loi, loi: true);
      return;
    }
    widget.lamMoi();
    hienThongBao(context, 'Đã lưu tỷ giá mới.');
  }

  Future<void> _chotCa() async {
    final baoCao = _dk.baoCaoNgay(_ngay);
    if (baoCao.soGiaoDich == 0) {
      hienThongBao(context, 'Ngày này chưa có giao dịch nào.', loi: true);
      return;
    }
    final dongY = await hoiXacNhan(
      context,
      tieuDe: 'Chốt ca ${dinhDangNgaySec(_ngay)}?',
      noiDung:
          'Mua vào ${dinhDangKc(baoCao.muaVao)}, bán ra '
          '${dinhDangKc(baoCao.banRa)}, lãi ${dinhDangKc(baoCao.lai.round())}, '
          '${baoCao.soGiaoDich} giao dịch. Chốt rồi thì các phiếu ngày này '
          'không sửa được nữa.',
      nutDongY: 'Chốt ca',
    );
    if (!dongY) return;
    final loi = await _dk.chotCa(_ngay);
    if (!mounted) return;
    if (loi != null) {
      hienThongBao(context, loi, loi: true);
      return;
    }
    widget.lamMoi();
    setState(() {});
    hienThongBao(context, 'Đã chốt ca ${dinhDangNgaySec(_ngay)}.');
  }

  Future<void> _xuatCsv() async {
    final baoCao = _dk.baoCaoNgay(_ngay);
    final csv = veBaoCaoNgayCsv(_dk.duLieu, _ngay, baoCao);
    try {
      final thuMuc = await getApplicationDocumentsDirectory();
      final ten = 'doi-tien-bao-cao-${khoaNgay(_ngay)}.csv';
      final tep = File('${thuMuc.path}/$ten');
      await tep.writeAsString(csv);
      if (mounted) {
        hienThongBao(context, 'Đã xuất CSV: ${tep.path}');
      }
    } catch (e) {
      if (mounted) hienThongBao(context, 'Xuất CSV lỗi: $e', loi: true);
    }
  }

  // Xuất PDF = LƯU FILE A4 vào Documents (không in): báo cáo ngày là
  // khổ A4, còn máy in mặc định là máy nhiệt 80mm (để in phiếu) nên
  // in thẳng sẽ chỉ ra dải trái ~72mm của trang A4, mất phần lớn
  // nội dung. Muốn in báo cáo thì mở file bằng trình đọc PDF rồi in
  // ra máy in A4. Làm y hệt _xuatCsv bên trên.
  Future<void> _xuatPdf() async {
    final baoCao = _dk.baoCaoNgay(_ngay);
    try {
      final pdf = await veBaoCaoNgayPdf(_dk.duLieu, _ngay, baoCao);
      final thuMuc = await getApplicationDocumentsDirectory();
      final ten = 'doi-tien-bao-cao-${khoaNgay(_ngay)}.pdf';
      final tep = File('${thuMuc.path}/$ten');
      await tep.writeAsBytes(pdf);
      if (mounted) {
        hienThongBao(context, 'Đã xuất PDF: ${tep.path}');
      }
    } catch (e) {
      if (mounted) hienThongBao(context, 'Xuất PDF lỗi: $e', loi: true);
    }
  }

  Future<void> _doiNgay(int soNgay) async {
    setState(() {
      _ngay = _ngay.add(Duration(days: soNgay));
    });
  }

  @override
  Widget build(BuildContext context) {
    final laChu = _dk.laChu;
    final baoCao = laChu ? _dk.baoCaoNgay(_ngay) : null;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tỷ giá & Báo cáo',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: iosLabel,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Hôm nay, ${dinhDangNgaySec(_ngay)} • Chốt ca 17:30',
            style: const TextStyle(fontSize: 14, color: iosSecondary),
          ),
          const SizedBox(height: 16),
          // Bảng tỷ giá.
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Kurzovní lístek — Exchange Rates',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: iosLabel,
                      ),
                    ),
                    if (laChu)
                      PrimaryButton(
                        label: _dangLuuGia ? 'Đang lưu…' : 'Lưu tỷ giá',
                        onPressed: _dangLuuGia ? null : _luuTyGia,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Sửa giá rồi bấm Lưu tỷ giá — bảng tivi đổi theo ngay. '
                  'Thêm/xóa/đổi thứ tự loại tiền ở dưới bảng này.',
                  style: const TextStyle(fontSize: 12, color: iosSecondary),
                ),
                const SizedBox(height: 10),
                _hangGia(
                  'Tiền',
                  'Tên tiền',
                  'NÁKUP • WE BUY (Kč)',
                  'PRODEJ • WE SELL (Kč)',
                  laTieuDe: true,
                ),
                const Divider(height: 8),
                for (var i = 0; i < _dk.duLieu.loaiTien.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    // Căn đỉnh: cột Mua có dòng "tiền cũ" ở dưới nên
                    // cao hơn cột Bán; căn giữa mặc định làm ô Bán
                    // lệch xuống so với ô Mua (anh báo 29.12.2026).
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 1,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Row(
                              children: [
                                coTien(_dk.duLieu.loaiTien[i].ma),
                                const SizedBox(width: 8),
                                Text(
                                  _dk.duLieu.loaiTien[i].ma,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 9),
                            child: Text(
                              _dk.duLieu.loaiTien[i].ten,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Column(
                            children: [
                              _oGia(_mua[_dk.duLieu.loaiTien[i].ma]!),
                              Text(
                                'tiền cũ: ${dinhDangTyGia(tyGiaMuaTienCu(_dk.duLieu.tyGia[_dk.duLieu.loaiTien[i].ma]?.mua ?? 0))}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: iosSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          // Chừa khoảng trống đúng chiều cao dòng
                          // "tiền cũ" dưới ô Mua để 2 ô thẳng hàng.
                          child: Column(
                            children: [
                              _oGia(_ban[_dk.duLieu.loaiTien[i].ma]!),
                              const SizedBox(height: 15),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Đưa lên',
                          icon: const Icon(Icons.arrow_upward, size: 18),
                          onPressed: i == 0
                              ? null
                              : () async {
                                  await _dk.doiThuTuLoaiTien(i, -1);
                                  widget.lamMoi();
                                  setState(() {});
                                },
                        ),
                        IconButton(
                          tooltip: 'Đưa xuống',
                          icon: const Icon(Icons.arrow_downward, size: 18),
                          onPressed: i == _dk.duLieu.loaiTien.length - 1
                              ? null
                              : () async {
                                  await _dk.doiThuTuLoaiTien(i, 1);
                                  widget.lamMoi();
                                  setState(() {});
                                },
                        ),
                        IconButton(
                          tooltip: 'Xóa loại tiền',
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: iosRed,
                          ),
                          onPressed: () =>
                              _xoaLoaiTien(_dk.duLieu.loaiTien[i].ma),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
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
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Thêm loại tiền',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: iosLabel,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Chọn loại tiền có sẵn là tự điền tên/mã/số lượng/cờ. '
                  'Số lượng nhập tay (vd JPY, HUF là 100). Thêm xong '
                  'loại tiền hiện trên bảng tivi và đổi tiền được luôn.',
                  style: TextStyle(fontSize: 12, color: iosSecondary),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _mauChon,
                  decoration: const InputDecoration(
                    labelText: 'Loại tiền',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final mau in mauLoaiTien)
                      DropdownMenuItem(
                        value: mau.code,
                        child: Text('${mau.code} — ${mau.name}'),
                      ),
                    const DropdownMenuItem(
                      value: 'tu-nhap',
                      child: Text('Tự nhập…'),
                    ),
                  ],
                  onChanged: _chonMau,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SheetField(label: 'Mã tiền', controller: _themMa),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: SheetField(
                        label: 'Tên tiền',
                        controller: _themTen,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SheetField(
                        label: 'Số lượng',
                        controller: _themSoLuong,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SheetField(
                        label: 'Giá mua (Kč)',
                        controller: _themMua,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SheetField(
                        label: 'Giá bán (Kč)',
                        controller: _themBan,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: 'Thêm loại tiền',
                  icon: Icons.add,
                  onPressed: _themLoaiTien,
                ),
              ],
            ),
          ),
          // Phần báo cáo + chốt ca.
          if (laChu && baoCao != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left, color: iosIndigo),
                  onPressed: () => _doiNgay(-1),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      'Chốt ca — ${dinhDangNgaySec(_ngay)}'
                      '${baoCao.daChotCa ? ' • Đã chốt' : ''}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right, color: iosIndigo),
                  onPressed: () => _doiNgay(1),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _oBaoCaoSo(
                    'TỔNG MUA VÀO',
                    dinhDangKc(baoCao.muaVao),
                    'Quầy mua ngoại tệ',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _oBaoCaoSo(
                    'TỔNG BÁN RA',
                    dinhDangKc(baoCao.banRa),
                    'Quầy bán ngoại tệ',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _oBaoCaoSo(
                    'LÃI CHÊNH LỆCH',
                    dinhDangKc(baoCao.lai.round()),
                    'Chênh lệch mua — bán',
                    noiBat: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _oBaoCaoSo(
                    'SỐ GIAO DỊCH',
                    '${baoCao.soGiaoDich}',
                    'Mua + Bán',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Chi tiết theo loại tiền',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: iosLabel,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _hangBaoCao(
                    'Tiền',
                    'Mua vào',
                    'Bán ra',
                    'Lãi',
                    laTieuDe: true,
                  ),
                  const Divider(height: 8),
                  for (final tien in baoCao.theoTien.keys)
                    _hangBaoCao(
                      tien,
                      dinhDangKc(baoCao.theoTien[tien]!.muaVao),
                      dinhDangKc(baoCao.theoTien[tien]!.banRa),
                      dinhDangKc(baoCao.theoTien[tien]!.lai.round()),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: baoCao.daChotCa ? 'Đã chốt ca' : 'Chốt ca',
                    onPressed: baoCao.daChotCa ? null : _chotCa,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TintedButton(
                    label: 'Xuất Excel (CSV)',
                    icon: Icons.table_chart_outlined,
                    tint: iosBlue,
                    onPressed: _xuatCsv,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TintedButton(
                    label: 'Xuất PDF',
                    icon: Icons.picture_as_pdf_outlined,
                    tint: iosTealDark,
                    onPressed: _xuatPdf,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _oGia(TextEditingController dieuKhien) {
    return CupertinoTextField(
      controller: dieuKhien,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      decoration: BoxDecoration(
        color: iosPageBg,
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: iosLabel,
      ),
    );
  }

  Widget _hangGia(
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
        Expanded(flex: 1, child: Text(a, style: kieu)),
        Expanded(flex: 2, child: Text(b, style: kieu)),
        Expanded(
          flex: 2,
          child: Text(c, textAlign: TextAlign.center, style: kieu),
        ),
        Expanded(
          flex: 2,
          child: Text(d, textAlign: TextAlign.center, style: kieu),
        ),
      ],
    );
  }

  Widget _oBaoCaoSo(
    String nhan,
    String giaTri,
    String phu, {
    bool noiBat = false,
  }) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            nhan,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: iosSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            giaTri,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: noiBat ? iosTealDark : iosLabel,
            ),
          ),
          Text(phu, style: const TextStyle(fontSize: 12, color: iosSecondary)),
        ],
      ),
    );
  }

  Widget _hangBaoCao(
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(flex: 1, child: Text(a, style: kieu)),
          Expanded(
            flex: 2,
            child: Text(b, textAlign: TextAlign.right, style: kieu),
          ),
          Expanded(
            flex: 2,
            child: Text(c, textAlign: TextAlign.right, style: kieu),
          ),
          Expanded(
            flex: 2,
            child: Text(d, textAlign: TextAlign.right, style: kieu),
          ),
        ],
      ),
    );
  }
}
