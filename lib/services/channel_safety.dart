import 'package:shared_preferences/shared_preferences.dart';

/// Lapis pencegahan kehilangan channel (rancangan pemulihan
/// channel §6, keputusan NUX 12 Des 2026): logika murni +
/// bendera persisten untuk dialog restore berangka persis,
/// layar status keamanan, alur Pindah HP dengan Aman, dan
/// edukasi channel besar pertama. Berlaku untuk seluruh
/// pengguna ELNUX.
///
/// Latar singkat: frasa backup hanya memulihkan dompet
/// on-chain; saldo channel hanya aman selama aplikasi tidak
/// dihapus dan user tidak ganti HP tanpa menutup channel
/// dulu. Semua keputusan tampilan di berkas ini murni (tanpa
/// node, tanpa UI) supaya bisa diuji unit; angka hidupnya
/// dibaca pemanggil dari node.

/// Ambang edukasi channel besar pertama: total saldo channel
/// mencapai 100 NUX (= 10.000.000.000 nusan = 10^13 msat).
final BigInt bigChannelEducationThresholdMsat =
    BigInt.from(100) * BigInt.from(100000000) * BigInt.from(1000);

/// Bentuk dialog konfirmasi restore menurut saldo channel
/// dompet aktif yang akan dihapus.
enum RestoreWarningKind {
  /// Saldo channel terbaca nol: dialog ringan yang sudah ada,
  /// tanpa centang.
  light,

  /// Saldo channel terbaca di atas nol: badan dialog menyebut
  /// angka persisnya dan tombol Hapus & Pulihkan hanya aktif
  /// sesudah centang pernyataan paham.
  exactAmount,

  /// Saldo channel tidak bisa dibaca (node belum jalan /
  /// gagal baca): perlakukan sebagai berisiko — peringatan
  /// generik yang sudah ada + centang tetap wajib. Jangan
  /// pernah menampilkan angka nol palsu.
  unknownRisk,
}

/// Tentukan bentuk dialog restore dari saldo channel dompet
/// aktif dalam msat; null berarti tidak terbaca.
RestoreWarningKind restoreWarningKind(BigInt? channelBalanceMsat) {
  if (channelBalanceMsat == null) return RestoreWarningKind.unknownRisk;
  if (channelBalanceMsat > BigInt.zero) {
    return RestoreWarningKind.exactAmount;
  }
  return RestoreWarningKind.light;
}

/// Apakah edukasi channel besar pertama harus tampil sekarang:
/// saldo channel terbaca mencapai ambang dan lembarnya belum
/// pernah tampil. Saldo belum terbaca (null) tidak pernah
/// memicu — edukasi menunggu angka yang jujur.
bool shouldShowBigChannelEducation({
  required BigInt? balanceMsat,
  required bool alreadyShown,
}) {
  if (alreadyShown) return false;
  if (balanceMsat == null) return false;
  return balanceMsat >= bigChannelEducationThresholdMsat;
}

/// Keadaan langkah-langkah alur Pindah HP dengan Aman,
/// diturunkan dari keadaan node/rantai saat layar dibuka
/// (bukan bendera lokal yang bisa bohong), kecuali tanda
/// frasa-terverifikasi yang memang milik user.
typedef MovePhoneStatus = ({
  /// Langkah tutup channel selesai: tidak ada channel lagi di
  /// daftar node (terbuka maupun sedang ditutup).
  bool channelsDone,

  /// Langkah tunggu selesai: channel sudah nol DAN tidak ada
  /// dana terkunci jeda pengaman yang belum masuk on-chain.
  bool waitingDone,

  /// Langkah frasa selesai: frasa dompet ini sudah
  /// diverifikasi user di HP ini. Dompet legacy tidak pernah
  /// bisa menyelesaikan langkah ini di dompetnya sendiri.
  bool phraseDone,

  /// Seluruh alur selesai — satu-satunya keadaan yang boleh
  /// menampilkan layar "Aman untuk pindah HP".
  bool allDone,
});

