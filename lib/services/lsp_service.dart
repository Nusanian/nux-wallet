import 'dart:io';
import 'dart:typed_data';

import 'package:ldk_node/ldk_node.dart';
import 'package:ldk_node/src/generated/api/types.dart';
import 'package:ldk_node/src/generated/api/builder.dart';
import 'package:ldk_node/src/generated/api/node.dart';
import 'package:ldk_node/src/utils/frb.dart';

import 'lsp_peer_connector.dart';
import 'offline_bridge.dart';

/// Service untuk koneksi ke LSP Nusacoin via LSPS2 (bLIP-52).
class LspService {
  FfiNode? _node;
  bool _running = false;
  bool _offlineMode = false;
  String? _lspHost;
  int? _lspPort;
  String? _lspNodeId;

  /// Cache ID node sendiri: identitas node tidak berubah selama
  /// node yang sama hidup, dan banyak layar memintanya berurutan
  /// (alamat on-chain, riwayat lokal, registrasi push) — tanpa
  /// cache tiap permintaan adalah panggilan FFI yang berebut
  /// antrean bridge dengan listBalances/listPayments. Dibersihkan
  /// saat node dilepas/berhenti supaya dompet berganti tidak
  /// mewarisi ID lama.
  String? _ownNodeIdCache;

  /// Sinkronisasi dompet yang sedang berjalan, bila ada — pemicu
  /// berurutan (buka layar + refresh manual) berbagi satu
  /// sinkronisasi yang sama, bukan menumpuk query electrum.
  Future<void>? _syncWalletsInFlight;

  /// Upaya sambung peer LSP yang sedang berjalan, bila ada —
  /// penyambung latar dan gerbang kirim berbagi satu upaya yang
  /// sama, bukan menumpuk upaya tumpang tindih ke peer yang sama.
  Future<void>? _connectInFlight;

  bool get isRunning => _running;

  /// True bila node dijalankan lewat boot mode offline: node dibangun
  /// tanpa sumber likuiditas LSPS2 karena host LSP tidak di-resolve
  /// (tanpa internet). Lihat parameter offlineMode di init().
  bool get isOfflineMode => _offlineMode;

  /// Lepas node yang tersisa (berjalan atau setengah-jadi) sebelum
  /// membangun yang baru. Tanpa ini, init() ulang sesudah start()
  /// gagal meninggalkan node setengah-jadi (_node terisi,
  /// _running false) yang mengunci storage — dan boot ulang
  /// ("Coba lagi" / mode offline) gagal dengan galat yang sama,
  /// karena stop() biasa menolak membersihkannya (mensyaratkan
  /// _running). stop() pada node yang belum sempat start melempar
  /// NotRunning — ditelan; melepas referensinya sudah cukup.
  Future<void> _dropNode() async {
    final node = _node;
    _node = null;
    _running = false;
    _ownNodeIdCache = null;
    if (node == null) return;
    try {
      await node.stop();
    } catch (_) {
      // Belum sempat start / sudah berhenti — abaikan.
    }
  }

  Future<void> init({
    required List<int> seedBytes,
    required String storagePath,
    required String lspAddress,
    required String lspNodeId,
    String? lspToken,
    required String electrumUrl,
    bool isTestnet = true,
    bool offlineMode = false,
  }) async {
    // Inisialisasi runtime flutter_rust_bridge (kelas `core` di
    // binding) sebelum panggilan API pertama. verifyInit idempotent:
    // aman dipanggil ulang saat retry. Tanpa ini aplikasi berhenti
    // dengan StateError "flutter_rust_bridge has not been initialized".
    await Frb.verifyInit();
    // Bersihkan node sisa dari init() sebelumnya yang gagal di
    // tengah jalan (lihat _dropNode) — dilakukan PALING AWAL,
    // sebelum apa pun yang bisa melempar (DNS, build, start),
    // supaya boot ulang selalu mulai dari keadaan bersih.
    await _dropNode();
    // lspAddress format "host:port" — host boleh hostname (mis.
    // lsp.taobot.org) atau IPv4 dotted. Hostname di-resolve ke IPv4 dulu
    // supaya memakai jalur SocketAddress.tcpIpV4 yang sudah terbukti di
    // uji handshake LSPS2 19 Okt 2026.
    final sep = lspAddress.lastIndexOf(':');
    if (sep < 0) {
      throw StateError(
        'Format lspAddress salah: "$lspAddress" (mesti host:port)',
      );
    }
    final lspHost = lspAddress.substring(0, sep);
    final lspPort = int.parse(lspAddress.substring(sep + 1));
    _lspHost = lspHost;
    _lspPort = lspPort;
    _lspNodeId = lspNodeId;
    // Mode offline (kondisi ekstrem tanpa internet): resolusi DNS host
    // LSP pasti gagal dan LSPS2 memang tidak terjangkau, jadi resolusi
    // dan konfigurasi likuiditas dilewati — node dibangun TANPA sumber
    // likuiditas. Node tetap bisa berjalan, menerima peer lokal, dan
    // membayar lewat channel yang sudah ada; membuka channel JIT baru
    // tidak tersedia sampai node dimulai ulang dengan internet
    // (otomatis lewat heartbeat di main.dart, atau mulai ulang
    // aplikasi secara manual).
    _offlineMode = offlineMode;
    LiquiditySourceConfig? liquidityConfig;
    if (!offlineMode) {
      final addrs = await InternetAddress.lookup(lspHost);
      final ipv4 = addrs.firstWhere(
        (a) => a.type == InternetAddressType.IPv4,
        orElse: () =>
            throw StateError('Tidak ada alamat IPv4 untuk host "$lspHost"'),
      );
      liquidityConfig = LiquiditySourceConfig(
        lsps2Service: (
          SocketAddress.tcpIpV4(addr: U8Array4(ipv4.rawAddress), port: lspPort),
          PublicKey(hex: lspNodeId),
          lspToken,
        ),
      );
    }

    final config = Config(
      // Testnet = Nusacoin testnet (X11) — chain hash-nya cocok dengan
      // server LSP. JANGAN pakai Network.testnet: itu Bitcoin testnet3,
      // chain hash-nya beda sehingga handshake P2P dengan LSP ditolak
      // dan sync header dari electrs gagal.
      network: isTestnet ? Network.nusacoinTestnet : Network.nusacoin,
      storageDirPath: storagePath,
      // Node juga mendengarkan di localhost supaya jembatan
      // Bluetooth bisa menyambungkan peer masuk dari HP lain di
      // dekatnya (lihat offline_bridge.dart). Tanpa
      // announcementAddresses alamat ini tidak diumumkan ke
      // jaringan gossip — tidak membuka node ke publik. Dulu
      // khusus testnet; keputusan soak NUX 25 Nov 2026 (sudah
      // diuji + lolos) membuka Mode Offline ke mainnet.
      listeningAddresses: [
        SocketAddress.tcpIpV4(
          addr: U8Array4(Uint8List.fromList([127, 0, 0, 1])),
          port: OfflineBridgeService.nodeListenPort,
        ),
      ],
      trustedPeers0Conf: [PublicKey(hex: lspNodeId)],
      probingLiquidityLimitMultiplier: BigInt.from(3),
      // Mode offline: node boleh start walaupun electrs tidak
      // terjangkau (start ldk-node sebaliknya menggagalkan boot
      // saat chain source tidak bisa disambungkan atau estimasi
      // fee pertamanya gagal). Boot normal tidak berubah: flag
      // mati dan kegagalan yang sama tetap menghentikan boot.
      tolerateOfflineStart: offlineMode,
      // Plafon dana channel masuk dicabut penuh (u64::MAX, pola yang
      // sama dengan server LSP): batas bawaan LDK sebesar 16.777.215
      // nusan (±0,168 NUX) menolak channel langsung antar-HP skala
      // besar di sisi penerima — misalnya kebutuhan lapangan 1.000
      // NUX pada jalur offline. Nilai ini hanya ditegakkan di sisi
      // penerima channel; sisi pengirim tidak pernah digerbangnya.
      maxFundingSatoshis: BigInt.parse('18446744073709551615'),
    );

    // Interval sinkronisasi latar dompet on-chain diturunkan dari
    // bawaan ldk-node 80 detik ke 25 detik (temuan NUX 2 Jan 2027:
    // transaksi mempool baru terasa lama muncul di Dompet On-chain
    // karena node sendiri baru mengetahuinya sampai 80 detik
    // kemudian). Interval Lightning (30) dan cache fee (600)
    // tetap bawaan. Minimum yang ditegakkan node 10 detik.
    final chainConfig = ChainDataSourceConfig.electrum(
      serverUrl: electrumUrl,
      syncConfig: ElectrumSyncConfig(
        backgroundSyncConfig: BackgroundSyncConfig(
          onchainWalletSyncIntervalSecs: BigInt.from(25),
          lightningWalletSyncIntervalSecs: BigInt.from(30),
          feeRateCacheUpdateIntervalSecs: BigInt.from(600),
        ),
      ),
    );

    final builder = FfiBuilder.createBuilder(
      config: config,
      chainDataSourceConfig: chainConfig,
      liquiditySourceConfig: liquidityConfig,
    );

    // setEntropySeedBytes MEMAKAN builder (parameter `self` di Rust)
    // dan mengembalikan builder baru — nilai kembalinya WAJIB yang
    // dipakai. Memanggil build() pada builder lama melempar
    // DroppableDisposedException (RustArc sudah di-dispose).
    final configuredBuilder = builder.setEntropySeedBytes(seedBytes: seedBytes);

    _node = await configuredBuilder.build();
    try {
      await _node!.start();
    } catch (_) {
      // Start gagal (mis. electrum tidak terjangkau): jangan
      // tinggalkan node setengah-jadi yang mengunci storage —
      // boot ulang sesudahnya harus mulai dari keadaan bersih.
      await _dropNode();
      rethrow;
    }
    _running = true;
  }

