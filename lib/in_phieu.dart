// In phiếu + báo cáo: vẽ PDF bằng gói pdf, gửi ra máy in bằng
// gói printing. Phiếu khổ cuộn 80mm, báo cáo ngày khổ A4.
// Font LiberationSans đóng gói sẵn để dấu Séc in đúng.
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'dieu_khien.dart';
import 'dinh_dang.dart';
import 'mo_hinh.dart';

/// Tìm máy in trong danh sách theo url đã lưu. Không có thì null.
Printer? timMayInTrongDanhSach(List<Printer> danhSach, String? url) {
  if (url == null || url.isEmpty) return null;
  for (final mayIn in danhSach) {
    if (mayIn.url == url) return mayIn;
  }
  return null;
}

/// Lấy máy in mặc định đã lưu trong Cài đặt (nếu còn trong danh sách).
Future<Printer?> timMayInMacDinh(String? url) async {
  if (url == null || url.isEmpty) return null;
  try {
    final danhSach = await Printing.listPrinters();
    return timMayInTrongDanhSach(danhSach, url);
  } catch (_) {
    return null;
  }
}

/// In 1 file PDF: có máy in mặc định thì in thẳng, chưa có thì hiện
/// hộp thoại chọn máy in của hệ thống. Trả về true nếu đã gửi in.
Future<bool> inPdf({
  required Future<Uint8List> Function(PdfPageFormat format) taoPdf,
  required String? mayInUrl,
  required String tenTaiLieu,
}) async {
  final mayIn = await timMayInMacDinh(mayInUrl);
  if (mayIn != null) {
    return Printing.directPrintPdf(
      printer: mayIn,
      onLayout: taoPdf,
      name: tenTaiLieu,
    );
  }
  return Printing.layoutPdf(onLayout: taoPdf, name: tenTaiLieu);
}

/// Bề rộng nội dung phiếu sau khi trừ lề (đơn vị point).
/// Giấy 80mm nhưng vùng in được thật của máy in nhiệt chỉ ~72mm:
/// để nguyên khổ 80mm thì driver in 100% đẩy nội dung sang phải —
/// lề trái rộng, chữ phải chạm mép vùng in nên bị cắt. Dùng khổ
/// trang 72mm + lề 3mm mỗi bên thì nội dung chỉ 66mm, vừa vùng in
/// của mọi máy nhiệt 80mm (kinh nghiệm từ app In Mác Giá).
const double rongPhieu80Pt = 66 * PdfPageFormat.mm;

/// Ước lượng bề rộng 1 dòng chữ (point) theo cỡ chữ, dùng hệ số trung
/// bình của font Liberation Sans (chữ thường ~0.55, chữ hoa ~0.72,
/// chữ số ~0.58, khoảng trắng/dấu câu ~0.30, chữ đậm ×1.08).
/// Chỉ để test chống tràn phiếu — không dùng để vẽ.
double uocLuongRongChu(String chu, double coChu, {bool dam = false}) {
  var heSo = 0.0;
  for (final kyTu in chu.runes) {
    final ch = String.fromCharCode(kyTu);
    if (ch == ' ' || ch == '.' || ch == ',' || ch == '/' || ch == ':') {
      heSo += 0.30;
    } else if (ch == '—' || ch == '–') {
      heSo += 1.0;
    } else if (ch == '•') {
      heSo += 0.55;
    } else if (RegExp(r'[0-9]').hasMatch(ch)) {
      heSo += 0.58;
    } else if (RegExp(r'[A-ZÁČĎÉĚÍŇÓŘŠŤÚŮÝŽ]').hasMatch(ch)) {
      heSo += 0.72;
    } else {
      heSo += 0.55;
    }
  }
  return heSo * coChu * (dam ? 1.08 : 1.0);
}

Future<pw.Font> _fontThuong() async {
  final duLieu = await rootBundle.load(
    'assets/fonts/LiberationSans-Regular.ttf',
  );
  return pw.Font.ttf(duLieu);
}

