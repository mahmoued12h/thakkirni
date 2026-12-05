import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/zakat/zakat_logic.dart';

void main() {
  test('below nisab owes nothing', () {
    final r = computeZakat(const ZakatInput(cash: 1000, nisab: 5000));
    expect(r.reachedNisab, false);
    expect(r.due, 0);
  });
  test('above nisab owes 2.5 percent of net wealth', () {
    final r = computeZakat(const ZakatInput(cash: 10000, goldGrams: 10, goldPricePerGram: 100, debtsIOwe: 1000, nisab: 5000));
    expect(r.total, 10000);
    expect(r.due, 250);
  });
  test('no nisab entered is not treated as reached', () {
    expect(computeZakat(const ZakatInput(cash: 10000)).reachedNisab, false);
  });
}