  Future<String> createJitInvoice({
    required BigInt amountMsat,
    required String description,
    int expirySecs = 3600,
  }) async {
    _ensureRunning();
    final payment = await FfiNode.bolt11Payment(ptr: _node!);
    final invoice = await payment.receiveViaJitChannelUnsafe(
      amountMsat: amountMsat,
      description: description,
      expirySecs: expirySecs,
    );
    return invoice.signedRawInvoice;
  }

  /// Buat invoice Bolt11 biasa (tanpa kelahiran channel) untuk
  /// nominal [amountMsat], lewat channel yang sudah ada. Layak
  /// dipanggil hanya bila kapasitas terima channel usable
  /// mencukupi — pemilihan jalurnya di [chooseReceiveInvoiceRoute].
  Future<String> createRegularInvoice({
    required BigInt amountMsat,
    required String description,
    int expirySecs = 3600,
  }) async {
    _ensureRunning();
    final payment = await FfiNode.bolt11Payment(ptr: _node!);
    final invoice = await payment.receiveUnsafe(
      amountMsat: amountMsat,
      description: description,
      expirySecs: expirySecs,
    );
    return invoice.signedRawInvoice;
  }

  /// Buat invoice tahan hold-SCID (Fase 1, keputusan NUX 13 Des
  /// 2026 malam): invoice Bolt11 biasa yang membawa route hint ke
  /// hold-SCID LSP, sehingga pembayaran yang tiba saat aplikasi
  /// tertutup ditahan LSP lalu diteruskan saat aplikasi dibuka
  /// lagi — tanpa channel baru dan tanpa potongan fee JIT.
  /// Parameter hint ([holdScid], [cltvDelta], fee) wajib segar
  /// dari endpoint hold-SCID mesin sewa (lihat
  /// hold_scid_service.dart); fee hint harus sama dengan fee
  /// channel nyata LSP→penerima, kalau tidak forward saat online
  /// gagal FeeInsufficient.
  Future<String> createHoldInvoice({
    required BigInt amountMsat,
    required String description,
    required int expirySecs,
    required BigInt holdScid,
    required String lspNodeId,
    required int cltvDelta,
    required int feeBaseMsat,
    required int feePropMillionths,
  }) async {
    _ensureRunning();
    final payment = await FfiNode.bolt11Payment(ptr: _node!);
    final invoice = await payment.receiveViaHoldScidUnsafe(
      amountMsat: amountMsat,
      description: description,
      expirySecs: expirySecs,
      holdScid: holdScid,
      lspNodeId: PublicKey(hex: lspNodeId),
      cltvDelta: cltvDelta,
      feeBaseMsat: feeBaseMsat,
      feePropMillionths: feePropMillionths,
    );
    return invoice.signedRawInvoice;
  }

  /// Jumlah peer yang sedang tersambung ke node ini.
  Future<int> connectedPeerCount() async {
    _ensureRunning();
    final peers = await _node!.listPeers();
    return peers.where((p) => p.isConnected).length;
  }

  /// Apakah peer LSP sedang terhubung (P2P) — dipakai pil status
  /// Beranda supaya "Lightning aktif" tidak tampil saat node sudah
  /// jalan tapi koneksi ke LSP putus (saat itu JIT tidak bisa jalan,
  /// dan terima instan gagal walau aplikasi terlihat siap).
  /// false bila node belum jalan / LSP belum dikonfigurasi; gagal-diam
  /// bila listPeers melempar sesaat (poll berikutnya yang bekerja).
  Future<bool> isLspConnected() async {
    if (!_running || _node == null || _lspNodeId == null) return false;
    try {
      final peers = await _node!.listPeers();
      return peers.any((p) =>
          p.nodeId.hex.toLowerCase() == _lspNodeId!.toLowerCase() &&
          p.isConnected);
    } catch (_) {
      return false;
    }
  }

  /// Tunggu koneksi peer LSP (pil Beranda hijau) sebelum kirim.
  ///
  /// Pembayaran Lightning yang dilepas selagi peer belum terhubung
  /// menggantung tanpa kepastian dan mengundang kirim ulang/dobel
  /// bayar; menunda perintah kirim sampai pil hijau membuat layar
  /// jujur: belum terhubung, belum kirim. Mode offline dilewati —
  /// di sana jalur kirim memang lewat jembatan perangkat tertaut.
  /// Melempar [StateError] bila sampai [timeout] belum terhubung;
  /// tidak ada pembayaran yang tercatat dalam keadaan itu.
  Future<void> waitForLspConnected({
    Duration timeout = const Duration(seconds: 30),
    Duration interval = const Duration(milliseconds: 500),
  }) async {
    if (_offlineMode) return;
    // Bangunkan upaya sambung seketika: penyambung latar bisa
    // sedang tidur backoff sampai 60 detik, dan gerbang yang
    // hanya mem-poll status akan timeout walau jaringan sudah
    // pulih (QA build 153, 3 Jan 2027).
    final connected = await waitUntilPeerConnected(
      isConnected: isLspConnected,
      kickConnect: connectToLsp,
      timeout: timeout,
      interval: interval,
    );
    if (!connected) {
      throw StateError(
          'LSP belum terhubung. Periksa koneksi internet Anda, '
          'lalu coba lagi.');
    }
  }

  /// Sambungkan peer LSP secara proaktif memakai alamat + nodeId
  /// profil aktif yang diberikan ke [init] (kulit branch/LSP
  /// kustom — tidak ada nilai jaringan yang di-hardcode di sini).
  /// Host di-resolve ulang tiap upaya: DNS/IP LSP bisa berubah
  /// dan jaringan HP bisa baru pulih. Mode offline dilewati —
  /// di sana LSP memang tidak terjangkau dan node dibangun
  /// tanpa likuiditas. Kegagalan melempar ke pemanggil
  /// (LspPeerConnector) yang menjadwalkan upaya berikutnya.
  Future<void> connectToLsp() {
    // Berbagi upaya yang sedang berjalan (penyambung latar /
    // gerbang kirim) — upaya tumpang tindih ke peer yang sama
    // tidak menambah peluang, hanya berebut antrean bridge.
    return _connectInFlight ??= _connectToLspOnce().whenComplete(() {
      _connectInFlight = null;
    });
  }

  Future<void> _connectToLspOnce() async {
    _ensureRunning();
    if (_offlineMode) return;
    final host = _lspHost;
    final port = _lspPort;
    final nodeId = _lspNodeId;
    if (host == null || port == null || nodeId == null) return;
    final addrs = await InternetAddress.lookup(host);
    final ipv4 = addrs.firstWhere(
      (a) => a.type == InternetAddressType.IPv4,
      orElse: () =>
          throw StateError('Tidak ada alamat IPv4 untuk host "$host"'),
    );
    await _node!.connect(
      nodeId: PublicKey(hex: nodeId),
      address: SocketAddress.tcpIpV4(
        addr: U8Array4(ipv4.rawAddress),
        port: port,
      ),
      persist: true,
    );
  }

  /// ID node Lightning dompet ini (hex 66 karakter) — dibagikan
  /// ke HP lain yang mau menyambung sebagai peer, misalnya lewat
  /// jembatan offline.
  Future<String> ownNodeId() async {
    _ensureRunning();
    final cached = _ownNodeIdCache;
    if (cached != null) return cached;
    final id = await _node!.nodeId();
    return _ownNodeIdCache = id.hex;
  }

