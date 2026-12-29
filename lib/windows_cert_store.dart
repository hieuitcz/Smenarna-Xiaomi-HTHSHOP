// Doc chung chi goc trong kho chung chi he thong cua Windows (ROOT o
// CurrentUser + LocalMachine) de app tin tuong ca cac chung chi do
// phan mem diet virus / thiet bi mang o cua hang ky lai khi quet HTTPS
// (vd ESET). Trinh duyet va Firebase tin kho nay vi chung dung TLS cua
// Windows; HttpClient cua Dart chi tin goi goc Mozilla di kem nen gap
// CERTIFICATE_VERIFY_FAILED tren may cua hang.
//
// Chi chay tren Windows; cac nen tang khac tra ve rong. Loi nao cung
// tra ve rong (nguoi goi dung HttpClient mac dinh nhu cu).
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

// Cau truc CERT_CONTEXT cua Windows (chi can 3 truong dau de lay
// chung chi DER).
final class CertContext extends Struct {
  @Uint32()
  external int dwCertEncodingType;
  external Pointer<Uint8> pbCertEncoded;
  @Uint32()
  external int cbCertEncoded;
  external Pointer<Void> pCertInfo;
  external Pointer<Void> hCertStore;
}

final _crypt32 = DynamicLibrary.open('crypt32.dll');

// HCERTSTORE CertOpenStore(LPCSTR "System", DWORD 0, HCRYPTPROV 0,
//   DWORD dwFlags, LPCWSTR ten kho). dwFlags: vi tri kho + chi doc.
final _certOpenStore = _crypt32
    .lookupFunction<
      Pointer<Void> Function(
        Pointer<Utf8> lpszStoreProvider,
        Uint32 dwEncodingType,
        UintPtr hCryptProv,
        Uint32 dwFlags,
        Pointer<Utf16> pvPara,
      ),
      Pointer<Void> Function(
        Pointer<Utf8> lpszStoreProvider,
        int dwEncodingType,
        int hCryptProv,
        int dwFlags,
        Pointer<Utf16> pvPara,
      )
    >('CertOpenStore');

final _certEnumCertificatesInStore = _crypt32
    .lookupFunction<
      Pointer<CertContext> Function(
        Pointer<Void> hCertStore,
        Pointer<CertContext> pPrevCertContext,
      ),
      Pointer<CertContext> Function(
        Pointer<Void> hCertStore,
        Pointer<CertContext> pPrevCertContext,
      )
    >('CertEnumCertificatesInStore');

final _certCloseStore = _crypt32
    .lookupFunction<
      Int32 Function(Pointer<Void> hCertStore, Uint32 dwFlags),
      int Function(Pointer<Void> hCertStore, int dwFlags)
    >('CertCloseStore');

// Co vi tri kho chung chi (wincrypt.h).
const _certSystemStoreCurrentUser = 0x00010000;
const _certSystemStoreLocalMachine = 0x00020000;
const _certStoreReadonlyFlag = 0x00008000;

/// Doi chung chi DER thanh PEM (dinh dang setTrustedCertificatesBytes
/// chap nhan).
String derToPem(List<int> derBytes) {
  final b64 = base64Encode(derBytes);
  final buf = StringBuffer('-----BEGIN CERTIFICATE-----\n');
  for (var i = 0; i < b64.length; i += 64) {
    final end = i + 64 > b64.length ? b64.length : i + 64;
    buf.write(b64.substring(i, end));
    buf.write('\n');
  }
  buf.write('-----END CERTIFICATE-----\n');
  return buf.toString();
}

/// Danh sach chung chi goc trong kho ROOT cua Windows, dang PEM.
/// Khong phai Windows hoac loi thi tra ve rong.
List<String> loadWindowsRootCertificatesPem() {
  if (!Platform.isWindows) return const [];
  try {
    return _loadWindowsRootCertificatesPem();
  } catch (_) {
    return const [];
  }
}

List<String> _loadWindowsRootCertificatesPem() {
  final pemCerts = <String>[];
  pemCerts.addAll(_certsFromStore(_certSystemStoreCurrentUser));
  pemCerts.addAll(_certsFromStore(_certSystemStoreLocalMachine));
  return pemCerts;
}

List<String> _certsFromStore(int locationFlag) {
  final provider = 'System'.toNativeUtf8();
  final storeName = 'ROOT'.toNativeUtf16();
  try {
    final store = _certOpenStore(
      provider,
      0,
      0,
      locationFlag | _certStoreReadonlyFlag,
      storeName,
    );
    if (store == nullptr) return const [];
    try {
      final pemCerts = <String>[];
      var cert = _certEnumCertificatesInStore(store, nullptr);
      while (cert != nullptr) {
        final der = cert.ref.pbCertEncoded.asTypedList(cert.ref.cbCertEncoded);
        pemCerts.add(derToPem(der));
        // Lan goi sau giai phong chung chi truoc nen phai copy
        // xong bytes truoc khi goi tiep.
        cert = _certEnumCertificatesInStore(store, cert);
      }
      return pemCerts;
    } finally {
      _certCloseStore(store, 0);
    }
  } finally {
    calloc.free(provider);
    calloc.free(storeName);
  }
}
