/// Colored rounded badge for a Nutri-Score grade (a-e); shrinks to nothing when
/// the grade is absent.
library;

import 'package:flutter/material.dart';

/// A small badge showing a Nutri-Score grade (a to e).
///
/// Renders a colored rounded square with the letter; returns [SizedBox.shrink]
/// when the grade is null or not applicable.
class NutriScoreBadge extends StatelessWidget {
  /// Creates the badge for [grade] (lowercase a-e) and [semanticsLabel].
  const NutriScoreBadge({required this.grade, super.key, this.semanticsLabel});

  /// The grade letter, or null.
  final String? grade;

  /// Optional semantics label for accessibility.
  final String? semanticsLabel;

  static const Map<String, Color> _colors = {
    'a': Color(0xFF038141),
    'b': Color(0xFF85BB2F),
    'c': Color(0xFFFECB02),
    'd': Color(0xFFEE8100),
    'e': Color(0xFFE63E11),
  };

  @override
  Widget build(BuildContext context) {
    final g = grade?.toLowerCase();
    if (g == null) return const SizedBox.shrink();
    final color = _colors[g];
    if (color == null) return const SizedBox.shrink();
    return Semantics(
      label: semanticsLabel ?? 'Nutri-Score ${g.toUpperCase()}',
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
        alignment: Alignment.center,
        child: Text(
          g.toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