  /// Sambungkan node ke peer [nodeIdHex] di alamat IPv4
  /// [host]:[port]. Untuk jembatan offline, host adalah
  /// 127.0.0.1 dan port adalah port listener jembatan di HP ini;
  /// byte-nya diteruskan jembatan ke HP seberang.
  Future<void> connectToPeer(String nodeIdHex, String host, int port) async {
    _ensureRunning();
    final parts = host.split('.').map(int.parse).toList();
    if (parts.length != 4 || parts.any((p) => p < 0 || p > 255)) {
      throw ArgumentError('Host harus IPv4 dotted: "$host"');
    }
    await _node!.connect(
      nodeId: PublicKey(hex: nodeIdHex),
      address: SocketAddress.tcpIpV4(
        addr: U8Array4(Uint8List.fromList(parts)),
        port: port,
      ),
      persist: true,
    );
  }

  /// Daftar lengkap peer beserta status koneksinya — bahan
  /// pembuktian layar uji offline (peer tampil isConnected).
  Future<List<PeerDetails>> listPeerDetails() async {
    _ensureRunning();
    return _node!.listPeers();
  }

  /// Buka channel privat (tidak diumumkan) ke peer [nodeIdHex]
  /// sebesar [amountSats] nusan, didanai dari dompet on-chain
  /// internal node. Alamat [host]:[port] hanya dipakai ldk-node
  /// untuk menyambung bila peer belum tersambung; bila koneksi
  /// peer sudah berdiri (mis. lewat jembatan offline), alamat
  /// tidak didial dan channel dibuka di atas koneksi yang ada.
  /// Mengembalikan ID channel sementara dari node.
  Future<UserChannelId> openChannelToPeer(
    String nodeIdHex,
    String host,
    int port,
    BigInt amountSats,
  ) async {
    _ensureRunning();
    final parts = host.split('.').map(int.parse).toList();
    if (parts.length != 4 || parts.any((p) => p < 0 || p > 255)) {
      throw ArgumentError('Host harus IPv4 dotted: "$host"');
    }
    return await _node!.openChannel(
      nodeId: PublicKey(hex: nodeIdHex),
      socketAddress: SocketAddress.tcpIpV4(
        addr: U8Array4(Uint8List.fromList(parts)),
        port: port,
      ),
      channelAmountSats: amountSats,
    );
  }

  /// Buka channel privat ke LSP sebesar [amountSats] nusan,
  /// didanai dompet on-chain internal — arah PEMODAL: pengguna
  /// yang mendanai, LSP menjadi lawan channel sekaligus hub
  /// perute ke semua peer-nya. Host LSP di-resolve ke IPv4
  /// dengan cara yang sama seperti saat init; bila peer LSP
  /// sudah tersambung (keadaan normal saat online), alamat itu
  /// tidak didial dan channel dibuka di atas koneksi yang ada.
  /// Ditolak pada sesi boot offline: node tanpa akses rantai
  /// tidak bisa menyiarkan pendanaan dengan selamat (pagar yang
  /// sama dengan pembukaan channel langsung).
  Future<UserChannelId> openChannelToLsp(BigInt amountSats) async {
    _ensureRunning();
    if (_offlineMode) {
      throw StateError(
        'Buka channel ke LSP ditolak pada sesi boot offline.',
      );
    }
    final nodeId = _lspNodeId;
    final host = _lspHost;
    final port = _lspPort;
    if (nodeId == null || host == null || port == null) {
      throw StateError('Konfigurasi LSP belum tersedia.');
    }
    final addrs = await InternetAddress.lookup(host);
    final ipv4 = addrs.firstWhere(
      (a) => a.type == InternetAddressType.IPv4,
      orElse: () =>
          throw StateError('Host LSP tidak punya alamat IPv4: "$host"'),
    );
    return openChannelToPeer(nodeId, ipv4.address, port, amountSats);
  }

  /// Alamat terima on-chain dompet internal node (SegWit bech32,
  /// diturunkan dari seed dompet yang sama, jalur BIP84). Inilah
  /// alamat yang diisi dana untuk mendanai pembukaan channel
  /// manual seperti [openChannelToPeer].
  Future<String> onchainAddress() async {
    _ensureRunning();
    final onchain = await FfiNode.onChainPayment(ptr: _node!);
    final address = await onchain.newAddress();
    return address.s;
  }

  /// Kirim saldo on-chain ke [address] sebesar [amountSats]
  /// nusan utuh dengan tarif biaya EKSPLISIT
  /// [feeRateSatPerKwu] — tarif yang sudah ditampilkan ke user
  /// sebelum konfirmasi, bukan estimasi diam-diam node.
  /// Mengembalikan txid transaksi yang disiarkan. Node menjaga
  /// cadangan anchor channel: kiriman yang memotong cadangan
  /// ditolak node. Transaksi tercatat di riwayat node sebagai
  /// pembayaran on-chain keluar berstatus menunggu sampai
  /// konfirmasi jaringan tercapai.
  Future<String> sendOnchain({
    required String address,
    required BigInt amountSats,
    required BigInt feeRateSatPerKwu,
  }) async {
    _ensureRunning();
    final onchain = await FfiNode.onChainPayment(ptr: _node!);
    final txid = await onchain.sendToAddress(
      address: Address(s: address),
      amountSats: amountSats,
      feeRateSatPerKwu: feeRateSatPerKwu,
    );
    return txid.hash;
  }

  /// Kirim SEMUA saldo on-chain spendable ke [address] dengan
  /// tarif eksplisit [feeRateSatPerKwu], MENYISAKAN cadangan
  /// anchor channel (`retainReserves: true`) — menguras
  /// cadangan bisa membahayakan channel anchor yang masih
  /// terbuka. Biaya dipotong dari jumlah yang diterima tujuan.
  /// Mengembalikan txid.
  Future<String> sendAllOnchain({
    required String address,
    required BigInt feeRateSatPerKwu,
  }) async {
    _ensureRunning();
    final onchain = await FfiNode.onChainPayment(ptr: _node!);
    final txid = await onchain.sendAllToAddress(
      address: Address(s: address),
      retainReserves: true,
      feeRateSatPerKwu: feeRateSatPerKwu,
    );
    return txid.hash;
  }

  /// Saldo on-chain internal node yang bisa dibelanjakan saat ini
  /// (nusan utuh) — dana yang tersedia untuk mendanai channel.
  Future<BigInt> spendableOnchainBalanceSats() async {
    _ensureRunning();
    final balances = await _node!.listBalances();
    return balances.spendableOnchainBalanceSats;
  }

  /// Ringkasan saldo on-chain untuk kartu saldo Beranda: total
  /// dompet on-chain, porsi yang bisa dibelanjakan, dan dana yang
  /// masih terkunci jeda pengaman sesudah penutupan paksa (dengan
  /// tinggi blok terbukanya). Satu bacaan listBalances untuk
  /// semuanya, jadi angka-angka ini konsisten satu sama lain.
  /// Tanpa ringkasan ini, dana hasil penutupan channel tidak
  /// punya tempat yang terlihat di UI produksi — kartu saldo
  /// hanya menjumlahkan channel Lightning — sehingga mudah
  /// terlupakan walau frasa backup tersimpan.
  /// Sinkronkan dompet on-chain + Lightning ke keadaan rantai
  /// sekarang, tanpa menunggu interval latar (25 detik untuk
  /// on-chain). Dipanggil saat Dompet On-chain dibuka dan saat
  /// refresh manual ditekan, supaya refresh sungguhan
  /// menyinkronkan — bukan hanya membaca ulang data lokal yang
  /// bisa berumur puluhan detik (temuan NUX 2 Jan 2027).
  /// Gagal-diam: node belum jalan / electrs tidak terjangkau
  /// tidak melempar; pemanggil tetap membaca ulang nilai
  /// terakhir dan interval latar mencoba lagi sendiri.
  Future<void> syncWallets() {
    if (!_running || _node == null) return Future<void>.value();
    return _syncWalletsInFlight ??= () async {
      try {
        await _node!.syncWallets();
      } catch (_) {
        // Nilai terakhir tetap tampil; lihat doc di atas.
      } finally {
        _syncWalletsInFlight = null;
      }
    }();
  }

  Future<OnchainOverview> getOnchainOverview() async {
    _ensureRunning();
    // Daftar channel aktif dibutuhkan untuk membedakan tahap
    // penutupan pra-konfirmasi dari perkiraan channel terbuka
    // (bukti lab regtest 2 Jan 2027: sesudah force-close
    // disiarkan, channel hilang dari daftar tetapi saldonya
    // tetap ClaimableOnChannelClose sampai commitment masuk blok).
    final channels = await _node!.listChannels();
    return onchainOverviewFromBalances(
      await _node!.listBalances(),
      activeChannelIds: channels.map((c) => channelIdHex(c.channelId)).toSet(),
    );
  }

