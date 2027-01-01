import 'dart:convert';
import 'dart:io';

import 'package:congress_app/src/app.dart';
import 'package:congress_app/src/config/app_brand.dart';
import 'package:congress_app/src/screens/home_screen.dart';
import 'package:congress_app/src/screens/jiop/jiop_app.dart';
import 'package:congress_app/src/screens/jiop/jiop_session_sheet.dart';
import 'package:congress_app/src/screens/jiop/jiop_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

AppBrand _jiop([void Function(Map<String, dynamic> data)? edit]) {
  final json =
      jsonDecode(File('test/fixtures/jiop_config.json').readAsStringSync())
          as Map<String, dynamic>;
  final data = json['data'] as Map<String, dynamic>;
  edit?.call(data);
  return AppBrand.fromApiJson(data);
}

Future<void> _open(WidgetTester tester, AppBrand brand, DateTime now) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: jiopTheme(brand),
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          disableAnimations: true,
        ),
        child: JiopApp(brand: brand, onRefresh: () async {}, clock: () => now),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _close(WidgetTester tester) => tester.pumpWidget(const SizedBox());

Future<void> _tab(WidgetTester tester, String name) async {
  await tester.tap(find.text(name).last);
  await tester.pump(const Duration(milliseconds: 500));
}

final _before = DateTime(2026, 12, 31, 9, 23, 14);

/// The layout depends on the real widths of the letters.
Future<void> _loadFonts() async {
  const files = {
    JiopType.display: ['OpticianSans'],
    JiopType.text: [
      'AtkinsonHyperlegibleNext-Regular',
      'AtkinsonHyperlegibleNext-Medium',
      'AtkinsonHyperlegibleNext-SemiBold',
      'AtkinsonHyperlegibleNext-Bold',
    ],
  };
  for (final MapEntry(key: family, value: names) in files.entries) {
    final loader = FontLoader(family);
    for (final name in names) {
      final bytes = File('assets/fonts/$name.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('only JIOP gets the JIOP interface', (tester) async {
    await tester.pumpWidget(
      CongressApp(brand: _jiop(), brandLoader: (_) async => _jiop()),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(JiopApp), findsOneWidget);
    await _close(tester);

    final other = _jiop((data) => data['code'] = 'AGPC');
    await tester.pumpWidget(
      CongressApp(brand: other, brandLoader: (_) async => other),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(JiopApp), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    // Lets the entrance animations of the shared interface finish.
    await tester.pump(const Duration(seconds: 3));
    await _close(tester);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('counts down to the congress', (tester) async {
    await _open(tester, _jiop(), _before);
    expect(
      find.bySemanticsLabel(RegExp('77 jours, 14 heures et 36 minutes')),
      findsOneWidget,
    );
    expect(find.text('MARRAKECH'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('thanks the participants afterwards', (tester) async {
    await _open(tester, _jiop(), DateTime(2027, 3, 25));
    expect(find.textContaining("Merci d'avoir participé"), findsOneWidget);
    expect(find.text('jours'), findsNothing);
    await _close(tester);
  });

  testWidgets('labels the 2026 programme and filters it', (tester) async {
    await _open(tester, _jiop(), _before);
    await _tab(tester, 'Programme');
    expect(find.textContaining('Édition 2026 · Casablanca'), findsWidgets);

    // Workshops start on the second day: the list moves there by itself.
    await _tab(tester, 'Ateliers');
    expect(find.text('AT1'), findsOneWidget);
    expect(find.text('Rien ce jour-là'), findsNothing);

    // A day the reader picks is respected, even without workshops.
    await tester.tap(find.bySemanticsLabel('Jeudi 4 juin'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Rien ce jour-là'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('keeps starred sessions in Mon agenda', (tester) async {
    await _open(tester, _jiop(), _before);
    await _tab(tester, 'Programme');
    await tester.tap(find.byType(StarButton).first);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(find.text('Mon agenda (1)'));
    await _tab(tester, 'Mon agenda (1)');
    expect(find.byType(StarButton), findsOneWidget);
    await _close(tester);
  });

  testWidgets('says what is coming when nothing is published', (tester) async {
    final brand = _jiop((data) {
      for (final MapEntry(:key, :value) in data.entries.toList()) {
        if (value is List && key != 'features') data[key] = <dynamic>[];
      }
    });
    await _open(tester, brand, _before);
    await _tab(tester, 'Programme');
    expect(find.text('Programme à venir'), findsOneWidget);
    await _tab(tester, 'Intervenants');
    expect(find.text('Intervenants à venir'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('links to the privacy policy', (tester) async {
    await _open(tester, _jiop(), _before);
    await _tab(tester, 'Les JIOP');
    await tester.scrollUntilVisible(
      find.text('Confidentialité'),
      200,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    expect(find.text('Confidentialité'), findsOneWidget);
    await _close(tester);
  });
}