Future<pw.Font> _fontDam() async {
  final duLieu = await rootBundle.load('assets/fonts/LiberationSans-Bold.ttf');
  return pw.Font.ttf(duLieu);
}

/// Số tiền trên phiếu kiểu Séc: nhóm nghìn dấu cách, 2 số thập
/// phân dấu phẩy ("1 100,00").
String dinhDangTienPhieu(double so) {
  final am = so < 0;
  final tron = (so.abs() * 100).round();
  final nguyen = tron ~/ 100;
  final le = tron % 100;
  return '${am ? '-' : ''}${nhomHangNghin(nguyen)},'
      '${le.toString().padLeft(2, '0')}';
}

/// Số lượng ngoại tệ trên phiếu: nguyên thì không thập phân
/// ("50"), lẻ thì 2 số thập phân ("50,50").
String dinhDangSoLuongPhieu(double so) {
  if (so == so.truncateToDouble()) return nhomHangNghin(so.toInt());
  return dinhDangTienPhieu(so);
}

/// Ngày trên phiếu: dd.MM.yyyy ("27.12.2026").
String ngayPhieu(DateTime ngay) =>
    '${ngay.day.toString().padLeft(2, '0')}.'
    '${ngay.month.toString().padLeft(2, '0')}.${ngay.year}';

/// Giờ trên phiếu: HH:mm:ss ("11:03:02").
String gioPhieu(DateTime ngay) =>
    '${ngay.hour.toString().padLeft(2, '0')}:'
    '${ngay.minute.toString().padLeft(2, '0')}:'
    '${ngay.second.toString().padLeft(2, '0')}';

/// Tiêu đề phiếu theo chiều giao dịch (mẫu FORTIA).
String tieuDePhieu(String loai) => loai == 'MUA'
    ? 'Nákupní odpočet / Receipt - buy'
    : 'Prodejní odpočet / Receipt - sell';

/// Phần làm tròn trên phiếu: tổng thu/trả − giá trị gộp − phí.
/// Mẫu FORTIA ghi dòng "zaokr. na / rounded to 1 CZK".
double tinhZaokrouhleni(GiaoDich giaoDich) {
  var gop = 0.0;
  for (final d in giaoDich.dong) {
    gop += d.soTien * d.tyGia;
  }
  return giaoDich.tongKc - gop - giaoDich.phi;
}

/// Điều khoản trên phiếu — chép đúng mẫu FORTIA anh gửi 29.12.2026.
const String khieuNaiSec =
    'Klient má právo podat návrh na mimosoudní řešení sporu vzniklého z finanční služby Kanceláři finančního arbitra (adresa: Legerova 1581/69, 110 00 Praha 1, www.finarbitr.cz), nebo stížnost u České národní banky (ČNB) (adresa: Na Příkopě 864/28, 115 03 Praha 1, www.cnb.cz).';
const String khieuNaiAnh =
    'The client has the right to submit proposal to solve the conflict incurred by the financial services to the Office of Financial Arbiter (address: Legerova 1581/69, 110 00 Praha 1, www.finarbitr.cz), or submit a complaint to Czech National Bank (CNB) (address: Na Příkopě 864/28, 115 03 Praha 1, www.cnb.cz).';