  /// Buat offer Bolt12 statis: nominal bebas (ditentukan pembayar)
  /// dan TANPA kedaluwarsa — satu string `lno1…` yang bisa dibayar
  /// berulang kali, fondasi kode bayar Mode Toko.
  ///
  /// SYARAT terbukti dari spike Bolt12 2 Nov 2026: pembuatan offer
  /// membutuhkan blinded path, dan blinded path membutuhkan minimal
  /// satu peer tersambung (di produksi peer itu LSP). Node tanpa
  /// peer melempar OfferCreationFailed — pemanggil wajib memeriksa
  /// [connectedPeerCount] dulu dan menunda pembuatan bila masih 0
  /// (lihat Bolt12OfferService), bukan membiarkan error ini tampil.
  Future<String> createStaticOffer({required String description}) async {
    _ensureRunning();
    final payment = await FfiNode.bolt12Payment(ptr: _node!);
    final offer = await payment.receiveVariableAmountUnsafe(
      description: description,
      expirySecs: null,
    );
    return offer.s;
  }

  /// Daftar channel node saat ini, apa adanya dari binding.
  Future<List<ChannelDetails>> listChannels() async {
    _ensureRunning();
    return await _node!.listChannels();
  }

  /// Tutup satu channel secara KERJA SAMA dengan lawannya:
  /// kedua node menyepakati transaksi penutup yang membagi
  /// saldo final — bagian pengguna mendarat di dompet on-chain
  /// internal node (alamat dari frasa yang sama) sesudah
  /// terkonfirmasi. Lawan harus terjangkau; bila tidak, panggilan
  /// ini gagal dan jalan lanjutnya adalah [forceCloseChannel].
  Future<void> closeChannel(ChannelDetails channel) async {
    _ensureRunning();
    await _node!.closeChannel(
      counterpartyNodeId: channel.counterpartyNodeId,
      userChannelId: channel.userChannelId,
    );
  }

  /// Tutup PAKSA satu channel secara sepihak: menyiarkan
  /// keadaan komitmen terakhir. Dana pengguna terkunci jeda
  /// pengaman (diukur dalam blok) sebelum bisa disapu ke dompet
  /// on-chain, dan biaya on-chain-nya lebih mahal daripada
  /// tutup kerja sama — pakai hanya bila tutup kerja sama tidak
  /// bisa (lawan tidak terjangkau / tidak kooperatif).
  Future<void> forceCloseChannel(ChannelDetails channel) async {
    _ensureRunning();
    await _node!.forceCloseChannel(
      counterpartyNodeId: channel.counterpartyNodeId,
      userChannelId: channel.userChannelId,
    );
  }

  /// Total kapasitas terima (msat) dari channel yang usable saat
  /// ini — plafon nominal yang masih bisa diterima lewat invoice
  /// biasa tanpa melahirkan channel baru.
  Future<BigInt> usableInboundCapacityMsat() async {
    return totalUsableInboundCapacityMsat(await listChannels());
  }

  /// Ruang terima channel usable TERBESAR (msat) — plafon satu
  /// pembayaran yang benar-benar bisa mendarat utuh. Total
  /// gabungan menyesatkan untuk nominal besar: pembayaran masuk
  /// lewat satu channel, bukan dibagi ke semua channel (kasus
  /// 18 Des 2026: total bisa diterima 1.250 NUX tetapi invoice
  /// 367,5 gagal NO_ROUTE karena channel yang ditunjuk route
  /// hint ruang terimanya nol). Pemilihan jalur invoice dan
  /// angka "Bisa diterima" memakai angka ini.
  Future<BigInt> largestUsableInboundCapacityMsat() async {
    return largestUsableInboundCapacityMsatOf(await listChannels());
  }

  /// Total kapasitas kirim (msat) dari channel yang usable saat
  /// ini — plafon nominal yang benar-benar bisa dikirim sekarang.
  /// Angka node ini sudah bersih dari cadangan pengaman channel,
  /// jadi inilah angka jujur untuk layar Kirim.
  Future<BigInt> usableOutboundCapacityMsat() async {
    return totalUsableOutboundCapacityMsat(await listChannels());
  }

  /// Kirim pembayaran invoice dan kembalikan ID pembayaran-nya.
  ///
  /// PERHATIAN: kembalian send() hanya berarti perintah kirim
  /// DITERIMA node — pembayaran belum tentu sampai. Hasil akhir
  /// (sukses/gagal) baru diketahui belakangan di catatan pembayaran;
  /// pantau lewat [waitForPaymentOutcome]. Menampilkan "berhasil"
  /// hanya dari send() adalah centang prematur.
  Future<PaymentId> payInvoice(String invoiceStr) async {
    _ensureRunning();
    await waitForLspConnected();
    final payment = await FfiNode.bolt11Payment(ptr: _node!);
    final invoice = Bolt11Invoice(signedRawInvoice: invoiceStr);
    return await payment.send(invoice: invoice);
  }

  /// Bayar offer Bolt12 bernominal TETAP (nominalnya tertulis di
  /// offer) dan kembalikan ID pembayaran-nya.
  ///
  /// PERHATIAN sama seperti [payInvoice]: kembalian hanya berarti
  /// perintah kirim DITERIMA node; hasil akhir dipantau lewat
  /// [waitForPaymentOutcome] — pembayaran offer tercatat di daftar
  /// pembayaran node dengan ID yang sama seperti pembayaran
  /// Bolt11 (jenisnya PaymentKind_Bolt12Offer), jadi penungguan
  /// hasil tidak butuh jalur khusus.
  ///
  /// String offer diparse node dari bentuk teksnya ([Offer.s]);
  /// string yang tidak sah ditolak node di sini. Memakai offer
  /// tanpa nominal pada jalur ini ditolak node (InvalidOffer) —
  /// pemanggil menentukan jalur dari info offer lebih dulu
  /// (lihat parseOfferInfo di utils/bolt12_info.dart).
  Future<PaymentId> payOffer(String offerStr) async {
    _ensureRunning();
    await waitForLspConnected();
    final payment = await FfiNode.bolt12Payment(ptr: _node!);
    return await payment.send(offer: Offer(s: offerStr));
  }

  /// Bayar offer Bolt12 TANPA nominal tetap (variable-amount,
  /// mis. Kode Bayar Statis) dengan nominal pilihan pembayar
  /// sebesar [amountMsat]. Pasangan [payOffer] — keterangan
  /// hasil akhir di sana berlaku sama.
  Future<PaymentId> payOfferUsingAmount(
    String offerStr,
    BigInt amountMsat,
  ) async {
    _ensureRunning();
    await waitForLspConnected();
    final payment = await FfiNode.bolt12Payment(ptr: _node!);
    return await payment.sendUsingAmount(
      offer: Offer(s: offerStr),
      amountMsat: amountMsat,
    );
  }

  /// Tunggu hasil akhir pembayaran [paymentId] dengan memeriksa
  /// catatan pembayaran node berkala.
  ///
  /// Mengembalikan status final (succeeded/failed) begitu terlihat,
  /// atau null bila sampai [timeout] statusnya masih pending —
  /// null BUKAN berarti gagal: pembayaran masih berjalan dan hasil
  /// akhirnya akan muncul di Riwayat. Polling catatan pembayaran
  /// (bukan antrean event) dipilih supaya tidak merebut event yang
  /// dibutuhkan layar Terima.
  Future<PaymentStatus?> waitForPaymentOutcome(
    PaymentId paymentId, {
    Duration timeout = const Duration(seconds: 60),
    Duration interval = const Duration(seconds: 2),
  }) async {
    _ensureRunning();
    final idHex = paymentIdHex(paymentId);
    final deadline = DateTime.now().add(timeout);
    while (true) {
      final payments = await listPayments();
      final status = findPaymentStatus(payments, idHex);
      if (status != null && status != PaymentStatus.pending) return status;
      if (!DateTime.now().add(interval).isBefore(deadline)) return null;
      await Future<void>.delayed(interval);
    }
  }

  Future<BigInt> getLightningBalance() async {
    _ensureRunning();
    // Saldo dihitung per channel pada presisi msat: kapasitas keluar
    // ditambah cadangan hukuman milik sendiri, yang memang bagian
    // dari saldo tetapi tidak bisa dibelanjakan. Total dari
    // listBalances berbasis sat utuh (dibulatkan ke bawah per
    // channel), sehingga sisa sub-sat — mis. 0,5 nusan dari invoice
    // 1,5 — hilang dari kartu saldo bila memakai total itu.
    // Konsekuensi yang disadari: HTLC keluar yang sedang terbang
    // belum terhitung sampai selesai/gagal, jadi angka ini bisa
    // tampil lebih rendah sesaat selama pembayaran berlangsung.
    // Perhatian satuan: unspendablePunishmentReserve dari binding
    // berdenominasi SAT (nusan utuh), sedangkan outboundCapacityMsat
    // berdenominasi msat — cadangan wajib dikonversi ke msat sebelum
    // dijumlahkan. Tanpa konversi, kartu saldo tampil 999 nusan
    // lebih rendah per channel bercadangan 1.000 (terverifikasi dari
    // rekonsiliasi riwayat testnet 2 Nov 2026).
    var total = BigInt.zero;
    for (final channel in await listChannels()) {
      total += countedChannelBalanceMsat(channel);
    }
    return total;
  }