/// Turunkan keadaan alur pindah HP.
///
/// [channelCount] jumlah channel di daftar node saat ini
/// (terbuka, menunggu konfirmasi, maupun sedang ditutup —
/// semuanya menghalangi). [timelockSats] dana tutup paksa
/// yang masih terkunci jeda pengaman; [closingSats] dana yang
/// penutupannya sudah disiarkan tetapi commitment-nya belum
/// masuk blok — tahap sebelum timelock, sama-sama belum
/// kembali. [phraseVerified] tanda
/// lokal frasa dompet ini sudah diverifikasi. [legacyWallet]
/// dompet tanpa frasa: langkah frasa tidak bisa selesai.
MovePhoneStatus movePhoneStatus({
  required int channelCount,
  required BigInt timelockSats,
  BigInt? closingSats,
  required bool phraseVerified,
  required bool legacyWallet,
}) {
  final channelsDone = channelCount == 0;
  final waitingDone = channelsDone &&
      timelockSats == BigInt.zero &&
      (closingSats ?? BigInt.zero) == BigInt.zero;
  final phraseDone = !legacyWallet && phraseVerified;
  return (
    channelsDone: channelsDone,
    waitingDone: waitingDone,
    phraseDone: phraseDone,
    allDone: waitingDone && phraseDone,
  );
}

/// Bendera persisten lapis pencegahan (SharedPreferences).
///
/// - Edukasi channel besar: sekali saja seumur aplikasi di HP
///   ini, apa pun dompetnya — yang diedukasi orangnya, bukan
///   dompetnya.
/// - Frasa terverifikasi: diikat ke Node ID dompet yang
///   diverifikasi, supaya restore dompet lain di HP yang sama
///   tidak mewarisi tanda verifikasi dompet sebelumnya. Node
///   ID bersifat publik (bukan rahasia), aman disimpan polos.
/// - Pindah HP berlangsung: menyala saat penutupan channel
///   dari alur Pindah HP dengan Aman berhasil dimulai (atau
///   dana jeda pengaman terdeteksi), supaya Beranda
///   mengingatkan pada buka berikutnya. Bendera ini hanya
///   memicu pengingat; selesai atau belumnya selalu
///   diturunkan ulang dari node/rantai, dan bendera dipadamkan
///   begitu keadaan selesai terbukti.
class ChannelSafetyStore {
  static const _educationShownKey = 'channel_safety_education_shown_v1';
  static const _phraseVerifiedNodeKey =
      'channel_safety_phrase_verified_node_v1';
  static const _moveInProgressKey = 'channel_safety_move_in_progress_v1';
  static const _moveInProgressSinceKey =
      'channel_safety_move_in_progress_since_v1';

  /// Pengingat pindah HP kedaluwarsa sesudah 24 jam: user yang
  /// hanya melihat-lihat fitur Keamanan Dana tidak boleh
  /// dikejar pengingat selamanya (keputusan NUX 30 Des 2026).
  /// Membuka lagi alur Pindah HP menyalakannya kembali.
  static const moveReminderMaxAge = Duration(hours: 24);
  static const _recoveryCheckPendingKey =
      'channel_safety_recovery_check_pending_v1';