const List<String> dieuKhoanSec = [
  '1. Zákazník může od smlouvy o směnárenském obchodu (dále jen smlouvy) odstoupit do 3 hodin od provedení obchodu, a to v této provozovně a v celém rozsahu smlouvy.',
  '2. Přesahuje-li částka složená zákazníkem k provedení směny částku odpovídající 1000 EUR, může zákazník odstoupit od smlouvy podle bodu 1 v rozsahu, v němž jím složená částka odpovídá částce 1000 EUR.',
  '3. Lhůta podle bodu 1 běží pouze během provozní doby této provozovny. Je-li tato lhůta přerušena, neskončí dříve než 30 minut od okamžiku, kdy začala znovu běžet.',
  '4. Odstoupí-li zákazník od smlouvy podle bodu 1 až 3, může provozovatel zákazníkovi místo částky složené zákazníkem vyplatit rozdíl mezi částkou, která by byla zákazníkovi vyplacena po provedení směny při použití kurzu české měny k cizí měně vyhlášeného ČNB pro den předcházející směně, a částkou, která byla zákazníkovi po provedení směny skutečně vyplacena. V tomto případě zákazník přijaté peněžní prostředky nevrací.',
  '5. Brání-li zákazníkovi v odstoupení od smlouvy překážka na straně provozovatele nebo byl-li provozovatelem uveden v omyl nebo jej provozovatel neinformoval o právu odstoupit od smlouvy, může od smlouvy odstoupit ve lhůtě 6 měsíců ode dne provedení směnárenského obchodu, a to i v jiné provozovně provozovatele.',
  '6. Zákazník odstoupí od směnárenského obchodu tím, že v provozovně, kde byl obchod proveden, osobně projeví vůli od obchodu odstoupit a vrátí peněžní prostředky, které mu byly původně vyplacené, případně jejich vrácení nabídne a provozovatel je nepřijme. Vznikají-li pochybnosti ohledně odstoupeného směnárenského obchodu, provozovatel může požadovat doklad o tomto obchodu.',
];
const List<String> dieuKhoanAnh = [
  '1. The Customer may withdraw from the Foreign Exchange Contract (hereinafter referred to as the "Contract") within 3 hours following the execution of the transaction, at this facility and in the entirety of the Contract.',
  '2. Where the amount deposited by the Customer for the execution of the transaction exceeds the amount of EUR 1000, the Customer may withdraw from the Contract in accordance with Point 1 to the extent in which the amount deposited corresponds to the amount of EUR 1000.',
  '3. The period referred to in Point 1 shall only run during the opening hours of this facility. Should this period be interrupted, it shall not end earlier than 30 minutes after it started running again.',
  '4. Should the Customer withdraw from the Contract in accordance with Points 1 to 3, the Operator may, instead of the amount deposited by the Customer, pay the Customer the difference between the amount paid to the Customer after the exchange was made using the exchange rate of the Czech currency to the foreign currency announced by the CNB for the day preceding the exchange and the amount actually paid to the Customer after the exchange. In this case, the Customer does not return the funds received.',
  '5. Should there be an obstacle on part of the Operator that prevents the Customer to withdraw from the Contract or should the Customer be misled or the Operator has failed to inform him/her of the right to withdraw from the Contract, the Customer may withdraw from the Contract within 6 months from the date of the execution of the exchange transaction, even in another Operator\'s facility.',
  '6. The Customer withdraws from the foreign exchange trade by requesting to withdraw from the trade in person in the branch where the trade was transacted, and the client returns the funds paid to him/her previously or offers to return the funds and the operator does not accept it. In case of doubts about the withdrawn trade, the operator can require a document about the trade.',
];

/// Tên in ở dòng "vystavil / cashier:": tên ghi lúc giao dịch,
/// trống thì lấy tên nhân viên đang nhập trong Cài đặt (in lại
/// phiếu cũ sau khi mới nhập tên vẫn hiện tên).
String tenCashier(DuLieu duLieu, GiaoDich giaoDich) =>
    giaoDich.nhanVien.trim().isNotEmpty
    ? giaoDich.nhanVien.trim()
    : duLieu.nhanVien.trim();

