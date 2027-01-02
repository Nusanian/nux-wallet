// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appLanguage => 'Bahasa';

  @override
  String get chooseLanguage => 'Pilih Bahasa';

  @override
  String get languageIndonesian => 'Bahasa Indonesia';

  @override
  String get languageEnglish => 'English';

  @override
  String get themeTitle => 'Tema';

  @override
  String get unitTitle => 'Satuan';

  @override
  String get unitSubtitle =>
      'Satuan tampilan jumlah di saldo, kirim, terima, dan riwayat';

  @override
  String get themeSubtitle => 'Gelap atau terang, sesuai selera';

  @override
  String get changeThemeTooltip => 'Ganti tema';

  @override
  String get greetingMorning => 'Selamat pagi';

  @override
  String get greetingAfternoon => 'Selamat siang';

  @override
  String get greetingEvening => 'Selamat sore';

  @override
  String get greetingNight => 'Selamat malam';

  @override
  String get bootConnecting => 'Menghubungkan ke LSP…';

  @override
  String get splashTagline => 'Uangmu, Kendalimu.';

  @override
  String get bootFailedTitle => 'Gagal menghubungkan node';

  @override
  String get bootFailedRetry => 'Coba lagi';

  @override
  String get bootOfflineButton => 'Lanjutkan tanpa internet';

  @override
  String get bootTakingLong => 'Lama tersambung?';

  @override
  String get bootSkippingToOffline => 'Menyiapkan mode offline…';

  @override
  String get offlineSessionChip =>
      'Tanpa internet — hanya jalur yang sudah siap yang bisa dipakai';

  @override
  String get bootGenericError => 'Terjadi kendala saat memulai dompet.';

  @override
  String get lspNodeIdMissing =>
      'lspNodeId belum diisi di lib/config.dart — minta node id LSP ke operator.';

  @override
  String seedCorrupt(int length, String path) {
    return 'File seed korup (panjang $length, harus 64). Hapus $path untuk generate ulang (DANA LAMA HILANG).';
  }

  @override
  String get seedSecureCorrupt =>
      'Seed di penyimpanan aman korup. Pulihkan dompet dari frasa backup 12 kata.';

  @override
  String get exitTitle => 'Keluar dari ELNUX?';

  @override
  String get exitBody =>
      'Aplikasi akan ditutup. Pembayaran ke invoice ELNUX akan ditahan LSP dan kamu akan diberi notifikasi — buka ELNUX untuk menerimanya.';

  @override
  String get cancel => 'Batal';

  @override
  String get exitConfirm => 'Keluar';

  @override
  String get totalBalance => 'Total Saldo';

  @override
  String get balanceViaLsp => 'Via LSP';

  @override
  String get balanceDirectChannel => 'Channel langsung';

  @override
  String get balanceOnchain => 'On-chain';

  @override
  String get balanceSpendable => 'Siap pakai';

  @override
  String get balanceClosing =>
      'Penutupan channel disiarkan — menunggu konfirmasi blok';

  @override
  String get balanceTimelock => 'Menunggu timelock';

  @override
  String balanceTimelockUnlocks(int height) {
    return 'terbuka ~blok $height';
  }

  @override
  String get balanceLspShort => 'LSP';

  @override
  String get balanceSelf => 'Self';

  @override
  String get balanceDirectShort => 'Langsung';

  @override
  String get onchainTitle => 'Dompet On-chain';

  @override
  String get onchainSubtitle => 'Saldo dan alamat deposit on-chain';

  @override
  String get onchainTotal => 'Total';

  @override
  String get onchainAddress => 'Alamat deposit';

  @override
  String get onchainAddressHint =>
      'Kirim NUX ke alamat ini untuk mengisi dompet on-chain. Alamat tetap sama sampai kamu minta yang baru.';

  @override
  String get onchainCopied => 'Alamat disalin';

  @override
  String get onchainLoadFailed => 'Gagal memuat dompet on-chain';

  @override
  String get onchainNewAddress => 'Alamat baru';

  @override
  String get onchainPendingTitle => 'Deposit masuk';

  @override
  String get onchainPendingHint =>
      'Bisa dipakai sejak 1 konfirmasi; 6 konfirmasi disarankan.';

  @override
  String onchainDepositConfirmations(int done, int required) {
    return 'Konfirmasi $done/$required';
  }

  @override
  String onchainDepositWaitingFirst(int required) {
    return '0/$required — menunggu blok pertama';
  }

  @override
  String get onchainDepositConfirmationsUnknown =>
      'Konfirmasi belum dapat dimuat';

  @override
  String get onchainSendTitle => 'Kirim On-chain';

  @override
  String get onchainSendButton => 'Kirim On-chain';

  @override
  String get onchainSendAddressLabel => 'Alamat tujuan';

  @override
  String get onchainSendAddressHint => 'Tempel atau pindai QR alamat tujuan';

  @override
  String get onchainSendAmountLabel => 'Nominal';

  @override
  String get onchainSendAll => 'Kirim semua';

  @override
  String onchainSendSpendable(String amount) {
    return 'Bisa dikirim: $amount';
  }

  @override
  String onchainSendFeeEstimate(String amount) {
    return 'Biaya jaringan (perkiraan): ≈ $amount';
  }

  @override
  String get onchainSendFeeFallback =>
      'Perkiraan biaya tidak tersedia — memakai tarif minimum jaringan. Transaksi bisa menunggu konfirmasi lebih lama.';

  @override
  String onchainSendReceivedEstimate(String amount) {
    return 'Tujuan menerima (perkiraan): ≈ $amount';
  }

  @override
  String get onchainSendAddressEmpty =>
      'Tempel atau pindai alamat tujuan dulu.';

  @override
  String get onchainSendAddressInvalid =>
      'Alamat tujuan tidak sah. Periksa kembali huruf demi huruf.';

  @override
  String get onchainSendAddressWrongNetworkMainnet =>
      'Itu alamat testnet — aplikasi ini mainnet. Gunakan alamat mainnet (nu1…).';

  @override
  String get onchainSendAddressWrongNetworkTestnet =>
      'Itu alamat mainnet — aplikasi ini testnet. Gunakan alamat testnet (tn1…).';

  @override
  String get onchainSendAmountInvalid => 'Nominal tidak sah.';

  @override
  String get onchainSendAmountTooSmall =>
      'Nominal terlalu kecil untuk dikirim on-chain.';

  @override
  String get onchainSendAmountTooBig =>
      'Nominal + biaya melebihi saldo yang bisa dikirim.';

  @override
  String get onchainSendConfirmTitle => 'Kirim on-chain?';

  @override
  String get onchainSendConfirmBody =>
      'Periksa alamat tujuan huruf demi huruf. Kiriman on-chain tidak bisa dibatalkan.';

  @override
  String onchainSendConfirmAmount(String amount) {
    return 'Nominal: $amount';
  }

  @override
  String get onchainSendConfirmAll =>
      'Kirim semua saldo yang bisa dikirim (cadangan channel disisakan).';

  @override
  String onchainSendConfirmFee(String amount) {
    return 'Biaya jaringan (perkiraan): ≈ $amount';
  }

  @override
  String get onchainSendConfirmMining =>
      'Konfirmasi mengikuti jadwal penambangan jaringan — bisa menunggu, itu normal.';

  @override
  String get onchainSendConfirmButton => 'Kirim';

  @override
  String get onchainSendSending => 'Mengirim…';

  @override
  String get onchainSendSuccessTitle => 'Terkirim ke jaringan';

  @override
  String get onchainSendSuccessBody =>
      'Transaksi disiarkan dan menunggu konfirmasi jaringan terjadwal. Statusnya tampil di Riwayat sebagai diproses sampai terkonfirmasi.';

  @override
  String get onchainSendTxid => 'ID transaksi';

  @override
  String get onchainSendFailed =>
      'Pengiriman gagal. Dana tidak bergerak — coba lagi.';

  @override
  String get onchainSendClearAddress => 'Hapus alamat';

  @override
  String get onchainSendBack => 'Kembali';

  @override
  String get onchainRefreshing => 'Memuat ulang saldo…';

  @override
  String get onchainHistoryTitle => 'Riwayat kirim on-chain';

  @override
  String get onchainHistoryHint =>
      'Tersimpan di HP ini saja, mulai dari kiriman sesudah fitur ini ada.';

  @override
  String get onchainHistoryEmpty =>
      'Belum ada kiriman on-chain dari aplikasi ini.';

  @override
  String get onchainHistoryWaiting => 'Menunggu konfirmasi jaringan terjadwal';

  @override
  String get onchainHistoryDone => 'Terkonfirmasi';

  @override
  String get onchainHistoryFailed => 'Gagal';

  @override
  String get onchainHistoryCopyTxid => 'Salin ID transaksi';

  @override
  String get networkTestnet => 'Lightning Network • Testnet';

  @override
  String get networkMainnet => 'Lightning Network • Mainnet';

  @override
  String get lightningActive => 'Lightning aktif — siap terima instan';

  @override
  String get lightningConnecting => 'Menghubungkan Lightning…';

  @override
  String get lightningLspDisconnected => 'LSP belum terhubung';

  @override
  String get legacyStrip =>
      'Dompet ini belum punya frasa backup. Buka tab Profil untuk membuat dompet baru dengan frasa sebelum menerima dana.';

  @override
  String get send => 'Kirim';

  @override
  String get receive => 'Terima';

  @override
  String get activity => 'Aktivitas';

  @override
  String get seeAll => 'Lihat semua';

  @override
  String get noActivity => 'Belum ada aktivitas';

  @override
  String get market => 'Jelajah';

  @override
  String get jelajahSource => 'Harga pasar — CoinPaprika';

  @override
  String jelajahUpdated(String time) {
    return 'Diperbarui $time';
  }

  @override
  String get jelajahChange24h => 'Perubahan 24 jam';

  @override
  String get jelajahBlockHeight => 'Tinggi blok';

  @override
  String get jelajahDirectory => 'Direktori Toko';

  @override
  String get jelajahSearchHint => 'Cari toko atau barang…';

  @override
  String get jelajahAllCities => 'Semua kota';

  @override
  String get jelajahPointsProgram => 'Program Poin Tokow';

  @override
  String get jelajahCopyOffer => 'Salin Offer';

  @override
  String get jelajahOfferCopied => 'Offer tersalin';

  @override
  String get jelajahEmpty =>
      'Belum ada toko terdaftar. Pemilik toko dapat mendaftarkan tokonya lewat kanal komunitas Nusacoin.';

  @override
  String get jelajahNoResults => 'Tidak ada toko yang cocok dengan pencarian.';

  @override
  String get jelajahDisclaimer =>
      'Informasi pasar dari sumber publik. Bukan nasihat keuangan.';

  @override
  String jelajahDirectoryUpdated(String time) {
    return 'Direktori diperbarui $time';
  }

  @override
  String get rentalTitle => 'Sewa Channel';

  @override
  String get rentalSubtitle =>
      'Pinjam kapasitas terima dari LSP — tanpa modal on-chain, langsung pakai.';

  @override
  String get rentalCapacity => 'Kapasitas';

  @override
  String get rentalDuration => 'Durasi';

  @override
  String get rentalFee => 'Biaya';

  @override
  String rentalDays(int days) {
    return '$days hari';
  }

  @override
  String get rentalTierKecil => 'Kecil';

  @override
  String get rentalTierSedang => 'Sedang';

  @override
  String get rentalTierBesar => 'Besar';

  @override
  String get rentalTierRaksasa => 'Raksasa';

  @override
  String get rentalTierPaus => 'Paus';

  @override
  String get rentalTierJumbo => 'Jumbo';

  @override
  String get rentalTierKolosal => 'Kolosal';

  @override
  String get rentalTierTitan => 'Titan';

  @override
  String get rentalTierLegenda => 'Legenda';

  @override
  String get rentalRentButton => 'Sewa';

  @override
  String rentalRentPayButton(String fee) {
    return 'Sewa — bayar $fee';
  }

  @override
  String get rentalBenefitNoCapital =>
      'Tanpa modal on-chain — kapasitas channel adalah uang treasury LSP, kamu hanya membayar fee.';

  @override
  String get rentalBenefitNoWait =>
      'Tanpa tunggu konfirmasi on-chain — channel langsung pakai sesudah bayar.';

  @override
  String get rentalStayConnectedTitle =>
      'Tetap di aplikasi sampai channel siap';

  @override
  String get rentalStayConnectedBody =>
      'Jangan tutup ELNUX dulu — channel dibuka lewat koneksi HP ini. Kalau HP terputus, mesin menunggu sampai HP terhubung lagi.';

  @override
  String get rentalStayConnectedHint =>
      'Tetap di aplikasi sampai channel siap — jangan tutup ELNUX dulu.';

  @override
  String get rentalPayTitle => 'Bayar biaya sewa';

  @override
  String rentalPayFromBalanceHint(String fee) {
    return 'Biaya $fee dibayar dari saldo ELNUX kamu (off-chain, lewat channel yang sudah ada).';
  }

  @override
  String get rentalPayFromBalance => 'Bayar dari Saldo ELNUX';

  @override
  String get rentalPayInvoiceLabel => 'Invoice biaya';

  @override
  String get rentalPayExpiry =>
      'Bayar dalam 15 menit, atau order batal otomatis.';

  @override
  String get rentalPaying => 'Mengirim pembayaran…';

  @override
  String get rentalPayFailed =>
      'Pembayaran gagal — periksa saldo & koneksi, lalu coba lagi.';

  @override
  String get rentalCopyInvoice => 'Salin Invoice';

  @override
  String get rentalInvoiceCopied => 'Invoice disalin';

  @override
  String get rentalWaitPayment =>
      'Pembayaran dikirim — menunggu mesin mengonfirmasi…';

  @override
  String get rentalPaid => 'Pembayaran diterima — mesin membuka channel…';

  @override
  String get rentalOpening => 'Channel sedang dibuka…';

  @override
  String get rentalActive => 'Channel sewa aktif';

  @override
  String rentalCanReceive(String amount) {
    return 'Bisa terima sampai sekitar $amount';
  }

  @override
  String rentalRemainingDays(int days, int hours) {
    return 'Sisa $days hari $hours jam';
  }

  @override
  String rentalRemainingHours(int hours, int minutes) {
    return 'Sisa $hours jam $minutes mnt';
  }

  @override
  String rentalRemainingMinutes(int minutes) {
    return 'Sisa $minutes mnt';
  }

  @override
  String get rentalExpired => 'Masa sewa habis';

  @override
  String rentalExpiresOn(String date) {
    return 'Berakhir $date';
  }

  @override
  String rentalChannelLabel(String label) {
    return 'Sewa $label';
  }

  @override
  String get rentalClosing => 'Masa sewa habis — channel sedang ditutup…';

  @override
  String get rentalDone => 'Sewa selesai — channel sudah ditutup.';

  @override
  String get rentalFailed =>
      'Order dibatalkan — biaya tidak dibayar tepat waktu.';

  @override
  String get rentalNewOrder => 'Buat Order Baru';

  @override
  String get rentalDoneButton => 'Selesai';

  @override
  String get rentalLoadFailed =>
      'Tidak bisa memuat paket — periksa internet lalu coba lagi.';

  @override
  String get rentalRetry => 'Coba Lagi';

  @override
  String get rentalTrackTitle =>
      'Order lama tidak tampil? Lacak dengan ID order.';

  @override
  String get rentalTrackHint => 'ID order, mis. sewa-…';

  @override
  String get rentalTrackButton => 'Lacak';

  @override
  String get rentalTrackFound =>
      'Order ditemukan — ditambahkan ke daftar sewa.';

  @override
  String get rentalTrackNotFound =>
      'Order tidak ditemukan — periksa lagi ID ordernya.';

  @override
  String get rentalTooManyOrders =>
      'Terlalu banyak order aktif untuk dompet ini (maks 3).';

  @override
  String get rentalNoTreasury =>
      'Modal treasury tidak cukup untuk paket ini — coba paket yang lebih kecil.';

  @override
  String get rentalCtrlError =>
      'Mesin sewa sedang bermasalah — coba lagi sebentar lagi.';

  @override
  String get rentalOrderFailed => 'Gagal membuat order sewa.';

  @override
  String get rentalNodeNotReady => 'Dompet belum berjalan — buka dompet dulu.';

  @override
  String get rentalPollFailed =>
      'Tidak bisa memuat status terbaru — mencoba lagi…';

  @override
  String get profileNodeId => 'ID Node Dompet';

  @override
  String get profileNodeIdSubtitle =>
      'Dipakai untuk sewa channel & sambung manual antar-HP.';

  @override
  String get profileNodeNotReady =>
      'Dompet belum berjalan — ID node muncul sesudah dompet jalan.';

  @override
  String get home => 'Beranda';

  @override
  String get history => 'Riwayat';

  @override
  String get profile => 'Profil';

  @override
  String get received => 'Diterima';

  @override
  String get sent => 'Terkirim';

  @override
  String get pending => 'Menunggu';

  @override
  String get processing => 'Sedang diproses';

  @override
  String get failed => 'Gagal';

  @override
  String get noTransactions =>
      'Belum ada transaksi. Pembayaran masuk dan keluar akan tampil di sini.';

  @override
  String get txDetailTitle => 'Detail Transaksi';

  @override
  String get txType => 'Jenis';

  @override
  String get txStatus => 'Status';

  @override
  String get txTime => 'Waktu';

  @override
  String get txPaymentId => 'ID Pembayaran';

  @override
  String get txPaymentHash => 'Hash Pembayaran';

  @override
  String get txNote => 'Catatan';

  @override
  String get txSucceeded => 'Berhasil';

  @override
  String get txExpiredBadge => 'Kedaluwarsa';

  @override
  String get txInvoiceExpiredNote =>
      'Invoice ini sudah kedaluwarsa dan tidak bisa dibayar lagi. Buat invoice baru untuk menerima pembayaran.';

  @override
  String get txInvoiceNotSavedNote =>
      'Invoice ini dibuat sebelum fitur simpan invoice tersedia, jadi string invoice-nya tidak tersimpan di aplikasi dan tidak bisa ditampilkan kembali.';

  @override
  String get txProcessingNote =>
      'Uangmu aman dan sedang menunggu giliran tercatat di jaringan. Akan selesai sendiri.';

  @override
  String get txJitNote =>
      'Pembayaran ini sekaligus membuatkan jalur penerimaan baru untukmu, jadi ada potongan biaya pembuatan 0,5%. Pembayaran berikutnya lewat jalur ini tidak dipotong lagi.';

  @override
  String get txHeldNote =>
      'Sempat ditahan LSP saat aplikasi tertutup, lalu diteruskan saat aplikasi dibuka lagi.';

  @override
  String get txCopied => 'Disalin';

  @override
  String get receiveRestoredHint =>
      'Invoice terakhir yang belum dibayar dipulihkan dari simpanan.';

  @override
  String get receivePendingTitle => 'Invoice menunggu pembayaran';

  @override
  String get receivePendingHint =>
      'Ketuk satu invoice untuk menampilkan QR-nya dan menuntaskan pembayaran. Invoice yang sudah lunas atau kedaluwarsa hilang sendiri dari daftar ini.';

  @override
  String receivePendingRemaining(String duration) {
    return 'Sisa $duration';
  }

  @override
  String get receivePendingAlreadyPaid =>
      'Invoice itu ternyata sudah lunas, jadi dikeluarkan dari daftar.';

  @override
  String get receiveRestoredJitSkippedHint =>
      'Invoice sebelumnya tidak dipulihkan supaya pembayaran tidak tertahan. Nominalnya sudah terisi — tekan Buat Invoice untuk invoice baru.';

  @override
  String get backupWallet => 'Pencadangan Dompet';

  @override
  String get legacyWalletSubtitle =>
      'Dompet ini dibuat sebelum fitur frasa backup ada';

  @override
  String get backupSubtitle => 'Lihat frasa backup dompet Anda';

  @override
  String get noPhraseTitle => 'Dompet ini tidak punya frasa backup';

  @override
  String get noPhraseBody =>
      'Dompet ini dibuat oleh versi aplikasi sebelumnya yang menyimpan kunci tanpa frasa. Bila HP hilang atau rusak, dana di dompet ini tidak bisa dipulihkan.\n\nBila dompet ini masih KOSONG (belum pernah menerima dana), buat dompet baru yang dilengkapi frasa backup sekarang:';

  @override
  String get createNewWalletTitle => 'Buat dompet baru?';

  @override
  String get deleteOldWalletBody =>
      'Dompet lama akan DIHAPUS PERMANEN beserta seluruh datanya. Lanjutkan HANYA bila dompet lama masih kosong — dana apa pun di dalamnya hilang selamanya.';

  @override
  String get deleteAndCreate => 'Hapus & buat baru';

  @override
  String get createNewWalletButton => 'Buat dompet baru dengan frasa';

  @override
  String get networkTestnetLabel => 'Jaringan: Nusacoin Testnet';

  @override
  String get networkMainnetLabel => 'Jaringan: Nusacoin Mainnet';

  @override
  String appVersionLabel(String version, String build) {
    return 'Versi $version • Build $build';
  }

  @override
  String get backupWarning =>
      'Tulis kata-kata ini di kertas dan simpan di tempat aman. Siapa pun yang punya kata-kata ini bisa mengambil danamu.';

  @override
  String get showBackupWords => 'Tampilkan Kata Backup';

  @override
  String get backupCopied => 'Kata backup disalin';

  @override
  String get copy => 'Salin';

  @override
  String get backupConfirmed =>
      'Saya sudah menulis kata-kata ini di tempat aman';

  @override
  String get done => 'Selesai';

  @override
  String get invalidAmount => 'Masukkan nominal yang valid';

  @override
  String receiveInvoiceDesc(String amount) {
    return 'Terima $amount';
  }

  @override
  String get receiveNoteLabel => 'Catatan (opsional)';

  @override
  String get receiveNoteHint => 'cth. SPP November';

  @override
  String get receiveExpiryLabel => 'Masa berlaku';

  @override
  String get receiveExpiry1h => '1 jam';

  @override
  String get receiveExpiry24h => '24 jam';

  @override
  String get receiveExpiry30h => '30 jam';

  @override
  String get receiveExpiry48h => '2 hari';

  @override
  String get createInvoiceFailed => 'Gagal membuat invoice. Coba lagi.';

  @override
  String get receivePendingQuota =>
      'Terlalu banyak invoice belum dibayar. Bayar atau tunggu salah satunya kedaluwarsa, lalu coba lagi.';

  @override
  String receiveHoldNote(String duration) {
    return 'Invoice ini berlaku $duration. Pembayaran yang dikirim saat aplikasi tertutup ditahan LSP dan diteruskan saat aplikasi dibuka lagi.';
  }

  @override
  String get receiveHoldUnavailableNote =>
      'Invoice biasa dibuat — perlindungan terima saat aplikasi tertutup sedang tidak tersedia. Buka aplikasi saat pembayaran dikirim supaya pembayaran bisa masuk.';

  @override
  String get receiveJitMinimumNote =>
      'Untuk penerimaan pertama (sekaligus membuatkan jalur penerimaanmu), jumlah terkecilnya 1.000 nusan. Setelah jalurmu jadi, kamu bisa menerima berapa pun, termasuk di bawah 1.000 nusan.';

  @override
  String get receiveTitle => 'Terima NUX';

  @override
  String get jitInfo =>
      'Invoice Lightning dengan channel instan (JIT). Tidak perlu tunggu konfirmasi block.';

  @override
  String get amountLabel => 'Nominal';

  @override
  String get createInvoice => 'Buat Invoice';

  @override
  String get paymentReceived => 'Pembayaran Diterima';

  @override
  String receivedAmount(String amount) {
    return '+$amount';
  }

  @override
  String get fundsArrived => 'Dana sudah masuk ke channel Lightning kamu.';

  @override
  String get invoiceTitle => 'Invoice Lightning';

  @override
  String get invoiceCopied => 'Invoice disalin';

  @override
  String get shareInvoiceHint =>
      'Bagikan invoice ini ke pengirim. Channel akan dibuka otomatis saat pembayaran diterima.';

  @override
  String get staticCodeTitle => 'Kode Bayar Statis';

  @override
  String get staticCodeHint =>
      'Kode ini bisa dipakai berulang kali tanpa kedaluwarsa — bagikan sekali, pembayar menentukan jumlahnya setiap kali membayar.';

  @override
  String get staticCodeInactive =>
      'Kode statis belum aktif. Terima satu pembayaran lewat invoice terlebih dahulu — sesudah jalur pertama terbentuk, kode ini aktif dengan sendirinya.';

  @override
  String get staticCodeCopied => 'Kode bayar disalin';

  @override
  String get staticCodeNeedsConnection =>
      'Kode bayar dibuat begitu dompet tersambung. Periksa koneksimu, lalu coba lagi.';

  @override
  String get staticCodeFailed => 'Gagal membuat kode bayar. Coba lagi.';

  @override
  String get staticCodeOfflineNote =>
      'Kode Bayar Statis tidak bisa dipakai tanpa internet — terima lewat invoice di atas.';

  @override
  String get staticOfferDescription => 'Kode bayar ELNUX';

  @override
  String get confirmPayOfferTitle => 'Bayar kode bayar ini?';

  @override
  String sendOfferAmountLine(String amount) {
    return 'Nominal: $amount';
  }

  @override
  String get sendOfferVariableHint =>
      'Kode bayar ini tidak menetapkan nominal — tentukan sendiri jumlah yang mau dibayar.';

  @override
  String get sendOfferInvalid => 'Kode bayar tidak valid.';

  @override
  String get sendOfferExpired => 'Kode bayar sudah kedaluwarsa.';

  @override
  String get sendLnurlHint =>
      'Kode LNURL penerima — tentukan jumlah yang mau dibayar.';

  @override
  String sendLnurlRange(String min, String max) {
    return 'Bisa dibayar: $min – $max';
  }

  @override
  String get sendLnurlResolving => 'Memeriksa kode LNURL penerima…';

  @override
  String get sendLnurlInvalid => 'Kode LNURL ini tidak valid.';

  @override
  String get sendLnurlUnreachable =>
      'Server penerima tidak terjangkau. Periksa koneksi internet Anda, lalu coba lagi.';

  @override
  String get sendLnurlRejected => 'Server penerima menolak pembayaran ini.';

  @override
  String sendLnurlAmountRange(String min, String max) {
    return 'Jumlah di luar rentang penerima. Bisa dibayar: $min – $max.';
  }

  @override
  String get sendLnurlInvoiceMismatch =>
      'Invoice dari server penerima tidak cocok dengan jumlah yang diminta. Pembayaran dibatalkan.';

  @override
  String get confirmPayLnurlTitle => 'Bayar ke penerima ini?';

  @override
  String get pasteInvoiceFirst => 'Tempel invoice dulu';

  @override
  String get invalidInvoice => 'Ini bukan invoice Lightning yang valid';

  @override
  String get payFailed => 'Pembayaran gagal. Coba lagi.';

  @override
  String get payWaitingOutcome => 'Menunggu hasil akhir pembayaran…';

  @override
  String get payFailedFinal =>
      'Pembayaran gagal. Dana tidak terkirim dan saldo Anda tetap utuh.';

  @override
  String get payStillPending =>
      'Pembayaran masih diproses melewati batas tunggu. Hasil akhirnya akan tampil di Riwayat — jangan bayar ulang invoice yang sama sebelum statusnya jelas.';

  @override
  String get sendTitle => 'Kirim NUX';

  @override
  String get sendInfo =>
      'Tempel atau scan invoice / kode LNURL penerima. Pembayaran instan via channel.';

  @override
  String sendableLine(String amount) {
    return 'Bisa dikirim: $amount';
  }

  @override
  String sendableLineDirect(String amount) {
    return 'Bisa dikirim via jalur langsung: $amount';
  }

  @override
  String receivableLine(String amount) {
    return 'Bisa diterima: $amount';
  }

  @override
  String receiveExceedsReceivable(String receivable) {
    return 'Nominal ini melebihi daya terimamu ($receivable). Invoice tetap bisa dibuat — jalur penerimaan baru akan dibuatkan untukmu (biaya 0,5%).';
  }

  @override
  String receiveExceedsReceivableSmall(String receivable) {
    return 'Nominal ini melebihi daya terimamu ($receivable). Jalur penerimaan baru hanya bisa dibuat untuk 1.000 nusan ke atas.';
  }

  @override
  String get receiveOfflineActiveLinked =>
      'Mode Offline aktif dan terhubung — invoice dibuat lewat jalur langsung, tanpa jalur instan (JIT).';

  @override
  String get receiveOfflineActiveSearching =>
      'Mode Offline aktif — sedang mencari perangkat di dekatmu. Matikan di layar Mode Offline bila tidak dipakai.';

  @override
  String get sendInsufficientBalance =>
      'Saldo tidak cukup untuk membayar invoice ini.';

  @override
  String get sendOwnInvoice =>
      'Ini invoice kamu sendiri. Kamu tidak bisa membayar invoice yang kamu buat — minta invoice dari orang lain.';

  @override
  String sendReserveNote(String reserve, String sendable) {
    return 'Jumlah ini belum bisa dikirim. Dari saldomu, $reserve selalu disisakan sebagai cadangan pengaman jalur — tetap milikmu, bukan potongan, dan kembali utuh bila jalur ditutup. Yang bisa dikirim saat ini: $sendable.';
  }

  @override
  String get sendZeroSendableHint =>
      'Terima kiriman terlebih dahulu supaya saldomu melewati cadangan — sesudah itu kamu bisa mengirim lagi.';

  @override
  String sendOfflinePeerLimit(String amount) {
    return 'Jumlah ini melebihi yang bisa dikirim ke perangkat yang tertaut. Batasnya sekarang $amount.';
  }

  @override
  String sendOfflinePeerLimitReserve(String balance, String reserve) {
    return 'Dari $balance di jalur ini, $reserve disisakan sebagai cadangan pengaman — tetap milikmu, kembali bila jalur ditutup.';
  }

  @override
  String get sendOfflineRouteFailed =>
      'Jalur ke perangkat yang tertaut tidak bisa membawa jumlah ini. Coba jumlah yang lebih kecil.';

  @override
  String get backToHome => 'Kembali ke Beranda';

  @override
  String get paste => 'Tempel';

  @override
  String get scanQr => 'Pindai QR';

  @override
  String get pay => 'Bayar';

  @override
  String get confirmPayTitle => 'Bayar invoice ini?';

  @override
  String get confirmPayBody =>
      'Pembayaran Lightning bersifat instan dan tidak bisa dibatalkan. Periksa lagi invoice di bawah sebelum lanjut.';

  @override
  String confirmPayAmountLine(String amount) {
    return 'Nominal: $amount';
  }

  @override
  String get paymentSuccess => 'Pembayaran Berhasil!';

  @override
  String get scanTitle => 'Pindai Invoice QR';

  @override
  String get cameraDenied =>
      'Izin kamera ditolak. Aktifkan izin kamera untuk ELNUX di Pengaturan HP, lalu coba lagi.';

  @override
  String get cameraUnavailable => 'Kamera tidak dapat dibuka di perangkat ini.';

  @override
  String get pointCamera => 'Arahkan kamera ke QR invoice';

  @override
  String get scanFromGallery => 'Pilih dari galeri';

  @override
  String get scanNoQrFound => 'Tidak ada kode QR pada gambar itu';

  @override
  String get errorConnection =>
      'Tidak dapat terhubung. Periksa koneksi internet Anda, lalu coba lagi.';

  @override
  String get errorBalance => 'Saldo tidak mencukupi.';

  @override
  String get errorInvoice => 'Invoice tidak valid atau sudah kedaluwarsa.';

  @override
  String get errorWalletData =>
      'Data dompet bermasalah. Hubungi operator untuk bantuan.';

  @override
  String get restoreWallet => 'Pemulihan Dompet';

  @override
  String get restoreSubtitle => 'Pulihkan dompet dari frasa backup';

  @override
  String get restoreIntro =>
      'Masukkan frasa backup dompet yang ingin dipulihkan. Frasa ELNUX berbahasa Inggris, sesuai urutan saat pertama dibuat.';

  @override
  String get restoreHint => 'Tempel frasa, pisahkan tiap kata dengan spasi';

  @override
  String restoreWordCount(int count) {
    return '$count kata';
  }

  @override
  String get restoreInvalidCount =>
      'Jumlah kata harus 12, 15, 18, 21, atau 24 (frasa ELNUX 12 kata).';

  @override
  String get restoreInvalidWords =>
      'Frasa tidak valid — periksa ejaan dan urutan kata.';

  @override
  String get restoreButton => 'Pulihkan Dompet';

  @override
  String get restoreConfirmTitle => 'Pulihkan dompet ini?';

  @override
  String get restoreConfirmBody =>
      'Dompet yang sedang aktif akan DIHAPUS PERMANEN beserta seluruh datanya. Memulihkan frasa apa pun — termasuk frasa dompet lain — menghapus dompet ini beserta channel-nya. Lanjutkan HANYA bila dompet aktif masih kosong, atau frasanya sudah dicadangkan. Frasa hanya memulihkan dompet — status channel Lightning tidak ikut pulih.';

  @override
  String get restoreConfirmAction => 'Hapus & Pulihkan';

  @override
  String get restoreWorking => 'Memulihkan dompet…';

  @override
  String get restoreSuccess => 'Dompet berhasil dipulihkan';

  @override
  String get restoreFailed => 'Gagal memulihkan dompet. Coba lagi.';

  @override
  String get shareLog => 'Bagikan Log';

  @override
  String get shareLogSubtitle => 'Kirim catatan teknis node saat ada kendala';

  @override
  String get shareLogUnavailable => 'Log belum tersedia.';

  @override
  String get shareLogFailed => 'Gagal membagikan log. Coba lagi.';

  @override
  String get shareLogChoiceTitle => 'Bagikan log yang mana?';

  @override
  String get shareLogChoiceBody =>
      'Log disensor menyembunyikan ID node, hash pembayaran, txid, alamat, dan alamat IP — aman dibagikan ke siapa saja. Log lengkap berisi semuanya — hanya kirim ke pengembang yang kamu percaya.';

  @override
  String get shareLogRedacted => 'Disensor (disarankan)';

  @override
  String get shareLogFull => 'Lengkap (untuk pengembang)';

  @override
  String get printer => 'Printer';

  @override
  String get printerSubtitle => 'Printer struk, uji cetak, header & footer';

  @override
  String get printerSettings => 'Pengaturan Printer';

  @override
  String get printerSelect => 'Pilih printer';

  @override
  String get printerNoneSelected => 'Belum ada printer dipilih';

  @override
  String get printerNoPaired =>
      'Tidak ada printer ter-pairing. Pairing printer dulu di Pengaturan Bluetooth Android.';

  @override
  String get printerTest => 'Uji Cetak';

  @override
  String get printerHeader => 'Teks header';

  @override
  String get printerHeaderHint =>
      'Dicetak di bagian atas setiap struk (mis. nama dan alamat toko)';

  @override
  String get printerFooter => 'Teks footer';

  @override
  String get printerFooterHint => 'Dicetak di bagian bawah setiap struk';

  @override
  String get print => 'Cetak';

  @override
  String get printSuccess => 'Struk tercetak';

  @override
  String get printFailed => 'Gagal mencetak. Periksa printer lalu coba lagi.';

  @override
  String get printNoPrinter =>
      'Belum ada printer dipilih. Pilih dulu di Profil, Printer.';

  @override
  String get printBluetoothOff =>
      'Bluetooth mati. Nyalakan dulu lalu coba lagi.';

  @override
  String get printPermissionDenied =>
      'Izin Bluetooth diperlukan untuk memakai printer.';

  @override
  String get receiptDefaultFooter => 'Terima kasih';

  @override
  String get printerSearchHint => 'Cari nama atau alamat';

  @override
  String get printerTurnOn => 'Nyalakan Bluetooth';

  @override
  String get printerScan => 'Pindai printer';

  @override
  String get printerScanning => 'Memindai…';

  @override
  String get printerDiscovered => 'Perangkat ditemukan';

  @override
  String get printerTapToPair => 'Ketuk untuk memasangkan dan memilih';

  @override
  String get printerBondFailed => 'Gagal memasangkan perangkat itu.';

  @override
  String get printerPairedSelected => 'Printer terpasang dan dipilih';

  @override
  String get historyExport => 'Ekspor CSV';

  @override
  String get historyExportFailed => 'Gagal membuat berkas CSV.';

  @override
  String get historyFilter => 'Filter tanggal';

  @override
  String get historyLast7Days => '7 hari terakhir';

  @override
  String get historyLast30Days => '30 hari terakhir';

  @override
  String get historyCustomRange => 'Periode tanggal…';

  @override
  String get historyNoTransactionsInPeriod =>
      'Tidak ada transaksi pada periode ini.';

  @override
  String get updateTitle => 'Pembaruan Tersedia';

  @override
  String updateVersionAvailable(String versi) {
    return 'Versi baru tersedia: $versi';
  }

  @override
  String get updateNotes => 'Catatan rilis';

  @override
  String get updateDownloadInstall => 'Unduh & Pasang';

  @override
  String get updateLater => 'Nanti';

  @override
  String updateDownloading(int percent) {
    return 'Mengunduh… $percent%';
  }

  @override
  String get updateFailed => 'Unduhan gagal. Periksa koneksi lalu coba lagi.';

  @override
  String get updateRetry => 'Coba Lagi';

  @override
  String get updateCheckTitle => 'Periksa Pembaruan';

  @override
  String get updateCheckSubtitle =>
      'Lihat apakah ada versi ELNUX yang lebih baru';

  @override
  String get updateUpToDate => 'ELNUX sudah versi terbaru.';

  @override
  String get updateCheckFailed => 'Tidak dapat memeriksa pembaruan saat ini.';

  @override
  String get updateChecking => 'Memeriksa pembaruan…';

  @override
  String get communityTitle => 'Komunitas';

  @override
  String get communityWebsiteLabel => 'Website';

  @override
  String get communityTelegramGroup => 'Grup Telegram';

  @override
  String get communityOpenFailed => 'Tidak dapat membuka tautan.';

  @override
  String get storeMode => 'Tokow';

  @override
  String get storeModeSubtitle =>
      'Kasir toko — penjualan rupiah & program poin nusan';

  @override
  String get storeLicenseTitle => 'Tokow — Sekali Bayar';

  @override
  String get storeLicensePrice => 'Rp300.000 sekali bayar, seumur hidup';

  @override
  String get storeLicensePackageTitle => 'Yang didapat';

  @override
  String get storeLicensePackage1 => 'Update lifetime';

  @override
  String get storeLicensePackage2 => 'Free request fitur bila memungkinkan';

  @override
  String get storeLicensePackage3 => 'Konsultasi gratis penerapan di toko';

  @override
  String get storeLicenseNodeTitle => 'ID Dompet (node id)';

  @override
  String get storeLicenseNodeCopy => 'Salin';

  @override
  String get storeLicenseNodeCopied => 'ID dompet disalin';

  @override
  String get storeLicenseNodeMissing =>
      'Dompet belum berjalan — buka ELNUX sampai dompet aktif, lalu kembali ke sini.';

  @override
  String get storeLicenseCodeLabel => 'Kode lisensi';

  @override
  String get storeLicenseCodeHint => 'Tempel kode dari TIM di sini';

  @override
  String get storeLicenseActivate => 'Aktifkan';

  @override
  String get storeLicenseValid => 'Lisensi aktif — Tokow terbuka.';

  @override
  String get storeLicenseOpenStore => 'Buka Tokow';

  @override
  String get storeLicenseFormatError =>
      'Format kode salah — periksa lagi tempelanmu.';

  @override
  String get storeLicenseMismatch =>
      'Kode tidak cocok dengan dompet ini — kode terikat pada ID dompet pembeli.';

  @override
  String get storeLicenseNoKey =>
      'Lisensi belum bisa diverifikasi di build ini — kunci operator belum terpasang.';

  @override
  String get storeLicenseHowTitle => 'Cara beli';

  @override
  String get storeLicenseHowBody =>
      '1. Salin ID dompet di atas dan kirim ke TIM lewat email taobotapp@gmail.com.\n2. Bayar Rp300.000 via transfer/QRIS.\n3. Tempel kode lisensi yang dikirim TIM di kolom atas, lalu ketuk Aktifkan.';

  @override
  String get storeLicensePlaySoon =>
      'Pembayaran lewat Play Store menyusul saat ELNUX rilis di Play Store.';

  @override
  String get storeLicenseFreeProducts =>
      'Versi gratis: maksimal 5 produk — buka kunci untuk tambah lagi.';

  @override
  String get storeLicenseFreeReports =>
      'Laporan ini hanya untuk Tokow berbayar.';

  @override
  String get storeLicenseFreeReceipt =>
      'Pengaturan nota hanya untuk Tokow berbayar — pakai bawaan.';

  @override
  String get storeLicenseFreeUsers =>
      'Versi gratis: maksimal 1 user — buka kunci untuk tambah operator.';

  @override
  String get storeLicenseUnlockNow => 'Buka Kunci Tokow';

  @override
  String get storeIdleHint =>
      'Susun pesanan, lalu selesaikan pembayaran dalam rupiah. Poin nusan diperoleh pelanggan sesudah penjualan lunas.';

  @override
  String get storeFreeAmountLabel => 'Nominal Bebas (Rp)';

  @override
  String get storeAddFreeItem => 'Tambah Item Bebas';

  @override
  String get storeFreeItem => 'Item Bebas';

  @override
  String get storeFreeTitleLabel => 'Nama Item (opsional)';

  @override
  String get storeSearchHint => 'Cari produk…';

  @override
  String get storeSearchNoResults =>
      'Tidak ada produk yang cocok dengan pencarian.';

  @override
  String get storeRemoveLineTitle => 'Hapus dari Pesanan?';

  @override
  String storeRemoveLineMessage(String name) {
    return 'Hapus $name dari pesanan?';
  }

  @override
  String get storeRemoveLineConfirm => 'Hapus';

  @override
  String get storeAddNote => 'Tambah Catatan';

  @override
  String get storeLineNoteTitle => 'Catatan Item';

  @override
  String get storeNoteWord => 'Cat.';

  @override
  String get storeClearNote => 'Hapus Catatan';

  @override
  String get storeSaveNote => 'Simpan';

  @override
  String get storeHoldOrder => 'Tahan';

  @override
  String get storeHeldSaved =>
      'Pesanan ditahan — bisa dilanjutkan kapan saja dari daftar Ditahan.';

  @override
  String get storeHeldTitle => 'Pesanan Ditahan';

  @override
  String storeHeldBadge(int count) {
    return 'Ditahan ($count)';
  }

  @override
  String get storeHeldEmpty => 'Belum ada pesanan yang ditahan.';

  @override
  String storeHeldEntryMeta(String time, int count, String total) {
    return '$time • $count item • $total';
  }

  @override
  String get storeHeldResumeBlocked =>
      'Pesanan berjalan belum kosong — tahan atau selesaikan dulu pesanan yang sedang disusun.';

  @override
  String get storeHeldResumed => 'Pesanan ditahan dilanjutkan.';

  @override
  String get storeExitHoldTitle => 'Pesanan Belum Selesai';

  @override
  String get storeExitHoldBody =>
      'Pesanan yang sedang disusun belum selesai. Bila keluar sekarang, pesanan ini ditahan otomatis dan bisa dilanjutkan kapan saja dari daftar Ditahan.';

  @override
  String get storeExitStay => 'Tetap di Sini';

  @override
  String get storeExitHoldLeave => 'Tahan & Keluar';

  @override
  String get storeExitHoldFailed =>
      'Pesanan gagal ditahan — tetap di layar ini supaya pesanan tidak hilang.';

  @override
  String get storeDraftRestored =>
      'Draf pesanan terakhir dipulihkan — lanjutkan dari tempat terakhir.';

  @override
  String get storeDeleteHeldTitle => 'Hapus Pesanan Ditahan?';

  @override
  String storeDeleteHeldMessage(String summary) {
    return 'Hapus pesanan ditahan $summary? Tindakan ini tidak bisa dibatalkan.';
  }

  @override
  String get storeKeypadModeQty => 'Qty';

  @override
  String get storeKeypadModeAmount => 'Nominal';

  @override
  String storeQtyBadge(int qty) {
    return 'Qty: $qty';
  }

  @override
  String get storeQtyModeHint =>
      'Mode Qty: ketuk angka sebagai pengali, lalu ketuk produk di katalog atau pindai kodenya — produk masuk sebanyak pengali itu.';

  @override
  String storeProductAddedQty(String name, int qty) {
    return 'Ditambahkan: $name ×$qty';
  }

  @override
  String get storeOrderTitle => 'Pesanan';

  @override
  String get storeOrderEmpty =>
      'Belum ada item — ketuk produk di katalog, pindai kode, atau tambah nominal bebas.';

  @override
  String get storeSubtotal => 'Subtotal';

  @override
  String get storeTotalDiscount => 'Total Diskon';

  @override
  String get storeGrandTotal => 'Total';

  @override
  String get storeOrderDiscount => 'Diskon Order';

  @override
  String get storeDiscount => 'Diskon';

  @override
  String get storeSetDiscount => 'Atur Diskon';

  @override
  String get storeApplyDiscount => 'Terapkan';

  @override
  String get storeRemoveDiscount => 'Hapus Diskon';

  @override
  String get storeDiscountPercent => 'Persen (%)';

  @override
  String get storeDiscountFixed => 'Nominal (Rp)';

  @override
  String get storeDiscountValue => 'Nilai Diskon';

  @override
  String get storeSessionTitle => 'Sesi Ini';

  @override
  String storeSessionSales(int count, String total) {
    return '$count transaksi • Rp$total';
  }

  @override
  String get storePrintReceipt => 'Cetak Struk';

  @override
  String get storeScanCode => 'Pindai Kode';

  @override
  String get storeCatalogTitle => 'Katalog Produk';

  @override
  String get storeManageCatalog => 'Kelola';

  @override
  String get storeCatalogEmpty =>
      'Katalog masih kosong — tambahkan produk pertama lewat tombol Kelola.';

  @override
  String get storeCategoryAll => 'Semua';

  @override
  String get storeCodeNotRegistered => 'Kode ini belum terdaftar di katalog.';

  @override
  String get storeRegisterNow => 'Daftarkan Sekarang';

  @override
  String get storeProductCode => 'Kode Produk';

  @override
  String get storeProductCodeHint =>
      'Terisi otomatis — boleh diganti dengan barcode produk.';

  @override
  String get storeProductCodeLocked =>
      'Kode tidak bisa diubah setelah produk dibuat.';

  @override
  String get storeProductCodeDuplicate =>
      'Kode produk ini sudah dipakai produk lain.';

  @override
  String get storeProductName => 'Nama Produk';

  @override
  String get storeProductPrice => 'Harga (Rp)';

  @override
  String get storeProductDiscount => 'Diskon Bawaan (opsional)';

  @override
  String get storeSaveProduct => 'Simpan Produk';

  @override
  String storeProductSaved(String name) {
    return 'Produk tersimpan: $name';
  }

  @override
  String storeProductAdded(String name) {
    return 'Ditambahkan: $name';
  }

  @override
  String get storeClearKeypad => 'Bersih';

  @override
  String get storeProductFormError =>
      'Periksa lagi: kode, nama, dan harga (di atas 0) wajib diisi.';

  @override
  String get storeProductCategory => 'Kategori (opsional)';

  @override
  String get storeShiftTitle => 'Shift Kasir';

  @override
  String get storeShiftNotOpen => 'Shift Belum Dibuka';

  @override
  String get storeShiftOpenHint =>
      'Buka shift dulu untuk menyusun pesanan dan menerima pembayaran rupiah di Tokow.';

  @override
  String get storeShiftOpen => 'Buka Shift';

  @override
  String get storeShiftClose => 'Tutup Shift';

  @override
  String storeShiftOpenedAt(String time) {
    return 'Dibuka $time';
  }

  @override
  String get storeShiftStillOpen => 'Masih Berjalan';

  @override
  String get storeCloseShiftBlocked =>
      'Tidak bisa menutup shift: masih ada penerbitan poin yang sedang berjalan. Selesaikan dulu penerbitan poinnya.';

  @override
  String get storeCloseShiftConfirmTitle => 'Tutup Shift Ini?';

  @override
  String get storeCloseShiftConfirmBody =>
      'Sesudah ditutup, penjualan berikutnya masuk ke shift baru.';

  @override
  String get storeCloseShiftHeldTitle => 'Masih Ada Pesanan Ditahan';

  @override
  String storeCloseShiftHeldBody(int count, String total) {
    return 'Ada $count pesanan ditahan (total $total) yang belum dibayar. Pesanan ditahan tetap tersimpan dan bisa dilanjutkan pada shift berikutnya.';
  }

  @override
  String get storeCloseShiftHeldConfirm => 'Tetap Tutup Shift';

  @override
  String get storeBack => 'Kembali';

  @override
  String get storeShiftClosedTitle => 'Shift Ditutup';

  @override
  String get storeShiftClosedBody =>
      'Laporan shift ini sudah bisa dilihat, dicetak, atau dibagikan sebagai PDF.';

  @override
  String get storeLater => 'Nanti';

  @override
  String get storeViewReport => 'Lihat Laporan';

  @override
  String get storeSalesReport => 'Laporan Penjualan';

  @override
  String get storeReportsTitle => 'Daftar Laporan';

  @override
  String get storeExportPdf => 'Ekspor PDF';

  @override
  String get storeReportPaymentsTitle => 'Laporan Pembayaran';

  @override
  String get storeReportPaymentsSubtitle =>
      'Penerimaan per tanggal, dirinci per shift.';

  @override
  String get storePaymentReportBreakdown => 'Rincian per Shift';

  @override
  String storeReportPointsUsed(int points, String amount) {
    return 'Poin terpakai: $points poin (−$amount)';
  }

  @override
  String storePaymentReportInvoices(int count) {
    return '$count nota';
  }

  @override
  String storePaymentReportTotalLine(int count, String amount) {
    return 'Total $count nota • Rp$amount';
  }

  @override
  String get storeReportProductSalesTitle => 'Laporan Penjualan Produk';

  @override
  String get storeReportProductSalesSubtitle =>
      'Semua penjualan per produk pada periode terpilih.';

  @override
  String get storeProductSalesGross => 'Bruto';

  @override
  String get storeReportBestsellersTitle => 'Produk Terlaris';

  @override
  String get storeReportBestsellersSubtitle =>
      'Urutan produk dari yang paling banyak terjual.';

  @override
  String get storeBestsellersEmpty => 'Belum ada penjualan pada periode ini.';

  @override
  String get storePeriod7Days => '7 Hari Terakhir';

  @override
  String get storePeriod30Days => '30 Hari Terakhir';

  @override
  String get storePeriodAll => 'Semua';

  @override
  String get storePeriodCustom => 'Pilih Tanggal';

  @override
  String storeBestsellersSoldQty(int qty) {
    return 'Terjual $qty';
  }

  @override
  String storeBestsellersTotalLine(int qty, String amount) {
    return 'Total terjual $qty • Rp$amount';
  }

  @override
  String get storeSalesHistory => 'Riwayat Penjualan';

  @override
  String get storeSalesHistoryEmpty => 'Belum ada penjualan yang tercatat.';

  @override
  String get storeSaleDetailTitle => 'Detail Penjualan';

  @override
  String get storeSalePaymentLabel => 'Pembayaran';

  @override
  String get storeSaleReceiptUnavailable =>
      'Struk tidak tersedia untuk record ini.';

  @override
  String get storeReprintReceipt => 'Cetak Ulang';

  @override
  String get storePreviewShareReceipt => 'Pratinjau & Bagikan';

  @override
  String get storeOperatorLoginTitle => 'Login Operator';

  @override
  String get storeOperatorSetupTitle => 'Buat Akun Owner';

  @override
  String get storeOperatorSetupBody =>
      'Tokow sekarang memakai login operator. Buat akun owner pertama: akun ini mengelola operator lain dan menyetujui aksi sensitif.';

  @override
  String get storeOperatorNameLabel => 'Nama Operator';

  @override
  String get storeOperatorPinLabel => 'PIN (6 digit)';

  @override
  String get storeOperatorPinConfirmLabel => 'Ulangi PIN';

  @override
  String get storeOperatorPinMismatch => 'PIN tidak sama.';

  @override
  String get storeOperatorPinInvalid => 'PIN harus 6 digit angka.';

  @override
  String get storeOperatorNameRequired => 'Nama operator wajib diisi.';

  @override
  String get storeOperatorLoginButton => 'Masuk';

  @override
  String get storeOperatorWrongPin => 'PIN salah.';

  @override
  String get storeOperatorSwitch => 'Ganti Operator';

  @override
  String get storeOperatorRoleOwner => 'Owner';

  @override
  String get storeOperatorRoleCashier => 'Kasir';

  @override
  String get storeAdminPinTitle => 'PIN Admin';

  @override
  String get storeAdminPinBody =>
      'Aksi ini butuh persetujuan owner. Minta owner memasukkan PIN-nya.';

  @override
  String get storeAdminApproved => 'Persetujuan admin diterima.';

  @override
  String get storeVoidSaleButton => 'VOID Penjualan';

  @override
  String get storeVoidSaleTitle => 'VOID Penjualan Lunas?';

  @override
  String get storeVoidSaleBody =>
      'Penjualan ditandai VOID: hilang dari total laporan dan jurnal poin dibalikkan. Record asal tetap tersimpan bertanda VOID. Tindakan ini tidak bisa dibatalkan.';

  @override
  String get storeVoidReasonLabel => 'Alasan VOID (wajib)';

  @override
  String get storeVoidDone => 'Penjualan ditandai VOID.';

  @override
  String get storeOperatorsTitle => 'Kelola Operator';

  @override
  String get storeOperatorLastOwner =>
      'Tidak bisa menonaktifkan owner aktif terakhir.';

  @override
  String get storeOperatorAdd => 'Tambah Operator';

  @override
  String get storeOperatorRoleLabel => 'Peran';

  @override
  String get storeOperatorDeactivate => 'Nonaktifkan';

  @override
  String get storeOperatorActivate => 'Aktifkan';

  @override
  String get storeOperatorResetPin => 'Ganti PIN';

  @override
  String get storeOperatorInactiveBadge => 'Nonaktif';

  @override
  String get storeAuditTitle => 'Log Aktivitas';

  @override
  String get storeAuditEmpty => 'Belum ada aktivitas tercatat.';

  @override
  String get storeSettingsAdminSection => 'Operator & Keamanan';

  @override
  String get storeSettingsDiscountThresholdLabel => 'Ambang diskon kasir (%)';

  @override
  String get storeSettingsDiscountThresholdHint =>
      'Diskon manual di atas ambang ini wajib disetujui PIN admin.';

  @override
  String get storeCustomerTitle => 'Pelanggan';

  @override
  String get storeCustomerChoose => 'Pilih Pelanggan';

  @override
  String get storeCustomerAdd => 'Tambah Pelanggan';

  @override
  String get storeCustomerNameLabel => 'Nama Pelanggan (opsional)';

  @override
  String get storeCustomerOfferLabel => 'Kode Bayar Statis (Bolt12)';

  @override
  String get storeCustomerScan => 'Pindai';

  @override
  String get storeCustomerInvalidOffer =>
      'Kode bayar tidak sah — harus offer Bolt12 (lno1…).';

  @override
  String get storeCustomerEmpty => 'Belum ada pelanggan tersimpan.';

  @override
  String get storeCustomerEdit => 'Ubah';

  @override
  String get storeCustomerDelete => 'Hapus';

  @override
  String get storeCustomerManage => 'Kelola Pelanggan';

  @override
  String get storeAuditLogin => 'Login';

  @override
  String get storeAuditLogout => 'Keluar';

  @override
  String get storeAuditOperatorCreated => 'Operator dibuat';

  @override
  String get storeAuditOperatorUpdated => 'Operator diubah';

  @override
  String get storeAuditPinChanged => 'PIN diganti';

  @override
  String get storeAuditShiftOpen => 'Buka shift';

  @override
  String get storeAuditShiftClose => 'Tutup shift';

  @override
  String get storeAuditAdminOverride => 'Override admin';

  @override
  String get storeAuditSaleVoid => 'VOID penjualan';

  @override
  String get storeReportCurrentShift => 'Shift Berjalan';

  @override
  String get storeReportByDate => 'Per Tanggal';

  @override
  String get storeReportPastShifts => 'Shift Lampau';

  @override
  String get storeReportPrint => 'Cetak Laporan';

  @override
  String get storeReportSharePdf => 'Bagikan PDF';

  @override
  String get storeReportEmpty =>
      'Belum ada penjualan tercatat pada periode ini.';

  @override
  String get storeReportSummaryTitle => 'LAPORAN SHIFT';

  @override
  String get storeReportDetailsTitle => 'RINCIAN PENJUALAN';

  @override
  String get storeReportItemQty => 'Qty Item';

  @override
  String get storeReportTotalOrder => 'Total ORDER';

  @override
  String get storeReportTotalOrderInfo => 'Info Total ORDER';

  @override
  String get storeReportInvoices => '#Transaksi';

  @override
  String get storeReportInvUnit => 'trx';

  @override
  String get storeReportVoidInfo => 'Info VOID';

  @override
  String get storeReportVoidItemQty => 'Qty Item VOID';

  @override
  String get storeReportVoidSubTotal => 'Sub Total VOID';

  @override
  String get storeReportVoidDiscount => 'Diskon VOID';

  @override
  String get storeReportVoidTotalOrder => 'Total ORDER VOID';

  @override
  String get storeReportOther => 'LAINNYA';

  @override
  String get storeReportQty => 'Qty';

  @override
  String storeReportMenus(int count) {
    return '$count menu(s)';
  }

  @override
  String get storeReportGeneratedOn => 'Laporan dibuat';

  @override
  String storeReportShiftsNote(int count) {
    return 'Meliputi $count shift';
  }

  @override
  String get storeCatalogManagerTitle => 'Kelola Katalog';

  @override
  String get storeAddProduct => 'Tambah Produk';

  @override
  String get storeEditProduct => 'Ubah Produk';

  @override
  String get storeNoDiscount => 'Tanpa Diskon';

  @override
  String get storeCheckout => 'Selesai';

  @override
  String get storePayTitle => 'Penyelesaian Pembayaran';

  @override
  String get storePayTotalLabel => 'Total Belanja';

  @override
  String get storeCash => 'Tunai';

  @override
  String get storeQris => 'QRIS';

  @override
  String get storeQrisNote =>
      'Pelanggan membayar lewat QRIS seperti biasa di toko ini. Aplikasi hanya mencatat metode pembayarannya — tekan tombol di bawah sesudah pembayaran QRIS diterima.';

  @override
  String get storeCashReceived => 'Uang Diterima';

  @override
  String get storeCashExact => 'Uang Pas';

  @override
  String get storeChange => 'Kembalian';

  @override
  String storeCashShort(String amount) {
    return 'Kurang Rp$amount';
  }

  @override
  String get storeSettle => 'Lunas — Selesaikan';

  @override
  String get storeSettleQris => 'QRIS Diterima — Selesaikan';

  @override
  String get storeSettlePromo => 'Selesaikan Tanpa Pembayaran';

  @override
  String get storePromoNote =>
      'Total belanja Rp0 (promosi) — tidak ada pembayaran yang diterima; penjualan tetap dicatat.';

  @override
  String get storeCancelOrder => 'Batalkan Pesanan';

  @override
  String get storeVoidConfirmTitle => 'Batalkan Pesanan Ini?';

  @override
  String get storeVoidConfirmBody =>
      'Pesanan dibatalkan dan dicatat sebagai VOID di laporan. Tindakan ini tidak bisa dibatalkan.';

  @override
  String get storeVoidRecorded => 'Pesanan dibatalkan — tercatat sebagai VOID.';

  @override
  String get storeRedeemTitle => 'Tukar Poin Nusan';

  @override
  String get storeRedeemHint =>
      'Penukaran dibaca dari catatan penerbitan poin toko ini — pelanggan tidak membayar apa pun. Minta pelanggan menunjukkan offer Bolt12 dari aplikasi ELNUX miliknya, pindai, lalu terapkan potongan sampai sebesar poin yang tercatat untuknya.';

  @override
  String get storeRedeemScanOffer => 'Pindai Offer Pelanggan';

  @override
  String storeRedeemBalance(int balance) {
    return 'Poin tercatat untuk pelanggan ini: $balance poin.';
  }

  @override
  String get storeRedeemNoBalance =>
      'Belum ada poin tercatat untuk offer ini di toko ini — penukaran belum bisa dilakukan.';

  @override
  String get storeRedeemNeedOffer =>
      'Penukaran memakai offer Bolt12 pelanggan. Kode ini bukan offer — minta pelanggan membuka offer-nya di ELNUX lalu pindai ulang.';

  @override
  String get storeRedeemPointsLabel => 'Jumlah Poin';

  @override
  String get storeRedeemApply => 'Terapkan Potongan';

  @override
  String storeRedeemApplied(int points, String amount) {
    return 'Penukaran tercatat: $points poin = potongan Rp$amount.';
  }

  @override
  String get storeRedeemUndo => 'Urungkan Penukaran';

  @override
  String get storeRedeemScanAgain => 'Pindai Ulang';

  @override
  String storeRedeemMaxNote(int max) {
    return 'Maksimal $max poin untuk belanja ini.';
  }

  @override
  String storeRedeemClamped(int max) {
    return 'Jumlah poin melebihi batas — dipakai $max poin.';
  }

  @override
  String get storeRedeemInvalidPoints =>
      'Jumlah poin tidak sah atau melebihi potongan yang mungkin untuk belanja ini.';

  @override
  String get storeSaleCompleted => 'Penjualan Selesai';

  @override
  String storePointsEarnedLine(int points) {
    return 'Poin nusan diperoleh: $points poin';
  }

  @override
  String get storePointsIssueButton => 'Pindai & Terbitkan';

  @override
  String get storePointsSkip => 'Lewati';

  @override
  String get storePointsIssuedOk =>
      'Poin nusan sudah diterbitkan ke pelanggan.';

  @override
  String get storeIssueInvalidCode =>
      'Kode tidak terbaca sebagai invoice atau kode bayar ELNUX — pindai ulang kode pelanggan.';

  @override
  String get storeIssueAmountMismatch =>
      'Nominal kode tidak sama dengan poin yang harus diterbitkan — minta pelanggan membuat kode sejumlah poin yang diperoleh.';

  @override
  String get storeIssueFailed =>
      'Penerbitan poin gagal — poin tetap tertunda dan bisa diterbitkan dari daftar Poin Tertunda.';

  @override
  String get storeIssueStillPending =>
      'Pembayaran poin masih berjalan — statusnya tetap tertunda; cek lagi dari daftar Poin Tertunda.';

  @override
  String get storeIssueInvoiceNote =>
      'Poin terbit ke invoice sekali pakai — poin seperti ini tidak tercatat di jurnal toko. Agar bisa ditukar pada kunjungan berikutnya, terbitkan ke offer Bolt12 pelanggan.';

  @override
  String get storeDoneButton => 'Selesai';

  @override
  String storePendingBadge(int count) {
    return 'Poin Tertunda ($count)';
  }

  @override
  String get storePendingTitle => 'Poin Tertunda';

  @override
  String get storePendingEmpty => 'Tidak ada poin yang tertunda.';

  @override
  String storePendingEntryMeta(String time, String total) {
    return '$time • $total';
  }

  @override
  String get storePendingIssue => 'Terbitkan';

  @override
  String get storePendingWaive => 'Batal Terbit';

  @override
  String get storePendingWaiveTitle => 'Batalkan Penerbitan Poin?';

  @override
  String storePendingWaiveBody(String total, String time) {
    return 'Poin dari penjualan $time (total $total) TIDAK jadi diterbitkan ke pelanggan. Catatan penjualannya tetap tersimpan.';
  }

  @override
  String get storePendingWaived => 'Penerbitan poin dibatalkan.';

  @override
  String get storeReceiptTotalPay => 'TOTAL BAYAR';

  @override
  String storeReceiptPointsDiscount(int points, String amount) {
    return 'Penukaran poin ($points poin) -Rp$amount';
  }

  @override
  String storeReceiptPointsEarned(int points) {
    return 'Poin nusan diperoleh: +$points poin';
  }

  @override
  String storeReceiptPointsPending(int points) {
    return 'Poin nusan diperoleh: +$points poin (belum diterbitkan)';
  }

  @override
  String storeReceiptPointsRule(String rate) {
    return '1 nusan = pot. Rp$rate';
  }

  @override
  String get storeReceiptPromo => 'Tanpa pembayaran (promosi)';

  @override
  String get storeReceiptCustomer => 'Pelanggan';

  @override
  String get storeReceiptDate => 'Tanggal';

  @override
  String get storeReceiptBillNo => 'Bill';

  @override
  String get storeReceiptTokenNo => 'Tag/Outlet';

  @override
  String get storeReceiptItemHeader => 'Item';

  @override
  String get storeReceiptAmountHeader => 'Jumlah';

  @override
  String get storeReceiptOrderDiscount => 'Diskon Order';

  @override
  String get storeReceiptLineDiscount => 'Diskon Item';

  @override
  String get storeReceiptGrandTotal => 'Bayar';

  @override
  String get storeReceiptReprintBanner => '*** REPRINT ***';

  @override
  String get storeReceiptReprintLabel => 'Reprint';

  @override
  String get storeReceiptCashier => 'Kasir';

  @override
  String get storePayAmountLabel => 'Jumlah';

  @override
  String get storeAddPayMethod => 'Tambah Metode Bayar';

  @override
  String get storeNonCashOverNote =>
      'Metode non-tunai tidak boleh melebihi sisa tagihan.';

  @override
  String get storeMethodSplit => 'Gabungan';

  @override
  String get storeFilterToday => 'Hari Ini';

  @override
  String get storeFilterYesterday => 'Kemarin';

  @override
  String get storeFilterCurrentShift => 'Sesi Ini';

  @override
  String get storeReportIncome => 'Income';

  @override
  String get storeReportOpeningFloat => 'Modal';

  @override
  String get storeReportCashPosition => 'Posisi Tunai';

  @override
  String get storeReportHeldInfo => 'Order Ditahan';

  @override
  String get storeReportHeldTotal => 'Total Order Ditahan';

  @override
  String get storeOpeningFloatTitle => 'Modal Awal Shift';

  @override
  String get storeOpeningFloatHint =>
      'Uang tunai di laci saat shift dibuka (untuk kembalian). Boleh Rp0 — hanya pembayaran tunai yang menambah posisi laci; metode non-tunai tidak memengaruhinya.';

  @override
  String get storeOpeningFloatLabel => 'Modal di Laci';

  @override
  String get storePayMethodsTitle => 'Metode Bayar Non-Tunai';

  @override
  String get storePayMethodsHint =>
      'Metode yang ditawarkan pada dropdown halaman pembayaran (Tunai selalu tersedia). Ketuk × untuk menghapus.';

  @override
  String get storePayMethodNameLabel => 'Nama Metode Baru';

  @override
  String get storePayMethodAdd => 'Tambah';

  @override
  String get storeTelegramTitle => 'Kirim Laporan via Telegram';

  @override
  String get storeTelegramHint =>
      'Laporan shift terkirim otomatis ke Telegram saat shift ditutup — langsung dari aplikasi, tanpa server perantara. Buat bot lewat @BotFather, isi token botnya dan ID chat tujuan di bawah.';

  @override
  String get storeTelegramTokenLabel => 'Token Bot Telegram';

  @override
  String get storeTelegramTokenHint => '123456789:AA…';

  @override
  String get storeTelegramChatLabel => 'ID Chat Tujuan';

  @override
  String get storeTelegramChatHint => 'cth. -1001234567890';

  @override
  String get storeTelegramChatHelper =>
      'ID numerik chat atau grup tujuan laporan.';

  @override
  String get storeTelegramSent => 'Laporan shift terkirim ke Telegram.';

  @override
  String get storeTelegramFailed =>
      'Laporan Telegram gagal terkirim — periksa koneksi & pengaturannya.';

  @override
  String get staticCodeLabelTitle => 'Label Kode Bayar';

  @override
  String get staticCodeLabelEdit => 'Ubah Label';

  @override
  String get staticCodeLabelHint =>
      'Label ini tertulis di dalam kode bayar dan dilihat pembayar. Mengganti label membuat kode bayar BARU — bagikan ulang kode yang baru. Kosongkan untuk kembali ke label bawaan.';

  @override
  String storeReceiptPointsDiscountLabel(String points) {
    return 'Pot. ($points nusan)';
  }

  @override
  String get storeReceiptFooterDefault =>
      'Terima Kasih\nSilakan berkunjung kembali';

  @override
  String get storeShareReceipt => 'Bagikan';

  @override
  String get storeReceiptPreviewTitle => 'Struk';

  @override
  String get storeShareReceiptFailed => 'Tidak dapat membuat gambar struk.';

  @override
  String get storeSettingsAddress => 'Alamat Toko (baris kop struk)';

  @override
  String get storeSettingsCity => 'Kota Toko (baris kop struk)';

  @override
  String get storeSettingsShowToken => 'Tampilkan Nomor Tag di Struk';

  @override
  String get storeSettingsShowTokenHint =>
      'Nomor tag harian pada struk — bisa dipakai sebagai nomor meja; mulai dari 1 setiap hari.';

  @override
  String get storeSettingsTaxTitle => 'Pajak Penjualan';

  @override
  String get storeSettingsTaxEnabled => 'Pajak Aktif (bawaan tiap nota)';

  @override
  String get storeSettingsTaxHint =>
      'Bila aktif, tiap nota dikenai pajak sebesar tarif di bawah — dihitung dari sisa sesudah semua diskon. Kasir tetap bisa mematikannya untuk satu nota di halaman pembayaran.';

  @override
  String get storeSettingsTaxRate => 'Tarif Pajak';

  @override
  String storeTaxSwitchLabel(int rate) {
    return 'Pajak ($rate%)';
  }

  @override
  String storeReceiptTaxLabel(int rate) {
    return 'Pajak ($rate%)';
  }

  @override
  String get storeSettingsFooterText => 'Teks Penutup Struk';

  @override
  String get storeSettingsFooterTextHint => 'cth. Sampai jumpa lagi!';

  @override
  String get storeSettingsFooterTextHelper =>
      'Kosongkan untuk teks bawaan bahasa aplikasi.';

  @override
  String get storeSettingsTitle => 'Pengaturan';

  @override
  String get storeSettingsStoreName => 'Nama Toko';

  @override
  String get storeSettingsPointsEnabled => 'Program Poin Nusan Aktif';

  @override
  String get storeSettingsPointsHint =>
      'Poin adalah bonus promosi dari belanja rupiah — bukan alat pembayaran. Poin hanya ditukar sebagai potongan belanja di toko ini.';

  @override
  String get storeSettingsEarnStep => 'Kelipatan Rupiah Perolehan';

  @override
  String get storeSettingsEarnPoints => 'Poin per Kelipatan';

  @override
  String get storeSettingsRedeemRate => 'Nilai Potongan per Poin (Rp)';

  @override
  String get storeSettingsMaxRedeem =>
      'Batas Maks. Potongan Poin (% dari total)';

  @override
  String get storeSettingsMaxRedeemHint =>
      'Boleh kosong = tanpa batas selain sisa total belanja.';

  @override
  String storeSettingsEarnPreview(String step, int points) {
    return 'Contoh: belanja Rp$step memperoleh $points poin.';
  }

  @override
  String get storeSettingsSave => 'Simpan Pengaturan';

  @override
  String get storeSettingsSaved => 'Pengaturan toko tersimpan.';

  @override
  String get storeSettingsInvalid =>
      'Periksa lagi: kelipatan dan nilai potongan harus di atas 0; batas maks 1–100 bila diisi.';

  @override
  String get storeRulesTitle => 'Aturan Program Poin';

  @override
  String get storeRulesButton => 'Aturan Poin';

  @override
  String get storeRulesHeading => 'Poin Nusan — Bonus Promosi Toko';

  @override
  String get storeRulesP1 =>
      'Poin nusan adalah bonus promosi dari toko, bukan uang dan bukan alat pembayaran. Pembayaran belanja di toko ini selalu dalam rupiah (tunai atau QRIS).';

  @override
  String get storeRulesP2 =>
      'Poin hanya diperoleh dari belanja rupiah yang sudah lunas, sesuai ketentuan perolehan yang berlaku di toko ini.';

  @override
  String get storeRulesP3 =>
      'Poin hanya dapat ditukar sebagai potongan harga belanja di toko ini, sesuai nilai potongan per poin yang ditetapkan toko.';

  @override
  String get storeRulesP4 =>
      'Poin tidak dapat diuangkan, dijual, dibeli, atau ditukar menjadi uang tunai dalam bentuk apa pun.';

  @override
  String get storeRulesP5 =>
      'Nilai potongan per poin dan ketentuan program dapat berubah dengan pemberitahuan sebelumnya di toko ini.';

  @override
  String get storeRulesP6 =>
      'Untuk menerima dan menukar poin, pelanggan memakai aplikasi ELNUX miliknya sendiri.';

  @override
  String get storeRulesP7 =>
      'Saat pertama kali menerima poin, dompet pelanggan mungkin dikenai biaya pembuatan jalur penerimaan sebesar 0,5% dari jumlah yang diterima (ketentuan jaringan, sekali saja saat jalur dibuat).';

  @override
  String get storeRulesFooter =>
      'Ketentuan ini mengikuti pedoman program poin toko. Simpan struk belanja sebagai bukti perolehan dan penukaran poin.';

  @override
  String get storeMigrationTitle => 'Tokow Diperbarui';

  @override
  String get storeMigrationShiftClosed =>
      'Shift lama (harga nusan) yang masih terbuka sudah ditutup dan ditandai sebagai data lama. Penjualan mulai sekarang dicatat dalam rupiah.';

  @override
  String storeMigrationHeldDropped(int count) {
    return '$count pesanan ditahan versi lama (harga nusan) gugur dan tidak diteruskan.';
  }

  @override
  String get storeMigrationCatalog =>
      'Katalog lama berharga nusan tidak dipakai lagi. Isi ulang katalog dengan harga rupiah lewat tombol Kelola.';

  @override
  String get storeMigrationOk => 'Mengerti';

  @override
  String get storeReportCash => 'TUNAI';

  @override
  String get storeReportQris => 'QRIS';

  @override
  String get storeReportPointsDiscount => 'Diskon Poin';

  @override
  String get storeReportPointsIssued => 'Poin Diterbitkan';

  @override
  String get storeReportPointsPending => 'Poin Tertunda';

  @override
  String get storeReportPointsRedeemed => 'Poin Ditukar';

  @override
  String get offlineSpike => 'Uji Offline Lightning';

  @override
  String get offlineSpikeSubtitle =>
      'Sambung dua HP lewat Bluetooth (eksperimental)';

  @override
  String get offlineModeTitle => 'Mode Offline';

  @override
  String get offlineModeOff =>
      'Bayar tanpa internet dengan perangkat di dekatmu';

  @override
  String get offlineModeSearching => 'Mencari perangkat di dekat…';

  @override
  String get offlineModeConnect => 'Sambungkan';

  @override
  String get offlineModeConnected => 'Terhubung';

  @override
  String offlineModeConnectedTo(String name) {
    return 'Terhubung ke $name';
  }

  @override
  String get offlineModeMyCode => 'Kode perangkat saya';

  @override
  String get offlineModeNoPath => 'Jalur pembayaran belum ada';

  @override
  String get offlineModeReady => 'Jalur siap — bisa bayar tanpa internet';

  @override
  String offlineModeCanSendUpTo(String amount) {
    return 'Bisa kirim sampai $amount';
  }

  @override
  String get offlineModeEndSession => 'Akhiri Sesi';

  @override
  String get offlineModeStartFailed => 'Mode Offline gagal dimulai. Coba lagi.';

  @override
  String get offlineModeConnectFailed =>
      'Tidak bisa tersambung ke perangkat ini. Dekatkan kedua HP, lalu coba lagi.';

  @override
  String get offlineModeStartFailedPermission =>
      'Izinkan Bluetooth dan Lokasi untuk ELNUX';

  @override
  String get offlineModeStartFailedLocation =>
      'Nyalakan Lokasi untuk memakai Mode Offline';

  @override
  String get offlineModeStartFailedBluetooth =>
      'Nyalakan Bluetooth untuk memakai Mode Offline';

  @override
  String get offlineModeStartFailedUnknown =>
      'Mode Offline gagal dimulai. Pastikan Bluetooth dan Lokasi menyala, lalu coba lagi.';

  @override
  String get offlineModeMakePath => 'Buat Jalur Pembayaran';

  @override
  String get offlineModePreparing => 'Jalur sedang disiapkan…';

  @override
  String offlineModePreparingConfirmations(int done, int required) {
    return 'Konfirmasi $done/$required';
  }

  @override
  String offlineModePreparingOfRequired(int required) {
    return 'dari $required konfirmasi dibutuhkan';
  }

  @override
  String offlineModePreparingValue(String amount) {
    return 'Nilai jalur: $amount';
  }

  @override
  String offlineModePreparingFee(String amount) {
    return 'Biaya jaringan: $amount';
  }

  @override
  String get offlineModeWaitingFirst => 'Menunggu konfirmasi pertama…';

  @override
  String get offlineModeWaitingConfirmations => 'Menunggu konfirmasi…';

  @override
  String get offlineModeWaitingFirstNote =>
      'Blok baru muncul sesuai jadwal penambangan jaringan — mohon tunggu/mulailah menambang di jaringan Nusacoin secara mandiri.';

  @override
  String offlineModeReadyUnlinked(String name) {
    return 'Jalur siap — sambungkan lagi ke $name untuk membayar';
  }

  @override
  String get offlineModePathNeedsInternet =>
      'Jalur baru butuh internet sekali saat disiapkan — pembayaran lewat jalur yang sudah siap tetap bisa';

  @override
  String get offlineModeAmountTitle => 'Buat Jalur Pembayaran';

  @override
  String get offlineModeAmountDefaultNote => 'Nominal bawaan';

  @override
  String get offlineModeAmountOther => 'Nominal lain';

  @override
  String offlineModeAmountHint(String example) {
    return 'cth. $example';
  }

  @override
  String offlineModeAmountHelper(String amount) {
    return 'Minimal $amount, bernilai nusan bulat.';
  }

  @override
  String offlineModeOnchainBalance(String amount) {
    return 'Saldo on-chain-mu: $amount';
  }

  @override
  String offlineModeAmountTooSmall(String amount) {
    return 'Minimal $amount untuk satu jalur.';
  }

  @override
  String offlineModeAmountInvalid(String unit) {
    return 'Tulis jumlah $unit yang sah.';
  }

  @override
  String get offlineModeAmountContinue => 'Lanjut';

  @override
  String offlineModeConfirmTitle(String name) {
    return 'Buat jalur ke $name?';
  }

  @override
  String get offlineModeConfirmAmount => 'Jumlah jalur';

  @override
  String get offlineModeConfirmFeeEstimate => 'Biaya jaringan (perkiraan)';

  @override
  String get offlineModeConfirmFeeUnknown => 'dihitung saat pengiriman';

  @override
  String get offlineModeConfirmFeeWord => 'biaya jaringan';

  @override
  String get offlineModeConfirmTotal => 'Total dari dompet on-chain';

  @override
  String offlineModeConfirmDirection(String amount) {
    return '$amount dari dompet on-chain-mu pindah ke jalur ini — kamulah yang bisa mengirim lewat jalur ini.';
  }

  @override
  String get offlineModeConfirmWait =>
      'Jalur siap dipakai setelah 6 konfirmasi jaringan. Kamu akan diberi tahu saat sudah siap.';

  @override
  String get offlineModeConfirmCreate => 'Buat Jalur';

  @override
  String get offlineModeNoBalanceTitle => 'Saldo on-chain belum cukup';

  @override
  String offlineModeNoBalanceBody(String amount, String balance) {
    return 'Membuat jalur $amount butuh saldo on-chain sebesar itu, ditambah sedikit biaya jaringan. Saldo on-chain-mu sekarang $balance. Isi dulu dompet on-chain-mu, lalu kembali ke sini untuk membuat jalur.';
  }

  @override
  String get offlineModeNoBalanceDeposit => 'Isi Dompet On-chain';

  @override
  String get offlineModeNoBalanceLater => 'Nanti saja';

  @override
  String get offlineModeOpenFailedPeer =>
      'Perangkat terputus saat membuat jalur. Dekatkan kedua HP, sambungkan lagi, lalu coba lagi.';

  @override
  String get offlineModeOpenFailedGeneric => 'Membuat jalur gagal. Coba lagi.';

  @override
  String get offlineModeOpenFailedNotReady =>
      'Dompet belum siap. Coba lagi sebentar.';

  @override
  String offlineModePathReadyTitle(String name) {
    return 'Jalur ke $name sudah siap';
  }

  @override
  String get offlineModePathReadyBody =>
      'Kamu bisa membayar tanpa internet sekarang.';

  @override
  String get offlineModeNotifyPermissionNote =>
      'Nyalakan izin notifikasi supaya kamu diberi tahu saat jalur siap.';

  @override
  String get offlineIntro =>
      'Uji tahap 2: dua node ELNUX tersambung sebagai peer lewat jembatan Bluetooth, membuka channel langsung, lalu membayar Lightning saat kedua HP offline. Buka channel-nya saat kedua HP berdampingan dan pendana (HP yang membuka) sedang online; pembayaran offline memakai channel yang sudah siap. Nyalakan Bluetooth dan layanan Lokasi di kedua HP sebelum mulai.';

  @override
  String get offlineOwnNodeId => 'ID Node HP Ini';

  @override
  String get offlineNodeNotRunning => 'Node belum berjalan';

  @override
  String get offlineCopy => 'Salin';

  @override
  String get offlineCopied => 'ID node tersalin';

  @override
  String get offlineChooseRole => 'Peran HP Ini';

  @override
  String get offlineRoleHost => 'Host (menunggu tamu)';

  @override
  String get offlineRoleGuest => 'Tamu (mencari host)';

  @override
  String get offlineRoleCombined => 'Mode Gabung (uji, tanpa peran)';

  @override
  String get offlineStop => 'Berhenti';

  @override
  String get offlineDiscoveredHosts => 'Host Ditemukan';

  @override
  String get offlineDiscoveredDevices => 'Perangkat Ditemukan';

  @override
  String get offlineHelloPeer => 'ID node peer (dari HELLO)';

  @override
  String get offlineConnect => 'Sambung';

  @override
  String get offlineHostNodeIdLabel => 'ID Node Host';

  @override
  String get offlineHostNodeIdHint => 'Tempel ID node dari HP host';

  @override
  String get offlineConnectNode => 'Sambungkan Node Lightning';

  @override
  String get offlineScan => 'Pindai QR';

  @override
  String get offlinePeersTitle => 'Peer Lightning';

  @override
  String get offlinePeerConnected => 'Terhubung';

  @override
  String get offlinePeerDisconnected => 'Putus';

  @override
  String get offlineNoPeers => 'Belum ada peer.';

  @override
  String get offlineChannelTitle => 'Channel Langsung';

  @override
  String get offlineTargetPeer => 'Peer tujuan';

  @override
  String get offlineNoTargetPeer => 'belum dikenal';

  @override
  String get offlineOnchainAddress =>
      'Alamat on-chain node (untuk dana channel)';

  @override
  String get offlineOnchainBalance => 'Saldo on-chain siap pakai';

  @override
  String get offlineChannelAmount => 'Jumlah channel (nusan)';

  @override
  String get offlineOpenChannel => 'Buka Channel';

  @override
  String get offlineOpenChannelToLsp => 'Buka Channel ke LSP';

  @override
  String get offlineOpenBlockedOfflineSession =>
      'Sesi ini dimulai tanpa internet, jadi node tidak punya akses ke rantai dan siaran pendanaan channel baru tidak akan sampai ke jaringan. Mulai ulang aplikasi dengan internet untuk membuka channel.';

  @override
  String get offlineChannelPending => 'Menunggu konfirmasi';

  @override
  String get offlineConfirmations => 'Konfirmasi';

  @override
  String get offlineChannelReady => 'Siap';

  @override
  String get offlineChannelReadyPeerDown => 'Siap (peer tidak tersambung)';

  @override
  String get offlineNoDirectChannels => 'Belum ada channel langsung.';

  @override
  String get offlineChannelValue => 'Nilai';

  @override
  String get offlineOutbound => 'Keluar';

  @override
  String get offlineInbound => 'Masuk';

  @override
  String get offlinePayTestTitle => 'Pembayaran Uji';

  @override
  String get offlineInvoiceAmount => 'Jumlah invoice (nusan)';

  @override
  String get offlineCreateInvoice => 'Buat Invoice';

  @override
  String get offlineInvoiceToPay => 'Invoice yang akan dibayar';

  @override
  String get offlinePayNow => 'Bayar';

  @override
  String get offlineLogTitle => 'Catatan Uji';

  @override
  String get offlineStatusIdle => 'Belum mulai';

  @override
  String get offlineStatusAdvertising => 'Mengiklankan sebagai host…';

  @override
  String get offlineStatusDiscovering => 'Mencari host…';

  @override
  String get offlineStatusConnecting => 'Menyambungkan jembatan…';

  @override
  String get offlineStatusLinked => 'Jembatan terhubung';

  @override
  String get offlineStatusError => 'Kesalahan';

  @override
  String get channelsTitle => 'Kelola Channel';

  @override
  String get channelsSubtitle => 'Lihat dan tutup channel Lightning kamu';

  @override
  String get channelsEmpty => 'Belum ada channel';

  @override
  String get channelsEmptyHint =>
      'Channel pertama lahir otomatis saat kamu menerima pembayaran lewat LSP.';

  @override
  String get channelsLoadFailed => 'Gagal memuat channel';

  @override
  String get channelCapacity => 'Kapasitas';

  @override
  String get channelYourBalance => 'Saldo kamu';

  @override
  String channelReceiveRoom(String amount) {
    return 'Ruang terima: $amount';
  }

  @override
  String reserveLine(String amount) {
    return 'Dicadangkan: $amount';
  }

  @override
  String get reserveInfoTitle => 'Cadangan pengaman jalur';

  @override
  String get reserveInfoBody =>
      'Setiap channel menyisakan cadangan — paling sedikit 1.000 nusan, atau 1% dari kapasitas channel, mana yang lebih besar. Cadangan ini jaminan keamanan: bila satu pihak mencoba curang dengan menyiarkan keadaan lama, pihak yang dirugikan berhak mengambil dana cadangan pihak yang curang. Dana ini tetap milikmu, bukan potongan, dan kembali utuh saat channel ditutup.';

  @override
  String get reserveInfoClose => 'Mengerti';

  @override
  String get channelStatusReady => 'Siap';

  @override
  String get channelStatusPeerDown => 'Siap (peer tidak tersambung)';

  @override
  String get channelStatusPending => 'Menunggu konfirmasi';

  @override
  String get channelStatusClosing => 'Menutup…';

  @override
  String get channelOpenToLsp => 'Buka Channel ke LSP';

  @override
  String get channelFundingTxid => 'Tx pendanaan';

  @override
  String get channelLspRental => 'Via LSP — Sewa';

  @override
  String get channelLspJit => 'Via LSP — JIT';

  @override
  String get channelLspSelfFunded => 'Via LSP — Self-Funded';

  @override
  String get channelDirect => 'Channel Langsung';

  @override
  String get kelolaLspAmountTitle => 'Buka Channel ke LSP';

  @override
  String get kelolaLspAmountDefaultNote => 'Nominal bawaan';

  @override
  String get kelolaLspAmountOther => 'Nominal lain';

  @override
  String kelolaLspAmountHint(String example) {
    return 'cth. $example';
  }

  @override
  String kelolaLspAmountHelper(String amount) {
    return 'Minimal $amount, bernilai nusan bulat.';
  }

  @override
  String kelolaLspOnchainBalance(String amount) {
    return 'Saldo on-chain-mu: $amount';
  }

  @override
  String kelolaLspAmountTooSmall(String amount) {
    return 'Minimal $amount untuk satu channel.';
  }

  @override
  String kelolaLspAmountInvalid(String unit) {
    return 'Tulis jumlah $unit yang sah.';
  }

  @override
  String get kelolaLspAmountContinue => 'Lanjut';

  @override
  String get kelolaLspConfirmTitle => 'Buka channel ke LSP?';

  @override
  String get kelolaLspConfirmAmount => 'Jumlah channel';

  @override
  String get kelolaLspConfirmFeeEstimate => 'Biaya jaringan (perkiraan)';

  @override
  String get kelolaLspConfirmFeeUnknown => 'dihitung saat pengiriman';

  @override
  String get kelolaLspConfirmFeeWord => 'biaya jaringan';

  @override
  String get kelolaLspConfirmTotal => 'Total dari dompet on-chain';

  @override
  String kelolaLspConfirmDirection(String amount) {
    return '$amount dari dompet on-chain-mu pindah ke channel ini — kamu bisa mengirim ke siapa pun lewat LSP.';
  }

  @override
  String get kelolaLspConfirmWait =>
      'Channel siap dipakai setelah 6 konfirmasi jaringan.';

  @override
  String get kelolaLspConfirmCreate => 'Buka Channel';

  @override
  String get kelolaLspNoBalanceTitle => 'Saldo on-chain belum cukup';

  @override
  String kelolaLspNoBalanceBody(String amount, String balance) {
    return 'Membuka channel $amount butuh saldo on-chain sebesar itu, ditambah sedikit biaya jaringan. Saldo on-chain-mu sekarang $balance. Isi dulu dompet on-chain-mu, lalu kembali ke sini untuk membuka channel.';
  }

  @override
  String get kelolaLspNoBalanceDeposit => 'Isi Dompet On-chain';

  @override
  String get kelolaLspNoBalanceLater => 'Nanti saja';

  @override
  String get kelolaLspPreparing => 'Channel ke LSP sedang disiapkan…';

  @override
  String kelolaLspPreparingConfirmations(int done, int required) {
    return 'Konfirmasi $done/$required';
  }

  @override
  String kelolaLspPreparingOfRequired(int required) {
    return 'dari $required konfirmasi dibutuhkan';
  }

  @override
  String kelolaLspPreparingValue(String amount) {
    return 'Nilai channel: $amount';
  }

  @override
  String kelolaLspPreparingFee(String amount) {
    return 'Biaya jaringan: $amount';
  }

  @override
  String get kelolaLspWaitingFirst => 'Menunggu konfirmasi pertama…';

  @override
  String get kelolaLspWaitingConfirmations => 'Menunggu konfirmasi…';

  @override
  String get kelolaLspWaitingFirstNote =>
      'Blok baru muncul sesuai jadwal penambangan jaringan — mohon tunggu/mulailah menambang di jaringan Nusacoin secara mandiri.';

  @override
  String get kelolaLspOfflineDisabled =>
      'Membuka channel butuh internet — sesi ini dimulai tanpa internet.';

  @override
  String get kelolaLspOpenFailedGeneric =>
      'Buka channel ke LSP gagal. Coba lagi.';

  @override
  String get kelolaLspOpenFailedNotReady =>
      'Dompet belum siap. Coba lagi sebentar.';

  @override
  String get closeChannelButton => 'Tutup Channel';

  @override
  String get closeChannelTitle => 'Tutup channel ini?';

  @override
  String closeChannelBody(String amount) {
    return 'Saldo Lightning kamu di channel ini ($amount) akan kembali ke dompet on-chain kamu sesudah transaksi penutup terkonfirmasi di jaringan, dikurangi biaya jaringan penutupan.';
  }

  @override
  String get closeChannelLspWarning =>
      'Channel ini adalah jalurmu ke LSP. Menutupnya menghentikan penerimaan lewat LSP — Kode Bayar Statis dan invoice yang melahirkan channel baru tidak akan bisa dibayar — sampai channel baru lahir lagi secara otomatis pada penerimaan berikutnya saat kamu online.';

  @override
  String get closeChannelDirectWarning =>
      'Channel ini adalah jalur pembayaran offline-mu dengan perangkat di seberang. Menutupnya mengakhiri jalur itu; membukanya lagi harus melalui proses pembukaan dari awal (penambangan).';

  @override
  String get closeChannelStarted =>
      'Penutupan kerja sama dimulai. Saldo akan masuk ke dompet on-chain setelah transaksi penutup terkonfirmasi.';

  @override
  String get closeForceTitle => 'Tutup kerja sama tidak berhasil';

  @override
  String get closeForceFallback =>
      'Lawan channel tidak bisa diajak menutup bersama saat ini.';

  @override
  String get closeForceBody =>
      'Tutup paksa menyiarkan keadaan terakhir channel secara sepihak: dana kamu terkunci jeda pengaman 144 blok sebelum tersapu ke dompet on-chain, dan biaya on-chain-nya lebih mahal. Pakai hanya bila memang terpaksa.';

  @override
  String closeForceUnlockEstimate(int height) {
    return 'Perkiraan terbuka: sekitar blok $height.';
  }

  @override
  String get closeForceDaysNote => 'Di jaringan saat ini, 144 blok ≈ 10 hari.';

  @override
  String get closeForceButton => 'Tutup Paksa';

  @override
  String get closeForceStarted =>
      'Tutup paksa dimulai. Dana akan tersapu ke dompet on-chain sesudah jeda pengaman berakhir.';

  @override
  String get privacyPolicy => 'Kebijakan Privasi';

  @override
  String get privacyConsentCheck =>
      'Saya telah membaca dan menyetujui Kebijakan Privasi';

  @override
  String get privacyConsentContinue => 'Lanjut';

  @override
  String get privacyScrollHint =>
      'Gulir sampai ke bawah untuk mengaktifkan centangan';

  @override
  String get privacyLoadFailed =>
      'Kebijakan privasi gagal dimuat. Periksa koneksi internet Anda lalu coba lagi.';

  @override
  String get privacyRetry => 'Muat ulang';

  @override
  String get privacySkipForNow => 'Lewati untuk sekarang';

  @override
  String get channelOpenedLabel => 'Dibuka';

  @override
  String restoreConfirmBodyAmount(String amount) {
    return 'Dompet yang sedang aktif akan DIHAPUS PERMANEN beserta seluruh datanya. Memulihkan frasa apa pun — termasuk frasa dompet lain — menghapus dompet ini beserta channel-nya. Saldo channel kamu saat ini $amount. Frasa TIDAK mengembalikannya dari dompet ini — channel dan saldonya tidak ikut pulih.';
  }

  @override
  String restoreConfirmCheckAmount(String amount) {
    return 'Saya paham saldo channel sebesar $amount tidak kembali dari frasa';
  }

  @override
  String get restoreConfirmCheckGeneric =>
      'Saya paham saldo channel di dompet ini tidak kembali dari frasa';

  @override
  String get securityTitle => 'Keamanan Dana';

  @override
  String get securitySubtitle =>
      'Apa yang dilindungi frasa, apa yang hanya di HP ini';

  @override
  String get securityProtectedTitle => 'Terlindungi frasa';

  @override
  String get securityProtectedBody =>
      'Saldo on-chain. Bila aplikasi dihapus atau HP hilang, dana ini kembali hanya dengan frasa backup kamu.';

  @override
  String get securityPhoneOnlyTitle => 'Hanya di HP ini';

  @override
  String get securityPhoneOnlyBody =>
      'Saldo channel Lightning. Frasa tidak mengembalikannya — dana ini aman selama aplikasi ini tidak dihapus dan kamu tidak ganti HP tanpa menutup channel dulu.';

  @override
  String get securityClosingTitle => 'Penutupan channel disiarkan';

  @override
  String get securityClosingBody =>
      'Transaksi penutupan channel sudah disiarkan, tetapi belum masuk blok. Masa tunggu pengaman baru mulai sesudah terkonfirmasi, lalu dana masuk sendiri ke dompet on-chain. Jangan uninstall aplikasi dan jangan memulihkan frasa selama tahap ini.';

  @override
  String get securityTimelockTitle => 'Menunggu jeda pengaman';

  @override
  String securityTimelockBody(int height) {
    return 'Dana channel tertutup yang masih terkunci sampai sekitar blok $height. Sesudah itu dana masuk dompet on-chain dan terlindungi frasa. Jangan hapus aplikasi sebelum dana ini masuk.';
  }

  @override
  String get securityTimelockBodyNoHeight =>
      'Dana channel tertutup yang masih terkunci jeda pengaman. Sesudah jeda berakhir dana masuk dompet on-chain dan terlindungi frasa. Jangan hapus aplikasi sebelum dana ini masuk.';

  @override
  String get securityLegacyProtectedBody =>
      'Dompet ini tidak punya frasa backup, jadi tidak ada dana yang terlindungi frasa. Semua saldo di bawah hanya hidup di HP ini.';

  @override
  String get securityLegacyAdvice =>
      'Supaya dana aman: tutup semua channel, lalu buat dompet baru berfrasa dari Profil sesudah dompet ini kosong — atau kirim dana on-chain ke dompet berfrasa milikmu.';

  @override
  String securityOnchainLine(String amount) {
    return 'On-chain: $amount';
  }

  @override
  String securityChannelLine(String amount) {
    return 'Channel: $amount';
  }

  @override
  String get securityNodeDown =>
      'Node belum jalan, jadi angka keamanan belum bisa dibaca. Tunggu node menyala lalu coba lagi.';

  @override
  String get securityLoadFailed => 'Angka keamanan gagal dibaca. Coba lagi.';

  @override
  String get safetyRetry => 'Coba Lagi';

  @override
  String get securityViewPhrase => 'Lihat Frasa Backup';

  @override
  String get movePhoneTitle => 'Pindah HP dengan Aman';

  @override
  String get movePhoneSubtitle =>
      'Tutup channel dulu, baru hapus atau ganti HP';

  @override
  String get movePhoneIntro =>
      'Ikuti langkah ini berurutan. Jangan hapus aplikasi dan jangan ganti HP sebelum langkah terakhir selesai.';

  @override
  String get moveReminderTitle => 'Pindah HP belum selesai';

  @override
  String get moveReminderBody =>
      'Jangan hapus aplikasi dulu. Ketuk untuk melihat langkah yang masih menunggu.';

  @override
  String get moveStepCloseTitle => 'Tutup semua channel';

  @override
  String get moveStepCloseBody =>
      'Saldo channel kembali ke dompet on-chain kamu sesudah transaksi penutup terkonfirmasi.';

  @override
  String get moveStepCloseDone => 'Tidak ada channel terbuka.';

  @override
  String get moveCloseAll => 'Tutup Semua Channel';

  @override
  String get moveCloseAllConfirmTitle => 'Tutup semua channel?';

  @override
  String moveCloseAllConfirmBody(int count, String amount) {
    return 'Sebanyak $count channel dengan total saldo $amount akan ditutup bersama lawannya. Saldo kembali ke dompet on-chain sesudah transaksi penutup terkonfirmasi, dikurangi biaya jaringan penutupan.';
  }

  @override
  String get moveCloseFailed =>
      'Channel belum bisa ditutup bersama saat ini. Periksa koneksi lalu coba lagi. Bila lawan tetap tidak terjangkau, pilihan tutup paksa ada di Kelola Channel dengan penjelasan akibatnya.';

  @override
  String get moveStepWaitTitle => 'Tunggu dana masuk on-chain';

  @override
  String get moveStepWaitBody =>
      'Channel yang sedang ditutup dan dana jeda pengaman harus selesai dulu sebelum aman pindah HP.';

  @override
  String get moveStepWaitScheduledNote =>
      'Di jaringan ini blok ditambang terjadwal, jadi penantian bisa berhari-hari — itu normal. Dana tidak hilang selama aplikasi tidak dihapus.';

  @override
  String get moveStepWaitDone => 'Semua dana sudah di dompet on-chain.';

  @override
  String moveTimelockLine(String amount, int height) {
    return 'Masih terkunci jeda pengaman: $amount (sekitar blok $height)';
  }

  @override
  String moveTimelockLineNoHeight(String amount) {
    return 'Masih terkunci jeda pengaman: $amount';
  }

  @override
  String get moveStepPhraseTitle => 'Pastikan frasa tercadangkan';

  @override
  String get moveStepPhraseBody =>
      'Lihat frasa backup dan pastikan salinannya tersimpan aman di luar HP ini. Frasa inilah yang memulihkan dompet on-chain di HP baru.';

  @override
  String get moveStepPhraseButton => 'Lihat & Verifikasi Frasa';

  @override
  String get moveStepPhraseDone => 'Frasa sudah diverifikasi di HP ini.';

  @override
  String get moveLegacyPhraseBody =>
      'Dompet ini tidak punya frasa, jadi langkah ini tidak bisa selesai di dompet ini. Tutup semua channel, kosongkan dompet, lalu buat dompet baru berfrasa dari Profil sebelum pindah HP.';

  @override
  String get moveStepDoneTitle => 'Aman untuk pindah HP';

  @override
  String get moveStepDoneBody =>
      'Aman — sekarang silakan pasang ELNUX di HP baru dan pulihkan frasa. Dana on-chain kamu akan muncul di sana sesudah sinkron.';

  @override
  String get moveStepDonePending => 'Selesai bila semua langkah di atas beres.';

  @override
  String get bigChannelTitle => 'Saldo channel kamu sudah besar';

  @override
  String bigChannelBody(String amount) {
    return 'Saldo channel kamu sekarang $amount. Satu hal penting supaya dana ini tetap aman:\n\n• Frasa backup melindungi saldo on-chain.\n• Saldo channel hanya aman selama aplikasi ini tidak dihapus. Ganti HP atau hapus aplikasi tanpa menutup channel dulu bisa membuat saldo channel tidak kembali dari frasa.\n• Mau pindah HP? Pakai tombol Pindah HP dengan Aman di Profil.\n• Sudah terlanjur menghapus aplikasi? Hubungi Admin KMKS — saldo channel masih bisa diusahakan kembali. Jangan kirim frasa ke siapa pun.';
  }

  @override
  String get bigChannelUnderstand => 'Mengerti';

  @override
  String get recoveryTitle => 'Pulihkan Saldo Channel';

  @override
  String get recoverySubtitle =>
      'Selamatkan saldo channel lama ke dompet on-chain';

  @override
  String get recoveryIntro =>
      'Bila aplikasi pernah dihapus atau kamu ganti HP, saldo channel lama mungkin masih bisa dipulihkan ke dompet on-chain kamu. Pemeriksaan dan pemulihan hanya berjalan di dalam aplikasi ini.';

  @override
  String get recoveryAntiScam =>
      'Admin KMKS tidak akan pernah meminta frasa kamu. Jangan kirim frasa ke siapa pun yang mengaku bisa memulihkan saldo.';

  @override
  String get recoveryChecking => 'Memeriksa saldo channel lama…';

  @override
  String get recoveryCheckButton => 'Periksa Saldo Channel Lama';

  @override
  String get recoveryNotFound =>
      'Tidak ditemukan saldo channel lama untuk dompet ini.';

  @override
  String get recoveryFoundTitle => 'Saldo channel lama ditemukan';

  @override
  String recoveryFoundBody(String amount) {
    return 'Saldo channel lama ditemukan: $amount. Dana ini bisa dipulihkan ke dompet on-chain kamu.';
  }

  @override
  String recoveryHomeCardTitle(String amount) {
    return 'Saldo channel lama ditemukan: $amount';
  }

  @override
  String get recoveryHomeCardBody =>
      'Ketuk untuk memulihkannya ke dompet on-chain kamu.';

  @override
  String get recoveryStateOpen =>
      'Channel lama masih terbuka di LSP. Dana bisa dipulihkan sesudah penutupannya terkonfirmasi jaringan — periksa lagi nanti.';

  @override
  String get recoveryStateWaitingClose =>
      'Channel lama sudah ditutup, menunggu transaksi penutupnya disiarkan. Periksa lagi nanti.';

  @override
  String get recoveryStateWaitingConfirmation =>
      'Menunggu konfirmasi jaringan. Di jaringan ini blok ditambang terjadwal, jadi penantian bisa berhari-hari — itu normal, dana tidak hilang.';

  @override
  String get recoveryStateReady => 'Siap dipulihkan ke dompet on-chain kamu.';

  @override
  String get recoveryStateTooSmall =>
      'Saldo ini terlalu kecil untuk dipulihkan: biaya pemulihan melebihi nilainya.';

  @override
  String get recoveryStateAlreadySwept =>
      'Saldo ini sudah dipulihkan sebelumnya.';

  @override
  String get recoveryStateBroadcast =>
      'Pemulihan sudah disiarkan, menunggu konfirmasi jaringan. Dana masuk dompet on-chain sesudah terkonfirmasi.';

  @override
  String get recoveryStateUnverified =>
      'Data channel lama ini tidak cocok dengan dompet kamu, jadi tidak ada yang dipulihkan. Hubungi Admin KMKS bila kamu merasa ini keliru.';

  @override
  String recoveryAmountLine(String amount) {
    return 'Saldo channel lama: $amount';
  }

  @override
  String recoveryFeeLine(String amount) {
    return 'Biaya pemulihan: $amount';
  }

  @override
  String recoveryNetLine(String amount) {
    return 'Kamu menerima: $amount';
  }

  @override
  String recoveryTotalLine(String amount) {
    return 'Total kamu menerima: $amount';
  }

  @override
  String get recoverySweepButton => 'Pulihkan Sekarang';

  @override
  String get recoverySweepAllButton => 'Pulihkan Semua';

  @override
  String get recoveryConfirmTitle => 'Pulihkan saldo channel?';

  @override
  String recoveryConfirmBody(String amount, String fee) {
    return 'Sebesar $amount akan dipulihkan ke dompet on-chain kamu, sesudah biaya pemulihan $fee. Tindakan ini tidak bisa dibatalkan sesudah disiarkan.';
  }

  @override
  String get recoveryConfirmAction => 'Ya, Pulihkan';

  @override
  String get recoveryCancel => 'Batal';

  @override
  String get recoveryLegacy =>
      'Dompet ini tidak punya frasa backup, jadi pemulihan saldo channel tidak tersedia. Hubungi Admin KMKS untuk dibantu.';

  @override
  String get recoveryCustomLsp =>
      'Pemeriksaan otomatis ini hanya mencakup channel ke LSP resmi KMKS. Channel ke LSP pilihanmu sendiri belum bisa diperiksa dari sini — hubungi operator LSP itu atau Admin KMKS.';

  @override
  String get recoveryErrorNetwork =>
      'Pemeriksaan gagal karena jaringan. Periksa koneksi lalu coba lagi.';

  @override
  String get recoveryErrorServer =>
      'Layanan pemeriksaan sedang tidak terjangkau. Coba lagi nanti.';

  @override
  String get recoveryErrorGeneric =>
      'Pemulihan belum bisa dijalankan. Coba lagi nanti.';

  @override
  String get recoveryRetry => 'Coba Lagi';

  @override
  String get recoveryDoneLine =>
      'Selesai — dana masuk dompet on-chain sesudah konfirmasi jaringan.';
}
