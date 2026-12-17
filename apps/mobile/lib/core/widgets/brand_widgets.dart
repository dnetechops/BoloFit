import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// A feature icon on a soft rounded tile (Light Teal by default).
class IconBadge extends StatelessWidget {
  const IconBadge(
    this.icon, {
    this.size = 40,
    this.color,
    this.tint,
    super.key,
  });

  final IconData icon;
  final double size;

  /// Tile colour; defaults to primaryContainer (Light Teal).
  final Color? color;

  /// Icon colour; defaults to onSurface (Deep Navy) for contrast.
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color ?? scheme.primaryContainer,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, size: size * 0.55, color: tint ?? scheme.onSurface),
    );
  }
}

/// Progress towards a goal: the teal -> lime brand gradient on a Light Teal track.
class BrandProgressBar extends StatelessWidget {
  const BrandProgressBar({required this.value, this.height = 8, super.key});

  /// 0..1 (clamped).
  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return Semantics(
      value: '${(v * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: Container(
          height: height,
          color: Theme.of(context).colorScheme.primaryContainer,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: v,
            child: const DecoratedBox(
              decoration: BoxDecoration(gradient: BrandGradients.progress),
              child: SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}
