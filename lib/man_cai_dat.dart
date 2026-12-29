// Màn Cài đặt: tên cửa hàng, tên nhân viên, PIN chủ, máy in mặc
// định, sao lưu / khôi phục dữ liệu, thông tin app.
// Không có chữ "admin" ở bất cứ chỗ nào.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import 'chieu_bang_gia.dart';
import 'dieu_khien.dart';
import 'man_hinh_win32.dart';
import 'mo_hinh.dart';
import 'ho_tro_ui.dart';
import 'ios_theme.dart';
import 'phien_ban.dart';

class ManCaiDat extends StatefulWidget {
  final DieuKhien dieuKhien;
  final VoidCallback lamMoi;

  /// Gọi lại để tải dữ liệu từ file (sau khi khôi phục bản sao lưu).
  final Future<void> Function() taiLai;

  /// Kiểm tra cập nhật tay (giống nút Cập nhật trong popup ⓘ).
  final VoidCallback kiemTraCapNhat;

  const ManCaiDat({
    super.key,
    required this.dieuKhien,
    required this.lamMoi,
    required this.taiLai,
    required this.kiemTraCapNhat,
  });

  @override
  State<ManCaiDat> createState() => _ManCaiDatState();
}

class _ManCaiDatState extends State<ManCaiDat> {
  DieuKhien get _dk => widget.dieuKhien;
  late final TextEditingController _tenCuaHang;
  late final TextEditingController _nhanVien;
  // Bảng giá tivi
  late final TextEditingController _bgTrangWeb;
  late final TextEditingController _bgChuTrai;
  late final TextEditingController _bgChuPhai;
  late final TextEditingController _bgCuoiSec;
  late final TextEditingController _bgCuoiAnh;
  String _manChieu = 'auto';
  bool _tuDongChieu = false;
  bool _khoiDongCungWindows = false;
  // Thông tin phiếu in
  late final TextEditingController _phCongTy;
  late final TextEditingController _phDiaChiCongTy;
  late final TextEditingController _phThanhPhoCongTy;
  late final TextEditingController _phMaSoThue;
  late final TextEditingController _phDiaChiChiNhanh;
  late final TextEditingController _phThanhPhoChiNhanh;
  late final TextEditingController _phGioMoCua;
  late final TextEditingController _phEmail;
  late final TextEditingController _phDienThoai;

  @override
  void initState() {
    super.initState();
    _tenCuaHang = TextEditingController(text: _dk.duLieu.tenCuaHang);
    _nhanVien = TextEditingController(text: _dk.duLieu.nhanVien);
    final bg = _dk.duLieu.bangGia;
    _bgTrangWeb = TextEditingController(text: bg.trangWeb);
    _bgChuTrai = TextEditingController(text: bg.chuTrai);
    _bgChuPhai = TextEditingController(text: bg.chuPhai);
    _bgCuoiSec = TextEditingController(text: bg.chuCuoiSec);
    _bgCuoiAnh = TextEditingController(text: bg.chuCuoiAnh);
    _manChieu = bg.manChieu;
    _tuDongChieu = bg.tuDongChieu;
    dangKhoiDongCungWindows().then((bat) {
      if (mounted) setState(() => _khoiDongCungWindows = bat);
    });
    final tt = _dk.duLieu.thongTinPhieu;
    _phCongTy = TextEditingController(text: tt.congTy);
    _phDiaChiCongTy = TextEditingController(text: tt.diaChiCongTy);
    _phThanhPhoCongTy = TextEditingController(text: tt.thanhPhoCongTy);
    _phMaSoThue = TextEditingController(text: tt.maSoThue);
    _phDiaChiChiNhanh = TextEditingController(text: tt.diaChiChiNhanh);
    _phThanhPhoChiNhanh = TextEditingController(text: tt.thanhPhoChiNhanh);
    _phGioMoCua = TextEditingController(text: tt.gioMoCua);
    _phEmail = TextEditingController(text: tt.email);
    _phDienThoai = TextEditingController(text: tt.dienThoai);
  }