  /// Apakah lembar edukasi channel besar sudah pernah tampil.
  /// Gagal baca diperlakukan sebagai sudah tampil — edukasi
  /// tidak boleh mengulang hanya karena penyimpanan bermasalah.
  Future<bool> educationShown() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_educationShownKey) ?? false;
    } catch (_) {
      return true;
    }
  }

  /// Tandai lembar edukasi sudah tampil (dipanggil saat lembar
  /// ditampilkan, supaya tidak mengulang walau aplikasi
  /// tertutup di tengah lembar).
  Future<void> markEducationShown() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_educationShownKey, true);
    } catch (_) {
      // Gagal simpan bukan fatal; sesi ini pemanggil menjaga
      // bendera di memorinya sendiri.
    }
  }

  /// Apakah frasa dompet ber-Node ID [nodeIdHex] sudah
  /// diverifikasi user di HP ini.
  Future<bool> phraseVerifiedFor(String nodeIdHex) async {
    if (nodeIdHex.isEmpty) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_phraseVerifiedNodeKey);
      return saved != null && saved.toLowerCase() == nodeIdHex.toLowerCase();
    } catch (_) {
      return false;
    }
  }

  /// Catat frasa dompet ber-Node ID [nodeIdHex] sudah
  /// diverifikasi user (layar Backup selesai dengan centang).
  Future<void> markPhraseVerified(String nodeIdHex) async {
    if (nodeIdHex.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_phraseVerifiedNodeKey, nodeIdHex);
    } catch (_) {
      // Gagal simpan: user cukup memverifikasi ulang.
    }
  }

  /// Apakah alur Pindah HP dengan Aman sedang berlangsung
  /// (penutupan sudah dimulai / dana jeda pengaman menunggu)
  /// dan Beranda perlu mengingatkan. Gagal baca dianggap
  /// tidak berlangsung — pengingat palsu lebih buruk daripada
  /// pengingat yang menunggu baca berikutnya.
  Future<bool> moveInProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool(_moveInProgressKey) ?? false)) return false;
      final since = prefs.getInt(_moveInProgressSinceKey);
      if (since == null) {
        // Bendera lama sebelum kedaluwarsa ada: mulai hitung
        // 24 jam dari bacaan pertama ini.
        await prefs.setInt(_moveInProgressSinceKey,
            DateTime.now().millisecondsSinceEpoch);
      } else if (
          DateTime.now().millisecondsSinceEpoch - since >
              moveReminderMaxAge.inMilliseconds) {
        await prefs.remove(_moveInProgressKey);
        await prefs.remove(_moveInProgressSinceKey);
        return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Nyalakan pengingat pindah HP (penutupan channel dari
  /// alur aman berhasil dimulai, atau dana jeda pengaman
  /// terdeteksi saat alur dibuka).
  Future<void> markMoveInProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_moveInProgressKey, true);
      await prefs.setInt(_moveInProgressSinceKey,
          DateTime.now().millisecondsSinceEpoch);
    } catch (_) {
      // Gagal simpan bukan fatal; checklist tetap benar saat
      // dibuka, hanya pengingat Beranda yang mungkin absen.
    }
  }

  /// Padamkan pengingat pindah HP — dipanggil hanya sesudah
  /// keadaan selesai terbukti dari node/rantai, atau dompet
  /// aktif diganti (restore / dompet baru).
  Future<void> clearMoveInProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_moveInProgressKey);
    } catch (_) {
      // Gagal hapus: pemeriksaan keadaan selesai berikutnya
      // mencoba lagi.
    }
  }

  /// Apakah pemeriksaan channel yatim sesudah restore frasa
  /// masih menunggu dijalankan (sekali, saat Beranda tampil
  /// dan pil LSP hijau). Gagal baca dianggap tidak menunggu.
  Future<bool> recoveryCheckPending() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_recoveryCheckPendingKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Tandai restore frasa baru terjadi: periksa channel yatim
  /// sekali pada kesempatan berikutnya.
  Future<void> markRecoveryCheckPending() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_recoveryCheckPendingKey, true);
    } catch (_) {
      // Gagal simpan: tombol manual di Keamanan Dana tetap ada.
    }
  }

  /// Pemeriksaan sesudah restore sudah dijalankan (hasil apa
  /// pun yang berhasil dibaca server).
  Future<void> clearRecoveryCheckPending() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_recoveryCheckPendingKey);
    } catch (_) {
      // Gagal hapus: pemeriksaan berikutnya mengulang deteksi
      // yang idempoten, bukan menyapu dua kali.
    }
  }
}
