/// Pembayaran LNURL-pay (LUD-06) + lightning address (LUD-16).
///
/// ELNUX membayar QR statis penerima (mis. NuKids): kode LNURL
/// di-resolve lewat HTTPS ke parameter payRequest, pembayar
/// menentukan nominal di dalam rentang min/maxSendable, lalu
/// callback diminta invoice Bolt11 sebesar nominal itu. Invoice
/// dari callback diverifikasi nominal persis + HRP jaringan
/// sebelum dibayar lewat jalur kirim biasa (gerbang pil hijau
/// tetap berlaku di sana).
///
/// Pola keamanan meniru resolver airdrop-api yang sudah terbukti
/// di lapangan: hanya HTTPS tanpa kredensial, host harus publik
/// (alamat privat/loopback/link-local ditolak, termasuk sesudah
/// redirect), respons dibatasi 64 KiB, timeout 15 detik.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../utils/bolt11_info.dart';

/// Jenis kegagalan LNURL-pay — layar Kirim memetakannya ke pesan
/// jujur per jenis, bukan satu pesan umum.
enum LnurlPayErrorKind {
  /// Kode bukan LNURL/lightning address yang sah, atau URL hasil
  /// decode bukan HTTPS host publik.
  invalid,

  /// Server penerima tidak terjangkau / respons tidak dikenal.
  unreachable,

  /// Server penerima menolak dengan alasan (status ERROR).
  rejected,

  /// Nominal di luar rentang min/maxSendable penerima.
  amountOutOfRange,

  /// Invoice dari callback tidak cocok nominal/HRP yang diminta.
  invoiceMismatch,
}

class LnurlPayException implements Exception {
  final LnurlPayErrorKind kind;
  final String message;
  const LnurlPayException(this.kind, this.message);
  @override
  String toString() => 'LnurlPayException($kind): $message';
}

/// Parameter payRequest hasil resolve LNURL-pay.
class LnurlPayParams {
  final String callback;
  final BigInt minSendableMsat;
  final BigInt maxSendableMsat;

  /// Deskripsi text/plain dari metadata penerima, bila ada.
  final String? description;

  const LnurlPayParams({
    required this.callback,
    required this.minSendableMsat,
    required this.maxSendableMsat,
    this.description,
  });

  bool get isFixedAmount => minSendableMsat == maxSendableMsat;
}

const _bech32Charset = 'qpzry9x8gf2tvdw0s3jn54khce6mua7l';
final _lightningAddressRe = RegExp(
  r'^([A-Za-z0-9._%+-]+)@([A-Za-z0-9.-]+\.[A-Za-z]{2,})$',
);

String _stripLightningPrefix(String raw) {
  var text = raw.trim();
  if (text.toLowerCase().startsWith('lightning:')) {
    text = text.substring('lightning:'.length).trim();
  }
  return text;
}

/// True bila [raw] terbaca sebagai kode LNURL-pay (lnurl1…) atau
/// lightning address (nama@domain) — bahan pengalihan jalur di
/// layar Kirim sebelum jalur Bolt11/Bolt12.
bool isLnurlPayInput(String raw) {
  final text = _stripLightningPrefix(raw);
  if (text.toLowerCase().startsWith('lnurl1')) return true;
  return _lightningAddressRe.hasMatch(text);
}