  /// Rincian saldo Lightning per sumber channel: subtotal channel
  /// JIT (didanai LSP), subtotal channel self-funded ke LSP
  /// (didanai sendiri), dan subtotal channel langsung (antar-HP).
  /// Jumlah ketiganya selalu sama dengan [getLightningBalance].
  /// Rincian ini penting karena kemampuan belanja tidak melebur
  /// seperti angkanya: saat offline, hanya porsi channel langsung
  /// yang bisa bergerak, jadi kartu saldo yang hanya menampilkan
  /// total gabungan menyesatkan.
  Future<({BigInt jitMsat, BigInt selfFundedMsat, BigInt directMsat})>
  getLightningBalanceBreakdown() async {
    _ensureRunning();
    return splitBalanceBySource(await listChannels(), _lspNodeId ?? '');
  }

  /// Ambil seluruh riwayat pembayaran dari node, terbaru di depan.
  ///
  /// Binding tidak menjamin urutan, jadi hasil diurutkan menurun
  /// menurut latestUpdateTimestamp. Semua status ikut terbawa
  /// (termasuk menunggu/gagal) dan semua jenis pembayaran
  /// (Lightning + on-chain) — penyaringan tampilan urusan UI.
  Future<List<PaymentDetails>> listPayments() async {
    _ensureRunning();
    final payments = await _node!.listPayments();
    payments.sort(
      (a, b) => b.latestUpdateTimestamp.compareTo(a.latestUpdateTimestamp),
    );
    return payments;
  }

  /// Ambil satu event node dari antrean (non-blocking).
  ///
  /// Mengembalikan null bila antrean kosong. Dipakai layar Terima
  /// untuk menunggu event pembayaran masuk (Event.paymentReceived).
  ///
  /// Catatan: nextEvent() hanya mengintip (peek) — event yang sama akan
  /// terus dikembalikan sampai ditandai selesai lewat eventHandled().
  /// Karena itu setiap event yang terbaca langsung ditandai selesai di
  /// sini, supaya event berikutnya (mis. PaymentReceived) bisa maju.
  Future<Event?> pollNextEvent() async {
    _ensureRunning();
    final event = await _node!.nextEvent();
    if (event != null) {
      await _node!.eventHandled();
    }
    return event;
  }

  /// Probe untuk heartbeat mode offline: true hanya bila port
  /// peer LSP benar-benar menerima sambungan TCP. Resolusi DNS
  /// saja tidak cukup — DNS menjawab membuktikan internet hidup,
  /// bukan server LSP hidup (insiden 25 Des 2026: server LSP mati
  /// tetapi DNS + electrs hidup, heartbeat salah baca lalu boot
  /// ulang berputar splash → gagal → offline). Sambungan ditutup
  /// seketika; tidak ada byte Lightning yang dikirim.
  Future<bool> probeLspReachable() async {
    final host = _lspHost;
    final port = _lspPort;
    if (host == null || port == null) return false;
    Socket? socket;
    try {
      socket = await Socket.connect(
        host,
        port,
        timeout: const Duration(seconds: 5),
      );
      return true;
    } catch (_) {
      return false;
    } finally {
      socket?.destroy();
    }
  }

  Future<void> stop() async {
    if (_running && _node != null) {
      await _node!.stop();
      _running = false;
      _node = null;
      _ownNodeIdCache = null;
    }
  }

  void _ensureRunning() {
    if (!_running || _node == null) {
      throw StateError('Node belum diinisialisasi. Panggil init() dulu.');
    }
  }
}

/// Saldo satu channel yang dihitung ke kartu saldo, dalam msat:
/// kapasitas keluar ditambah porsi cadangan hukuman milik sendiri
/// (unspendablePunishmentReserve, berdenominasi sat, dikonversi ke
/// msat) yang benar-benar tertahan dari saldo channel ini.
///
/// Cadangan adalah syarat tercetak ("kelak wajib menyisakan
/// sekian"), bukan uang yang sedang dipegang: pada channel
/// bersaldo nol cadangan penuh akan tampil sebagai saldo hantu.
/// Tetapi membatasi cadangan sebatas kapasitas keluar menelan
/// saldo asli di bawah cadangan — terima JIT pertama 995 nusan
/// dengan cadangan 1.000 tampil nol di kartu (29 Des 2026).
///
/// Saldo lokal sebenarnya diturunkan dari nilai channel dikurangi
/// kapasitas masuk dan cadangan lawan; porsi cadangan yang
/// dihitung adalah selisih saldo lokal terhadap kapasitas keluar,
/// dibatasi cadangan tercetak. Channel nol tetap nol, saldo 995
/// tampil 995.
BigInt countedChannelBalanceMsat(ChannelDetails channel) {
  final outboundMsat = channel.outboundCapacityMsat;
  final reserveMsat =
      (channel.unspendablePunishmentReserve ?? BigInt.zero) * BigInt.from(1000);
  final localMsat =
      channel.channelValueSats * BigInt.from(1000) -
      channel.inboundCapacityMsat -
      channel.counterpartyUnspendablePunishmentReserve * BigInt.from(1000);
  var heldMsat = localMsat - outboundMsat;
  if (heldMsat < BigInt.zero) heldMsat = BigInt.zero;
  if (heldMsat > reserveMsat) heldMsat = reserveMsat;
  return outboundMsat + heldMsat;
}

/// Pisahkan total saldo channel menjadi tiga subtotal per sumber:
/// - jitMsat: channel ke node LSP [lspNodeIdHex] yang didanai LSP
///   (inbound — lahir dari invoice JIT).
/// - selfFundedMsat: channel ke node LSP yang didanai sendiri
///   (outbound — dibuka dari dompet on-chain sendiri).
/// - directMsat: channel langsung antar-HP (pihak seberang bukan
///   node LSP), apa pun arahnya — penerima channel langsung tetap
///   masuk sini, bukan ke JIT.
/// Pembedanya adalah [ChannelDetails.isOutbound], yang membedakan
/// siapa yang mendanai pembukaan channel. Per channel memakai
/// [countedChannelBalanceMsat], jadi subtotal mewarisi batas
/// cadangan yang sama dan jumlah ketiga subtotal selalu sama
/// dengan total kartu saldo.
({BigInt jitMsat, BigInt selfFundedMsat, BigInt directMsat})
splitBalanceBySource(
  List<ChannelDetails> channels,
  String lspNodeIdHex,
) {
  final lsp = lspNodeIdHex.toLowerCase();
  var jitMsat = BigInt.zero;
  var selfFundedMsat = BigInt.zero;
  var directMsat = BigInt.zero;
  for (final channel in channels) {
    final amount = countedChannelBalanceMsat(channel);
    if (channel.counterpartyNodeId.hex.toLowerCase() == lsp) {
      if (channel.isOutbound) {
        selfFundedMsat += amount;
      } else {
        jitMsat += amount;
      }
    } else {
      directMsat += amount;
    }
  }
  return (
    jitMsat: jitMsat,
    selfFundedMsat: selfFundedMsat,
    directMsat: directMsat,
  );
}

/// Ringkasan saldo on-chain dompet internal node (semua angka
/// dalam nusan utuh, kecuali tinggi blok):
/// - totalSats: seluruh saldo dompet on-chain.
/// - spendableSats: porsi yang bisa dibelanjakan saat ini
///   (total dikurangi cadangan anchor + dana belum terkonfirmasi).
/// - timelockSats: dana channel tertutup yang masih terkunci jeda
///   pengaman (belum menjadi UTXO dompet, jadi belum termasuk
///   di totalSats).
/// - timelockHeight: tinggi blok saat chunk terakhir dana
///   terkunci itu bisa diklaim; null bila tidak ada dana terkunci.
/// - closingSats: dana channel yang penutupannya sudah
///   disiarkan tetapi transaksi commitment-nya belum masuk
///   blok (tahap sebelum timelock mulai dihitung). Nominal
///   perkiraan sesudah fee commitment; belum termasuk di
///   totalSats dan belum bisa dibelanjakan.
typedef OnchainOverview = ({
  BigInt totalSats,
  BigInt spendableSats,
  BigInt timelockSats,
  int? timelockHeight,
  BigInt closingSats,
});

/// Bentuk hex ID channel — kunci pencocokan entri saldo ke
/// daftar channel aktif.
String channelIdHex(ChannelId id) =>
    id.data.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

