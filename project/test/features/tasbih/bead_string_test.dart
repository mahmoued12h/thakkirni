import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/tasbih/presentation/bead_string.dart';

void main() {
  test('each bead that passes the marker counts exactly once', () {
    expect(beadCrossings(0, 10, 58), 0);
    expect(beadCrossings(0, 58, 58), 1);
    expect(beadCrossings(0, 580, 58), 10);
    expect(beadCrossings(580, 0, 58), 10);
    expect(beadCrossings(-10, 10, 58), 1);
  });

  test('many small moves add up to the same count as one big move', () {
    var pos = 0.0;
    var total = 0;
    for (var i = 0; i < 100; i++) {
      total += beadCrossings(pos, pos + 7, 58);
      pos += 7;
    }
    expect(total, beadCrossings(0, 700, 58));
  });
}
