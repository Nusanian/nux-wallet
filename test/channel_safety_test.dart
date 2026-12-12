import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/services/channel_safety.dart';
import 'package:nux_wallet/theme.dart';
import 'package:nux_wallet/widgets/big_channel_education_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('restoreWarningKind', () {
    test('saldo tidak terbaca diperlakukan berisiko', () {
      expect(restoreWarningKind(null), RestoreWarningKind.unknownRisk);
    });

    test('saldo nol terbaca adalah dialog ringan', () {
      expect(restoreWarningKind(BigInt.zero), RestoreWarningKind.light);
    });

    test('saldo di atas nol meminta angka persis + centang', () {
      expect(restoreWarningKind(BigInt.one), RestoreWarningKind.exactAmount);
      // 1.750 NUX dalam msat.
      expect(
        restoreWarningKind(BigInt.from(1750) * BigInt.from(100000000000)),
        RestoreWarningKind.exactAmount,
      );
    });
  });

  group('edukasi channel besar pertama', () {
    test('ambang tepat 100 NUX', () {
      // 100 NUX = 10.000.000.000 nusan = 10^13 msat.
      expect(
        bigChannelEducationThresholdMsat,
        BigInt.from(10000000000) * BigInt.from(1000),
      );
    });

    test('di bawah ambang tidak tampil', () {
      expect(
        shouldShowBigChannelEducation(
          balanceMsat: bigChannelEducationThresholdMsat - BigInt.one,
          alreadyShown: false,
        ),
        isFalse,
      );
    });

    test('tepat di ambang tampil', () {
      expect(
        shouldShowBigChannelEducation(
          balanceMsat: bigChannelEducationThresholdMsat,
          alreadyShown: false,
        ),
        isTrue,
      );
    });

    test('sudah pernah tampil tidak mengulang', () {
      expect(
        shouldShowBigChannelEducation(
          balanceMsat: bigChannelEducationThresholdMsat * BigInt.from(10),
          alreadyShown: true,
        ),
        isFalse,
      );
    });

    test('saldo belum terbaca tidak memicu', () {
      expect(
        shouldShowBigChannelEducation(balanceMsat: null, alreadyShown: false),
        isFalse,
      );
    });
  });

  group('movePhoneStatus', () {
    test('channel masih terbuka: belum ada langkah selesai', () {
      final s = movePhoneStatus(
        channelCount: 1,
        timelockSats: BigInt.zero,
        phraseVerified: true,
        legacyWallet: false,
      );
      expect(s.channelsDone, isFalse);
      expect(s.waitingDone, isFalse);
      expect(s.phraseDone, isTrue);
      expect(s.allDone, isFalse);
    });

    test('channel nol tapi jeda pengaman belum selesai', () {
      final s = movePhoneStatus(
        channelCount: 0,
        timelockSats: BigInt.from(5000),
        phraseVerified: true,
        legacyWallet: false,
      );
      expect(s.channelsDone, isTrue);
      expect(s.waitingDone, isFalse);
      expect(s.allDone, isFalse);
    });

    test('semua beres: layar aman boleh tampil', () {
      final s = movePhoneStatus(
        channelCount: 0,
        timelockSats: BigInt.zero,
        phraseVerified: true,
        legacyWallet: false,
      );
      expect(s.allDone, isTrue);
    });

    test('frasa belum diverifikasi: belum aman', () {
      final s = movePhoneStatus(
        channelCount: 0,
        timelockSats: BigInt.zero,
        phraseVerified: false,
        legacyWallet: false,
      );
      expect(s.waitingDone, isTrue);
      expect(s.phraseDone, isFalse);
      expect(s.allDone, isFalse);
    });

    test('legacy tidak pernah selesai di dompetnya sendiri', () {
      final s = movePhoneStatus(
        channelCount: 0,
        timelockSats: BigInt.zero,
        phraseVerified: true,
        legacyWallet: true,
      );
      expect(s.phraseDone, isFalse);
      expect(s.allDone, isFalse);
    });
  });

  group('ChannelSafetyStore', () {
    test('bendera edukasi sekali saja', () async {
      SharedPreferences.setMockInitialValues({});
      final store = ChannelSafetyStore();
      expect(await store.educationShown(), isFalse);
      await store.markEducationShown();
      expect(await store.educationShown(), isTrue);
    });

    test('bendera pindah HP berlangsung nyala lalu padam', () async {
      SharedPreferences.setMockInitialValues({});
      final store = ChannelSafetyStore();
      expect(await store.moveInProgress(), isFalse);
      await store.markMoveInProgress();
      expect(await store.moveInProgress(), isTrue);
      await store.clearMoveInProgress();
      expect(await store.moveInProgress(), isFalse);
    });

    test('verifikasi frasa terikat Node ID dompetnya', () async {
      SharedPreferences.setMockInitialValues({});
      final store = ChannelSafetyStore();
      const nodeA =
          '02aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const nodeB =
          '02bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
      expect(await store.phraseVerifiedFor(nodeA), isFalse);
      await store.markPhraseVerified(nodeA);
      expect(await store.phraseVerifiedFor(nodeA), isTrue);
      // Dompet lain di HP yang sama tidak mewarisi tanda.
      expect(await store.phraseVerifiedFor(nodeB), isFalse);
      // Node ID kosong tidak pernah terverifikasi.
      expect(await store.phraseVerifiedFor(''), isFalse);
    });
  });

  testWidgets('lembar edukasi menyebut angka + jalan pindah aman', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var moveTapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BigChannelEducationSheet(
            // 150 NUX dalam msat; satuan bawaan nusan.
            balanceMsat: BigInt.from(150) * BigInt.from(100000000000),
            onMovePhone: () => moveTapped = true,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Saldo channel kamu sudah besar'), findsOneWidget);
    expect(find.textContaining('15.000.000.000 nusan'), findsOneWidget);
    expect(find.textContaining('Admin KMKS'), findsOneWidget);
    await tester.tap(find.text('Pindah HP dengan Aman'));
    await tester.pump();
    expect(moveTapped, isTrue);
  });
}