/// Turunkan [OnchainOverview] dari satu bacaan [BalanceDetails].
/// Murni (tanpa node) supaya bisa diuji unit.
///
/// Baris timelock hanya menghitung entri
/// ClaimableAwaitingConfirmations bersumber tutup paksa atau HTLC:
/// - Entri tutup kerja sama (coopClose) DIKECUALIKAN — dananya
///   sudah berupa UTXO dompet dan sudah terhitung di
///   totalOnchainBalanceSats; memasukkannya akan menampilkan dana
///   yang sama dua kali selama ~6 blok sesudah penutupan.
/// - Entri ClaimableOnChannelClose dibedakan memakai
///   [activeChannelIds] (bukti lab regtest 2 Jan 2027, mining
///   ditahan): channel terbuka ada di daftar aktif dan entrinya
///   hanya perkiraan "seandainya ditutup paksa sekarang" —
///   tidak masuk, supaya tidak terhitung dua kali sebagai saldo
///   Lightning dan baris penutupan. Sesudah force-close
///   disiarkan, channel HILANG dari daftar aktif tetapi
///   entrinya tetap ClaimableOnChannelClose sampai commitment
///   masuk blok; entri yatim itulah tahap penutupan
///   pra-konfirmasi (closingSats). Tanpa daftar aktif (null)
///   tahap ini tidak bisa dibedakan, jadi tidak dihitung —
///   pemanggil produksi wajib menyerahkannya.
/// - Bila beberapa entri terkunci, jumlahnya dijumlah dan tinggi
///   yang dipakai adalah yang TERBESAR — saat chunk terakhir
///   terbuka, bukan yang pertama.
OnchainOverview onchainOverviewFromBalances(
  BalanceDetails balances, {
  Set<String>? activeChannelIds,
}) {
  var timelockSats = BigInt.zero;
  var closingSats = BigInt.zero;
  int? timelockHeight;
  for (final balance in balances.lightningBalances) {
    if (balance is LightningBalance_ClaimableOnChannelClose &&
        activeChannelIds != null &&
        !activeChannelIds.contains(channelIdHex(balance.channelId))) {
      closingSats += balance.amountSatoshis;
    }
    if (balance is LightningBalance_ClaimableAwaitingConfirmations) {
      if (balance.source == BalanceSource.coopClose) continue;
      timelockSats += balance.amountSatoshis;
      final height = balance.confirmationHeight;
      if (timelockHeight == null || height > timelockHeight) {
        timelockHeight = height;
      }
    }
  }
  return (
    totalSats: balances.totalOnchainBalanceSats,
    spendableSats: balances.spendableOnchainBalanceSats,
    timelockSats: timelockSats,
    timelockHeight: timelockHeight,
    closingSats: closingSats,
  );
}

/// Bentuk hex ID pembayaran. Pencocokan pembayaran antar-panggilan
/// memakai hex ini, bukan equality objek PaymentId, supaya tidak
/// bergantung pada identitas objek data di binding.
String paymentIdHex(PaymentId id) =>
    id.data.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

/// Bentuk hex payment hash — kunci tautan catatan pembayaran node
/// ke invoice tersimpan lokal (SavedInvoice.paymentHashHex).
String paymentHashHex(PaymentHash hash) =>
    hash.data.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

/// Status pembayaran ber-ID [idHex] dalam daftar [payments];
/// null bila catatannya belum muncul.
PaymentStatus? findPaymentStatus(List<PaymentDetails> payments, String idHex) {
  for (final p in payments) {
    if (paymentIdHex(p.id) == idHex) return p.status;
  }
  return null;
}

/// Payment hash (hex) pembayaran Bolt12 ber-ID [idHex] dalam
/// daftar [payments]; null bila catatannya belum muncul, bukan
/// pembayaran offer, atau hash-nya belum terbit (invoice dari
/// offer belum diambil node).
///
/// Dipakai layar Kirim untuk menautkan deskripsi offer sebagai
/// catatan riwayat: tidak seperti Bolt11 — yang hash-nya sudah
/// tertulis di invoice sebelum membayar — hash pembayaran offer
/// baru diketahui dari catatan node sesudah pembayaran berjalan.
String? findBolt12PaymentHashHex(List<PaymentDetails> payments, String idHex) {
  for (final p in payments) {
    if (paymentIdHex(p.id) != idHex) continue;
    final kind = p.kind;
    if (kind is PaymentKind_Bolt12Offer) {
      final hash = kind.hash;
      return hash == null ? null : paymentHashHex(hash);
    }
    return null;
  }
  return null;
}

/// Apakah invoice ber-payment-hash [hashHex] sudah LUNAS
/// menurut catatan pembayaran node: ada pembayaran MASUK berstatus
/// succeeded yang hash-nya sama.
///
/// Catatan node adalah sumber kebenaran yang sama dengan yang
/// dibaca daftar Riwayat, dan simpanan lokal invoice harus tunduk
/// padanya — bukan hanya pada jam kedaluwarsa lokal. Pembayaran
/// bisa tiba saat pengguna berada di layar lain, sehingga
/// penghapusan simpanan oleh pengawas event layar Terima (satu-
/// satunya pemicu penghapusan) tidak sempat berjalan; tanpa
/// rekonsiliasi ini invoice yang sudah lunas dipulihkan lagi
/// sebagai "belum dibayar" dan bertentangan dengan Riwayat.
bool invoiceAlreadyPaid(List<PaymentDetails> payments, String hashHex) {
  for (final p in payments) {
    if (p.direction != PaymentDirection.inbound) continue;
    if (p.status != PaymentStatus.succeeded) continue;
    final kind = p.kind;
    final String kindHashHex;
    if (kind is PaymentKind_Bolt11) {
      kindHashHex = paymentHashHex(kind.hash);
    } else if (kind is PaymentKind_Bolt11Jit) {
      kindHashHex = paymentHashHex(kind.hash);
    } else {
      continue;
    }
    if (kindHashHex == hashHex) return true;
  }
  return false;
}

/// Jalur pembuatan invoice untuk layar Terima.
enum ReceiveInvoiceRoute {
  /// Invoice Bolt11 biasa lewat channel yang sudah ada.
  regular,

  /// Invoice JIT: pembayaran yang datang sekaligus melahirkan
  /// channel baru.
  jit,

  /// Invoice tahan hold-SCID: seperti [regular], tetapi invoice
  /// membawa route hint ke hold-SCID LSP sehingga pembayaran yang
  /// tiba saat aplikasi tertutup ditahan LSP dan diteruskan saat
  /// aplikasi dibuka lagi (Fase 1). Tanpa channel baru, tanpa
  /// potongan fee JIT — penerima menerima utuh.
  hold,
}

/// Masa berlaku minimum invoice tahan (detik): 24 jam (keputusan
/// NUX 13 Des 2026 malam). Invoice tahan yang kedaluwarsa 1 jam
/// hanya menolong bila pengirim membayar dalam 1 jam sesudah
/// invoice dibuat; 24 jam memberi jendela bayar yang wajar sebelum
/// anggaran CLTV penahanan (~144 blok) mulai berjalan.
const int holdInvoiceMinExpirySecs = 86400;

/// Masa berlaku invoice tahan dari pilihan user [selectedSecs]:
/// pilihan yang lebih pendek dari 24 jam dinaikkan ke 24 jam,
/// pilihan yang lebih panjang (30 jam untuk invoice buyer
/// NuxP2P, 2 hari) dipertahankan apa adanya — menurunkannya ke
/// 24 jam akan mematahkan syarat minimum 26 jam gateway NuxP2P.
/// Layar Terima menampilkan masa berlaku hasil fungsi ini,
/// persis masa berlaku invoice yang sebenarnya dibuat.
int holdInvoiceExpirySecsFor(int selectedSecs) =>
    selectedSecs > holdInvoiceMinExpirySecs
        ? selectedSecs
        : holdInvoiceMinExpirySecs;

/// Total kapasitas terima (msat) dari channel yang usable.
///
/// Channel yang belum usable (belum channel-ready atau peer sedang
/// tidak tersambung) tidak dihitung: pembayaran tidak bisa
/// mendarat lewat channel seperti itu.
BigInt totalUsableInboundCapacityMsat(List<ChannelDetails> channels) {
  var total = BigInt.zero;
  for (final c in channels) {
    if (c.isUsable) total += c.inboundCapacityMsat;
  }
  return total;
}

/// Ruang terima (msat) SATU channel — kapasitas masuk yang
/// benar-benar bisa dipakai sekarang.
///
/// Pasangan per-channel [totalUsableInboundCapacityMsat]: channel
/// yang belum usable (belum channel-ready atau peer tidak
/// tersambung) memberi nol — pembayaran tidak bisa mendarat lewat
/// channel seperti itu. Dipakai baris "Ruang terima" kartu channel
/// Kelola Channel; jumlah semua kartu sama dengan angka
/// "Bisa diterima" layar Terima.
BigInt usableInboundCapacityMsatOf(ChannelDetails channel) =>
    channel.isUsable ? channel.inboundCapacityMsat : BigInt.zero;

