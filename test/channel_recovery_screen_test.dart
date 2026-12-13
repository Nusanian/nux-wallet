import 'dart:convert';

import 'package:bip39/bip39.dart' as bip39;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/screens/channel_recovery_screen.dart';
import 'package:nux_wallet/services/channel_recovery_service.dart';
import 'package:nux_wallet/services/node_key.dart';
import 'package:nux_wallet/services/recovery_sweep.dart';
import 'package:nux_wallet/theme.dart';

final _seed = bip39.mnemonicToSeed(
  'legal winner thank year wave sausage worth useful legal winner '
  'thank yellow',
);

ChannelRecoveryService _service({bool spent = false}) {
  final client = MockClient((req) async {
    if (req.url.path.endsWith('/status-output')) {
      return http.Response(
        jsonEncode({'ok': true, 'terpakai': spent, 'tx_pemakai': null}),
        200,
      );
    }
    if (req.url.path.endsWith('/siarkan-tx')) {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final parsed = parseRawTx(body['tx_hex'] as String);
      return http.Response(jsonEncode({'ok': true, 'txid': parsed.txid}), 200);
    }
    return http.Response(jsonEncode({'ok': true, 'channels': []}), 200);
  });
  return ChannelRecoveryService(
    client: client,
    seedBytes: _seed,
    nodeSecretKey: deriveNodeSecretKey(_seed),
    hasPhrase: true,
    isOfficialLsp: true,
    baseUrlOverride: 'https://contoh.test/sewa',
  );
}

OrphanChannel _readyChannel() {
  return OrphanChannel(
    channelId: 'ab' * 32,
    fundingTxid: 'cd' * 32,
    fundingVout: 0,
    serverBalanceNusan: 4750000,
    serverStatus: 'tertutup',
    closingTxid:
        'e318d4d84f744cd86449f6bbd838648bf2bdd3852b6b38461623f2b514b6f46f',
    state: RecoveryChannelState.ready,
    outputVout: 1,
    outputValueNusan: 4749276,
    matchedKey: deriveRecoveryKey(_seed, 74),
    matchedKind: RecoveryScriptKind.p2wpkh,
  );
}

Future<void> _pump(
  WidgetTester tester, {
  List<OrphanChannel>? initial,
  bool legacy = false,
  bool official = true,
}) async {
  tester.view.physicalSize = const Size(1200, 3000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      locale: const Locale('id'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ChannelRecoveryScreen(
        recoveryService: _service(),
        nodeIdLoader: () async => '02${'aa' * 32}',
        destAddressLoader: () async =>
            'bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t4',
        legacyWallet: legacy,
        isOfficialLsp: official,
        initialChannels: initial,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('siap dipulihkan: rincian + konfirmasi + disiarkan', (
    tester,
  ) async {
    await _pump(tester, initial: [_readyChannel()]);
    expect(find.textContaining('Siap dipulihkan'), findsOneWidget);
    expect(find.text('Pulihkan Sekarang'), findsOneWidget);
    await tester.tap(find.text('Pulihkan Sekarang'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Pulihkan saldo channel?'), findsOneWidget);
    await tester.tap(find.text('Ya, Pulihkan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('sudah disiarkan'), findsOneWidget);
  });

  testWidgets('tidak ditemukan + anti-penipuan tampil', (tester) async {
    await _pump(tester, initial: const []);
    expect(find.textContaining('Tidak ditemukan'), findsOneWidget);
    expect(
      find.textContaining('tidak akan pernah meminta frasa'),
      findsOneWidget,
    );
  });

  testWidgets('legacy + LSP kustom jujur', (tester) async {
    await _pump(tester, legacy: true);
    expect(find.textContaining('tidak punya frasa backup'), findsOneWidget);
    await _pump(tester, official: false);
    expect(find.textContaining('LSP resmi KMKS'), findsOneWidget);
  });

  testWidgets('menunggu konfirmasi jaringan', (tester) async {
    final waiting = _readyChannel().copyWith(
      state: RecoveryChannelState.waitingConfirmation,
    );
    await _pump(tester, initial: [waiting]);
    expect(find.textContaining('Menunggu konfirmasi jaringan'), findsOneWidget);
    expect(find.text('Pulihkan Sekarang'), findsNothing);
  });
}
