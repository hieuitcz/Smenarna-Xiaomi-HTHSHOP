// GET bang WinHTTP cua Windows (TLS goc Schannel) — dung khi HttpClient
// cua Dart khong xay duoc chuoi chung chi (may cua hang: mang ky lai
// HTTPS nhung CA khong nam trong kho ROOT doc duoc, hoac chuoi thieu
// mat xich trung gian can AIA moi lay duoc). WinHTTP dung dung bo may
// xac thuc cua Windows nhu trinh duyet va Firebase nen tin duoc chuoi
// do. Chi chay tren Windows; chay trong isolate rieng de khong khoa UI
// (goi FFI dong bo). Loi WinHTTP nao cung nem StateError kem ma loi.
import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

final _winhttp = DynamicLibrary.open('winhttp.dll');
final _kernel32 = DynamicLibrary.open('kernel32.dll');

// HINTERNET WinHttpOpen(LPCWSTR agent, DWORD accessType,
//   LPCWSTR proxy, LPCWSTR bypass, DWORD flags).
final _winHttpOpen = _winhttp
    .lookupFunction<
      Pointer<Void> Function(
        Pointer<Utf16> pszAgentW,
        Uint32 dwAccessType,
        Pointer<Utf16> pszProxyW,
        Pointer<Utf16> pszProxyBypassW,
        Uint32 dwFlags,
      ),
      Pointer<Void> Function(
        Pointer<Utf16> pszAgentW,
        int dwAccessType,
        Pointer<Utf16> pszProxyW,
        Pointer<Utf16> pszProxyBypassW,
        int dwFlags,
      )
    >('WinHttpOpen');

// HINTERNET WinHttpConnect(HINTERNET session, LPCWSTR host,
//   INTERNET_PORT port, DWORD reserved).
final _winHttpConnect = _winhttp
    .lookupFunction<
      Pointer<Void> Function(
        Pointer<Void> hSession,
        Pointer<Utf16> pswzServerName,
        Uint16 nServerPort,
        Uint32 dwReserved,
      ),
      Pointer<Void> Function(
        Pointer<Void> hSession,
        Pointer<Utf16> pswzServerName,
        int nServerPort,
        int dwReserved,
      )
    >('WinHttpConnect');

// HINTERNET WinHttpOpenRequest(HINTERNET connect, LPCWSTR verb,
//   LPCWSTR path, LPCWSTR version, LPCWSTR referrer,
//   LPCWSTR* acceptTypes, DWORD flags).
final _winHttpOpenRequest = _winhttp
    .lookupFunction<
      Pointer<Void> Function(
        Pointer<Void> hConnect,
        Pointer<Utf16> pwszVerb,
        Pointer<Utf16> pwszObjectName,
        Pointer<Utf16> pwszVersion,
        Pointer<Utf16> pwszReferrer,
        Pointer<Pointer<Utf16>> ppwszAcceptTypes,
        Uint32 dwFlags,
      ),
      Pointer<Void> Function(
        Pointer<Void> hConnect,
        Pointer<Utf16> pwszVerb,
        Pointer<Utf16> pwszObjectName,
        Pointer<Utf16> pwszVersion,
        Pointer<Utf16> pwszReferrer,
        Pointer<Pointer<Utf16>> ppwszAcceptTypes,
        int dwFlags,
      )
    >('WinHttpOpenRequest');

// BOOL WinHttpSendRequest(HINTERNET request, LPCWSTR headers,
//   DWORD headersLength, LPVOID optional, DWORD optionalLength,
//   DWORD totalLength, DWORD_PTR context).
final _winHttpSendRequest = _winhttp
    .lookupFunction<
      Int32 Function(
        Pointer<Void> hRequest,
        Pointer<Utf16> lpszHeaders,
        Uint32 dwHeadersLength,
        Pointer<Void> lpOptional,
        Uint32 dwOptionalLength,
        Uint32 dwTotalLength,
        UintPtr dwContext,
      ),
      int Function(
        Pointer<Void> hRequest,
        Pointer<Utf16> lpszHeaders,
        int dwHeadersLength,
        Pointer<Void> lpOptional,
        int dwOptionalLength,
        int dwTotalLength,
        int dwContext,
      )
    >('WinHttpSendRequest');

