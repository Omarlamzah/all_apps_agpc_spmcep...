import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'jiop_theme.dart';

/// The two red eyelids of the JIOP logo, drawn so that they can blink.
///
/// [openness] goes from 0 (closed) to 1 (as in the logo).
class JiopLidsPainter extends CustomPainter {
  const JiopLidsPainter({required this.openness, this.color = JiopColors.lid});

  final double openness;
  final Color color;

  /// Height of the logo's eye for a width of 1.
  static const aspect = .855;

  static Path _upperLid(double w) => Path()
    ..moveTo(0, .24 * w)
    ..cubicTo(.04 * w, .10 * w, .27 * w, 0, .5 * w, 0)
    ..cubicTo(.74 * w, 0, .92 * w, .13 * w, w, .255 * w)
    ..quadraticBezierTo(1.004 * w, .274 * w, .984 * w, .268 * w)
    ..cubicTo(.87 * w, .155 * w, .74 * w, .105 * w, .58 * w, .105 * w)
    ..cubicTo(.43 * w, .105 * w, .33 * w, .155 * w, .255 * w, .23 * w)
    ..cubicTo(.19 * w, .30 * w, .15 * w, .325 * w, .11 * w, .325 * w)
    ..cubicTo(.04 * w, .325 * w, -.005 * w, .29 * w, 0, .24 * w)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final paint = Paint()..color = color;
    final lid = _upperLid(w);
    final centre = Offset(w / 2, size.height / 2);
    final reach = aspect * w / 2;
    for (final half in const [1.0, -1.0]) {
      canvas
        ..save()
        ..translate(centre.dx, centre.dy)
        ..scale(half, half)
        // Closing brings the lid to the middle and flattens its curve.
        ..scale(1, .22 + .78 * openness)
        ..translate(-w / 2, -reach)
        ..drawPath(lid, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(JiopLidsPainter old) =>
      old.openness != openness || old.color != color;
}

/// Almond-shaped opening between two eyelids. At 1 it is wider than its box.
class EyeOpeningClipper extends CustomClipper<Path> {
  const EyeOpeningClipper({
    required this.openness,
    required this.centre,
    this.halfWidth,
  });

  final double openness;

  /// Centre of the eye, as a fraction of the box.
  final Offset centre;

  /// Half the width of the eye; the full box when null.
  final double? halfWidth;

  @override
  Path getClip(Size size) {
    final cx = size.width * centre.dx;
    final cy = size.height * centre.dy;
    final half = halfWidth ?? size.width * (.55 + 1.6 * openness);
    final reach = halfWidth != null
        ? half * 1.05 * openness
        : size.height * 2.6 * openness * openness + size.height * .5 * openness;
    return Path()
      ..moveTo(cx - half, cy)
      ..quadraticBezierTo(cx, cy - reach, cx + half, cy)
      ..quadraticBezierTo(cx, cy + reach, cx - half, cy)
      ..close();
  }

  @override
  bool shouldReclip(EyeOpeningClipper old) =>
      old.openness != openness || old.centre != centre;
}

/// Brings [child] from blurred to sharp as the eye opens, like letters on a
/// chart coming into focus.
class JiopFocusIn extends StatelessWidget {
  const JiopFocusIn({required this.opening, required this.child, super.key});

  final Animation<double> opening;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: opening,
    builder: (context, child) {
      final focus = const Interval(
        .3,
        1,
        curve: Curves.easeInOutCubic,
      ).transform(opening.value);
      final blur = (1 - focus) * 9;
      return ImageFiltered(
        enabled: blur > .05,
        imageFilter: ui.ImageFilter.blur(
          sigmaX: blur,
          sigmaY: blur,
          tileMode: TileMode.decal,
        ),
        child: child,
      );
    },
    child: child,
  );
}

/// The logo's eye, blinking while something loads.
class JiopBlinkingEye extends StatefulWidget {
  const JiopBlinkingEye({this.width = 132, super.key});

  final double width;

  @override
  State<JiopBlinkingEye> createState() => _JiopBlinkingEyeState();
}

class _JiopBlinkingEyeState extends State<JiopBlinkingEye>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  static final _openness = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(1), weight: 62),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.0,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 9,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 29,
    ),
  ]);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _blink.stop();
    } else if (!_blink.isAnimating) {
      _blink.repeat();
    }
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width;
    final globe = width * .478;
    return SizedBox(
      width: width,
      height: width * JiopLidsPainter.aspect,
      child: AnimatedBuilder(
        animation: _blink,
        builder: (context, child) {
          final openness = _openness.transform(_blink.value);
          return CustomPaint(
            foregroundPainter: JiopLidsPainter(openness: openness),
            child: ClipPath(
              clipper: EyeOpeningClipper(
                openness: openness,
                centre: const Offset(.5, .5),
                halfWidth: width / 2,
              ),
              child: child,
            ),
          );
        },
        child: Center(
          child: Image.asset(
            'assets/jiop/globe.png',
            width: globe,
            height: globe,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }
}
