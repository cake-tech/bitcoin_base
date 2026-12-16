import "package:bitcoin_base/bitcoin_base.dart";
import "package:test/test.dart";

void main() {
  for (var size = 1; size <= 9; size++) {
    test("a script ending in a $size byte push parses", () {
      final data = "ab" * size;
      final script = Script.fromRaw(hexData: "6a0$size$data");
      expect(script.script, ["OP_RETURN", data]);
      expect(script.toHex(), "6a0$size$data");
    });
  }
}
