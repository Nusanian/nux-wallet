import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ldk_node/src/generated/api/types.dart';
import 'package:ldk_node/src/generated/lib.dart';
import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/screens/move_phone_screen.dart';
import 'package:nux_wallet/services/channel_safety.dart';
import 'package:nux_wallet/services/lsp_service.dart';
import 'package:nux_wallet/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _nodeId =
    '02aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _peerId =
    '035d4490410d765e327bd33bcaaa0db8bc1b0ea7ca0f8df7e9db8d9279b16683b0';

ChannelDetails _channel({
  int outboundMsat = 24000000000,
  int userIdFill = 1,
  bool ready = true,
  bool usable = true,
}) {
  return ChannelDetails(
    channelId: ChannelId(
      data: U8Array32(Uint8List.fromList(List.filled(32, userIdFill))),
    ),
    counterpartyNodeId: const PublicKey(hex: _peerId),
    channelValueSats: BigInt.from(25000000),
    userChannelId: UserChannelId(
      data: Uint8List.fromList(List.filled(16, userIdFill)),
    ),
    fundingTxo: null,
    confirmations: 6,
    confirmationsRequired: 6,
    feerateSatPer1000Weight: 1000,
    outboundCapacityMsat: BigInt.from(outboundMsat),
    inboundCapacityMsat: BigInt.from(1000000),
    isOutbound: true,
    isChannelReady: ready,
    isUsable: usable,
    unspendablePunishmentReserve: null,
    counterpartyUnspendablePunishmentReserve: BigInt.from(1000),
    nextOutboundHtlcLimitMsat: BigInt.zero,
    nextOutboundHtlcMinimumMsat: BigInt.zero,
    inboundHtlcMinimumMsat: BigInt.from(1000),
    config: ChannelConfig(
      forwardingFeeProportionalMillionths: 0,
      forwardingFeeBaseMsat: 0,
      cltvExpiryDelta: 72,
      maxDustHtlcExposure: MaxDustHTLCExposure_FeeRateMultiplier(
        BigInt.from(1000),
      ),
      forceCloseAvoidanceMaxFeeSatoshis: BigInt.from(1000),
      acceptUnderpayingHtlcs: false,
    ),
  );
}

class _FakeLspService extends LspService {
  List<ChannelDetails> channels;
  OnchainOverview overview;
  bool running;
  final List<ChannelDetails> closedChannels = [];

  _FakeLspService({
    List<ChannelDetails> channels = const [],
    OnchainOverview? overview,
    this.running = true,
  }) : channels = List.of(channels),
       overview =
           overview ??
           (
             totalSats: BigInt.zero,
             spendableSats: BigInt.zero,
             timelockSats: BigInt.zero,
             closingSats: BigInt.zero,
             timelockHeight: null,
           );

  @override
  bool get isRunning => running;

  @override
  Future<List<ChannelDetails>> listChannels() async => List.of(channels);

  @override
  Future<OnchainOverview> getOnchainOverview() async => overview;

  @override
  Future<String> ownNodeId() async => _nodeId;

  /// Tutup kerja sama berhasil dan channel meninggalkan
  /// daftar node (handshake selesai).
  @override
  Future<void> closeChannel(ChannelDetails channel) async {
    closedChannels.add(channel);
    channels.remove(channel);
  }
}

/// Pompa manual: layar menyegarkan keadaan tiap 5 detik, jadi
/// pumpAndSettle tidak pernah selesai.
Future<void> _pumpManual(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _pumpScreen(
  WidgetTester tester, {
  required _FakeLspService service,
  Map<String, Object> prefs = const {},
  List<String>? mnemonicWords = const ['abandon'],
  bool legacyWallet = false,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  tester.view.physicalSize = const Size(1200, 3600);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      locale: const Locale('id'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MovePhoneScreen(
        lspService: service,
        mnemonicWords: mnemonicWords,
        legacyWallet: legacyWallet,
      ),
    ),
  );
  await _pumpManual(tester);
}

/// Lepas layar supaya timer poll 5 detik berhenti.
Future<void> _dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
}

