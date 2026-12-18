import 'package:bitcoin_base/bitcoin_base.dart';
import 'package:blockchain_utils/blockchain_utils.dart';
import 'package:test/test.dart';

ECPrivate _testKey(int scalar) =>
    ECPrivate.fromHex(scalar.toRadixString(16).padLeft(64, '0'));

String _repeatedHexByte(int value) =>
    List.filled(32, value.toRadixString(16).padLeft(2, '0')).join();

String _xOnly(ECPublic key) =>
    BytesUtils.toHexString(key.toCompressedBytes().sublist(1));

void main() {
  test('scanOutputs retains unmatched outputs while checking later k values',
      () {
    final inputPrivateKeys = [_testKey(1), _testKey(2)];
    final inputPublicKeys =
        inputPrivateKeys.map((key) => key.getPublic()).toList();
    final outpoints = [
      Outpoint(txid: _repeatedHexByte(0x11), index: 0),
      Outpoint(txid: _repeatedHexByte(0x22), index: 1),
    ];
    final receiver = SilentPaymentOwner.fromPrivateKeys(
      b_scan: _testKey(3),
      b_spend: _testKey(4),
      network: BitcoinNetwork.mainnet,
    );
    final destination =
        SilentPaymentDestination.fromAddress(receiver.toString(), 1000);
    final sender =
        SilentPaymentBuilder(pubkeys: inputPublicKeys, vinOutpoints: outpoints);
    final generated = sender.createOutputs(
      inputPrivateKeys.map((key) => ECPrivateInfo(key, false)).toList(),
      [destination, destination],
    );
    final sentOutputs = generated.values.single;
    final expectedKeys =
        sentOutputs.map((output) => _xOnly(output.address.pubkey!)).toList();
    expect(expectedKeys.toSet(), hasLength(2));

    // Put k=1 before k=0. The old scan loop discards this unmatched output
    // while checking k=0, then cannot recover it after finding k=0.
    final transactionOutputs = [
      getScriptFromOutput(expectedKeys[1], 0),
      getScriptFromOutput(expectedKeys[0], 0),
    ];
    final scanner =
        SilentPaymentBuilder(pubkeys: inputPublicKeys, vinOutpoints: outpoints);
    final actualKeys = scanner
        .scanOutputs(
          receiver.b_scan,
          receiver.B_spend,
          transactionOutputs,
        )
        .keys
        .toSet();

    expect(actualKeys, hasLength(expectedKeys.length));
    expect(actualKeys, unorderedEquals(expectedKeys));
  });
}
