import 'package:country_flags/country_flags.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';

/// A country's flag as an image (the `country_flags` package's bundled SVGs),
/// so it looks the same on every OS version. Emoji flags need the system
/// emoji font, which Flutter does not find on iOS 26 (they draw as "?"
/// boxes). Decorative: screen readers read the country name next to it.
/// An unknown or blank [countryCode] draws nothing.
class CountryFlagIcon extends StatelessWidget {
  const CountryFlagIcon({
    super.key,
    required this.countryCode,
    this.width = 20,
    this.height = 15,
  });

  /// ISO 3166-1 alpha-2, any case.
  final String countryCode;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final code = countryCode.trim().toUpperCase();
    final w = width.w;
    final h = height.w;
    if (!RegExp(r'^[A-Z]{2}$').hasMatch(code)) {
      return SizedBox(width: w, height: h);
    }
    return ExcludeSemantics(
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          border: Border.all(color: AppColors.borderHairline, width: 0.5),
        ),
        child: CountryFlag.fromCountryCode(
          code,
          theme: ImageTheme(
            width: w,
            height: h,
            shape: const RoundedRectangle(2),
          ),
        ),
      ),
    );
  }
}