  @override
  void dispose() {
    for (final c in [
      _tenCuaHang,
      _nhanVien,
      _bgTrangWeb,
      _bgChuTrai,
      _bgChuPhai,
      _bgCuoiSec,
      _bgCuoiAnh,
      _phCongTy,
      _phDiaChiCongTy,
      _phThanhPhoCongTy,
      _phMaSoThue,
      _phDiaChiChiNhanh,
      _phThanhPhoChiNhanh,
      _phGioMoCua,
      _phEmail,
      _phDienThoai,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _chonMayIn() async {
    List<Printer> danhSach = [];
    try {
      danhSach = await Printing.listPrinters();
    } catch (e) {
      if (mounted)
        hienThongBao(context, 'Không lấy được danh sách máy in: $e', loi: true);
      return;
    }
    if (!mounted) return;
    if (danhSach.isEmpty) {
      if (mounted) {
        hienThongBao(context, 'Máy tính chưa có máy in nào.', loi: true);
      }
      return;
    }
    final chon = await showIosSheet<Printer>(
      context: context,
      title: 'Chọn máy in mặc định',
      builder: (ctx, setState) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'In phiếu sẽ in thẳng ra máy này, không hỏi lại.',
            style: TextStyle(fontSize: 14, color: iosSecondary),
          ),
          const SizedBox(height: 10),
          for (final mayIn in danhSach)
            SheetOption(
              icon: Icons.print_outlined,
              tint: iosIndigo,
              title: mayIn.name,
              subtitle: mayIn.url,
              onTap: () => Navigator.pop(ctx, mayIn),
            ),
        ],
      ),
    );
    if (chon != null) {
      await _dk.luuMayInMacDinh(chon.url, chon.name);
      widget.lamMoi();
      setState(() {});
      if (mounted)
        hienThongBao(context, 'Đã đặt máy in mặc định: ${chon.name}.');
    }
  }

  Future<void> _saoLuu() async {
    try {
      final duongDan = await _dk.kho.saoLuuRaDocuments();
      if (mounted) hienThongBao(context, 'Đã sao lưu ra: $duongDan');
    } catch (e) {
      if (mounted) hienThongBao(context, 'Sao lưu lỗi: $e', loi: true);
    }
  }

  Future<void> _khoiPhuc() async {
    final dongY = await hoiXacNhan(
      context,
      tieuDe: 'Khôi phục dữ liệu?',
      noiDung:
          'App sẽ lấy bản sao lưu doi-tien-bang-gia-backup-*.json mới nhất '
          'trong Documents để ghi đè dữ liệu hiện tại. Dữ liệu hiện tại '
          'sẽ mất nếu chưa sao lưu.',
      nutDongY: 'Khôi phục',
    );
    if (!dongY) return;
    final duongDan = await _dk.kho.khoiPhucTuDocuments();
    if (duongDan == null) {
      if (mounted) {
        hienThongBao(
          context,
          'Không tìm thấy bản sao lưu trong Documents.',
          loi: true,
        );
      }
      return;
    }
    await widget.taiLai();
    widget.lamMoi();
    setState(() {
      _tenCuaHang.text = _dk.duLieu.tenCuaHang;
      _nhanVien.text = _dk.duLieu.nhanVien;
    });
    if (mounted) hienThongBao(context, 'Đã khôi phục từ $duongDan');
  }

