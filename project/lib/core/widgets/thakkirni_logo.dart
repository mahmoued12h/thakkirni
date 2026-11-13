import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ThakkirniLogo extends StatelessWidget {
  const ThakkirniLogo({super.key, this.size = 72});
  final double size;
  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        'assets/svg/thakkirni_logo.svg',
        width: size,
        height: size,
        semanticsLabel: 'شعار ذَكِّرْنِي',
      );
}