// BOOL WinHttpReceiveResponse(HINTERNET request, LPVOID reserved).
final _winHttpReceiveResponse = _winhttp
    .lookupFunction<
      Int32 Function(Pointer<Void> hRequest, Pointer<Void> lpReserved),
      int Function(Pointer<Void> hRequest, Pointer<Void> lpReserved)
    >('WinHttpReceiveResponse');

// BOOL WinHttpSetOption(HINTERNET handle, DWORD option, LPVOID buffer,
//   DWORD bufferLength).
final _winHttpSetOption = _winhttp
    .lookupFunction<
      Int32 Function(
        Pointer<Void> hInternet,
        Uint32 dwOption,
        Pointer<Void> lpBuffer,
        Uint32 dwBufferLength,
      ),
      int Function(
        Pointer<Void> hInternet,
        int dwOption,
        Pointer<Void> lpBuffer,
        int dwBufferLength,
      )
    >('WinHttpSetOption');

// BOOL WinHttpQueryHeaders(HINTERNET request, DWORD infoLevel,
//   LPCWSTR name, LPVOID buffer, LPDWORD bufferLength, LPDWORD index).
final _winHttpQueryHeaders = _winhttp
    .lookupFunction<
      Int32 Function(
        Pointer<Void> hRequest,
        Uint32 dwInfoLevel,
        Pointer<Utf16> pwszName,
        Pointer<Void> lpBuffer,
        Pointer<Uint32> lpdwBufferLength,
        Pointer<Uint32> lpdwIndex,
      ),
      int Function(
        Pointer<Void> hRequest,
        int dwInfoLevel,
        Pointer<Utf16> pwszName,
        Pointer<Void> lpBuffer,
        Pointer<Uint32> lpdwBufferLength,
        Pointer<Uint32> lpdwIndex,
      )
    >('WinHttpQueryHeaders');

// BOOL WinHttpQueryDataAvailable(HINTERNET request, LPDWORD available).
final _winHttpQueryDataAvailable = _winhttp
    .lookupFunction<
      Int32 Function(Pointer<Void> hRequest, Pointer<Uint32> lpdwAvailable),
      int Function(Pointer<Void> hRequest, Pointer<Uint32> lpdwAvailable)
    >('WinHttpQueryDataAvailable');

// BOOL WinHttpReadData(HINTERNET request, LPVOID buffer,
//   DWORD toRead, LPDWORD read).
final _winHttpReadData = _winhttp
    .lookupFunction<
      Int32 Function(
        Pointer<Void> hRequest,
        Pointer<Uint8> lpBuffer,
        Uint32 dwNumberOfBytesToRead,
        Pointer<Uint32> lpdwNumberOfBytesRead,
      ),
      int Function(
        Pointer<Void> hRequest,
        Pointer<Uint8> lpBuffer,
        int dwNumberOfBytesToRead,
        Pointer<Uint32> lpdwNumberOfBytesRead,
      )
    >('WinHttpReadData');

// BOOL WinHttpCloseHandle(HINTERNET handle).
final _winHttpCloseHandle = _winhttp
    .lookupFunction<
      Int32 Function(Pointer<Void> hInternet),
      int Function(Pointer<Void> hInternet)
    >('WinHttpCloseHandle');