void main() {
  testWidgets('nol channel + frasa terverifikasi: aman, pengingat padam', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      service: _FakeLspService(),
      prefs: {
        'channel_safety_phrase_verified_node_v1': _nodeId,
        'channel_safety_move_in_progress_v1': true,
      },
    );

    expect(find.text('Tidak ada channel terbuka.'), findsOneWidget);
    expect(find.text('Semua dana sudah di dompet on-chain.'), findsOneWidget);
    expect(find.text('Frasa sudah diverifikasi di HP ini.'), findsOneWidget);
    expect(
      find.textContaining('sekarang silakan pasang ELNUX di HP baru'),
      findsOneWidget,
    );
    expect(await ChannelSafetyStore().moveInProgress(), isFalse);
    await _dispose(tester);
  });

  testWidgets('tutup satu channel: konfirmasi dulu, pengingat menyala', (
    tester,
  ) async {
    final service = _FakeLspService(channels: [_channel()]);
    await _pumpScreen(tester, service: service);

    expect(find.text('Saldo kamu 24.000.000 nusan'), findsOneWidget);
    expect(find.text('Siap'), findsOneWidget);
    expect(find.text('Tutup Semua Channel'), findsNothing);

    await tester.tap(find.text('Tutup Channel'));
    await _pumpManual(tester);
    expect(find.text('Tutup channel ini?'), findsOneWidget);
    expect(find.textContaining('24.000.000 nusan'), findsWidgets);
    // Belum ada yang ditutup sebelum konfirmasi.
    expect(service.closedChannels, isEmpty);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Tutup Channel'),
      ),
    );
    await _pumpManual(tester);

    expect(service.closedChannels, hasLength(1));
    expect(find.text('Tidak ada channel terbuka.'), findsOneWidget);
    // Frasa belum diverifikasi: belum aman.
    expect(find.text('Lihat & Verifikasi Frasa'), findsOneWidget);
    expect(
      find.text('Selesai bila semua langkah di atas beres.'),
      findsOneWidget,
    );
    expect(await ChannelSafetyStore().moveInProgress(), isTrue);
    await _dispose(tester);
  });

  testWidgets('tutup semua: dua channel, satu konfirmasi', (tester) async {
    final service = _FakeLspService(
      channels: [
        _channel(userIdFill: 1),
        _channel(userIdFill: 2, outboundMsat: 10000000000),
      ],
    );
    await _pumpScreen(tester, service: service);

    await tester.tap(find.text('Tutup Semua Channel'));
    await _pumpManual(tester);
    expect(find.text('Tutup semua channel?'), findsOneWidget);
    expect(
      find.textContaining(
        'Sebanyak 2 channel dengan total saldo '
        '34.000.000 nusan',
      ),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Tutup Channel'),
      ),
    );
    await _pumpManual(tester);

    expect(service.closedChannels, hasLength(2));
    expect(find.text('Tidak ada channel terbuka.'), findsOneWidget);
    expect(await ChannelSafetyStore().moveInProgress(), isTrue);
    await _dispose(tester);
  });

  testWidgets('jeda pengaman belum selesai: belum aman, pengingat menyala', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      service: _FakeLspService(
        overview: (
          totalSats: BigInt.zero,
          spendableSats: BigInt.zero,
          timelockSats: BigInt.from(5000000),
          closingSats: BigInt.zero,
          timelockHeight: 74000,
        ),
      ),
      prefs: {'channel_safety_phrase_verified_node_v1': _nodeId},
    );

    expect(find.textContaining('blok ditambang terjadwal'), findsOneWidget);
    expect(
      find.textContaining(
        'Masih terkunci jeda pengaman: 5.000.000 nusan '
        '(sekitar blok 74000)',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Selesai bila semua langkah di atas beres.'),
      findsOneWidget,
    );
    expect(await ChannelSafetyStore().moveInProgress(), isTrue);
    await _dispose(tester);
  });

  testWidgets('legacy: langkah frasa tidak bisa selesai di sini', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      service: _FakeLspService(),
      mnemonicWords: null,
      legacyWallet: true,
    );

    expect(find.textContaining('Dompet ini tidak punya frasa'), findsOneWidget);
    expect(find.text('Lihat & Verifikasi Frasa'), findsNothing);
    expect(
      find.text('Selesai bila semua langkah di atas beres.'),
      findsOneWidget,
    );
    await _dispose(tester);
  });

  testWidgets('node belum jalan: keadaan jujur, bukan checklist palsu', (
    tester,
  ) async {
    await _pumpScreen(tester, service: _FakeLspService(running: false));

    expect(find.textContaining('Node belum jalan'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(find.text('Tutup semua channel'), findsNothing);
    await _dispose(tester);
  });
}
