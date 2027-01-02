import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/services/lsp_peer_connector.dart';

void main() {
  group('LspPeerConnector', () {
    test('start menyambung proaktif tanpa aktivitas lain', () async {
      var connected = false;
      var connectCalls = 0;
      final connector = LspPeerConnector(
        isConnected: () async => connected,
        connect: () async {
          connectCalls++;
          connected = true;
        },
        shouldRun: () => true,
        delay: (_) async {},
      );
      connector.start();
      await Future<void>.delayed(Duration.zero);
      expect(connectCalls, 1);
      expect(connected, isTrue);
    });

    test('sudah terhubung: tidak menyambung ulang', () async {
      var connectCalls = 0;
      final connector = LspPeerConnector(
        isConnected: () async => true,
        connect: () async => connectCalls++,
        shouldRun: () => true,
        delay: (_) async {},
      );
      connector.start();
      await Future<void>.delayed(Duration.zero);
      expect(connectCalls, 0);
    });

    test('gagal: retry dengan backoff lalu berhenti saat terhubung',
        () async {
      var connected = false;
      var attempts = 0;
      final waits = <Duration>[];
      final connector = LspPeerConnector(
        isConnected: () async => connected,
        connect: () async {
          attempts++;
          if (attempts < 3) throw StateError('jaringan belum pulih');
          connected = true;
        },
        shouldRun: () => true,
        delay: (d) async => waits.add(d),
      );
      connector.start();
      await Future<void>.delayed(Duration.zero);
      expect(attempts, 3);
      expect(waits, [const Duration(seconds: 5), const Duration(seconds: 10)]);
      // Loop berhenti: tidak ada upaya tambahan.
      await Future<void>.delayed(Duration.zero);
      expect(attempts, 3);
    });

    test('backoff mentok di jeda terakhir, tidak spam', () async {
      var attempts = 0;
      final waits = <Duration>[];
      late LspPeerConnector connector;
      connector = LspPeerConnector(
        isConnected: () async => false,
        connect: () async {
          attempts++;
          if (attempts >= 8) connector.stop();
          throw StateError('tetap gagal');
        },
        shouldRun: () => true,
        delay: (d) async => waits.add(d),
      );
      connector.start();
      await Future<void>.delayed(Duration.zero);
      expect(waits, [
        const Duration(seconds: 5),
        const Duration(seconds: 10),
        const Duration(seconds: 20),
        const Duration(seconds: 30),
        const Duration(seconds: 60),
        const Duration(seconds: 60),
        const Duration(seconds: 60),
      ]);
    });

    test('start berulang tidak menggandakan loop', () async {
      var attempts = 0;
      final connector = LspPeerConnector(
        isConnected: () async => attempts > 0,
        connect: () async => attempts++,
        shouldRun: () => true,
        delay: (_) async {},
      );
      connector.start();
      connector.start();
      connector.start();
      await Future<void>.delayed(Duration.zero);
      expect(attempts, 1);
    });

    test('shouldRun false: tidak menyambung sama sekali', () async {
      var attempts = 0;
      final connector = LspPeerConnector(
        isConnected: () async => false,
        connect: () async => attempts++,
        shouldRun: () => false,
        delay: (_) async {},
      );
      connector.start();
      await Future<void>.delayed(Duration.zero);
      expect(attempts, 0);
    });

    test('wake memotong jeda dan mencoba sekarang', () async {
      var connected = false;
      var attempts = 0;
      final connector = LspPeerConnector(
        isConnected: () async => connected,
        connect: () async {
          attempts++;
          if (attempts >= 2) connected = true;
          if (attempts == 1) throw StateError('gagal pertama');
        },
        shouldRun: () => true,
        // Jeda tidak pernah selesai sendiri: hanya wake yang
        // bisa memajukan upaya berikutnya.
        delay: (_) => Future<void>.delayed(const Duration(days: 1)),
      );
      connector.start();
      await Future<void>.delayed(Duration.zero);
      expect(attempts, 1);
      connector.wake();
      await Future<void>.delayed(Duration.zero);
      expect(attempts, 2);
      expect(connected, isTrue);
    });
  });

  group('waitUntilPeerConnected (gerbang kirim)', () {
    test('membangunkan upaya sambung seketika, tidak menunggu backoff',
        () async {
      var connected = false;
      var kicks = 0;
      var clock = DateTime(2027, 1, 3);
      final ok = await waitUntilPeerConnected(
        isConnected: () async => connected,
        kickConnect: () async {
          kicks++;
          connected = true;
        },
        timeout: const Duration(seconds: 30),
        interval: const Duration(milliseconds: 500),
        delay: (d) async => clock = clock.add(d),
        now: () => clock,
      );
      expect(ok, isTrue);
      expect(kicks, 1);
    });

    test('sudah terhubung: tanpa kick', () async {
      var kicks = 0;
      final ok = await waitUntilPeerConnected(
        isConnected: () async => true,
        kickConnect: () async => kicks++,
      );
      expect(ok, isTrue);
      expect(kicks, 0);
    });

    test('timeout: false, kick hanya sekali walau upaya menggantung',
        () async {
      var kicks = 0;
      var clock = DateTime(2027, 1, 3);
      final ok = await waitUntilPeerConnected(
        isConnected: () async => false,
        // Upaya yang tidak pernah selesai (blackhole) tidak
        // boleh menahan gerbang melewati timeout.
        kickConnect: () {
          kicks++;
          return Future<void>.delayed(const Duration(days: 1));
        },
        timeout: const Duration(seconds: 30),
        interval: const Duration(milliseconds: 500),
        delay: (d) async => clock = clock.add(d),
        now: () => clock,
      );
      expect(ok, isFalse);
      expect(kicks, 1);
      expect(clock.difference(DateTime(2027, 1, 3)).inSeconds,
          lessThanOrEqualTo(30));
    });
  });
}