/// Decode bech32 LNURL menjadi URL teks. Melempar
/// [LnurlPayException] invalid bila bentuk/checksum/padding salah.
String decodeLnurlBech32(String raw) {
  final text = _stripLightningPrefix(raw).toLowerCase();
  final pos = text.lastIndexOf('1');
  if (pos < 1) {
    throw const LnurlPayException(
      LnurlPayErrorKind.invalid,
      'format LNURL tidak dikenal',
    );
  }
  final hrp = text.substring(0, pos);
  final dataText = text.substring(pos + 1);
  if (hrp != 'lnurl' ||
      dataText.split('').any((c) => !_bech32Charset.contains(c))) {
    throw const LnurlPayException(
      LnurlPayErrorKind.invalid,
      'bukan LNURL bech32 (lnurl1...)',
    );
  }
  final values = dataText.split('').map(_bech32Charset.indexOf).toList();
  if (values.length < 6 || _bech32Polymod(hrp, values) != 1) {
    throw const LnurlPayException(
      LnurlPayErrorKind.invalid,
      'checksum LNURL tidak cocok',
    );
  }
  final payload = values.sublist(0, values.length - 6);
  var acc = 0;
  var bits = 0;
  final out = <int>[];
  for (final v in payload) {
    acc = (acc << 5) | v;
    bits += 5;
    while (bits >= 8) {
      bits -= 8;
      out.add((acc >> bits) & 0xff);
    }
  }
  if (bits >= 5 || (bits > 0 && ((acc << (8 - bits)) & 0xff) != 0)) {
    throw const LnurlPayException(
      LnurlPayErrorKind.invalid,
      'padding LNURL tidak valid',
    );
  }
  try {
    return utf8.decode(out);
  } on FormatException {
    throw const LnurlPayException(
      LnurlPayErrorKind.invalid,
      'isi LNURL bukan teks UTF-8',
    );
  }
}

int _bech32Polymod(String hrp, List<int> values) {
  const gen = [0x3b6a57b2, 0x26508e6d, 0x1ea119fa, 0x3d4233dd, 0x2a1462b3];
  var chk = 1;
  void step(int v) {
    final top = chk >> 25;
    chk = ((chk & 0x1ffffff) << 5) ^ v;
    for (var i = 0; i < 5; i++) {
      if (((top >> i) & 1) == 1) chk ^= gen[i];
    }
  }

  for (final c in hrp.codeUnits) {
    step(c >> 5);
  }
  step(0);
  for (final c in hrp.codeUnits) {
    step(c & 31);
  }
  for (final v in values) {
    step(v);
  }
  return chk;
}

/// URL resolve untuk kode LNURL / lightning address.
Uri lnurlPayUrl(String raw) {
  final text = _stripLightningPrefix(raw);
  final match = _lightningAddressRe.firstMatch(text);
  final String urlText;
  if (match != null) {
    final user = match.group(1)!;
    final domain = match.group(2)!.toLowerCase();
    urlText = 'https://$domain/.well-known/lnurlp/${Uri.encodeComponent(user)}';
  } else {
    urlText = decodeLnurlBech32(text);
  }
  final uri = Uri.tryParse(urlText);
  if (uri == null) {
    throw const LnurlPayException(
      LnurlPayErrorKind.invalid,
      'URL LNURL tidak terbaca',
    );
  }
  validateLnurlUrl(uri);
  return uri;
}

/// URL LNURL wajib HTTPS, tanpa kredensial, host bukan alamat
/// non-publik literal. Pemeriksaan DNS penuh ada di pengambil
/// bawaan ([LnurlPayService]) sebelum koneksi dibuka.
void validateLnurlUrl(Uri uri) {
  if (uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
    throw const LnurlPayException(
      LnurlPayErrorKind.invalid,
      'URL LNURL wajib HTTPS tanpa kredensial',
    );
  }
  final host = uri.host.toLowerCase();
  if (host == 'localhost' || host.endsWith('.local')) {
    throw const LnurlPayException(
      LnurlPayErrorKind.invalid,
      'host LNURL menunjuk alamat non-publik',
    );
  }
  final literal = InternetAddress.tryParse(host);
  if (literal != null && !isPublicAddress(literal)) {
    throw const LnurlPayException(
      LnurlPayErrorKind.invalid,
      'host LNURL menunjuk alamat non-publik',
    );
  }
}

/// True bila alamat IP publik: bukan privat, loopback, link-local,
/// multicast, atau tak tentu. IPv4-mapped IPv6 dinilai dari IPv4-nya.
bool isPublicAddress(InternetAddress address) {
  var bytes = address.rawAddress;
  if (bytes.length == 16 &&
      bytes.sublist(0, 10).every((b) => b == 0) &&
      bytes[10] == 0xff &&
      bytes[11] == 0xff) {
    bytes = bytes.sublist(12);
  }
  if (bytes.length == 4) {
    final a = bytes[0], b = bytes[1];
    if (a == 0 || a == 10 || a == 127) return false;
    if (a == 172 && b >= 16 && b <= 31) return false;
    if (a == 192 && b == 168) return false;
    if (a == 169 && b == 254) return false;
    if (a == 100 && b >= 64 && b <= 127) return false;
    if (a >= 224) return false;
    return true;
  }
  if (bytes.length == 16) {
    if (bytes.every((b) => b == 0)) return false; // ::
    if (bytes.sublist(0, 15).every((b) => b == 0) && bytes[15] == 1) {
      return false; // ::1
    }
    if ((bytes[0] & 0xfe) == 0xfc) return false; // fc00::/7
    if (bytes[0] == 0xfe && (bytes[1] & 0xc0) == 0x80) return false;
    if (bytes[0] == 0xff) return false; // multicast
    return true;
  }
  return false;
}

