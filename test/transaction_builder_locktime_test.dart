import 'package:bitcoin_base/bitcoin_base.dart';
import 'package:test/test.dart';

void main() {
  group('BitcoinTransactionBuilder locktime', () {
    test('defaults to DEFAULT_TX_LOCKTIME', () {
      final b = BitcoinTransactionBuilder(
        outputs: const [],
        fee: BigInt.zero,
        network: BitcoinNetwork.mainnet,
        utxos: const [],
      );
      expect(b.locktime, BitcoinOpCodeConst.DEFAULT_TX_LOCKTIME);
    });

    test('stores the provided locktime', () {
      final lt = [0x50, 0x01, 0xcf, 0x00];
      final b = BitcoinTransactionBuilder(
        outputs: const [],
        fee: BigInt.zero,
        network: BitcoinNetwork.mainnet,
        utxos: const [],
        locktime: lt,
      );
      expect(b.locktime, lt);
    });
  });
}
