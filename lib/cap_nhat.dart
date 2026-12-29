// Tự động cập nhật app từ GitHub Releases (repo Smenarna-Xiaomi-HTHSHOP, public).
// Windows: kiểm tra tag windows-N mới nhất, tải bộ cài .exe rồi chạy
// silent, app tự mở lại sau khi cài xong (xem [Run] trong installer.iss).
//
// Repo để public nên KHÔNG cần token — gọi API public không xác thực
// là đủ. Link tải trình duyệt github.com/.../releases/download/... cũng
// chạy thẳng, không cần link API của asset như repo riêng tư.
//
// Số bản hiện tại do CI truyền vào lúc build bằng
// --dart-define=APP_BUILD_NUMBER=<số run của workflow> (xem
// lib/phien_ban.dart, soBanHienTai); build tay không có số này thì là 1.
//
// Trên Windows, nếu HttpClient gặp lỗi bắt tay TLS
// (CERTIFICATE_VERIFY_FAILED) thì thử lại bằng WinHTTP của Windows
// (lib/windows_http.dart) — nó dùng TLS gốc của Windows như trình
// duyệt nên tin được chuỗi chứng chỉ mà Dart không xây được (máy cửa
// hàng: mạng ký lại HTTPS).
import 'dart:convert';
import 'dart:io';

import 'windows_cert_store.dart';
import 'windows_http.dart';

const String kUpdateRepoOwner = 'hieuitcz';
const String kUpdateRepoName = 'Smenarna-Xiaomi-HTHSHOP';

/// Tiền tố tag của bản Windows.
const String kWindowsPrefix = 'windows-';

/// HttpClient dùng cho kiểm tra/tải bản mới: trên Windows tin thêm
/// các chứng chỉ gốc trong kho hệ thống (phần mềm diệt virus ở cửa
/// hàng ký lại HTTPS nên HttpClient mặc định báo
/// CERTIFICATE_VERIFY_FAILED). Kho hệ thống chỉ giúp khi CA ký lại
/// nằm trong kho ROOT; nếu chuỗi vẫn không xây được (CA ở kho khác,
/// thiếu mắt xích trung gian) thì _fetchBytes thử lại bằng WinHTTP.
/// Context được giữ lại để chỉ đọc kho chứng chỉ 1 lần.
SecurityContext? _updateSecurityContext;

/// Số chứng chỉ gốc Windows đã nạp vào context tin cậy (chẩn đoán:
// 0 = chưa nạp / không phải Windows / nạp lỗi).
int _loadedWindowsRootCertCount = 0;

/// Số chứng chỉ gốc Windows đã nạp (xem _loadedWindowsRootCertCount).
int get loadedWindowsRootCertCount => _loadedWindowsRootCertCount;

HttpClient createUpdateHttpClient() {
  if (!Platform.isWindows) return HttpClient();
  final cached = _updateSecurityContext;
  if (cached != null) return HttpClient(context: cached);
  final ctx = SecurityContext(withTrustedRoots: true);
  final pems = loadWindowsRootCertificatesPem();
  _loadedWindowsRootCertCount = pems.length;
  for (final pem in pems) {
    try {
      ctx.setTrustedCertificatesBytes(utf8.encode(pem));
    } catch (_) {
      // 1 chứng chỉ lỗi thì bỏ qua, còn các chứng chỉ khác.
    }
  }
  _updateSecurityContext = ctx;
  return HttpClient(context: ctx);
}

/// Thông tin 1 bản mới tìm được trên GitHub Releases.
class UpdateInfo {
  /// Tag đầy đủ, vd 'windows-16'.
  final String tag;

  /// Số bản, vd 16.
  final int number;

  /// Link tải trực tiếp bộ cài .exe.
  final String downloadUrl;

  const UpdateInfo({
    required this.tag,
    required this.number,
    required this.downloadUrl,
  });
}

/// Số bản hiển thị cho người dùng: dạng 1.0 + số bản (không hiện tiền tố
/// windows- như tag, nhìn xấu).
String displayVersion(int buildNumber) => '1.0.$buildNumber';

