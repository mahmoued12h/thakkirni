// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE

/// Inputs for the zakat-on-wealth estimate. Everything is entered by the user
/// and stays on the device.
class ZakatInput {
  const ZakatInput({
    this.cash = 0,
    this.goldGrams = 0,
    this.goldPricePerGram = 0,
    this.silverGrams = 0,
    this.silverPricePerGram = 0,
    this.tradeGoods = 0,
    this.debtsOwedToMe = 0,
    this.debtsIOwe = 0,
    this.nisab = 0,
  });

  final double cash;
  final double goldGrams;
  final double goldPricePerGram;
  final double silverGrams;
  final double silverPricePerGram;
  final double tradeGoods;
  final double debtsOwedToMe;
  final double debtsIOwe;

  /// The nisab value in the user's currency. The user enters it (from a
  /// trusted authority's current figure); the app never fetches a price.
  final double nisab;
}

class ZakatResult {
  const ZakatResult({required this.total, required this.reachedNisab, required this.due});
  final double total;
  final bool reachedNisab;
  final double due;
}

/// Rate commonly given for zakat on wealth: one fortieth (2.5%).
const double zakatRate = 0.025;

ZakatResult computeZakat(ZakatInput i) {
  final gross = i.cash +
      i.goldGrams * i.goldPricePerGram +
      i.silverGrams * i.silverPricePerGram +
      i.tradeGoods +
      i.debtsOwedToMe;
  final total = (gross - i.debtsIOwe).clamp(0, double.infinity).toDouble();
  final reached = i.nisab > 0 && total >= i.nisab;
  return ZakatResult(total: total, reachedNisab: reached, due: reached ? total * zakatRate : 0);
}
