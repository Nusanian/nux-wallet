/// Konfigurasi koneksi ke LSP Nusacoin (MVP) — VARIAN MAINNET.
///
/// File ini adalah pengganti drop-in untuk lib/config.dart pada build
/// mainnet: nama class dan field sama persis dengan varian testnet
/// di main, hanya nilainya yang beda.
/// (Model aplikasi saat ini: satu config per build — lihat REPORT.md.)
class AppConfig {
  /// Alamat P2P node LSP, format "host:port" (subdomain, DNS-only).
  static const String lspAddress = 'lsp.taobot.org:9739';

  /// Public key (node id) node LSP — server mainnet di VPS
  /// (stabil, diturunkan dari seed.bin mainnet yang persisten sejak
  /// 22 Okt 2026; node_id terpanen dari start live 23 Okt 2026).
  static const String lspNodeId =
      '02a3c442a933b1f0a630d56151e84a19f17b662541b2e305a3878b8255c572981a';

  /// Token akses LSPS2 (bLIP-52) yang dibagikan operator.
  /// Placeholder — diisi workflow dari secret LSP_TOKEN_MAINNET
  /// saat build mainnet berjalan; nilai asli tidak pernah ditulis
  /// di repo.
  static const String lspToken = 'ISI_TOKEN_LSP_MAINNET';

  /// URL server Electrum (electrs) untuk chain data.
  static const String electrumUrl = 'tcp://lsp.taobot.org:50009';

  /// URL berkas registri direktori toko untuk tab Jelajah — satu berkas
  /// JSON statis terkurasi tim (pola yang sama dengan berkas fallback
  /// OTA PUNDI: tanpa server khusus, tanpa akun, tanpa pelacakan).
  /// Nilai ini adalah pola aset rilis repo ini; lokasi hosting final
  /// adalah keputusan tim — menggantinya cukup mengubah konstanta ini.
  static const String jelajahRegistryUrl =
      'https://github.com/Nusanian/nux-wallet/releases/download/Data/jelajah-registry.json';

  /// Ticker publik CoinPaprika — kuotasi LANGSUNG NUX/IDR untuk
  /// seksi Info Pasar tab Jelajah, satu panggilan. Menggantikan dua
  /// hop lama (candle qutrade NUX/USDT + kurs Indodax USDT/IDR):
  /// satu sumber lebih sedikit untuk gagal, dan harga rupiah tidak
  /// lagi bergantung pada kurs konversi. Kuotasi NUX/USDT
  /// CoinPaprika menjawab HTTP 400 — selalu pakai kuotasi IDR
  /// langsung ini, tanpa kunci API.
  static const String coinpaprikaTickerUrl =
      'https://api.coinpaprika.com/v1/tickers/nux-nusacoin?quotes=IDR';

  /// Basis REST electrs publik milik tim — statistik jaringan ringan
  /// (tinggi blok terkini) untuk tab Jelajah.
  /// MAINNET: apinux. Jangan apinuxtest (itu electrs testnet).
  static const String electrsRestBase = 'https://apinux.taobot.org';

  /// true = testnet Nusacoin, false = mainnet (Network.nusacoin).
  static const bool isTestnet = false;

  /// true kalau [lspNodeId] sudah diisi nilai aslinya.
  static bool get lspConfigured =>
      lspNodeId.isNotEmpty && lspNodeId != 'GANTI_DENGAN_NODE_ID_LSP';
}