/// Vẽ phiếu giao dịch khổ cuộn 80mm đúng mẫu FORTIA:
/// đầu công ty/chi nhánh, tiêu đề Nákupní/Prodejní odpočet, số
/// phiếu, ngày giờ, bảng kód/množství/kurz/gross, poplatek,
/// zaokrouhlení, čistá částka, giờ mở cửa + liên hệ, quyền khiếu
/// nại, điều khoản rút khỏi hợp đồng Séc + Anh, cashier cuối phiếu.
Future<Uint8List> vePhieuPdf(DuLieu duLieu, GiaoDich giaoDich) async {
  final thuong = await _fontThuong();
  final dam = await _fontDam();
  final doc = pw.Document();
  final chuDe = pw.ThemeData.withFont(base: thuong, bold: dam);
  final tt = duLieu.thongTinPhieu;

  pw.Widget dongTrai(String chu, {double co = 8.5, bool damChu = false}) =>
      pw.Text(
        chu,
        style: pw.TextStyle(
          fontSize: co,
          fontWeight: damChu ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      );
  pw.Widget dongGiua(String chu, {double co = 8.5}) => pw.Center(
    child: pw.Text(
      chu,
      textAlign: pw.TextAlign.center,
      style: pw.TextStyle(fontSize: co),
    ),
  );
  pw.Widget doanVan(String chu) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 4),
    child: pw.Text(
      chu,
      textAlign: pw.TextAlign.justify,
      // Điều khoản cỡ 6.5 (anh chốt 29.12.2026), giãn dòng thoáng.
      style: const pw.TextStyle(fontSize: 6.5, lineSpacing: 2.5),
    ),
  );
  pw.Widget oBang(
    String chu, {
    bool canPhai = false,
    bool damChu = false,
    double co = 8.5,
  }) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
    child: pw.Text(
      chu,
      textAlign: canPhai ? pw.TextAlign.right : pw.TextAlign.left,
      style: pw.TextStyle(
        fontSize: co,
        fontWeight: damChu ? pw.FontWeight.bold : pw.FontWeight.normal,
      ),
    ),
  );

  doc.addPage(
    pw.MultiPage(
      // Giấy 80mm, vùng in thật ~72mm: khổ trang 72mm + lề 3mm
      // mỗi bên (nội dung 66mm). Phiếu đủ điều khoản Séc + Anh dài
      // ~455mm: để 1 trang cao vô hạn thì driver máy in nhiệt chỉ
      // in tới hết khổ giấy đặt trong máy (~297mm) rồi cắt mất
      // phần tiếng Anh + cashier (anh in thử 29.12.2026). Chia
      // trang 297mm thì máy in in tiếp trang 2 trên cuộn giấy.
      pageFormat: PdfPageFormat(
        72 * PdfPageFormat.mm,
        297 * PdfPageFormat.mm,
        marginLeft: 3 * PdfPageFormat.mm,
        marginRight: 3 * PdfPageFormat.mm,
        marginTop: 2 * PdfPageFormat.mm,
        marginBottom: 2 * PdfPageFormat.mm,
      ),
      theme: chuDe,
      build: (context) => [
        // Đầu phiếu: công ty + chi nhánh (sửa trong Cài đặt).
        if (tt.congTy.isNotEmpty) dongTrai(tt.congTy),
        if (tt.diaChiCongTy.isNotEmpty) dongTrai(tt.diaChiCongTy),
        if (tt.thanhPhoCongTy.isNotEmpty) dongTrai(tt.thanhPhoCongTy),
        if (tt.maSoThue.isNotEmpty) dongTrai('IČ/ID: ${tt.maSoThue}'),
        pw.SizedBox(height: 8),
        // Dòng chi nhánh tự theo tên công ty trong Cài đặt.
        if (tt.congTy.isNotEmpty) dongTrai('Směnárna ${tt.congTy}'),
        if (tt.diaChiChiNhanh.isNotEmpty) dongTrai(tt.diaChiChiNhanh),
        if (tt.thanhPhoChiNhanh.isNotEmpty) dongTrai(tt.thanhPhoChiNhanh),
        pw.SizedBox(height: 10),
        pw.Divider(thickness: 0.5),
        pw.FittedBox(
          fit: pw.BoxFit.scaleDown,
          alignment: pw.Alignment.centerLeft,
          child: pw.Text(
            tieuDePhieu(giaoDich.loai),
            // To gấp đôi thân phiếu 8.5 (anh chốt 29.12.2026),
            // không đậm.
            style: const pw.TextStyle(fontSize: 17),
          ),
        ),
        pw.FittedBox(
          fit: pw.BoxFit.scaleDown,
          alignment: pw.Alignment.centerLeft,
          child: pw.Text(
            'číslo / No.: ${giaoDich.so}',
            style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.Divider(thickness: 0.5),
        dongTrai('datum / date: ${ngayPhieu(giaoDich.ngay)}', co: 9),
        dongTrai('čas / time: ${gioPhieu(giaoDich.ngay)}', co: 9),
        pw.SizedBox(height: 10),
        // Bảng giao dịch: kód ISO | množství | kurz | gross.
        pw.Table(
          columnWidths: const {
            0: pw.FlexColumnWidth(1.15),
            1: pw.FlexColumnWidth(1.05),
            2: pw.FlexColumnWidth(0.85),
            3: pw.FlexColumnWidth(1.25),
          },
          children: [
            pw.TableRow(
              children: [
                oBang('kód ISO\ncode ISO'),
                oBang('množství\namount', canPhai: true),
                oBang('kurz\nrate', canPhai: true),
                oBang('kurz.hodn.\ngross (CZK)', canPhai: true),
              ],
            ),
            for (final d in giaoDich.dong)
              pw.TableRow(
                children: [
                  oBang('1 ${d.tien}${d.tienCu ? ' (stará)' : ''}', co: 9),
                  oBang(dinhDangSoLuongPhieu(d.soTien), canPhai: true, co: 9),
                  oBang(dinhDangTienPhieu(d.tyGia), canPhai: true, co: 9),
                  oBang(
                    dinhDangTienPhieu(d.soTien * d.tyGia),
                    canPhai: true,
                    co: 9,
                  ),
                ],
              ),
          ],
        ),
        // Nhãn poplatek/zaokr. trải dài như mẫu, giá trị thẳng
        // cột gross (rộng 54pt).
        for (final dong in [
          ('poplatek / commission', giaoDich.phi),
          ('zaokr. na / rounded to 1 CZK', tinhZaokrouhleni(giaoDich)),
        ])
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(
                  dong.$1,
                  textAlign: pw.TextAlign.right,
                  style: const pw.TextStyle(fontSize: 8.5),
                ),
              ),
              pw.SizedBox(
                width: 54,
                child: pw.Text(
                  dinhDangTienPhieu(dong.$2),
                  textAlign: pw.TextAlign.right,
                  style: const pw.TextStyle(fontSize: 8.5),
                ),
              ),
            ],
          ),
        pw.Divider(thickness: 0.5),
        pw.Row(
          children: [
            pw.Expanded(
              child: dongTrai('čistá částka / net amount CZK', co: 9),
            ),
            dongTrai(
              dinhDangTienPhieu(giaoDich.tongKc.toDouble()),
              co: 10,
              damChu: true,
            ),
          ],
        ),
        if (giaoDich.loai == 'BAN' && giaoDich.khachDua != null) ...[
          pw.Row(
            children: [
              pw.Expanded(child: dongTrai('placeno / paid CZK', co: 9)),
              dongTrai(dinhDangTienPhieu(giaoDich.khachDua!.toDouble()), co: 9),
            ],
          ),
          pw.Row(
            children: [
              pw.Expanded(child: dongTrai('vráceno / change CZK', co: 9)),
              dongTrai(dinhDangTienPhieu(giaoDich.traLai.toDouble()), co: 9),
            ],
          ),
        ],
        // Thông tin khách (giao dịch lớn) — chỉ in khi đã ghi.
        if (giaoDich.tenKhach.isNotEmpty) ...[
          pw.SizedBox(height: 6),
          dongTrai('Zákazník / Customer: ${giaoDich.tenKhach}'),
          if (giaoDich.loaiGiayTo.isNotEmpty)
            dongTrai('Druh dokladu / ID type: ${giaoDich.loaiGiayTo}'),
          if (giaoDich.soGiayTo.isNotEmpty)
            dongTrai('Číslo dokladu / ID No.: ${giaoDich.soGiayTo}'),
          if (giaoDich.hanGiayTo.isNotEmpty)
            dongTrai('Platnost / Expiry: ${giaoDich.hanGiayTo}'),
          if (giaoDich.quocGia.isNotEmpty)
            dongTrai('Stát / Country: ${giaoDich.quocGia}'),
        ],
        pw.SizedBox(height: 10),
        dongGiua('Provozní doba / business hours:'),
        if (tt.gioMoCua.isNotEmpty) dongGiua(tt.gioMoCua),
        if (tt.email.isNotEmpty) dongGiua('e-mail: ${tt.email}'),
        if (tt.dienThoai.isNotEmpty) dongGiua('tel.: ${tt.dienThoai}'),
        pw.SizedBox(height: 6),
        doanVan(khieuNaiSec),
        doanVan(khieuNaiAnh),
        pw.SizedBox(height: 4),
        for (final muc in dieuKhoanSec) doanVan(muc),
        dongGiua('Více na webu: www.cnb.cz/exchange', co: 8),
        pw.SizedBox(height: 4),
        for (final muc in dieuKhoanAnh) doanVan(muc),
        dongGiua('More on the website: www.cnb.cz/exchange', co: 8),
        pw.SizedBox(height: 10),
        dongTrai('vystavil / cashier: ${tenCashier(duLieu, giaoDich)}', co: 9),
        // Đẩy giấy thêm 1 đoạn để xé phiếu không mất dòng cuối.
        pw.SizedBox(height: 24),
      ],
    ),
  );
  return doc.save();
}

