// Màn Quỹ & Lịch sử — theo mockup man-ty-gia-bao-cao.png (phần quỹ)
// và man-chinh: thẻ quỹ 4 loại tiền, nút Nhập/Rút quỹ, danh sách
// giao dịch theo ngày (mặc định hôm nay, lùi lại xem được các ngày
// trước), bấm vào xem lại + in lại phiếu.
import 'package:flutter/material.dart';

import 'dieu_khien.dart';
import 'dinh_dang.dart';
import 'ho_tro_ui.dart';
import 'in_tu_dong.dart';
import 'ios_theme.dart';
import 'mo_hinh.dart';

class ManQuy extends StatefulWidget {
  final DieuKhien dieuKhien;
  final VoidCallback lamMoi;

  const ManQuy({super.key, required this.dieuKhien, required this.lamMoi});

  @override
  State<ManQuy> createState() => _ManQuyState();
}

class _ManQuyState extends State<ManQuy> {
  DieuKhien get _dk => widget.dieuKhien;

  /// Ngày đang xem ở mục lịch sử — mặc định hôm nay, nhân viên
  /// cũng lùi lại xem được các ngày trước.
  DateTime _ngayXem = DateTime.now();

  void _doiNgayXem(int soNgay) {
    // Không xem ngày tương lai.
    if (soNgay > 0 && khoaNgay(_ngayXem) == khoaNgay(DateTime.now())) {
      return;
    }
    setState(() => _ngayXem = _ngayXem.add(Duration(days: soNgay)));
  }

  Future<void> _chonNgayXem() async {
    final chon = await showDatePicker(
      context: context,
      initialDate: _ngayXem,
      firstDate: DateTime(2025, 1, 1),
      lastDate: DateTime.now(),
    );
    if (chon != null) setState(() => _ngayXem = chon);
  }