  Widget _oNhapDai(String nhan, TextEditingController dieuKhien) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(nhan, style: const TextStyle(fontSize: 14, color: iosSecondary)),
        const SizedBox(height: 6),
        TextField(
          controller: dieuKhien,
          maxLines: 4,
          style: const TextStyle(fontSize: 14, color: iosLabel),
          decoration: InputDecoration(
            filled: true,
            fillColor: iosPageBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final duLieu = _dk.duLieu;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cài đặt',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: iosLabel,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Cửa hàng • Bảng giá tivi',
            style: const TextStyle(fontSize: 14, color: iosSecondary),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppSectionHeader(
                  icon: Icons.store_outlined,
                  title: 'Cửa hàng',
                ),
                const SizedBox(height: 10),
                SheetField(
                  label: 'Tên cửa hàng (in trên phiếu)',
                  controller: _tenCuaHang,
                ),
                const SizedBox(height: 10),
                SheetField(
                  label: 'Tên nhân viên đang làm (in ở dòng cashier)',
                  controller: _nhanVien,
                  // Tự lưu ngay khi gõ: trước đây chỉ lưu khi bấm
                  // nút "Lưu tên cửa hàng" nên nhập tên xong in
                  // phiếu vẫn trống tên người đổi.
                  onChanged: (ten) => _dk.luuNhanVien(ten),
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: 'Lưu tên cửa hàng',
                  onPressed: () async {
                    await _dk.luuTenCuaHang(_tenCuaHang.text);
                    await _dk.luuNhanVien(_nhanVien.text);
                    widget.lamMoi();
                    if (context.mounted) {
                      hienThongBao(context, 'Đã lưu.');
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppSectionHeader(
                  icon: Icons.print_outlined,
                  title: 'Máy in',
                ),
                const SizedBox(height: 8),
                Text(
                  duLieu.mayInTen == null
                      ? 'Chưa đặt máy in mặc định — lần in đầu tiên app sẽ hỏi chọn máy in 1 lần rồi lưu lại, các lần sau in thẳng, không hiện hộp thoại nữa.'
                      : 'Máy in mặc định: ${duLieu.mayInTen}',
                  style: const TextStyle(fontSize: 14, color: iosSecondary),
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: 'Chọn máy in mặc định',
                  onPressed: _chonMayIn,
                ),
                if (duLieu.mayInTen != null) ...[
                  const SizedBox(height: 10),
                  TintedButton(
                    label: 'Xóa máy in mặc định',
                    tint: iosSecondary,
                    onPressed: () async {
                      await _dk.luuMayInMacDinh(null, null);
                      widget.lamMoi();
                      setState(() {});
                    },
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppSectionHeader(
                  icon: Icons.tv_outlined,
                  title: 'Bảng giá tivi',
                ),
                const SizedBox(height: 8),
                const Text(
                  'Bảng giá lấy tỉ giá EUR/USD/GBP/CHF trực tiếp từ app, '
                  'sửa tỉ giá là tivi đổi ngay. Tên công ty + IČ lấy từ mục '
                  'Thông tin phiếu in bên dưới (nhập một chỗ, dùng chung). '
                  'Để trống phần nào thì '
                  'phần đó tự ẩn trên bảng.',
                  style: TextStyle(fontSize: 14, color: iosSecondary),
                ),
                const SizedBox(height: 10),
                SheetField(label: 'Trang web', controller: _bgTrangWeb),
                const SizedBox(height: 10),
                SheetField(label: 'Chữ trái đầu bảng', controller: _bgChuTrai),
                const SizedBox(height: 10),
                SheetField(label: 'Chữ phải đầu bảng', controller: _bgChuPhai),
                const SizedBox(height: 10),
                _oNhapDai('Chữ cuối bảng (tiếng Séc)', _bgCuoiSec),
                const SizedBox(height: 10),
                _oNhapDai('Chữ cuối bảng (tiếng Anh)', _bgCuoiAnh),
                const SizedBox(height: 12),
                const Text(
                  'Màn hình chiếu',
                  style: TextStyle(fontSize: 14, color: iosSecondary),
                ),
                const SizedBox(height: 6),
                // Chỉ hiện nút màn THẬT có trên máy này; lựa chọn cũ
                // trỏ màn không tồn tại (vd chọn Màn 3 mà máy chỉ
                // 2 màn — Xiaomi 29.12.2026) tự về Tự động.
                FutureBuilder<List<ThongTinManHinh>>(
                  future: docDanhSachManHinh(),
                  builder: (context, snap) {
                    final cacMan = snap.data ?? const <ThongTinManHinh>[];
                    final soChon = int.tryParse(_manChieu);
                    final chonHienTai =
                        (soChon != null &&
                            cacMan.isNotEmpty &&
                            soChon > cacMan.length)
                        ? 'auto'
                        : _manChieu;
                    // Chuẩn hoá luôn trạng thái: trước đây UI hiện
                    // Tự động nhưng _manChieu vẫn '3', bấm Lưu lại
                    // ghi '3' vào dữ liệu (log manChieu=3).
                    if (chonHienTai != _manChieu) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() => _manChieu = chonHienTai);
                      });
                    }
                    final dong = cacMan.isEmpty
                        ? 'Chẩn đoán: chưa đọc được màn hình.'
                        : [
                            for (var i = 0; i < cacMan.length; i++)
                              'Màn ${i + 1}: ${cacMan[i].rong}x${cacMan[i].cao} '
                                  'tại (${cacMan[i].x},${cacMan[i].y})'
                                  '${cacMan[i].laManChinh ? ' — màn chính' : ''}',
                          ].join('\n');
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          children: [
                            ChoiceChip(
                              label: const Text('Tự động (màn phụ)'),
                              selected: chonHienTai == 'auto',
                              onSelected: (_) =>
                                  setState(() => _manChieu = 'auto'),
                            ),
                            for (var i = 0; i < cacMan.length; i++)
                              ChoiceChip(
                                label: Text('Màn ${i + 1}'),
                                selected: chonHienTai == '${i + 1}',
                                onSelected: (_) =>
                                    setState(() => _manChieu = '${i + 1}'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Chẩn đoán màn hình:\n$dong',
                          style: TextStyle(
                            fontSize: 13,
                            color: iosSecondary,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 6),
                FutureBuilder<String>(
                  future: _dk.kho.tepDuLieu.then((f) async {
                    final log = File('${f.parent.path}/bang-gia.log');
                    if (!await log.exists()) {
                      return 'Log bảng giá: chưa có (bang-gia.log).';
                    }
                    final cacDong = await log.readAsLines();
                    final cuoi = cacDong.length > 6
                        ? cacDong.sublist(cacDong.length - 6)
                        : cacDong;
                    return 'Log bảng giá (bang-gia.log):\n${cuoi.join('\n')}';
                  }),
                  builder: (context, snap) => Text(
                    snap.data ?? 'Log bảng giá: đang đọc…',
                    style: TextStyle(fontSize: 12, color: iosSecondary),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tự chiếu bảng giá khi mở app'),
                  value: _tuDongChieu,
                  onChanged: (v) => setState(() => _tuDongChieu = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Khởi động cùng Windows'),
                  value: _khoiDongCungWindows,
                  onChanged: (v) async {
                    final ok = await datKhoiDongCungWindows(v);
                    if (!mounted) return;
                    setState(() => _khoiDongCungWindows = ok ? v : !v);
                    if (!ok) {
                      hienThongBao(
                        context,
                        'Không đặt được khởi động cùng Windows.',
                        loi: true,
                      );
                    }
                  },
                ),
                const SizedBox(height: 8),
                PrimaryButton(
                  label: 'Lưu bảng giá',
                  onPressed: () async {
                    await _dk.luuBangGia(
                      CaiDatBangGia(
                        trangWeb: _bgTrangWeb.text.trim(),
                        chuTrai: _bgChuTrai.text.trim(),
                        chuPhai: _bgChuPhai.text.trim(),
                        chuCuoiSec: _bgCuoiSec.text.trim(),
                        chuCuoiAnh: _bgCuoiAnh.text.trim(),
                        manChieu: _manChieu,
                        tuDongChieu: _tuDongChieu,
                      ),
                    );
                    widget.lamMoi();
                    if (context.mounted)
                      hienThongBao(context, 'Đã lưu bảng giá.');
                  },
                ),
                const SizedBox(height: 10),
                TintedButton(
                  label: _dk.chieu.dangChieu
                      ? 'Tắt bảng giá tivi'
                      : 'Chiếu bảng giá lên tivi',
                  icon: Icons.tv_outlined,
                  tint: iosIndigo,
                  onPressed: () async {
                    final loi = await _dk.batTatChieuBangGia();
                    if (!mounted) return;
                    if (loi != null) hienThongBao(context, loi, loi: true);
                    setState(() {});
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppSectionHeader(
                  icon: Icons.receipt_long_outlined,
                  title: 'Thông tin phiếu in',
                ),
                const SizedBox(height: 10),
                SheetField(
                  label: 'Tên công ty (dùng chung bảng giá + phiếu)',
                  controller: _phCongTy,
                ),
                const SizedBox(height: 10),
                SheetField(
                  label: 'Địa chỉ công ty',
                  controller: _phDiaChiCongTy,
                ),
                const SizedBox(height: 10),
                SheetField(
                  label: 'Thành phố công ty',
                  controller: _phThanhPhoCongTy,
                ),
                const SizedBox(height: 10),
                SheetField(
                  label: 'IČ/ID (dùng chung bảng giá + phiếu)',
                  controller: _phMaSoThue,
                ),
                const SizedBox(height: 10),
                SheetField(
                  label: 'Địa chỉ chi nhánh',
                  controller: _phDiaChiChiNhanh,
                ),
                const SizedBox(height: 10),
                SheetField(
                  label: 'Thành phố chi nhánh',
                  controller: _phThanhPhoChiNhanh,
                ),
                const SizedBox(height: 10),
                SheetField(label: 'Giờ mở cửa', controller: _phGioMoCua),
                const SizedBox(height: 10),
                SheetField(label: 'E-mail', controller: _phEmail),
                const SizedBox(height: 10),
                SheetField(label: 'Điện thoại', controller: _phDienThoai),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: 'Lưu thông tin phiếu',
                  onPressed: () async {
                    await _dk.luuThongTinPhieu(
                      ThongTinPhieu(
                        congTy: _phCongTy.text.trim(),
                        diaChiCongTy: _phDiaChiCongTy.text.trim(),
                        thanhPhoCongTy: _phThanhPhoCongTy.text.trim(),
                        maSoThue: _phMaSoThue.text.trim(),
                        diaChiChiNhanh: _phDiaChiChiNhanh.text.trim(),
                        thanhPhoChiNhanh: _phThanhPhoChiNhanh.text.trim(),
                        gioMoCua: _phGioMoCua.text.trim(),
                        email: _phEmail.text.trim(),
                        dienThoai: _phDienThoai.text.trim(),
                      ),
                    );
                    widget.lamMoi();
                    if (context.mounted) {
                      hienThongBao(context, 'Đã lưu thông tin phiếu.');
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppSectionHeader(
                  icon: Icons.backup_outlined,
                  title: 'Sao lưu dữ liệu',
                ),
                const SizedBox(height: 8),
                const Text(
                  'Dữ liệu lưu trong file doi-tien-bang-gia.json ở AppData của máy. '
                  'Sao lưu ra Documents để giữ bản dự phòng.',
                  style: TextStyle(fontSize: 14, color: iosSecondary),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: 'Sao lưu',
                        onPressed: _saoLuu,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TintedButton(
                        label: 'Khôi phục',
                        tint: iosBlue,
                        onPressed: _khoiPhuc,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppSectionHeader(
                  icon: Icons.info_outline,
                  title: 'Về app',
                ),
                const SizedBox(height: 8),
                Text(
                  'Směnárna ${_dk.duLieu.thongTinPhieu.congTy} — phiên bản $phienBanApp',
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 4),
                const Text(
                  'App đổi tiền + chiếu bảng giá tivi: Mua/Bán USD, EUR, GBP, CHF. '
                  'Chạy không cần mạng.',
                  style: TextStyle(fontSize: 14, color: iosSecondary),
                ),
                const SizedBox(height: 12),
                TintedButton(
                  label: 'Kiểm tra cập nhật',
                  icon: Icons.system_update,
                  tint: iosIndigo,
                  onPressed: widget.kiemTraCapNhat,
                ),
                const SizedBox(height: 8),
                FutureBuilder<String>(
                  future: _dk.kho.tepDuLieu.then((f) => f.path),
                  builder: (ctx, snap) => Text(
                    'File dữ liệu: ${snap.data ?? '…'}',
                    style: const TextStyle(fontSize: 12, color: iosSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
