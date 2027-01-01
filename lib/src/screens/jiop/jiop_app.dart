import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/app_brand.dart';
import 'jiop_about_page.dart';
import 'jiop_eye.dart';
import 'jiop_frame.dart';
import 'jiop_home_page.dart';
import 'jiop_programme_page.dart';
import 'jiop_speakers_page.dart';
import 'jiop_store.dart';
import 'jiop_theme.dart';
import 'jiop_widgets.dart';

/// True for the brand that has its own interface instead of the shared one.
bool isJiop(AppBrand brand) => brand.code.toLowerCase() == 'jiop';

class JiopApp extends StatefulWidget {
  const JiopApp({
    required this.brand,
    required this.onRefresh,
    this.clock = DateTime.now,
    super.key,
  });

  final AppBrand brand;

  /// Loads the event again; throws when the server cannot be reached.
  final Future<void> Function() onRefresh;

  /// The time, replaceable in tests.
  final DateTime Function() clock;

  @override
  State<JiopApp> createState() => _JiopAppState();
}

class _JiopAppState extends State<JiopApp> {
  late final JiopStore _store = JiopStore(widget.brand);
  JiopTab _tab = JiopTab.home;

  /// The home page has scrolled past its artwork.
  bool _pastSky = false;

  @override
  void initState() {
    super.initState();
    _store.load();
  }

  @override
  void didUpdateWidget(JiopApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    _store.update(widget.brand);
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  void _openTab(JiopTab tab) => setState(() => _tab = tab);

  bool _onHomeScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    final past = notification.metrics.pixels > 330;
    if (past != _pastSky) setState(() => _pastSky = past);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final onSky = _tab == JiopTab.home && !_pastSky;
    return JiopScope(
      store: _store,
      openTab: _openTab,
      child: PopScope(
        canPop: _tab == JiopTab.home,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _openTab(JiopTab.home);
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: onSky ? jiopOnSky : jiopOnPaper,
          child: JiopFrame(
            child: Scaffold(
              body: Stack(
                children: [
                  IndexedStack(
                    index: _tab.index,
                    children: [
                      NotificationListener<ScrollNotification>(
                        onNotification: _onHomeScroll,
                        child: Builder(
                          builder: (context) => JiopHomePage(
                            clock: widget.clock,
                            onRefresh: () async {
                              try {
                                await widget.onRefresh();
                              } catch (_) {
                                if (!context.mounted) return;
                                showJiopMessage(
                                  context,
                                  'Actualisation impossible. Vérifiez votre '
                                  'connexion et réessayez.',
                                );
                              }
                            },
                          ),
                        ),
                      ),
                      JiopProgrammePage(clock: widget.clock),
                      const JiopSpeakersPage(),
                      const JiopAboutPage(),
                    ],
                  ),
                  // Keeps the clock and battery readable over the content.
                  if (!onSky)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      height: MediaQuery.paddingOf(context).top,
                      child: const ColoredBox(color: JiopColors.paper),
                    ),
                ],
              ),
              bottomNavigationBar: _NavigationBar(
                selected: _tab,
                onSelected: _openTab,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavigationBar extends StatelessWidget {
  const _NavigationBar({required this.selected, required this.onSelected});

  final JiopTab selected;
  final ValueChanged<JiopTab> onSelected;

  /// "Les JIOP" has no icon: its iris is the globe of the logo.
  static const List<(JiopTab, IconData?, String)> _items = [
    (JiopTab.home, Icons.home_rounded, 'Accueil'),
    (JiopTab.programme, Icons.event_note_rounded, 'Programme'),
    (JiopTab.speakers, Icons.groups_rounded, 'Intervenants'),
    (JiopTab.about, null, 'Les JIOP'),
  ];

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: JiopColors.sheet,
      border: Border(top: BorderSide(color: JiopColors.rule)),
    ),
    child: SafeArea(
      top: false,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: SizedBox(
          height: 72,
          child: Row(
            children: [
              for (final (tab, icon, label) in _items)
                Expanded(
                  child: _NavigationItem(
                    icon: icon,
                    label: label,
                    selected: tab == selected,
                    onTap: () {
                      if (tab != selected) HapticFeedback.selectionClick();
                      onSelected(tab);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A tab whose icon becomes the iris of the logo's eye when it is selected.
class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData? icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? JiopColors.royal : JiopColors.inkSoft;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 44,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TweenAnimationBuilder(
              tween: Tween<double>(end: selected ? 1 : 0),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) => CustomPaint(
                painter: value == 0
                    ? null
                    : JiopLidsPainter(
                        openness: value,
                        color: JiopColors.lid.withValues(
                          alpha: math.min(1, value * 2),
                        ),
                      ),
                child: child,
              ),
              child: SizedBox(
                width: 46,
                height: 46 * JiopLidsPainter.aspect,
                child: icon == null
                    ? _globe()
                    : Icon(icon, size: selected ? 21 : 25, color: color),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                height: 1.2,
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _globe() {
    final globe = Image.asset(
      'assets/jiop/globe.png',
      width: 23,
      height: 23,
      filterQuality: FilterQuality.medium,
    );
    return Center(
      child: selected
          ? globe
          : ColorFiltered(colorFilter: _resting, child: globe),
    );
  }

  /// Draws the globe from [JiopColors.inkSoft] to white, like the other icons
  /// at rest. A blend mode would also paint the transparent pixels, and with
  /// them the whole screen.
  static const ColorFilter _resting = ColorFilter.matrix([
    .145, .488, .049, 0, 81, //
    .134, .451, .046, 0, 94, //
    .106, .356, .036, 0, 128, //
    0, 0, 0, 1, 0, //
  ]);
}

/// Shown while the congress loads.
class JiopLoadingScreen extends StatelessWidget {
  const JiopLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) => const AnnotatedRegion(
    value: jiopOnPaper,
    child: Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            JiopBlinkingEye(),
            SizedBox(height: 26),
            Text('Chargement du congrès', style: JiopType.body),
          ],
        ),
      ),
    ),
  );
}

/// Shown when nothing could be loaded, not even an earlier copy.
class JiopErrorScreen extends StatelessWidget {
  const JiopErrorScreen({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: jiopOnPaper,
    child: Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: EmptyNote(
            title: 'Connexion impossible',
            text: 'Vérifiez votre connexion Internet et réessayez.',
            action: 'Réessayer',
            onAction: onRetry,
          ),
        ),
      ),
    ),
  );
}