/// Parse respons payRequest. Melempar [LnurlPayException] bila
/// bentuknya bukan payRequest yang sah.
LnurlPayParams parseLnurlPayParams(Object? json) {
  if (json is! Map) {
    throw const LnurlPayException(
      LnurlPayErrorKind.unreachable,
      'respons LNURL bukan objek JSON',
    );
  }
  if (json['status'] == 'ERROR') {
    throw LnurlPayException(
      LnurlPayErrorKind.rejected,
      'server LNURL menolak: ${json['reason'] ?? 'tanpa alasan'}',
    );
  }
  final callback = json['callback'];
  if (json['tag'] != 'payRequest' || callback is! String) {
    throw const LnurlPayException(
      LnurlPayErrorKind.unreachable,
      'respons LNURL bukan payRequest',
    );
  }
  final min = json['minSendable'];
  final max = json['maxSendable'];
  if (min is! int || max is! int || min < 0 || max < min) {
    throw const LnurlPayException(
      LnurlPayErrorKind.unreachable,
      'min/maxSendable LNURL tidak valid',
    );
  }
  String? description;
  final metadata = json['metadata'];
  if (metadata is String) {
    try {
      final decoded = jsonDecode(metadata);
      if (decoded is List) {
        for (final entry in decoded) {
          if (entry is List &&
              entry.length >= 2 &&
              entry[0] == 'text/plain' &&
              entry[1] is String) {
            description = entry[1] as String;
            break;
          }
        }
      }
    } on FormatException {
      // Metadata rusak tidak menggagalkan pembayaran.
    }
  }
  return LnurlPayParams(
    callback: callback,
    minSendableMsat: BigInt.from(min),
    maxSendableMsat: BigInt.from(max),
    description: description,
  );
}

/// Pengambil JSON: URL -> objek JSON ter-decode. Bisa disuntik
/// untuk tes; bawaan memakai HTTPS host publik saja.
typedef LnurlJsonFetcher = Future<Object?> Function(Uri url);

class LnurlPayService {
  final LnurlJsonFetcher _fetchJson;

  LnurlPayService({LnurlJsonFetcher? fetchJson})
    : _fetchJson = fetchJson ?? _fetchJsonPublicHttps;

  /// Resolve kode LNURL / lightning address menjadi parameter.
  Future<LnurlPayParams> fetchParams(String input) async {
    final url = lnurlPayUrl(input);
    return parseLnurlPayParams(await _fetchJson(url));
  }