  Future<void> _nhapRutQuy(String chieu) async {
    var loaiTien = 'Kc';
    final soTien = TextEditingController();
    final lyDo = TextEditingController();
    var loi = '';
    final ok = await showIosSheet<bool>(
      context: context,
      title: chieu == 'NHAP' ? 'Nhập quỹ' : 'Rút quỹ',
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetLabel('Loại tiền'),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: iosPageBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButton<String>(
              value: loaiTien,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              items: [
                'Kc',
                ..._dk.duLieu.cacMaTien,
              ].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
              onChanged: (moi) {
                if (moi != null) setState(() => loaiTien = moi);
              },
            ),
          ),
          const SizedBox(height: 10),
          SheetField(
            label: 'Số tiền',
            controller: soTien,
            hint: 'Ví dụ 50000',
            keyboardType: TextInputType.number,
            autofocus: true,
          ),
          const SizedBox(height: 10),
          SheetField(
            label: 'Lý do (vd Nạp tiền đầu ca, Nộp ngân hàng)',
            controller: lyDo,
            hint: 'Để đối chiếu lúc chốt ca',
          ),
          if (loi.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(loi, style: const TextStyle(color: iosRed, fontSize: 14)),
          ],
          const SizedBox(height: 16),
          SheetActions(
            primaryLabel: chieu == 'NHAP' ? 'Nhập quỹ' : 'Rút quỹ',
            onPrimary: () async {
              final so = docSoTien(soTien.text);
              if (so == null || so <= 0) {
                setState(() => loi = 'Số tiền chưa đúng.');
                return;
              }
              final loiLuu = await _dk.nhapRutQuy(
                loaiTien: loaiTien,
                soTien: so,
                chieu: chieu,
                lyDo: lyDo.text.trim(),
              );
              if (loiLuu != null) {
                setState(() => loi = loiLuu);
                return;
              }
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            onCancel: () => Navigator.pop(ctx, false),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      widget.lamMoi();
      setState(() {});
      hienThongBao(context, chieu == 'NHAP' ? 'Đã nhập quỹ.' : 'Đã rút quỹ.');
    }
  }

  /// Rút hết quỹ 1 lần (chủ đến chốt vài ngày 1 lần): rút lần lượt
  /// từng loại tiền còn > 0 về 0, mỗi loại ghi 1 dòng lịch sử.
  Future<void> _rutTatCaQuy() async {
    final quyHien = _dk.duLieu.quy;
    final conTien = [
      'Kc',
      ..._dk.duLieu.cacMaTien,
    ].where((t) => (quyHien[t] ?? 0) > 0).toList();
    if (conTien.isEmpty) {
      hienThongBao(context, 'Quỹ đang bằng 0, không có gì để rút.');
      return;
    }
    final lyDo = TextEditingController();
    var loi = '';
    final ok = await showIosSheet<bool>(
      context: context,
      title: 'Rút tất cả quỹ',
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Rút hết quỹ hiện tại về 0, mỗi loại tiền ghi 1 dòng '
            'trong lịch sử để đối chiếu lúc chốt ca.',
            style: TextStyle(fontSize: 14, color: iosSecondary),
          ),
          const SizedBox(height: 12),
          for (final t in conTien)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    t == 'Kc' ? 'Kč' : t,
                    style: const TextStyle(fontSize: 16),
                  ),
                  Text(
                    t == 'Kc'
                        ? dinhDangKc(quyHien[t] ?? 0)
                        : dinhDangNgoaiTe(quyHien[t] ?? 0, t),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          SheetField(label: 'Lý do', controller: lyDo, hint: 'Rút tất cả quỹ'),
          if (loi.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(loi, style: const TextStyle(color: iosRed, fontSize: 14)),
          ],
          const SizedBox(height: 16),
          SheetActions(
            primaryLabel: 'Rút tất cả',
            destructive: true,
            onPrimary: () async {
              // Đọc số quỹ tươi ngay lúc bấm, không dùng số đã hiện
              // từ lúc mở sheet.
              final quyMoi = _dk.duLieu.quy;
              for (final t in ['Kc', ..._dk.duLieu.cacMaTien]) {
                final so = quyMoi[t] ?? 0;
                if (so <= 0) continue;
                final loiLuu = await _dk.nhapRutQuy(
                  loaiTien: t,
                  soTien: so,
                  chieu: 'RUT',
                  lyDo: lyDo.text.trim(),
                );
                if (loiLuu != null) {
                  setState(() => loi = loiLuu);
                  return;
                }
              }
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            onCancel: () => Navigator.pop(ctx, false),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      widget.lamMoi();
      setState(() {});
      hienThongBao(context, 'Đã rút tất cả quỹ.');
    }
  }

  Future<void> _xemGiaoDich(GiaoDich g) async {
    await showIosSheet<void>(
      context: context,
      title: 'Phiếu ${g.soHieu}',
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${g.loai == 'MUA' ? 'MUA' : 'BÁN'} • '
            '${dinhDangNgayGio(g.ngay)} • ${g.nhanVien}',
            style: const TextStyle(fontSize: 14, color: iosSecondary),
          ),
          const SizedBox(height: 12),
          for (final d in g.dong)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    dinhDangNgoaiTe(d.soTien, d.tien),
                    style: const TextStyle(fontSize: 16),
                  ),
                  Text(
                    '${nhomHangNghin(d.tyGia.round())} × = '
                    '${dinhDangKc(d.thanhTien)}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tổng',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Text(
                dinhDangKc(g.tongKc),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (g.loai == 'BAN' && g.khachDua != null) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Khách đưa', style: TextStyle(fontSize: 15)),
                Text(
                  dinhDangKc(g.khachDua!),
                  style: const TextStyle(fontSize: 15),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Trả lại', style: TextStyle(fontSize: 15)),
                Text(
                  dinhDangKc(g.traLai),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
          if (g.tenKhach.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Khách: ${g.tenKhach}',
              style: const TextStyle(fontSize: 14, color: iosSecondary),
            ),
          ],
          if (g.daChotCa)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Đã chốt ca ngày này.',
                style: TextStyle(fontSize: 13, color: iosSecondary),
              ),
            ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'In lại phiếu',
            icon: Icons.print_outlined,
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await inPhieuTuDong(
                  context: context,
                  dieuKhien: _dk,
                  giaoDich: g,
                );
              } catch (e) {
                if (mounted)
                  hienThongBao(context, 'In phiếu lỗi: $e', loi: true);
              }
            },
          ),
          // Xóa đơn nhầm: CHỈ chủ mới thấy. Xóa xong quỹ trở lại
          // như trước đơn đó (hoàn đúng số tiền của đơn này).
          if (_dk.laChu) ...[
            const SizedBox(height: 10),
            TintedButton(
              label: 'Xóa đơn này',
              tint: iosRed,
              icon: Icons.delete_outline,
              onPressed: () async {
                final xoa = await _xacNhanXoaDon(ctx, g);
                if (xoa != true) return;
                if (ctx.mounted) Navigator.pop(ctx);
                if (!mounted) return;
                widget.lamMoi();
                setState(() {});
                hienThongBao(
                  context,
                  'Đã xóa đơn ${g.soHieu}. Quỹ đã trở lại như trước.',
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  /// Quỹ thay đổi thế nào khi xóa đơn này (để chủ kiểm tra
  /// trước khi bấm Xóa): vd MUA "Kč +6 800, EUR −200".
  String _moTaHoanQuy(GiaoDich g) {
    final phan = <String>[];
    if (g.loai == 'MUA') {
      phan.add('Kč +${nhomHangNghin(g.tongKc)}');
      for (final d in g.dong) {
        phan.add('${d.tien} −${nhomHangNghin(d.soTien.round())}');
      }
    } else {
      // Xóa đơn BÁN chỉ lấy lại tiền bán (tongKc) — tiền thối
      // không nằm trong quỹ nên không hoàn.
      phan.add('Kč −${nhomHangNghin(g.tongKc)}');
      for (final d in g.dong) {
        phan.add('${d.tien} +${nhomHangNghin(d.soTien.round())}');
      }
    }
    return phan.join(', ');
  }

  Future<bool?> _xacNhanXoaDon(BuildContext ctx, GiaoDich g) async {
    var loi = '';
    return showIosSheet<bool>(
      context: ctx,
      title: 'Xóa đơn ${g.soHieu}?',
      builder: (ctx2, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Đơn này sẽ bị xóa hẳn. Quỹ trở lại như trước khi làm đơn:\n'
            '${_moTaHoanQuy(g)}',
            style: const TextStyle(fontSize: 15),
          ),
          const SizedBox(height: 8),
          const Text(
            'Chỉ xóa khi nhân viên nhập nhầm số tiền. Đơn đã chốt ca thì không xóa được.',
            style: TextStyle(fontSize: 13, color: iosSecondary),
          ),
          if (loi.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(loi, style: const TextStyle(color: iosRed, fontSize: 14)),
          ],
          const SizedBox(height: 16),
          SheetActions(
            primaryLabel: 'Xóa đơn',
            destructive: true,
            onPrimary: () async {
              final loiXoa = await _dk.xoaGiaoDich(g);
              if (loiXoa != null) {
                setState(() => loi = loiXoa);
                return;
              }
              if (ctx2.mounted) Navigator.pop(ctx2, true);
            },
            onCancel: () => Navigator.pop(ctx2, false),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final duLieu = _dk.duLieu;
    final giaoDichXem = _dk.giaoDichNgay(_ngayXem);
    final quyXem = duLieu.quyLichSu
        .where((q) => khoaNgay(q.ngay) == khoaNgay(_ngayXem))
        .toList();
    final xemHomNay = khoaNgay(_ngayXem) == khoaNgay(DateTime.now());
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quỹ & Lịch sử',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: iosLabel,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tiền mặt trong két quầy đổi tiền',
            style: TextStyle(fontSize: 14, color: iosSecondary),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Quỹ tiền mặt',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: iosLabel,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    SizedBox(
                      width: 220,
                      child: _oQuy(
                        'Kč',
                        dinhDangKc(duLieu.quy['Kc'] ?? 0),
                        'Tiền Séc',
                      ),
                    ),
                    for (final tien in duLieu.loaiTien)
                      SizedBox(
                        width: 220,
                        child: _oQuy(
                          tien.ma,
                          dinhDangNgoaiTe(duLieu.quy[tien.ma] ?? 0, tien.ma),
                          tien.ten,
                        ),
                      ),
                  ],
                ),
                // Nhập/rút quỹ: nhân viên cũng làm được — chủ đưa
                // tiền, nhân viên tự nhập số lượng vào quỹ. Mọi lần
                // nhập/rút đều ghi lại giờ và tên người làm, để chủ
                // đối chiếu lúc chốt ca (xem ở mục "Nhập / rút quỹ"
                // bên dưới).
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: '+ Nhập quỹ',
                        onPressed: () => _nhapRutQuy('NHAP'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TintedButton(
                        label: '− Rút quỹ',
                        tint: iosSecondary,
                        onPressed: () => _nhapRutQuy('RUT'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TintedButton(
                  label: 'Rút tất cả',
                  tint: iosRed,
                  icon: Icons.output,
                  onPressed: _rutTatCaQuy,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Nhập / rút quỹ đều ghi lại giờ và người làm, để đối chiếu lúc chốt ca.',
                  style: TextStyle(fontSize: 12, color: iosSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Chọn ngày xem lịch sử — giống hàng chọn ngày ở màn
          // Tỷ giá & Báo cáo: bấm ◀ ▶ để lùi/tới 1 ngày, bấm vào
          // ngày để chọn thẳng từ lịch. Không tới ngày tương lai.
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, color: iosIndigo),
                onPressed: () => _doiNgayXem(-1),
              ),
              Expanded(
                child: Center(
                  child: InkWell(
                    onTap: _chonNgayXem,
                    child: Text(
                      xemHomNay
                          ? 'Hôm nay, ${dinhDangNgaySec(_ngayXem)}'
                          : dinhDangNgaySec(_ngayXem),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, color: iosIndigo),
                onPressed: () => _doiNgayXem(1),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AppSectionHeader(
            icon: Icons.receipt_long,
            title: xemHomNay
                ? 'Lịch sử giao dịch hôm nay'
                : 'Lịch sử giao dịch ${dinhDangNgaySec(_ngayXem)}',
          ),
          const SizedBox(height: 8),
          if (giaoDichXem.isEmpty)
            AppCard(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    xemHomNay
                        ? 'Hôm nay chưa có giao dịch nào.'
                        : 'Ngày ${dinhDangNgaySec(_ngayXem)} chưa có giao dịch nào.',
                    style: const TextStyle(color: iosSecondary),
                  ),
                ),
              ),
            ),
          for (final g in giaoDichXem)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: InkWell(
                  onTap: () => _xemGiaoDich(g),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (g.loai == 'MUA' ? iosBlue : iosTeal)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          g.loai,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: g.loai == 'MUA' ? iosBlue : iosTealDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${dinhDangGio(g.ngay)} • ${g.soHieu} • '
                              '${g.dong.map((d) => dinhDangNgoaiTe(d.soTien, d.tien)).join(' + ')}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${g.nhanVien}${g.daChotCa ? ' • Đã chốt ca' : ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: iosSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        dinhDangKc(g.tongKc),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: iosLabel,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (quyXem.isNotEmpty) ...[
            const SizedBox(height: 8),
            AppSectionHeader(
              icon: Icons.account_balance_wallet,
              title: xemHomNay
                  ? 'Nhập / rút quỹ hôm nay'
                  : 'Nhập / rút quỹ ${dinhDangNgaySec(_ngayXem)}',
            ),
            const SizedBox(height: 8),
            for (final q in quyXem)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${dinhDangGio(q.ngay)} • '
                          '${q.chieu == 'NHAP' ? 'Nhập' : 'Rút'} '
                          '${q.loaiTien == 'Kc' ? dinhDangKc(q.soTien) : dinhDangNgoaiTe(q.soTien, q.loaiTien)}'
                          '${q.lyDo.isNotEmpty ? ' • ${q.lyDo}' : ''}',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                      Text(
                        q.nguoi,
                        style: const TextStyle(
                          fontSize: 12,
                          color: iosSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _oQuy(String nhan, String giaTri, String phu, {bool canhBao = false}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: canhBao ? const Color(0xFFFFF3E0) : iosPageBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (anhCo.containsKey(nhan)) coTien(nhan, cao: 14),
          const SizedBox(height: 2),
          Text(
            giaTri,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: canhBao ? const Color(0xFFE65100) : iosLabel,
            ),
          ),
          Text(
            canhBao ? '$phu • Còn ít — dưới 500 báo chủ' : phu,
            style: const TextStyle(fontSize: 11, color: iosSecondary),
          ),
        ],
      ),
    );
  }
}