/// Số lớn nhất trong các tag dạng tiền tố + số (vd windows-16).
/// Bỏ qua tag không khớp tiền tố hoặc không có số. Null nếu không có
/// tag nào khớp.
int? latestReleaseNumber(List<dynamic> releasesJson, String prefix) {
  var best = -1;
  for (final item in releasesJson) {
    if (item is! Map) continue;
    final tag = item['tag_name'];
    if (tag is! String || !tag.startsWith(prefix)) continue;
    final n = int.tryParse(tag.substring(prefix.length));
    if (n != null && n > best) best = n;
  }
  return best < 0 ? null : best;
}

/// Tên file bộ cài của 1 tag (theo đúng quy ước của workflow CI).
String _assetFileName(String tag) => 'SmenarnaXiaomiHTHSHOP-Setup-$tag.exe';

/// Link tải trực tiếp bộ cài của 1 tag.
String releaseDownloadUrl(String tag) {
  final base =
      'https://github.com/$kUpdateRepoOwner/$kUpdateRepoName/releases/download/$tag';
  return '$base/${_assetFileName(tag)}';
}

/// Tên file để lưu bản tải về (vd SmenarnaXiaomiHTHSHOP-Setup-windows-16.exe):
/// lấy từ tag, KHÔNG lấy từ cuối link tải.
String updateDownloadFileName(UpdateInfo info) => _assetFileName(info.tag);

/// Kiểm tra GitHub Releases xem có bản mới hơn [currentBuild] không.
/// Trả null nếu đã là bản mới nhất. Ném lỗi khi mất mạng / API lỗi —
/// người gọi tự quyết định hiện hay giấu lỗi (kiểm tra ngầm thì giấu).
/// API lỗi thì thử feed Atom trên github.com làm dự phòng (không bị
/// giới hạn 60 lần/giờ như API và không cần api.github.com).
/// [apiUri]/[feedUri] chỉ để test trỏ sang server giả.
Future<UpdateInfo?> checkForUpdate({
  required int currentBuild,
  required String prefix,
  Uri? apiUri,
  Uri? feedUri,
  HttpClient? client,
}) async {
  try {
    return await _checkForUpdateViaApi(
      currentBuild: currentBuild,
      prefix: prefix,
      apiUri: apiUri,
      client: client,
    );
  } catch (apiError) {
    // API không tới được (máy cửa hàng: DNS chậm, IPv6 kẹt, hoặc
    // api.github.com bị chặn) thì thử feed Atom trên github.com.
    // Feed cũng lỗi thì giữ lỗi gốc của API để người gọi hiện đúng
    // nguyên nhân.
    try {
      return await checkForUpdateViaFeed(
        currentBuild: currentBuild,
        prefix: prefix,
        feedUri: feedUri,
        client: client,
      );
    } catch (_) {
      throw apiError;
    }
  }
}

/// Đọc hết body của 1 URL bằng HttpClient. Trên Windows, nếu gặp lỗi
/// bắt tay TLS (HandshakeException, vd CERTIFICATE_VERIFY_FAILED ở máy
/// cửa hàng) thì thử lại bằng WinHTTP (TLS gốc của Windows).
/// [badStatus] là đầu câu báo lỗi khi server không trả 200.
/// [client] chỉ để test truyền client giả vào.
Future<List<int>> _fetchBytes(
  Uri uri, {
  HttpClient? client,
  Map<String, String> headers = const {},
  required String badStatus,
}) async {
  final http = client ?? createUpdateHttpClient();
  try {
    final req = await http.getUrl(uri);
    for (final entry in headers.entries) {
      req.headers.set(entry.key, entry.value);
    }
    final res = await req.close().timeout(_checkTimeout);
    if (res.statusCode != 200) {
      throw HttpException('$badStatus ${res.statusCode}');
    }
    final bytes = <int>[];
    await for (final chunk in res) {
      bytes.addAll(chunk);
    }
    return bytes;
  } on HandshakeException {
    if (!Platform.isWindows) rethrow;
    return winHttpGetBytes(uri, headers: headers, timeout: _checkTimeout);
  } finally {
    if (client == null) http.close();
  }
}

