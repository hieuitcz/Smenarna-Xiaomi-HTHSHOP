// Lưu dữ liệu local trên máy (offline hoàn toàn): toàn bộ dữ liệu
// app nằm trong 1 file JSON doi-tien-bang-gia.json ở thư mục AppData.
// File hỏng hoặc chưa có thì dùng mặc định, không làm app tắt.
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'mo_hinh.dart';

class KhoDuLieu {
  /// Thư mục ghi đè khi test (không dùng AppData thật).
  final Directory? thuMucGhiDe;

  KhoDuLieu({this.thuMucGhiDe});

  Future<Directory> get _thuMuc async {
    if (thuMucGhiDe != null) return thuMucGhiDe!;
    return getApplicationSupportDirectory();
  }

  Future<File> get tepDuLieu async =>
      File('${(await _thuMuc).path}/doi-tien-bang-gia.json');

  /// File dữ liệu của app Đổi tiền cũ (cùng AppData\\Roaming\\
  /// com.hieule, thư mục anh em "Doi tien HTHSHOP"). Chỉ ĐỌC để
  /// nhập lần đầu, không bao giờ ghi vào file cũ.
  Future<List<File>> _tepDuLieuCu() async {
    final thuMuc = await _thuMuc;
    return [
      File('${thuMuc.parent.path}/Smenarna HTHSHOP/doi-tien-bang-gia.json'),
      File('${thuMuc.parent.path}/Doi tien HTHSHOP/doi-tien.json'),
      File('${thuMuc.path}/doi-tien.json'),
    ];
  }

  /// Đọc dữ liệu đã lưu. Chưa có hoặc hỏng thì trả về mặc định.
  Future<DuLieu> docDuLieu() async {
    try {
      final tep = await tepDuLieu;
      if (!await tep.exists()) {
        // Lần mở đầu: nhập dữ liệu từ app Đổi tiền cũ nếu có
        // (tỉ giá/quỹ/giao dịch giữ nguyên, file cũ không bị đụng).
        for (final tepCu in await _tepDuLieuCu()) {
          if (await tepCu.exists()) {
            final duLieu = DuLieu.fromJson(
              jsonDecode(await tepCu.readAsString()) as Map<String, dynamic>,
            );
            await luuDuLieu(duLieu);
            return duLieu;
          }
        }
        return DuLieu.macDinh();
      }
      final noiDung = await tep.readAsString();
      return DuLieu.fromJson(jsonDecode(noiDung) as Map<String, dynamic>);
    } catch (_) {
      return DuLieu.macDinh();
    }
  }

  /// Ghi toàn bộ dữ liệu xuống file local.
  Future<void> luuDuLieu(DuLieu duLieu) async {
    final tep = await tepDuLieu;
    await tep.create(recursive: true);
    await tep.writeAsString(jsonEncode(duLieu.toJson()));
  }

  /// Sao lưu file JSON ra thư mục Documents, trả về đường dẫn file.
  Future<String> saoLuuRaDocuments() async {
    final tep = await tepDuLieu;
    final thuMuc = await getApplicationDocumentsDirectory();
    final gio = DateTime.now();
    final ten =
        'doi-tien-bang-gia-backup-${gio.year}${gio.month.toString().padLeft(2, '0')}${gio.day.toString().padLeft(2, '0')}-${gio.hour.toString().padLeft(2, '0')}${gio.minute.toString().padLeft(2, '0')}.json';
    final dich = File('${thuMuc.path}/$ten');
    if (!await tep.exists()) {
      throw Exception('Chưa có dữ liệu để sao lưu.');
    }
    await tep.create(recursive: true);
    await dich.writeAsBytes(await tep.readAsBytes());
    return dich.path;
  }

  /// Khôi phục dữ liệu từ file sao lưu trong Documents (file
  /// doi-tien-backup-*.json mới nhất). Trả về null nếu không tìm thấy.
  Future<String?> khoiPhucTuDocuments() async {
    final thuMuc = await getApplicationDocumentsDirectory();
    final danhSach = thuMuc
        .listSync()
        .whereType<File>()
        .where(
          (f) =>
              f.path.contains('doi-tien-bang-gia-backup-') &&
              f.path.endsWith('.json'),
        )
        .toList();
    if (danhSach.isEmpty) return null;
    danhSach.sort(
      (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
    );
    final tep = await tepDuLieu;
    await tep.create(recursive: true);
    await tep.writeAsBytes(await danhSach.first.readAsBytes());
    return danhSach.first.path;
  }
}
