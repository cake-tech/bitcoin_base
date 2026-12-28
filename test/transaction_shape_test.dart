import "package:bitcoin_base/bitcoin_base.dart";
import "package:test/test.dart";

const _hogExScript = "5820";
const _p2wpkhScript = "0014";

String _hex({
  String txId = "",
  String index = "00000000",
  String? script,
  List<List<String>>? witnesses,
  String mweb = "",
}) {
  final outputScript = script ?? "$_p2wpkhScript${"33" * 20}";
  final inputCount = witnesses?.length ?? 1;
  final flag = (witnesses != null ? 1 : 0) | (mweb.isNotEmpty ? 8 : 0);
  String byte(int value) => value.toRadixString(16).padLeft(2, "0");

  return [
    "02000000",
    if (flag > 0) "00${byte(flag)}",
    byte(inputCount),
    for (var i = 0; i < inputCount; i++) ...[
      txId.isEmpty ? "aa" * 32 : txId,
      index,
      "00",
      "ffffffff",
    ],
    "01",
    "1027000000000000",
    byte(outputScript.length ~/ 2),
    outputScript,
    for (final stack in witnesses ?? <List<String>>[]) ...[
      byte(stack.length),
      for (final item in stack) ...[byte(item.length ~/ 2), item],
    ],
    mweb,
    "00000000",
  ].join();
}

void main() {
  group("getVSize", () {
    test("counts witness bytes as a quarter, rounded up", () {
      for (var inputs = 1; inputs <= 4; inputs++) {
        final witnesses = List.generate(inputs, (i) => ["44" * (71 + i), "02${"55" * 32}"]);
        final hex = _hex(witnesses: witnesses);
        final baseSize = hex.length ~/ 2 -
            2 -
            witnesses.fold<int>(
                0, (sum, w) => sum + 1 + w.fold(0, (s, i) => s + 1 + i.length ~/ 2));

        expect(
          BtcTransaction.fromRaw(hex).getVSize(),
          ((baseSize * 3 + hex.length ~/ 2) / 4).ceil(),
          reason: "$inputs inputs",
        );
      }
    });

    test("is the plain size without segwit", () {
      final hex = _hex();
      expect(BtcTransaction.fromRaw(hex).getVSize(), hex.length ~/ 2);
    });

    test("counts MWEB data in full", () {
      final witnesses = [
        ["44" * 71, "02${"55" * 32}"],
      ];
      final plain = BtcTransaction.fromRaw(_hex(witnesses: witnesses)).getVSize();
      final withMweb = BtcTransaction.fromRaw(_hex(witnesses: witnesses, mweb: "66" * 40));

      expect(withMweb.getVSize(), plain + 40);
    });
  });

  group("isHogExCandidate", () {
    final hogExScript = "$_hogExScript${"77" * 32}";

    test("accepts a spend of output 0 that pays a witness v8 program", () {
      expect(BtcTransaction.fromRaw(_hex(script: hogExScript)).isHogExCandidate, isTrue);
    });

    test("rejects other shapes", () {
      for (final hex in [
        _hex(script: hogExScript, index: "01000000"),
        _hex(),
        _hex(script: "5120${"77" * 32}"),
        _hex(script: "5814${"77" * 20}"),
        _hex(script: "5876"),
      ]) {
        expect(BtcTransaction.fromRaw(hex).isHogExCandidate, isFalse, reason: hex);
      }
      expect(BtcTransaction(inputs: [], outputs: []).isHogExCandidate, isFalse);
    });
  });

  test("isCoinbaseTxId only accepts the all-zero id", () {
    final coinbase = BtcTransaction.fromRaw(_hex(txId: "00" * 32, index: "ffffffff"));

    expect(isCoinbaseTxId(coinbase.inputs.single.txId), isTrue);
    expect(isCoinbaseTxId("${"00" * 31}01"), isFalse);
    expect(isCoinbaseTxId(""), isFalse);
  });
}