/// Phần gọi API GitHub (tách riêng để checkForUpdate thử feed dự phòng
/// khi API lỗi).
Future<UpdateInfo?> _checkForUpdateViaApi({
  required int currentBuild,
  required String prefix,
  Uri? apiUri,
  HttpClient? client,
}) async {
  final uri =
      apiUri ??
      Uri.parse(
        'https://api.github.com/repos/$kUpdateRepoOwner/$kUpdateRepoName/releases?per_page=30',
      );
  final bytes = await _fetchBytes(
    uri,
    client: client,
    headers: {
      'Accept': 'application/vnd.github+json',
      'User-Agent': 'doi-tien-update-check',
    },
    badStatus: 'GitHub API trả về',
  );
  final list = jsonDecode(utf8.decode(bytes)) as List<dynamic>;
  final latest = latestReleaseNumber(list, prefix);
  if (latest == null || latest <= currentBuild) return null;
  final tag = '$prefix$latest';
  return UpdateInfo(
    tag: tag,
    number: latest,
    downloadUrl: releaseDownloadUrl(tag),
  );
}

/// Thời gian chờ tối đa cho 1 lần gọi kiểm tra bản mới (API hoặc feed).
/// Máy cửa hàng mạng chậm/DNS lâu nên 15 giây cũ hay bị hết giờ.
const _checkTimeout = Duration(seconds: 30);

/// Số lớn nhất trong các tag dạng tiền tố + số xuất hiện trong feed
/// Atom của trang Releases (vd `releases/tag/windows-16`).
/// Null nếu không có tag nào khớp.
int? latestFeedReleaseNumber(String feed, String prefix) {
  var best = -1;
  final pattern = RegExp('releases/tag/${RegExp.escape(prefix)}(\\d+)');
  for (final m in pattern.allMatches(feed)) {
    final n = int.tryParse(m.group(1)!);
    if (n != null && n > best) best = n;
  }
  return best < 0 ? null : best;
}

/// Kiểm tra bản mới qua feed Atom của trang Releases trên github.com
/// (không qua API nên không bị giới hạn 60 lần/giờ và không cần
/// api.github.com). Dùng làm dự phòng khi gọi API lỗi.
/// [feedUri] chỉ để test trỏ sang server giả.
Future<UpdateInfo?> checkForUpdateViaFeed({
  required int currentBuild,
  required String prefix,
  Uri? feedUri,
  HttpClient? client,
}) async {
  final uri =
      feedUri ??
      Uri.parse(
        'https://github.com/$kUpdateRepoOwner/$kUpdateRepoName/releases.atom',
      );
  final bytes = await _fetchBytes(
    uri,
    client: client,
    headers: {'User-Agent': 'doi-tien-update-check'},
    badStatus: 'Feed GitHub trả về',
  );
  final body = utf8.decode(bytes);
  final latest = latestFeedReleaseNumber(body, prefix);
  if (latest == null || latest <= currentBuild) return null;
  final tag = '$prefix$latest';
  return UpdateInfo(
    tag: tag,
    number: latest,
    downloadUrl: releaseDownloadUrl(tag),
  );
}

