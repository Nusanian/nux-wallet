import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/services/onchain_history_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

OnchainSendRecord _record(String txid, {int amount = 10000}) {
  return OnchainSendRecord(
    txid: txid,
    amountSats: BigInt.from(amount),
    address: 'tn1qqqqsyqcyq5rqwzqfpg9scrgwpugpzysn94gs7l',
    sentAtMs: 1700000000000,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('simpan + muat: terbaru dulu, dedupe txid', () async {
    SharedPreferences.setMockInitialValues({});
    final store = OnchainHistoryStore();
    await store.add(nodeId: 'node-a', record: _record('aa'));
    await store.add(nodeId: 'node-a', record: _record('bb', amount: 500));
    await store.add(nodeId: 'node-a', record: _record('aa'));
    final loaded = await store.load(nodeId: 'node-a');
    expect(loaded.map((r) => r.txid), ['aa', 'bb']);
    expect(loaded.last.amountSats, BigInt.from(500));
  });

  test('dompet lain tidak mewarisi riwayat', () async {
    SharedPreferences.setMockInitialValues({});
    final store = OnchainHistoryStore();
    await store.add(nodeId: 'node-a', record: _record('aa'));
    expect(await store.load(nodeId: 'node-b'), isEmpty);
  });

  test('simpanan rusak dibaca kosong, tidak melempar', () async {
    SharedPreferences.setMockInitialValues({
      OnchainHistoryStore.nodeIdKey: 'node-a',
      OnchainHistoryStore.historyKey: 'bukan json',
    });
    expect(await OnchainHistoryStore().load(nodeId: 'node-a'), isEmpty);
  });
}