  /// Minta invoice sebesar [amountMsat] dari callback penerima,
  /// lalu verifikasi invoice-nya: HRP jaringan [expectedHrp]
  /// (lnnu mainnet / lntn testnet) dan nominal persis sama.
  Future<String> fetchInvoice(
    LnurlPayParams params,
    BigInt amountMsat, {
    String expectedHrp = 'lnnu',
  }) async {
    if (amountMsat < params.minSendableMsat ||
        amountMsat > params.maxSendableMsat) {
      throw LnurlPayException(
        LnurlPayErrorKind.amountOutOfRange,
        'nominal di luar rentang penerima '
        '(${params.minSendableMsat}-${params.maxSendableMsat} msat)',
      );
    }
    final callback = Uri.tryParse(params.callback);
    if (callback == null) {
      throw const LnurlPayException(
        LnurlPayErrorKind.unreachable,
        'callback LNURL tidak terbaca',
      );
    }
    validateLnurlUrl(callback);
    final url = callback.replace(
      queryParameters: {
        ...callback.queryParameters,
        'amount': amountMsat.toString(),
      },
    );
    final json = await _fetchJson(url);
    if (json is Map && json['status'] == 'ERROR') {
      throw LnurlPayException(
        LnurlPayErrorKind.rejected,
        'server LNURL menolak: ${json['reason'] ?? 'tanpa alasan'}',
      );
    }
    final pr = json is Map ? json['pr'] : null;
    if (pr is! String || pr.trim().isEmpty) {
      throw const LnurlPayException(
        LnurlPayErrorKind.unreachable,
        'callback LNURL tidak memberi invoice (pr)',
      );
    }
    final invoice = pr.trim().toLowerCase();
    if (!invoice.startsWith(expectedHrp)) {
      throw LnurlPayException(
        LnurlPayErrorKind.invoiceMismatch,
        'invoice callback bukan jaringan $expectedHrp',
      );
    }
    final invoiceAmount = parseBolt11AmountMsat(invoice);
    if (invoiceAmount == null || invoiceAmount != amountMsat) {
      throw const LnurlPayException(
        LnurlPayErrorKind.invoiceMismatch,
        'nominal invoice callback tidak sama dengan yang diminta',
      );
    }
    return invoice;
  }
}

/// Pengambil bawaan: HTTPS saja, host ter-resolve seluruhnya ke
/// alamat publik, redirect diikuti manual maks 5 kali dengan
/// validasi ulang tiap tujuan, respons maks 64 KiB.
Future<Object?> _fetchJsonPublicHttps(Uri url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    var current = url;
    for (var hop = 0; hop <= 5; hop++) {
      validateLnurlUrl(current);
      await _requirePublicHost(current.host);
      final request = await client
          .getUrl(current)
          .timeout(const Duration(seconds: 15));
      request.followRedirects = false;
      request.headers.set(HttpHeaders.userAgentHeader, 'ELNUX/1.0');
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.isRedirect) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        await response.drain<void>();
        if (location == null || hop == 5) {
          throw const LnurlPayException(
            LnurlPayErrorKind.unreachable,
            'redirect LNURL tidak sah',
          );
        }
        current = current.resolve(location);
        continue;
      }
      final bytes = <int>[];
      await for (final chunk in response.timeout(const Duration(seconds: 15))) {
        bytes.addAll(chunk);
        if (bytes.length > 64 * 1024) {
          throw const LnurlPayException(
            LnurlPayErrorKind.unreachable,
            'respons LNURL terlalu besar',
          );
        }
      }
      if (response.statusCode != 200) {
        throw LnurlPayException(
          LnurlPayErrorKind.unreachable,
          'server LNURL menjawab ${response.statusCode}',
        );
      }
      try {
        return jsonDecode(utf8.decode(bytes));
      } on FormatException {
        throw const LnurlPayException(
          LnurlPayErrorKind.unreachable,
          'respons LNURL bukan JSON',
        );
      }
    }
    throw const LnurlPayException(
      LnurlPayErrorKind.unreachable,
      'redirect LNURL terlalu banyak',
    );
  } on LnurlPayException {
    rethrow;
  } catch (e) {
    throw LnurlPayException(
      LnurlPayErrorKind.unreachable,
      'LNURL tidak terjangkau: $e',
    );
  } finally {
    client.close(force: true);
  }
}

Future<void> _requirePublicHost(String host) async {
  final literal = InternetAddress.tryParse(host);
  if (literal != null) {
    if (!isPublicAddress(literal)) {
      throw const LnurlPayException(
        LnurlPayErrorKind.invalid,
        'host LNURL menunjuk alamat non-publik',
      );
    }
    return;
  }
  List<InternetAddress> addresses;
  try {
    addresses = await InternetAddress.lookup(host)
        .timeout(const Duration(seconds: 15));
  } catch (e) {
    throw LnurlPayException(
      LnurlPayErrorKind.unreachable,
      'host LNURL tidak teresolusi',
    );
  }
  if (addresses.isEmpty || addresses.any((a) => !isPublicAddress(a))) {
    throw const LnurlPayException(
      LnurlPayErrorKind.invalid,
      'host LNURL menunjuk alamat non-publik',
    );
  }
}
