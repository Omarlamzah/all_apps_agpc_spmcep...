import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../config/app_brand.dart';
import 'jiop_eye.dart';
import 'jiop_theme.dart';

/// Positions measured in `assets/jiop/hero_2027.jpg`, as fractions of it.
abstract final class _Artwork {
  static const ratio = 1901 / 1600;
  static const eye = Offset(.5009, .6802);
  static const minaretTop = .3211;

  /// Radius of the mosaic around the iris, as a fraction of the width.
  static const mosaic = .1265;
}

/// The image published for the 2027 congress, which this asset is a
/// high-resolution copy of.
const _publishedArtwork = 'wsdhGQsk1v8Wf1aV8SFLlEkBb8ffgYjVXOaTyy9M';

/// The 2027 artwork, opening like an eye, with the seconds of the countdown
/// running around its iris.
class JiopHero extends StatelessWidget {
  const JiopHero({
    required this.brand,
    required this.edition,
    required this.now,
    required this.opening,
    super.key,
  });

  static const artwork = AssetImage('assets/jiop/hero_2027.jpg');

  final AppBrand brand;
  final String edition;
  final ValueNotifier<DateTime> now;

  /// From 0, eye closed, to 1. Owned by the page, so that scrolling back up
  /// does not open the eye a second time.
  final Animation<double> opening;

  /// Height of the navigation bar, the dates, the countdown and the buttons.
  static const _below = 344.0;

  bool get _usesBundledArtwork {
    final url = brand.heroImageUrl;
    return url == null || url.contains(_publishedArtwork);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final safeTop = MediaQuery.paddingOf(context).top;
      final media = MediaQuery.of(context);
      final layout = _Layout(
        constraints.maxWidth,
        media.size.height - media.padding.vertical - _below,
      );
      final height = (safeTop + layout.bottom).floorToDouble();
      final eye = layout.eye.translate(0, safeTop);
      return SizedBox(
        height: height,
        child: AnimatedBuilder(
          animation: opening,
          // Without a clipper the box itself is the clip: the artwork is
          // taller than it.
          builder: (context, child) => ClipPath(
            clipper: opening.value >= 1
                ? null
                : EyeOpeningClipper(
                    openness: const Interval(
                      .08,
                      1,
                      curve: Cubic(.55, 0, .15, 1),
                    ).transform(opening.value),
                    centre: Offset(
                      eye.dx / constraints.maxWidth,
                      eye.dy / height,
                    ),
                  ),
            child: child,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Stops short of the box, under the opaque end of the fade, so
              // that no line of it shows where pixels are not whole.
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom: 3,
                child: ClipRect(child: _artwork(layout, safeTop)),
              ),
              const _FadeToPaper(),
              if (_usesBundledArtwork) _secondsRing(layout, eye),
              _topBar(safeTop),
            ],
          ),
        ),
      );
    },
  );

  Widget _artwork(_Layout layout, double safeTop) {
    final bundled = Image.asset(
      'assets/jiop/hero_2027.jpg',
      fit: BoxFit.fill,
      semanticLabel:
          "Marrakech dessinée comme une planète dont l'iris est "
          'au centre de la place',
    );
    if (_usesBundledArtwork) {
      return OverflowBox(
        alignment: Alignment.topCenter,
        minWidth: layout.imageWidth,
        maxWidth: layout.imageWidth,
        minHeight: layout.imageHeight,
        maxHeight: layout.imageHeight,
        child: Transform.translate(
          offset: Offset(0, safeTop + layout.top),
          child: bundled,
        ),
      );
    }
    // A new image chosen in the dashboard replaces the artwork.
    return Image.network(
      brand.heroImageUrl!,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Image.asset(
        'assets/jiop/hero_2027.jpg',
        fit: BoxFit.cover,
        alignment: const Alignment(0, .4),
      ),
    );
  }

  Widget _secondsRing(_Layout layout, Offset eye) {
    final radius = _Artwork.mosaic * layout.imageWidth + 5;
    return Positioned(
      left: eye.dx - radius - 10,
      top: eye.dy - radius - 10,
      width: 2 * radius + 20,
      height: 2 * radius + 20,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: ValueListenableBuilder(
            valueListenable: now,
            builder: (context, now, _) => CustomPaint(
              painter: _SecondsRingPainter(second: now.second, radius: radius),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(double safeTop) => Positioned(
    left: 24,
    right: 24,
    top: safeTop + 14,
    child: Row(
      children: [
        Image.asset(
          'assets/jiop/logo_reversed.png',
          height: 34,
          semanticLabel: 'JIOP',
          filterQuality: FilterQuality.medium,
        ),
        const Spacer(),
        Text(
          '$edition congrès'.toUpperCase(),
          semanticsLabel: '$edition congrès',
          textScaler: TextScaler.noScaling,
          style: JiopType.chart(20, color: Colors.white),
        ),
      ],
    ),
  );
}

class _Layout {
  _Layout(this.width, this.room);

  final double width;

  /// Height the artwork may take, so that the countdown under it is on screen.
  final double room;

  /// Tall phones crop the sides of the artwork; other screens show all of it.
  late final double imageWidth = math.max(
    math.min(
      math.min(width, 430) / .859,
      (room - 32) / (1 - _Artwork.minaretTop) / _Artwork.ratio,
    ),
    width,
  );
  late final double imageHeight = imageWidth * _Artwork.ratio;

  /// The minaret starts just under the logo.
  late final double top = 66 - _Artwork.minaretTop * imageHeight;
  late final Offset eye = Offset(
    width / 2 + (_Artwork.eye.dx - .5) * imageWidth,
    top + _Artwork.eye.dy * imageHeight,
  );

  /// The place and dates start over the last, faded part of the image.
  late final double bottom = top + imageHeight - 34;
}

class _FadeToPaper extends StatelessWidget {
  const _FadeToPaper();

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: FractionallySizedBox(
      widthFactor: 1,
      heightFactor: .26,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, .4, .74, .93],
            colors: [
              JiopColors.paper.withValues(alpha: 0),
              JiopColors.paper.withValues(alpha: .28),
              JiopColors.paper.withValues(alpha: .86),
              JiopColors.paper,
            ],
          ),
        ),
      ),
    ),
  );
}

/// Sixty ticks around the iris: one more lights up every second.
class _SecondsRingPainter extends CustomPainter {
  const _SecondsRingPainter({required this.second, required this.radius});

  final int second;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    for (var i = 0; i < 60; i++) {
      final current = i == second;
      final paint = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = current ? 3 : (i % 5 == 0 ? 2.2 : 1.6)
        ..color = Colors.white.withValues(alpha: i <= second ? 1 : .34);
      final angle = i * math.pi / 30 - math.pi / 2;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        direction * (radius - (current ? 2 : 0)),
        direction * (radius + (current ? 8 : 5)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SecondsRingPainter old) =>
      old.second != second || old.radius != radius;
}
