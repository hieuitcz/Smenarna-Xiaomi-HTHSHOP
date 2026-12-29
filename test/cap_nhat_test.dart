// Test cho tính năng tự động cập nhật (lib/cap_nhat.dart):
// chọn số bản mới nhất theo tiền tố tag, link tải, kiểm tra qua API giả
// và tải file qua server HTTP local (không chạm mạng thật).
import 'dart:io';

import 'package:doi_tien_bang_gia/cap_nhat.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('latestReleaseNumber', () {
    const releases = [
      {'tag_name': 'windows-15'},
      {'tag_name': 'windows-16'},
      {'tag_name': 'windows-x'},
      {'tag_name': 'windows-'},
      {'tag_name': 123},
      {'other': 'windows-99'},
    ];

    test('lấy số lớn nhất theo tiền tố windows-', () {
      expect(latestReleaseNumber(releases, 'windows-'), 16);
    });

    test('không có tag khớp thì null', () {
      expect(latestReleaseNumber(releases, 'macos-'), isNull);
      expect(latestReleaseNumber([], 'windows-'), isNull);
    });
  });

  group('displayVersion', () {
    test('16 thành 1.0.16', () {
      expect(displayVersion(16), '1.0.16');
    });

    test('0 thành 1.0.0', () {
      expect(displayVersion(0), '1.0.0');
    });
  });

  group('releaseDownloadUrl', () {
    test('Windows tải bộ cài .exe từ repo Smenarna-Xiaomi-HTHSHOP', () {
      expect(
        releaseDownloadUrl('windows-16'),
        'https://github.com/hieuitcz/Smenarna-Xiaomi-HTHSHOP/releases/download/windows-16/SmenarnaXiaomiHTHSHOP-Setup-windows-16.exe',
      );
    });
  });

  group('updateDownloadFileName', () {
    test('tên file bộ cài .exe theo tag', () {
      const info = UpdateInfo(
        tag: 'windows-16',
        number: 16,
        downloadUrl: 'https://example.com/x.exe',
      );
      expect(
        updateDownloadFileName(info),
        'SmenarnaXiaomiHTHSHOP-Setup-windows-16.exe',
      );
    });
  });

  group('checkForUpdate qua API giả', () {
    late HttpServer server;
    late Uri apiUri;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      apiUri = Uri.parse('http://127.0.0.1:${server.port}/releases');
      server.listen((req) async {
        req.response.headers.contentType = ContentType.json;
        req.response.write(
          '[{"tag_name":"windows-15"},{"tag_name":"windows-16"}]',
        );
        await req.response.close();
      });
    });

    tearDown(() => server.close(force: true));

    test('có bản mới hơn thì trả UpdateInfo', () async {
      final info = await checkForUpdate(
        currentBuild: 15,
        prefix: 'windows-',
        apiUri: apiUri,
      );
      expect(info, isNotNull);
      expect(info!.tag, 'windows-16');
      expect(info.number, 16);
      expect(info.downloadUrl, contains('windows-16'));
      expect(
        info.downloadUrl,
        contains('SmenarnaXiaomiHTHSHOP-Setup-windows-16.exe'),
      );
    });

    test('đã là bản mới nhất thì null', () async {
      final info = await checkForUpdate(
        currentBuild: 16,
        prefix: 'windows-',
        apiUri: apiUri,
      );
      expect(info, isNull);
    });

    test('API lỗi thì ném lỗi (người gọi tự giấu khi kiểm tra ngầm)', () async {
      await server.close(force: true);
      expect(
        () => checkForUpdate(
          currentBuild: 15,
          prefix: 'windows-',
          apiUri: apiUri,
          // Feed dự phòng cũng trỏ sang server đã tắt để nó lỗi theo.
          feedUri: Uri.parse('http://127.0.0.1:${server.port}/releases.atom'),
        ),
        throwsA(anything),
      );
    });
  });

  group('latestFeedReleaseNumber', () {
    const feed = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <entry><link href="https://github.com/hieuitcz/Smenarna-Xiaomi-HTHSHOP/releases/tag/windows-15"/></entry>
  <entry><link href="https://github.com/hieuitcz/Smenarna-Xiaomi-HTHSHOP/releases/tag/windows-16"/></entry>
</feed>
''';

    test('lấy số lớn nhất theo tiền tố windows-', () {
      expect(latestFeedReleaseNumber(feed, 'windows-'), 16);
    });

    test('không có tag khớp thì null', () {
      expect(latestFeedReleaseNumber(feed, 'macos-'), isNull);
      expect(latestFeedReleaseNumber('', 'windows-'), isNull);
    });
  });

  group('checkForUpdate dự phòng qua feed khi API lỗi', () {
    late HttpServer server;
    late Uri apiUri;
    late Uri feedUri;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      apiUri = Uri.parse('http://127.0.0.1:${server.port}/releases');
      feedUri = Uri.parse('http://127.0.0.1:${server.port}/releases.atom');
      server.listen((req) async {
        if (req.uri.path == '/releases') {
          // API lỗi 500 như máy cửa hàng gặp.
          req.response.statusCode = HttpStatus.internalServerError;
          await req.response.close();
          return;
        }
        req.response.headers.contentType = ContentType.parse(
          'application/atom+xml',
        );
        req.response.write(
          '<feed><entry><link href="https://github.com/hieuitcz/Smenarna-Xiaomi-HTHSHOP/releases/tag/windows-16"/></entry>'
          '<entry><link href="https://github.com/hieuitcz/Smenarna-Xiaomi-HTHSHOP/releases/tag/windows-15"/></entry></feed>',
        );
        await req.response.close();
      });
    });

    tearDown(() => server.close(force: true));

    test('API lỗi thì dùng feed, vẫn tìm được bản mới', () async {
      final info = await checkForUpdate(
        currentBuild: 15,
        prefix: 'windows-',
        apiUri: apiUri,
        feedUri: feedUri,
      );
      expect(info, isNotNull);
      expect(info!.tag, 'windows-16');
      expect(info.downloadUrl, contains('windows-16'));
    });

    test('API lỗi + feed cũng lỗi thì ném lỗi gốc của API', () async {
      await server.close(force: true);
      expect(
        () => checkForUpdate(
          currentBuild: 15,
          prefix: 'windows-',
          apiUri: apiUri,
          feedUri: feedUri,
        ),
        throwsA(anything),
      );
    });
  });

  group('downloadUpdateFile qua server local', () {
    late HttpServer server;
    late Directory tmp;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('doi-tien-update-test');
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        if (req.uri.path == '/missing.exe') {
          req.response.statusCode = HttpStatus.notFound;
          await req.response.close();
          return;
        }
        if (req.uri.path == '/setup.exe') {
          // Link tải GitHub trả 302 về host khác: đi theo chuyển hướng.
          req.response.statusCode = HttpStatus.found;
          req.response.headers.set(
            'location',
            'http://127.0.0.1:${server.port}/real.exe',
          );
          await req.response.close();
          return;
        }
        final bytes = [1, 2, 3, 4, 5];
        req.response.headers.contentLength = bytes.length;
        req.response.add(bytes);
        await req.response.close();
      });
    });

    tearDown(() async {
      await server.close(force: true);
      await tmp.delete(recursive: true);
    });

    test('tải đúng nội dung + báo tiến độ + đi theo chuyển hướng', () async {
      var lastReceived = 0;
      var lastTotal = 0;
      final file = await downloadUpdateFile(
        'http://127.0.0.1:${server.port}/setup.exe',
        tmp,
        onProgress: (received, total) {
          lastReceived = received;
          lastTotal = total;
        },
      );
      expect(await file.readAsBytes(), [1, 2, 3, 4, 5]);
      expect(file.path.endsWith('setup.exe'), isTrue);
      expect(lastReceived, 5);
      expect(lastTotal, 5);
    });

    test('server trả 404 thì ném lỗi, không ghi file lỗi', () async {
      expect(
        () => downloadUpdateFile(
          'http://127.0.0.1:${server.port}/missing.exe',
          tmp,
        ),
        throwsA(anything),
      );
      expect(await File('${tmp.path}/missing.exe').exists(), isFalse);
    });

    test('fileName đặt tên file đúng', () async {
      final file = await downloadUpdateFile(
        'http://127.0.0.1:${server.port}/real.exe',
        tmp,
        fileName: 'SmenarnaXiaomiHTHSHOP-Setup-windows-16.exe',
      );
      expect(await file.readAsBytes(), [1, 2, 3, 4, 5]);
      expect(
        file.path.endsWith('SmenarnaXiaomiHTHSHOP-Setup-windows-16.exe'),
        isTrue,
      );
    });
  });

  group('updateLaunchScript: file .vbs chạy bộ cài ẩn', () {
    test('đường dẫn có khoảng trắng vẫn nằm nguyên trong dấu ngoặc kép', () {
      final script = updateLaunchScript(
        r'C:\Users\Hieu Le\AppData\Local\Temp\SmenarnaXiaomiHTHSHOP-Setup-windows-16.exe',
      );
      expect(
        script,
        contains(
          r'"""C:\Users\Hieu Le\AppData\Local\Temp\SmenarnaXiaomiHTHSHOP-Setup-windows-16.exe"" /SILENT',
        ),
      );
      expect(script, contains('WScript.Sleep 3000'));
      expect(script, contains(', 0, False'));
      expect(script, contains('On Error Resume Next'));
      expect(script, contains('DeleteFile WScript.ScriptFullName'));
    });
  });

  group('isValidWindowsExe: file tải về có phải bộ cài thật', () {
    late Directory tmp;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('doi-tien-exe-test');
    });

    tearDown(() => tmp.delete(recursive: true));

    Future<File> writeExe(List<int> head, int size) async {
      final file = File('${tmp.path}/setup.exe');
      final bytes = List<int>.filled(size, 0);
      for (var i = 0; i < head.length && i < size; i++) {
        bytes[i] = head[i];
      }
      await file.writeAsBytes(bytes);
      return file;
    }

    test('file .exe thật (đủ lớn + đầu MZ) thì đúng', () async {
      final file = await writeExe([0x4D, 0x5A], 2 * 1024 * 1024);
      expect(await isValidWindowsExe(file), isTrue);
    });

    test('file nhỏ hơn 1MB thì sai', () async {
      final file = await writeExe([0x4D, 0x5A], 100);
      expect(await isValidWindowsExe(file), isFalse);
    });

    test('file lớn nhưng không bắt đầu bằng MZ thì sai', () async {
      final file = await writeExe([0x3C, 0x68], 2 * 1024 * 1024);
      expect(await isValidWindowsExe(file), isFalse);
    });

    test('file không tồn tại thì sai', () async {
      expect(
        await isValidWindowsExe(File('${tmp.path}/khong-co.exe')),
        isFalse,
      );
    });
  });
}
