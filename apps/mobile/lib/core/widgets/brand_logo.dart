import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.g.dart';
import '../../app/theme.dart';
import '../config/env.dart';

const brandTagline = 'Your Health. Your Voice. Your Journey.';

/// The icon-only mark (speech bubble + heartbeat + leaf). [onDark] swaps in the
/// variant whose heartbeat is white, for navy backgrounds.
class BrandMark extends StatelessWidget {
  const BrandMark({this.size = 40, this.onDark = false, super.key});

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    onDark ? 'assets/branding/mark_dark.svg' : 'assets/branding/mark.svg',
    width: size,
    height: size,
    excludeFromSemantics: true,
  );
}

/// Horizontal lockup: mark + wordmark ("Bolo" ink, "Fit" teal), optional tagline.
/// The name comes from APP_NAME, so a rename needs no code change.
class BrandLogo extends ConsumerWidget {
  const BrandLogo({
    this.size = 40,
    this.onDark = false,
    this.tagline = false,
    super.key,
  });

  final double size;
  final bool onDark;
  final bool tagline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(envProvider).appName;
    final ink = onDark ? PaletteBrand.white : PaletteBrand.navy;
    final split = name.endsWith('Fit') && name.length > 3;
    final style = TextStyle(
      fontFamily: AppTheme.heading,
      fontWeight: FontWeight.w800,
      fontSize: size * 0.72,
      letterSpacing: -0.6,
      height: 1,
      color: ink,
    );
    final word = Text.rich(
      split
          ? TextSpan(
              children: [
                TextSpan(text: name.substring(0, name.length - 3)),
                const TextSpan(
                  text: 'Fit',
                  style: TextStyle(color: PaletteBrand.teal),
                ),
              ],
            )
          : TextSpan(text: name),
      style: style,
    );
    // Scales down rather than overflow (narrow screens, large text settings).
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandMark(size: size, onDark: onDark),
            SizedBox(width: size * 0.22),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                word,
                if (tagline) ...[
                  SizedBox(height: size * 0.12),
                  Text(
                    brandTagline,
                    style: TextStyle(
                      fontFamily: AppTheme.heading,
                      fontWeight: FontWeight.w600,
                      fontSize: size * 0.21,
                      color: onDark ? PaletteBrand.border : PaletteBrand.navy,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