/// Ruang terima channel usable terbesar (msat) — plafon satu
/// pembayaran utuh yang bisa mendarat lewat channel yang sudah
/// ada. Pasangan [totalUsableInboundCapacityMsat] untuk
/// keputusan per-pembayaran: total gabungan hanya benar untuk
/// banyak pembayaran kecil, bukan satu nominal besar.
BigInt largestUsableInboundCapacityMsatOf(
    List<ChannelDetails> channels) {
  var largest = BigInt.zero;
  for (final c in channels) {
    final inbound = usableInboundCapacityMsatOf(c);
    if (inbound > largest) largest = inbound;
  }
  return largest;
}

/// Cadangan pengaman (msat) yang benar-benar tertahan dari saldo
/// milik sendiri pada SATU channel.
///
/// Selisih [countedChannelBalanceMsat] dengan kapasitas keluar:
/// cadangan hanya dihitung sebatas kapasitas keluar channel itu,
/// jadi pada channel bersaldo nol cadangannya nol (bukan saldo
/// hantu) — definisi yang sama dengan cadangan
/// [peerChannelBalanceAndReserve]. Dipakai baris "Dicadangkan"
/// kartu channel Kelola Channel dan baris cadangan layar Kirim.
/// Tidak digating [ChannelDetails.isUsable]: cadangan adalah
/// bagian dari saldo, bukan kapasitas — channel yang peer-nya
/// sedang tidak tersambung tetap menahan cadangan yang sama.
///
/// Channel self-funded: binding tidak mengisi
/// unspendablePunishmentReserve (null), sehingga selisih di atas
/// nol dan baris "Dicadangkan" tidak pernah tampil padahal
/// kapasitas keluar sudah dipotong cadangan 1% (lapangan 2 Jan
/// 2027: channel 1.750 NUX saldo tampil 1.732,5 tanpa baris
/// cadangan, channel JIT 1 NUX menampilkannya). Untuk kasus itu
/// cadangan diturunkan dari saldo lokal sebenarnya (nilai channel
/// dikurangi kapasitas masuk dan cadangan lawan) dikurangi
/// kapasitas keluar, dibatasi rumus cadangan tercetak
/// max(1% kapasitas, 1.000 nusan) supaya HTLC yang sedang
/// berjalan tidak ikut terhitung sebagai cadangan.
///
/// Kapasitas masuk nol adalah kasus tepi turunan itu (QA build
/// 153, 3 Jan 2027: channel penuh 1.750 NUX ruang terima 0 tetap
/// tanpa baris cadangan, channel 250 NUX menampilkannya):
/// kapasitas masuk terpotong di nol bila saldo lawan di bawah
/// cadangan lawan, sehingga mengurangkan cadangan lawan penuh
/// mengecilkan saldo lokal turunan tepat sebesar cadangan itu
/// dan cadangan terhitung nol. Pada kapasitas masuk nol dan
/// kapasitas keluar positif, saldo lokal pasti melewati cadangan
/// penuh, jadi cadangan lawan tidak dikurangkan dan batas rumus
/// di bawah yang menentukan angka akhirnya.
BigInt channelReserveMsatOf(ChannelDetails channel) {
  final printed = countedChannelBalanceMsat(channel) -
      channel.outboundCapacityMsat;
  if (printed > BigInt.zero) return printed;
  final counterpartyReserveMsat =
      channel.inboundCapacityMsat == BigInt.zero &&
              channel.outboundCapacityMsat > BigInt.zero
          ? BigInt.zero
          : channel.counterpartyUnspendablePunishmentReserve *
              BigInt.from(1000);
  final localMsat = channel.channelValueSats * BigInt.from(1000) -
      channel.inboundCapacityMsat -
      counterpartyReserveMsat;
  var heldMsat = localMsat - channel.outboundCapacityMsat;
  if (heldMsat <= BigInt.zero) return BigInt.zero;
  final capMsat = channel.channelValueSats * BigInt.from(10);
  final floorMsat = BigInt.from(1000000);
  final limitMsat = capMsat > floorMsat ? capMsat : floorMsat;
  if (heldMsat > limitMsat) heldMsat = limitMsat;
  return heldMsat;
}

/// Total kapasitas kirim (msat) dari channel yang usable.
///
/// Pasangan [totalUsableInboundCapacityMsat] untuk arah keluar.
/// Kapasitas keluar dari node SUDAH mengeluarkan cadangan pengaman
/// channel dan pembayaran yang sedang berjalan, jadi jumlah inilah
/// batas kirim yang sesungguhnya — bukan saldo penuh.
BigInt totalUsableOutboundCapacityMsat(List<ChannelDetails> channels) {
  var total = BigInt.zero;
  for (final c in channels) {
    if (c.isUsable) total += c.outboundCapacityMsat;
  }
  return total;
}

/// Kapasitas kirim (msat) hanya dari channel usable yang pihak
/// seberangnya adalah [peerNodeIdHex] — varian
/// [totalUsableOutboundCapacityMsat] yang dibatasi satu peer.
/// Semantiknya persis sama (kapasitas keluar node sudah bersih
/// dari cadangan pengaman channel, jadi TIDAK ada pengurangan
/// cadangan lagi di sini), hanya cakupannya yang dipersempit.
/// Dipakai plafon kirim Mode Offline dan pemeriksaan pra-bayar
/// sadar-konteks layar Kirim: saat offline, hanya channel ke
/// perangkat tertaut yang bisa dipakai, jadi angka gabungan yang
/// ikut menghitung channel LSP menjadi janji kosong (temuan
/// lapangan 13 Nov 2026). Perbandingan ID tidak peka huruf
/// besar/kecil; peer null berarti tidak ada yang cocok (nol).
BigInt usableOutboundCapacityToPeer(
  List<ChannelDetails> channels,
  String? peerNodeIdHex,
) {
  if (peerNodeIdHex == null) return BigInt.zero;
  final peer = peerNodeIdHex.toLowerCase();
  var total = BigInt.zero;
  for (final c in channels) {
    if (c.isUsable && c.counterpartyNodeId.hex.toLowerCase() == peer) {
      total += c.outboundCapacityMsat;
    }
  }
  return total;
}

/// Saldo + cadangan tertahan (msat) dari channel usable yang
/// pihak seberangnya adalah [peerNodeIdHex] — pasangan angka
/// kotak batas peer layar Kirim: saldo adalah jumlah
/// [countedChannelBalanceMsat] per channel (kapasitas keluar +
/// cadangan sebatas saldo channel), cadangan adalah selisih
/// saldo dengan kapasitas keluar. Cadangan yang tampil dengan
/// begitu HANYA yang benar-benar tertahan dari saldo milik
/// sendiri: pada channel bersaldo nol (seluruhnya didanai pihak
/// seberang) cadangan penuh TIDAK tampil sebagai uang yang
/// ditahan — sama seperti batas kartu saldo. Peer null berarti
/// tidak ada yang cocok (nol, nol).
({BigInt balanceMsat, BigInt reserveMsat}) peerChannelBalanceAndReserve(
  List<ChannelDetails> channels,
  String? peerNodeIdHex,
) {
  if (peerNodeIdHex == null) {
    return (balanceMsat: BigInt.zero, reserveMsat: BigInt.zero);
  }
  final peer = peerNodeIdHex.toLowerCase();
  var balance = BigInt.zero;
  var outbound = BigInt.zero;
  for (final c in channels) {
    if (c.isUsable && c.counterpartyNodeId.hex.toLowerCase() == peer) {
      balance += countedChannelBalanceMsat(c);
      outbound += c.outboundCapacityMsat;
    }
  }
  return (balanceMsat: balance, reserveMsat: balance - outbound);
}

/// Hasil pemeriksaan pra-bayar layar Kirim.
enum SendCheck {
  /// Nominal bisa dicoba dibayar — keputusan akhir tetap di node.
  ok,

  /// Nominal melewati saldo: memang tidak cukup, titik.
  insufficientBalance,

  /// Saldo terlihat cukup tetapi nominal melewati kapasitas kirim:
  /// selisihnya tertahan sebagai cadangan pengaman channel.
  reserveHeld,

  /// Nominal muat di saldo dan kapasitas kirim gabungan, tetapi
  /// melewati kapasitas kirim ke peer yang sedang tertaut dalam
  /// sesi offline ([evaluateSend] dipanggil dengan
  /// [scopedUsableOutboundMsat]) — satu-satunya jalur yang bisa
  /// dipakai saat itu. Bukan soal cadangan (cadangan sudah
  /// dikeluarkan dari kedua angka), melainkan soal jangkauan.
  peerLimit,
}

