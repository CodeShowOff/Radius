import 'package:flutter/material.dart';

/// Displays the Radius app brand mark.
class RadiusLogo extends StatelessWidget {
  final double size;

  const RadiusLogo({
    super.key,
    this.size = 72,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/icon/app_icon.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticLabel: 'Radius logo',
    );
  }
}