// BOOL WinHttpSetTimeouts(HINTERNET handle, int resolve, int connect,
//   int send, int receive) — thoi gian theo mili-giay.
final _winHttpSetTimeouts = _winhttp
    .lookupFunction<
      Int32 Function(
        Pointer<Void> hInternet,
        Int32 dwResolveTimeout,
        Int32 dwConnectTimeout,
        Int32 dwSendTimeout,
        Int32 dwReceiveTimeout,
      ),
      int Function(
        Pointer<Void> hInternet,
        int dwResolveTimeout,
        int dwConnectTimeout,
        int dwSendTimeout,
        int dwReceiveTimeout,
      )
    >('WinHttpSetTimeouts');

// DWORD GetLastError().
final _getLastError = _kernel32
    .lookupFunction<Uint32 Function(), int Function()>('GetLastError');

const _winhttpFlagSecure = 0x00800000;
const _winhttpQueryFlagNumber = 0x20000000;
const _winhttpQueryStatusCode = 19;
const _winhttpQueryContentLength = 5;
const _winhttpQueryLocation = 21;
const _winhttpOptionRedirectPolicy = 88;
const _winhttpRedirectPolicyNever = 0;

/// Mã trạng thái chuyển hướng (301/302/303/307/308).
bool _isRedirect(int status) =>
    status == 301 ||
    status == 302 ||
    status == 303 ||
    status == 307 ||
    status == 308;

int _lastError() => _getLastError();

void _checkWinHttp(int result, String where) {
  if (result == 0) {
    throw StateError('$where loi Windows ${_lastError()}');
  }
}

/// GET 1 URL bang WinHTTP, tra ve body. Tu di theo chuyen huong
/// (toi da 5 lan), chi gui header cho yeu cau dau — khong gui token
/// theo sang host khac. Nem StateError khi WinHTTP loi (kem ma loi
/// Windows, vd 12175 = chuoi chung chi khong tin duoc) hoac
/// HttpException khi status != 200. Khong phai Windows thi nem
/// UnsupportedError.
Future<Uint8List> winHttpGetBytes(
  Uri uri, {
  Map<String, String> headers = const {},
  void Function(int received, int total)? onProgress,
  Duration timeout = const Duration(seconds: 30),
}) async {
  if (!Platform.isWindows) {
    throw UnsupportedError('winHttpGetBytes chi chay tren Windows.');
  }
  final receivePort = ReceivePort();
  Isolate? isolate;
  try {
    isolate = await Isolate.spawn(
      _winHttpGetEntry,
      _WinHttpGetRequest(
        url: uri.toString(),
        headers: headers,
        timeoutMs: timeout.inMilliseconds,
        sendPort: receivePort.sendPort,
      ),
    );
    await for (final message in receivePort) {
      if (message is List && message.length == 3 && message[0] == 'progress') {
        onProgress?.call(message[1] as int, message[2] as int);
      } else if (message is List &&
          message.length == 2 &&
          message[0] == 'done') {
        return message[1] as Uint8List;
      } else if (message is List &&
          message.length == 2 &&
          message[0] == 'error') {
        throw StateError(message[1] as String);
      }
    }
    throw StateError('WinHTTP ket thuc ma khong tra ket qua.');
  } finally {
    isolate?.kill(priority: Isolate.immediate);
    receivePort.close();
  }
}

// Du lieu gui sang isolate chay WinHTTP (chi chua kieu gui duoc).
class _WinHttpGetRequest {
  final String url;
  final Map<String, String> headers;
  final int timeoutMs;
  final SendPort sendPort;

  const _WinHttpGetRequest({
    required this.url,
    required this.headers,
    required this.timeoutMs,
    required this.sendPort,
  });
}

void _winHttpGetEntry(_WinHttpGetRequest request) {
  try {
    final bytes = _winHttpGetBytesSync(
      Uri.parse(request.url),
      request.headers,
      request.timeoutMs,
      request.sendPort,
    );
    request.sendPort.send(['done', bytes]);
  } catch (e) {
    request.sendPort.send(['error', e.toString()]);
  }
}

/// Ket qua 1 lan GET qua WinHTTP: status + Location (khi chuyen
/// huong) + body (chi co khi status 200).
typedef _WinHttpResult = ({int status, String? location, Uint8List body});