/// Vẽ báo cáo ngày khổ A4 (dùng cho Chốt ca + Xuất PDF).
Future<Uint8List> veBaoCaoNgayPdf(
  DuLieu duLieu,
  DateTime ngay,
  BaoCaoNgay baoCao,
) async {
  final thuong = await _fontThuong();
  final dam = await _fontDam();
  final doc = pw.Document();
  final chuDe = pw.ThemeData.withFont(base: thuong, bold: dam);
  final giaoDich =
      duLieu.giaoDich.where((g) => khoaNgay(g.ngay) == khoaNgay(ngay)).toList()
        ..sort((a, b) => a.ngay.compareTo(b.ngay));

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      theme: chuDe,
      build: (context) => [
        pw.Text(
          'BÁO CÁO NGÀY — ${dinhDangNgaySec(ngay)}',
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
        ),
        if (duLieu.tenCuaHang.isNotEmpty)
          pw.Text(duLieu.tenCuaHang, style: const pw.TextStyle(fontSize: 11)),
        pw.SizedBox(height: 12),
        pw.Table(
          border: pw.TableBorder.all(width: 0.5),
          children: [
            pw.TableRow(
              children: [
                _oBaoCao('Tổng mua vào (Kč)', true),
                _oBaoCao('Tổng bán ra (Kč)', true),
                _oBaoCao('Lãi chênh lệch (Kč)', true),
                _oBaoCao('Số giao dịch', true),
              ],
            ),
            pw.TableRow(
              children: [
                _oBaoCao(dinhDangKc(baoCao.muaVao), false),
                _oBaoCao(dinhDangKc(baoCao.banRa), false),
                _oBaoCao(dinhDangKc(baoCao.lai.round()), false),
                _oBaoCao('${baoCao.soGiaoDich}', false),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'Chi tiết theo loại tiền',
          style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        pw.Table(
          border: pw.TableBorder.all(width: 0.5),
          children: [
            pw.TableRow(
              children: [
                _oBaoCao('Tiền', true),
                _oBaoCao('Mua vào (Kč)', true),
                _oBaoCao('Bán ra (Kč)', true),
                _oBaoCao('Lãi (Kč)', true),
              ],
            ),
            for (final tien in baoCao.theoTien.keys)
              pw.TableRow(
                children: [
                  _oBaoCao(tien, false),
                  _oBaoCao(dinhDangKc(baoCao.theoTien[tien]!.muaVao), false),
                  _oBaoCao(dinhDangKc(baoCao.theoTien[tien]!.banRa), false),
                  _oBaoCao(
                    dinhDangKc(baoCao.theoTien[tien]!.lai.round()),
                    false,
                  ),
                ],
              ),
          ],
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'Danh sách giao dịch',
          style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        pw.Table(
          border: pw.TableBorder.all(width: 0.5),
          children: [
            pw.TableRow(
              children: [
                _oBaoCao('Số phiếu', true),
                _oBaoCao('Giờ', true),
                _oBaoCao('Loại', true),
                _oBaoCao('Nội dung', true),
                _oBaoCao('Tổng (Kč)', true),
                _oBaoCao('Nhân viên', true),
              ],
            ),
            for (final g in giaoDich)
              pw.TableRow(
                children: [
                  _oBaoCao(g.soHieu, false),
                  _oBaoCao(dinhDangGio(g.ngay), false),
                  _oBaoCao(g.loai, false),
                  _oBaoCao(
                    g.dong
                        .map((d) => dinhDangNgoaiTe(d.soTien, d.tien))
                        .join(' + '),
                    false,
                  ),
                  _oBaoCao(dinhDangKc(g.tongKc), false),
                  _oBaoCao(g.nhanVien, false),
                ],
              ),
          ],
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'Lãi chênh lệch = tổng (tỷ giá bán − tỷ giá mua) × số ngoại tệ '
          'đã bán, tính theo tỷ giá lúc giao dịch. Phí dịch vụ 0%.',
          style: const pw.TextStyle(fontSize: 9),
        ),
      ],
    ),
  );
  return doc.save();
}

pw.Widget _oBaoCao(String chu, bool laTieuDe) => pw.Padding(
  padding: const pw.EdgeInsets.all(5),
  child: pw.Text(
    chu,
    style: pw.TextStyle(
      fontSize: 10,
      fontWeight: laTieuDe ? pw.FontWeight.bold : pw.FontWeight.normal,
    ),
  ),
);

/// Xuất báo cáo ngày ra CSV (dấu ; để Excel Séc mở đúng cột).
String veBaoCaoNgayCsv(DuLieu duLieu, DateTime ngay, BaoCaoNgay baoCao) {
  final dong = <String>[];
  dong.add('Bao cao ngay;${dinhDangNgaySec(ngay)};${duLieu.tenCuaHang}');
  dong.add('Tong mua vao (Kc);${baoCao.muaVao}');
  dong.add('Tong ban ra (Kc);${baoCao.banRa}');
  dong.add('Lai chenh lech (Kc);${baoCao.lai.round()}');
  dong.add('So giao dich;${baoCao.soGiaoDich}');
  dong.add('');
  dong.add(
    'So phieu;Gio;Loai;Tien;So tien;Ty gia;Thanh tien (Kc);'
    'Tong (Kc);Khach dua (Kc);Tra lai (Kc);Nhan vien;Khach hang',
  );
  final giaoDich =
      duLieu.giaoDich.where((g) => khoaNgay(g.ngay) == khoaNgay(ngay)).toList()
        ..sort((a, b) => a.ngay.compareTo(b.ngay));
  for (final g in giaoDich) {
    for (final d in g.dong) {
      dong.add(
        [
          g.soHieu,
          dinhDangGio(g.ngay),
          g.loai,
          d.tien,
          d.soTien.toString().replaceAll('.', ','),
          d.tyGia.toString().replaceAll('.', ','),
          d.thanhTien,
          g.tongKc,
          g.khachDua ?? '',
          g.traLai,
          g.nhanVien,
          g.tenKhach,
        ].join(';'),
      );
    }
  }
  return '${dong.join('\r\n')}\r\n';
}
