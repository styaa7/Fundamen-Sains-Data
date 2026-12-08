import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Semantic asset paths for normalized Solar Bold / Bold-Duotone icons.
abstract final class AppIcons {
  static const calendarCheck = 'assets/icons/calendar-check-bold.svg';
  static const flag = 'assets/icons/flag-bold.svg';
  static const flagCheckered = 'assets/icons/flag-checkered-bold.svg';
  static const magicWand = 'assets/icons/magic-wand-3-bold-duotone.svg';
  static const route = 'assets/icons/route-bold.svg';
  static const stars = 'assets/icons/stars-bold-duotone.svg';
  static const starsMinimal = 'assets/icons/stars-minimalistic-bold-duotone.svg';
  static const user = 'assets/icons/user-bold.svg';
}

/// Renders a Solar SVG asset tinted to [color] (or ambient [IconTheme] color).
class AppSvgIcon extends StatelessWidget {
  final String assetPath;
  final double size;
  final Color? color;

  const AppSvgIcon(
    this.assetPath, {
    super.key,
    this.size = 20,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? IconTheme.of(context).color;
    return SvgPicture.asset(
      assetPath,
      width: size,
      height: size,
      colorFilter: effectiveColor != null
          ? ColorFilter.mode(effectiveColor, BlendMode.srcIn)
          : null,
    );
  }
}