/// Periksa nominal invoice terhadap saldo & kapasitas kirim
/// SEBELUM pembayaran dicoba (keputusan NUX 31 Okt 2026).
///
/// Latarnya temuan RouteNotFound 31 Okt: dompet bersaldo 995 nusan
/// gagal mengirim 500 berulang kali dan aplikasi hanya berkata
/// "gagal" sesudah mencoba — padahal batas kirimnya memang 0,
/// karena dari saldo selalu disisakan cadangan pengaman channel
/// (di jaringan ini 1.000 nusan untuk channel 25.000). Layar harus
/// berkata benar sebelum kejadian: nominal di atas saldo =
/// [SendCheck.insufficientBalance]; nominal yang muat di saldo
/// tetapi tidak di kapasitas kirim = [SendCheck.reserveHeld],
/// dengan penjelasan bahwa cadangannya bukan potongan.
///
/// Tanpa channel usable, kapasitas kirim tidak bisa dinilai
/// (penyebabnya bisa koneksi, bukan cadangan) → pemeriksaan
/// cadangan dilewati dan node yang memutuskan seperti sebelumnya.
///
/// [scopedUsableOutboundMsat] (opsional) adalah kapasitas kirim
/// yang dipersempit ke satu peer — dipakai layar Kirim saat sesi
/// offline aktif dan peer tertaut adalah satu-satunya peer yang
/// tersambung. Bila diisi, nominal yang muat di angka gabungan
/// tetapi melewati angka lingkup ini menghasilkan
/// [SendCheck.peerLimit]. Urutannya penting: saldo dulu, lalu
/// cadangan (angka gabungan), lalu batas peer — angka lingkup
/// selalu lebih kecil atau sama dengan angka gabungan, jadi
/// cadangan didahulukan bila keduanya terlampaui. Null berarti
/// tidak ada pembatasan (perilaku lama).
SendCheck evaluateSend({
  required BigInt amountMsat,
  required BigInt balanceMsat,
  required BigInt usableOutboundMsat,
  required bool hasUsableChannel,
  BigInt? scopedUsableOutboundMsat,
}) {
  if (amountMsat > balanceMsat) return SendCheck.insufficientBalance;
  if (hasUsableChannel && amountMsat > usableOutboundMsat) {
    return SendCheck.reserveHeld;
  }
  if (scopedUsableOutboundMsat != null &&
      amountMsat > scopedUsableOutboundMsat) {
    return SendCheck.peerLimit;
  }
  return SendCheck.ok;
}

/// Pilih jalur pembuatan invoice Terima ("Jalur 1", keputusan NUX
/// 30 Okt 2026): nominal konkret yang muat dalam kapasitas terima
/// channel yang sudah ada memakai invoice biasa — dompet yang
/// jalurnya sudah jadi bisa menerima berapa pun, termasuk di bawah
/// minimum kelahiran JIT (1.000 nusan). Invoice JIT hanya bila
/// kapasitas tidak cukup (jalur memang harus lahir) atau nominal
/// tidak ditentukan (amountless mempertahankan perilaku lama;
/// invoice tahan juga wajib nominal).
///
/// Sejak 13 Des 2026 malam jalur biasa itu adalah invoice TAHAN
/// hold-SCID bila [holdScidAvailable] — hold-SCID berhasil diambil
/// segar dari mesin sewa LSP resmi. Gagal ambil SCID (404/503/
/// jaringan/custom LSP) berarti [holdScidAvailable] false dan
/// jalurnya jatuh ke invoice biasa seperti sebelumnya: terima
/// tidak boleh gagal hanya karena perlindungan offline tidak
/// tersedia, dan layar tidak menjanjikan perlindungan itu.
/// Konteks offline/jembatan tidak lewat fungsi ini — pemanggil
/// memaksa invoice biasa (lihat receiveIsOfflineContext).
ReceiveInvoiceRoute chooseReceiveInvoiceRoute({
  required BigInt? amountMsat,
  required BigInt usableInboundCapacityMsat,
  bool holdScidAvailable = false,
}) {
  if (amountMsat == null) return ReceiveInvoiceRoute.jit;
  if (usableInboundCapacityMsat < amountMsat) {
    return ReceiveInvoiceRoute.jit;
  }
  return holdScidAvailable
      ? ReceiveInvoiceRoute.hold
      : ReceiveInvoiceRoute.regular;
}

/// Apakah nominal [amountMsat] melebihi ruang terima
/// [receivableMsat] — bahan peringatan layar Terima sebelum
/// invoice dibuat (kasus 3 Des 2026: user awam membuat invoice
/// 15.000 nusan padahal ruang terimanya tinggal ~7.000, dan
/// pembayaran gagal di LSP tanpa penjelasan). True hanya bila
/// kedua angka diketahui dan nominal lebih besar; null di
/// salah satu sisi berarti "belum terukur" — layar diam saja,
/// bukan menebak. Angka yang sama dipakai pemilihan jalur di
/// [chooseReceiveInvoiceRoute], jadi peringatan dan jalur
/// selalu sepakat tentang ruang yang tersedia.
bool receiveExceedsReceivable({
  required BigInt? amountMsat,
  required BigInt? receivableMsat,
}) {
  if (amountMsat == null || receivableMsat == null) return false;
  return amountMsat > receivableMsat;
}

/// Gerbang Kode Bayar Statis (offer Bolt12) di layar Terima:
/// kode hanya bisa dibayar bila node punya kapasitas terima
/// usable. Invoice yang diterbitkan untuk sebuah offer menyusun
/// jalur bayarnya dari channel masuk yang sudah ada, dan Bolt12
/// tidak punya mekanisme melahirkan channel seperti invoice
/// JIT — tanpa ruang terima, kode yang dibagikan pasti gagal
/// di sisi pembayar, jadi panelnya dinonaktifkan sampai ruang
/// itu ada.
///
/// Saklarnya mengikuti RUANG, bukan sejarah: jenis channel
/// tidak relevan (JIT, self-funded, atau langsung — yang
/// dihitung kapasitas terima usable-nya, sensor yang sama
/// dengan pemilihan jalur invoice di [chooseReceiveInvoiceRoute]).
bool staticCodeIsActive({
  required BigInt usableInboundCapacityMsat,
}) =>
    usableInboundCapacityMsat > BigInt.zero;

/// Konteks Terima offline: benar bila sesi berjalan dari boot
/// offline ([bootedOffline] — node dibangun tanpa LSPS2 sama
/// sekali) atau perangkat jembatan offline sedang BENAR-BENAR
/// tertaut ([bridgeLinked] — lawan bicara adalah perangkat di
/// sebelah lewat channel langsung).
///
/// Niat sesi saja (OfflineBridgeService.sessionActive) TIDAK
/// cukup: niat itu disimpan dan dipulihkan tiap aplikasi dibuka,
/// dan hanya mati lewat tombol stop eksplisit — niat yang
/// tertinggal memaksa semua invoice jadi biasa dan melewati
/// lantai JIT padahal HP online (terbukti lapangan 3 Des 2026:
/// sesi Mode Offline ON tanpa peer, invoice 15.000 dan 4.000
/// gagal padahal ruang ~7.000 lalu ~2.000; sesudah sesi di-stop,
/// 4.000 masuk lewat JIT, bersih 3.980). Tanpa tautan, tidak ada
/// perangkat offline yang bisa dibayar/dibayari, jadi konteks
/// offline tidak berlaku. Pola yang sama sudah dipakai layar
/// Kirim (offline-linked menuntut sessionActive DAN isLinked).
///
/// Pada konteks ini layar Terima memaksa invoice Bolt11 biasa
/// dan menyembunyikan Kode Bayar Statis (offer Bolt12): invoice
/// JIT tidak bisa lahir tanpa LSP yang terjangkau, dan invoice
/// yang lahir dari offer Bolt12 menyusun jalur buta masuknya
/// lewat LSP dari peta jaringan publik — tidak terjangkau oleh
/// pembayar di sebelah yang hanya terhubung lewat channel
/// langsung (kegagalan terbukti lapangan: offer satu HP tidak
/// bisa dibayar HP sebelahnya saat keduanya offline). Invoice
/// Bolt11 biasa membawa petunjuk rute ke channel langsungnya
/// sendiri dan sudah terbukti mengalir dua arah saat offline.
/// Ini mitigasi tingkat aplikasi; perbaikan akarnya adalah
/// mode Bolt12 dua-mode di tingkat LDK.
bool receiveIsOfflineContext({
  required bool bootedOffline,
  required bool bridgeLinked,
}) =>
    bootedOffline || bridgeLinked;
