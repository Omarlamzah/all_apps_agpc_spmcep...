import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'jiop_theme.dart';

/// Dark status bar icons, for pages on paper.
const jiopOnPaper = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
);

/// Light status bar icons, over the sky of the artwork.
const jiopOnSky = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
);

/// Keeps the app at the width of a phone on tablets and browsers.
class JiopFrame extends StatelessWidget {
  const JiopFrame({required this.child, super.key});

  static const maxWidth = 520.0;

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: JiopColors.ink,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    ),
  );
}

/// A page opened on top of the tabs.
class JiopSubPage extends StatelessWidget {
  const JiopSubPage({
    required this.title,
    required this.child,
    this.action,
    super.key,
  });

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: jiopOnPaper,
    child: JiopFrame(
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Container(
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: JiopColors.rule)),
                ),
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Retour',
                      color: JiopColors.ink,
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: JiopType.chart(24),
                        ),
                      ),
                    ),
                    ?action,
                  ],
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    ),
  );
}