/// Tải file ở [url] về thư mục [dir].
/// Báo tiến độ qua [onProgress] (received, total; total = -1 nếu server
/// không báo độ dài). Ném lỗi khi mất mạng hoặc server không trả 200
/// (không ghi file lỗi ra đĩa).
///
/// Link tải của GitHub luôn trả 302 về objects.githubusercontent.com
/// nên hàm tự đi theo chuyển hướng (tối đa 5 lần).
///
/// [fileName]: tên file lưu xuống (mặc định lấy từ cuối link).
Future<File> downloadUpdateFile(
  String url,
  Directory dir, {
  void Function(int received, int total)? onProgress,
  HttpClient? client,
  String? fileName,
}) async {
  final http = client ?? createUpdateHttpClient();
  final file = File('${dir.path}/${fileName ?? url.split('/').last}');
  try {
    var current = Uri.parse(url);
    HttpClientResponse? res;
    for (var hop = 0; hop <= 5; hop++) {
      try {
        final req = await http.getUrl(current);
        req.followRedirects = false;
        res = await req.close();
      } on HandshakeException {
        // Chỉ bắt tay TLS mới thử lại bằng WinHTTP (lỗi ở giữa lúc tải
        // thì không phải lỗi chứng chỉ, không thử lại).
        if (!Platform.isWindows) rethrow;
        final bytes = await winHttpGetBytes(current, onProgress: onProgress);
        return await file.writeAsBytes(bytes);
      }
      if (_isRedirect(res.statusCode)) {
        final location = res.headers.value(HttpHeaders.locationHeader);
        if (location == null) break;
        await res.drain();
        current = current.resolve(location);
        continue;
      }
      break;
    }
    final finalRes = res;
    if (finalRes == null || finalRes.statusCode != 200) {
      throw HttpException('Tải về lỗi ${finalRes?.statusCode}');
    }
    final sink = file.openWrite();
    var received = 0;
    final total = finalRes.contentLength;
    await for (final chunk in finalRes) {
      received += chunk.length;
      sink.add(chunk);
      onProgress?.call(received, total);
    }
    await sink.close();
    return file;
  } finally {
    if (client == null) http.close();
  }
}

/// Mã trạng thái chuyển hướng (301/302/303/307/308).
bool _isRedirect(int status) =>
    status == 301 ||
    status == 302 ||
    status == 303 ||
    status == 307 ||
    status == 308;

/// File tải về có phải bộ cài Windows thật không: đủ lớn (bộ cài
/// ~13MB, trang lỗi chỉ vài KB) và bắt đầu bằng 'MZ' (đầu file .exe).
/// Chống trường hợp link tải trả về trang lỗi mà vẫn ghi ra đĩa.
Future<bool> isValidWindowsExe(File file) async {
  try {
    if (!await file.exists()) return false;
    if (await file.length() < 1024 * 1024) return false;
    final raf = await file.open();
    try {
      final head = await raf.read(2);
      return head.length == 2 && head[0] == 0x4D && head[1] == 0x5A;
    } finally {
      await raf.close();
    }
  } catch (_) {
    return false;
  }
}

/// Nội dung file .vbs chạy bộ cài Windows: chờ 3 giây cho app thoát
/// hẳn (để file không bị khóa) rồi chạy bộ cài silent, xong tự xóa
/// chính nó. Chạy qua wscript nên KHÔNG hiện cửa sổ cmd nào cả —
/// .bat thì hiện cửa sổ đen 3 giây, user chê. `On Error Resume Next`
/// để lỗi (nếu có) cũng im lặng, không bật popup.
/// Đường dẫn bộ cài nằm trong dấu ngoặc kép kép của VBScript
/// (`"""đường dẫn""`) nên có khoảng trắng cũng chạy đúng.
String updateLaunchScript(String installerPath) =>
    'On Error Resume Next\r\n'
    'WScript.Sleep 3000\r\n'
    'CreateObject("WScript.Shell").Run """$installerPath"" /SILENT", 0, False\r\n'
    'CreateObject("Scripting.FileSystemObject").DeleteFile WScript.ScriptFullName\r\n';

/// Windows: ghi file .vbs rồi chạy nó bằng wscript (tách tiến trình,
/// hoàn toàn ẩn, không cửa sổ cmd), rồi thoát app ngay. Bộ cài xong
/// sẽ tự mở lại app (mục [Run] trong installer.iss, không có
/// skipifsilent).
Future<void> launchInstallerAndExit(String installerPath) async {
  final vbs = File('${File(installerPath).parent.path}\\doi-tien-cap-nhat.vbs');
  await vbs.writeAsString(updateLaunchScript(installerPath), flush: true);
  await Process.start('wscript.exe', [
    vbs.path,
  ], mode: ProcessStartMode.detached);
  exit(0);
}
