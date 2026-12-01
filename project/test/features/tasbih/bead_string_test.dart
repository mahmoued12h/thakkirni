import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/tasbih/presentation/bead_string.dart';

void main() {
  test('each bead that passes the marker counts exactly once', () {
    expect(beadCrossings(0, 10, 46), 0);
    expect(beadCrossings(0, 46, 46), 1);
    expect(beadCrossings(0, 460, 46), 10);
    expect(beadCrossings(460, 0, 46), 10);
    expect(beadCrossings(-10, 10, 46), 1);
  });

  test('many small moves add up to the same count as one big move', () {
    var pos = 0.0;
    var total = 0;
    for (var i = 0; i < 100; i++) {
      total += beadCrossings(pos, pos + 7, 46);
      pos += 7;
    }
    expect(total, beadCrossings(0, 700, 46));
  });
}
