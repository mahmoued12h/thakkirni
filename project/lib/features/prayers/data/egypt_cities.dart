/// Approximate city-centre coordinates for the manual location picker.
/// These are geographic facts (rounded to 2 decimals) used only to compute
/// prayer times and the Qibla bearing when the user chooses a city.
class CityLocation {
  const CityLocation(this.nameAr, this.latitude, this.longitude);
  final String nameAr;
  final double latitude;
  final double longitude;
}

const egyptCities = <CityLocation>[
  CityLocation('القاهرة', 30.04, 31.24),
  CityLocation('الجيزة', 30.01, 31.21),
  CityLocation('الإسكندرية', 31.20, 29.92),
  CityLocation('بورسعيد', 31.26, 32.30),
  CityLocation('السويس', 29.97, 32.55),
  CityLocation('الإسماعيلية', 30.60, 32.27),
  CityLocation('دمياط', 31.42, 31.81),
  CityLocation('المنصورة', 31.04, 31.38),
  CityLocation('الزقازيق', 30.59, 31.50),
  CityLocation('طنطا', 30.79, 31.00),
  CityLocation('شبين الكوم', 30.56, 31.01),
  CityLocation('بنها', 30.47, 31.18),
  CityLocation('دمنهور', 31.04, 30.47),
  CityLocation('كفر الشيخ', 31.11, 30.94),
  CityLocation('الفيوم', 29.31, 30.84),
  CityLocation('بني سويف', 29.07, 31.10),
  CityLocation('المنيا', 28.11, 30.75),
  CityLocation('أسيوط', 27.18, 31.18),
  CityLocation('سوهاج', 26.56, 31.69),
  CityLocation('قنا', 26.16, 32.72),
  CityLocation('الأقصر', 25.70, 32.64),
  CityLocation('أسوان', 24.09, 32.90),
  CityLocation('الغردقة', 27.26, 33.81),
  CityLocation('شرم الشيخ', 27.91, 34.33),
  CityLocation('العريش', 31.13, 33.80),
  CityLocation('مرسى مطروح', 31.35, 27.24),
];
