import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../config/app_brand.dart';
import '../../data/agenda_services.dart';
import 'jiop_info.dart';
import 'jiop_programme.dart';

/// State shared by the JIOP pages: the programme, its filter and "Mon agenda".
class JiopStore extends ChangeNotifier {
  JiopStore(AppBrand brand, {AgendaStore? agendaStore})
    : _agendaStore = agendaStore ?? AgendaStore() {
    _read(brand);
  }

  final AgendaStore _agendaStore;
  bool _disposed = false;

  late AppBrand brand;
  late JiopInfo info;
  late JiopProgramme programme;

  /// Storage keys of the sessions saved in "Mon agenda".
  Set<String> mine = {};

  /// True when the programme differs from the one seen at the last visit.
  bool programmeChanged = false;

  JiopFilter _filter = JiopFilter.all;
  JiopFilter get filter => _filter;
  set filter(JiopFilter value) {
    if (_filter == value) return;
    _filter = value;
    notifyListeners();
  }

  /// The programme on display is the one of an earlier congress.
  bool get showsPreviousEdition => programme.isBefore(info.start);

  /// "Édition 2026 · Casablanca".
  String get previousEditionLabel {
    final city = cityOfEdition(programme.year);
    return ['Édition ${programme.year}', ?city].join(' · ');
  }

  /// Most published speakers come from the previous edition's programme.
  bool get speakersArePrevious {
    if (!showsPreviousEdition || brand.speakers.isEmpty) return false;
    final known = brand.speakers.where(
      (speaker) => programme.forPerson(speaker.name).isNotEmpty,
    );
    return known.length * 2 >= brand.speakers.length;
  }

  void _read(AppBrand value) {
    brand = value;
    info = JiopInfo(value);
    programme = JiopProgramme.from(value.agenda);
  }

  void update(AppBrand value) {
    if (identical(value, brand)) return;
    _read(value);
    notifyListeners();
    unawaited(load());
  }

  Future<void> load() async {
    final saved = await _agendaStore.loadFavorites(brand.code);
    final changed = await _agendaStore.recordAndDetectAgendaChanges(
      brand.code,
      brand.agenda,
    );
    if (_disposed) return;
    final known = {for (final item in brand.agenda) item.storageKey};
    mine = saved.intersection(known);
    programmeChanged = changed;
    notifyListeners();
  }

  void dismissProgrammeChange() {
    programmeChanged = false;
    notifyListeners();
  }

  bool isMine(AgendaItem item) => mine.contains(item.storageKey);

  /// Saves or removes [item] and returns a saved session it overlaps, if any.
  AgendaItem? toggle(AgendaItem item) {
    final adding = !isMine(item);
    AgendaItem? conflict;
    if (adding) {
      for (final other in brand.agenda) {
        if (isMine(other) &&
            item.startAt.isBefore(other.endAt) &&
            item.endAt.isAfter(other.startAt) &&
            !_sameRoundTable(item, other)) {
          conflict = other;
          break;
        }
      }
    }
    mine = {
      ...mine.where((key) => key != item.storageKey),
      if (adding) item.storageKey,
    };
    notifyListeners();
    unawaited(_agendaStore.saveFavorites(brand.code, mine));
    return conflict;
  }

  bool _sameRoundTable(AgendaItem a, AgendaItem b) =>
      identical(programme.sessionOf(a), programme.sessionOf(b));

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Gives the pages access to the [JiopStore] and to the tabs.
class JiopScope extends InheritedNotifier<JiopStore> {
  const JiopScope({
    required JiopStore store,
    required this.openTab,
    required super.child,
    super.key,
  }) : super(notifier: store);

  final ValueChanged<JiopTab> openTab;

  static JiopScope _scope(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<JiopScope>()!;

  /// The store, rebuilding [context] when it changes.
  static JiopStore of(BuildContext context) => _scope(context).notifier!;

  /// The store, for callbacks.
  static JiopStore read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<JiopScope>()!.notifier!;

  static void open(BuildContext context, JiopTab tab, {JiopFilter? filter}) {
    final scope = context.getInheritedWidgetOfExactType<JiopScope>()!;
    if (filter != null) scope.notifier!.filter = filter;
    scope.openTab(tab);
  }

  /// The same scope around [child], which is shown in another route.
  static Widget share(BuildContext context, Widget child) {
    final scope = context.getInheritedWidgetOfExactType<JiopScope>()!;
    return JiopScope(
      store: scope.notifier!,
      openTab: scope.openTab,
      child: child,
    );
  }

  @override
  bool updateShouldNotify(JiopScope oldWidget) =>
      super.updateShouldNotify(oldWidget) || openTab != oldWidget.openTab;
}

enum JiopTab { home, programme, speakers, about }