Uint8List _winHttpGetBytesSync(
  Uri uri,
  Map<String, String> headers,
  int timeoutMs,
  SendPort progressPort,
) {
  return using((Arena arena) {
    final agent = 'ChamCongHTHSHOP'.toNativeUtf16(allocator: arena);
    // 0 = WINHTTP_ACCESS_TYPE_DEFAULT_PROXY: dung proxy cua Windows
    // (giong trinh duyet).
    final session = _winHttpOpen(agent, 0, nullptr, nullptr, 0);
    if (session == nullptr) {
      throw StateError('WinHttpOpen loi ${_lastError()}');
    }
    try {
      _checkWinHttp(
        _winHttpSetTimeouts(session, 10000, 10000, 10000, timeoutMs),
        'WinHttpSetTimeouts',
      );
      // Tu di theo chuyen huong (toi da 5 lan) nhu HttpClient, chi gui
      // header cho yeu cau dau — khong gui token theo sang host khac.
      var current = uri;
      var first = true;
      for (var hop = 0; hop <= 5; hop++) {
        final result = _winHttpGetOnceSync(
          session,
          arena,
          current,
          first ? headers : const {},
          progressPort,
        );
        if (_isRedirect(result.status)) {
          final location = result.location;
          if (location == null) {
            throw HttpException('WinHTTP tra ve ${result.status}');
          }
          current = current.resolve(location);
          first = false;
          continue;
        }
        if (result.status != 200) {
          throw HttpException('WinHTTP tra ve ${result.status}');
        }
        return result.body;
      }
      throw const HttpException('WinHTTP chuyen huong qua nhieu lan');
    } finally {
      _winHttpCloseHandle(session);
    }
  });
}

/// 1 lan GET qua WinHTTP (khong tu di theo chuyen huong — ham goi tu
/// quyet dinh). Tra ve status + Location + body; status khac 200 va
/// khong phai chuyen huong thi nem HttpException.
_WinHttpResult _winHttpGetOnceSync(
  Pointer<Void> session,
  Arena arena,
  Uri uri,
  Map<String, String> headers,
  SendPort progressPort,
) {
  final host = uri.host.toNativeUtf16(allocator: arena);
  // Dung port that cua URL (server test chay port ngau nhien);
  // uri.port tra ve 80/443 mac dinh khi URL khong ghi port.
  final port = uri.port;
  final connect = _winHttpConnect(session, host, port, 0);
  if (connect == nullptr) {
    throw StateError('WinHttpConnect loi ${_lastError()}');
  }
  try {
    var path = uri.path;
    if (path.isEmpty) path = '/';
    if (uri.hasQuery) path += '?${uri.query}';
    final pathPtr = path.toNativeUtf16(allocator: arena);
    final verb = 'GET'.toNativeUtf16(allocator: arena);
    final flags = uri.isScheme('https') ? _winhttpFlagSecure : 0;
    final request = _winHttpOpenRequest(
      connect,
      verb,
      pathPtr,
      nullptr,
      nullptr,
      nullptr,
      flags,
    );
    if (request == nullptr) {
      throw StateError('WinHttpOpenRequest loi ${_lastError()}');
    }
    try {
      // Tat tu dong di theo chuyen huong cua WinHTTP: ham goi tu di
      // theo thu cong de header (token) chi gui cho yeu cau dau.
      // WinHTTP ma tu di theo thi no mang header theo sang host moi,
      // may chu file se tu choi (chi duoc dung 1 cach xac thuc).
      final policy = arena<Uint32>()..value = _winhttpRedirectPolicyNever;
      _checkWinHttp(
        _winHttpSetOption(
          request,
          _winhttpOptionRedirectPolicy,
          policy.cast(),
          4,
        ),
        'WinHttpSetOption',
      );
      final headersBlock = _headersBlock(headers);
      final headersPtr = headersBlock.isEmpty
          ? nullptr
          : headersBlock.toNativeUtf16(allocator: arena);
      _checkWinHttp(
        _winHttpSendRequest(
          request,
          headersPtr,
          headersBlock.length,
          nullptr,
          0,
          0,
          0,
        ),
        'WinHttpSendRequest',
      );
      _checkWinHttp(
        _winHttpReceiveResponse(request, nullptr),
        'WinHttpReceiveResponse',
      );
      final status = _queryNumberHeader(
        request,
        _winhttpQueryStatusCode | _winhttpQueryFlagNumber,
      );
      if (status < 0) {
        throw StateError('WinHttpQueryHeaders (status) loi ${_lastError()}');
      }
      if (_isRedirect(status)) {
        return (
          status: status,
          location: _queryStringHeader(request, _winhttpQueryLocation),
          body: Uint8List(0),
        );
      }
      if (status != 200) {
        throw HttpException('WinHTTP tra ve $status');
      }
      final total = _queryNumberHeader(
        request,
        _winhttpQueryContentLength | _winhttpQueryFlagNumber,
      );
      final out = BytesBuilder();
      var received = 0;
      while (true) {
        final available = using((Arena chunkArena) {
          final p = chunkArena<Uint32>();
          _checkWinHttp(
            _winHttpQueryDataAvailable(request, p),
            'WinHttpQueryDataAvailable',
          );
          return p.value;
        });
        if (available == 0) break;
        final chunk = using((Arena chunkArena) {
          final buffer = chunkArena<Uint8>(available);
          final read = chunkArena<Uint32>();
          _checkWinHttp(
            _winHttpReadData(request, buffer, available, read),
            'WinHttpReadData',
          );
          return Uint8List.fromList(buffer.asTypedList(read.value));
        });
        out.add(chunk);
        received += chunk.length;
        progressPort.send(['progress', received, total]);
      }
      return (status: status, location: null, body: out.takeBytes());
    } finally {
      _winHttpCloseHandle(request);
    }
  } finally {
    _winHttpCloseHandle(connect);
  }
}

