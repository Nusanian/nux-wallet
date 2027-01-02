import 'dart:async';

/// Penyambung peer LSP proaktif.
///
/// Forensik log 16 Des 2026 (build 2139, install fresh mainnet):
/// node start + sinkron electrum sehat, tetapi tidak ada upaya
/// "Connecting to peer" sama sekali selama aplikasi hanya dibuka
/// tanpa aktivitas — koneksi peer LSP hanya lahir saat membuat
/// invoice/membayar. Akibatnya pil Beranda kuning "LSP belum
/// terhubung" berlama-lama dan HTLC tertahan tidak diteruskan
/// hanya karena pengguna membuka aplikasi, melanggar aturan
/// pil harus hijau saat aplikasi terbuka.
///
/// Pengendali ini menyambung peer LSP segera sesudah node start
/// dan saat aplikasi kembali ke foreground ([wake]), lalu
/// mengulang dengan backoff sopan selama belum terhubung.
/// Berhenti sendiri begitu terhubung; [stop] menghentikan loop
/// (node berhenti/aplikasi dilepas). Semua kegagalan ditelan di
/// sini — keadaan jujurnya tampil di pil kuning, bukan dialog.
class LspPeerConnector {
  LspPeerConnector({
    required Future<bool> Function() isConnected,
    required Future<void> Function() connect,
    required bool Function() shouldRun,
    Future<void> Function(Duration) delay = _defaultDelay,
    List<Duration> backoff = defaultBackoff,
  })  : _isConnected = isConnected,
        _connect = connect,
        _shouldRun = shouldRun,
        _delay = delay,
        _backoff = backoff;

  /// Jeda antar-upaya: cepat di awal (jaringan baru bangun),
  /// melambat sampai semenit sekali — tidak spam, tidak menyerah.
  static const List<Duration> defaultBackoff = [
    Duration(seconds: 5),
    Duration(seconds: 10),
    Duration(seconds: 20),
    Duration(seconds: 30),
    Duration(seconds: 60),
  ];

  final Future<bool> Function() _isConnected;
  final Future<void> Function() _connect;
  final bool Function() _shouldRun;
  final Future<void> Function(Duration) _delay;
  final List<Duration> _backoff;

  bool _loopRunning = false;
  bool _stopped = false;
  int _generation = 0;

  static Future<void> _defaultDelay(Duration d) => Future.delayed(d);

  /// Mulai (atau bangunkan) upaya menyambung. Aman dipanggil
  /// berulang: loop yang sedang jalan tidak digandakan, dan
  /// backoff tidak direset oleh panggilan berkala — hanya
  /// [wake] dari foreground yang memotong jeda.
  void start() {
    _stopped = false;
    if (_loopRunning) return;
    _loopRunning = true;
    unawaited(_loop(_generation));
  }

  /// Aplikasi kembali ke foreground: potong jeda backoff dan
  /// coba sekarang juga (jaringan mungkin baru pulih).
  void wake() {
    _generation++;
    _loopRunning = false;
    start();
  }

  /// Hentikan loop (node berhenti/aplikasi dilepas).
  void stop() {
    _stopped = true;
    _generation++;
    _loopRunning = false;
  }

  Future<void> _loop(int generation) async {
    var attempt = 0;
    try {
      while (!_stopped && generation == _generation && _shouldRun()) {
        bool connected;
        try {
          connected = await _isConnected();
        } catch (_) {
          connected = false;
        }
        if (connected) return;
        try {
          await _connect();
        } catch (_) {
          // Gagal-diam: pil tetap kuning, dicoba lagi sesudah jeda.
        }
        if (_stopped || generation != _generation || !_shouldRun()) return;
        // Connect bisa berhasil tanpa melempar; periksa sekali lagi
        // sebelum tidur supaya pil hijau tidak menunggu jeda.
        try {
          if (await _isConnected()) return;
        } catch (_) {}
        final wait =
            _backoff[attempt < _backoff.length ? attempt : _backoff.length - 1];
        attempt++;
        await _delay(wait);
      }
    } finally {
      if (generation == _generation) _loopRunning = false;
    }
  }
}

/// Tunggu peer terhubung sampai [timeout], sambil MEMBANGUNKAN
/// upaya sambung seketika lewat [kickConnect].
///
/// Gerbang kirim (waitForLspConnected) dulu hanya mem-poll status
/// tiap 2 detik selama 30 detik tanpa memicu upaya apa pun —
/// padahal penyambung latar bisa sedang tidur backoff sampai
/// 60 detik. Akibatnya kirim bisa gagal timeout walau jaringan
/// sudah pulih, hanya karena tidak ada yang mencoba menyambung
/// (QA build 153, 3 Jan 2027). Di sini upaya sambung dipicu
/// sekali di awal (tidak ditunggu — upaya yang menggantung di
/// jaringan blackhole tidak boleh menahan gerbang melewati
/// [timeout]) dan status diperiksa tiap [interval].
///
/// Mengembalikan true bila terhubung sebelum batas, false bila
/// timeout. Kegagalan [kickConnect]/[isConnected] ditelan:
/// keadaan jujurnya adalah belum terhubung.
Future<bool> waitUntilPeerConnected({
  required Future<bool> Function() isConnected,
  required Future<void> Function() kickConnect,
  Duration timeout = const Duration(seconds: 30),
  Duration interval = const Duration(milliseconds: 500),
  Future<void> Function(Duration) delay = _defaultWaitDelay,
  DateTime Function() now = DateTime.now,
}) async {
  Future<bool> check() async {
    try {
      return await isConnected();
    } catch (_) {
      return false;
    }
  }

  if (await check()) return true;
  // Bangunkan upaya sambung sekarang juga; jangan ditunggu.
  unawaited(kickConnect().catchError((_) {}));
  final deadline = now().add(timeout);
  while (true) {
    if (!now().add(interval).isBefore(deadline)) return check();
    await delay(interval);
    if (await check()) return true;
  }
}

Future<void> _defaultWaitDelay(Duration d) => Future.delayed(d);
