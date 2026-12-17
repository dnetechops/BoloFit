import 'package:material_ui/material_ui.dart';

import '../../../app/palette.g.dart';
import '../../../core/widgets/brand_logo.dart';

/// Shown while the session is restored from secure storage. Matches the native
/// splash (Deep Navy + the mark) so the hand-off is seamless.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: PaletteBrand.navy,
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BrandMark(size: 96, onDark: true),
          SizedBox(height: 40),
          SizedBox.square(
            dimension: 28,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: PaletteBrand.teal,
              backgroundColor: Colors.transparent,
            ),
          ),
        ],
      ),
    ),
  );
}