// Gop header thanh 1 chuoi "Ten: gia tri\r\n" cho WinHttpSendRequest.
// Chuoi rong = khong gui them header.
String _headersBlock(Map<String, String> headers) {
  if (headers.isEmpty) return '';
  final buf = StringBuffer();
  for (final entry in headers.entries) {
    buf.write('${entry.key}: ${entry.value}\r\n');
  }
  return buf.toString();
}

// Doc 1 header dang so (status, content-length). Tra -1 neu header
// khong co (vd server khong bao do dai).
int _queryNumberHeader(Pointer<Void> request, int infoLevel) {
  return using((Arena arena) {
    final buffer = arena<Uint32>();
    final length = arena<Uint32>()..value = 4;
    final index = arena<Uint32>()..value = 0;
    if (_winHttpQueryHeaders(
          request,
          infoLevel,
          nullptr,
          buffer.cast(),
          length,
          index,
        ) ==
        0) {
      return -1;
    }
    return buffer.value;
  });
}

// Doc 1 header dang chuoi (vd Location). Tra null neu header khong co.
// WinHttpQueryHeaders can goi 2 lan: lan 1 lay do dai can thiet
// (tinh ca ky tu ket thuc), lan 2 doc that.
String? _queryStringHeader(Pointer<Void> request, int infoLevel) {
  return using((Arena arena) {
    final length = arena<Uint32>()..value = 0;
    final index = arena<Uint32>()..value = 0;
    _winHttpQueryHeaders(request, infoLevel, nullptr, nullptr, length, index);
    if (length.value == 0) return null;
    final buffer = arena<Uint8>(length.value);
    if (_winHttpQueryHeaders(
          request,
          infoLevel,
          nullptr,
          buffer.cast(),
          length,
          index,
        ) ==
        0) {
      return null;
    }
    return buffer.cast<Utf16>().toDartString();
  });
}
