import '../../config/app_brand.dart';

/// The formats a JIOP programme is made of.
enum JiopFormat { live, workshop, roundTable, pause, other }

/// What the programme list can be narrowed to.
enum JiopFilter { all, live, workshops, roundTables, mine }

enum JiopPhase { before, during, after }

/// A top-level line of the programme. A round table carries its own [talks].
class JiopSession {
  const JiopSession(this.item, this.format, {this.talks = const []});

  final AgendaItem item;
  final JiopFormat format;
  final List<AgendaItem> talks;

  /// "AT12" or "Table ronde 3" when the title starts with one.
  String? get code => _codeAndTitle(item.title).$1;

  /// The title without its [code].
  String get title => frenchSpacing(_codeAndTitle(item.title).$2);
}

/// Sessions that start and end together, such as four workshops in parallel.
class JiopSlot {
  const JiopSlot(this.startAt, this.endAt, this.sessions);

  final DateTime startAt;
  final DateTime endAt;
  final List<JiopSession> sessions;
}

class JiopDay {
  const JiopDay(this.date, this.slots);

  final DateTime date;
  final List<JiopSlot> slots;

  Iterable<JiopSession> get sessions => slots.expand((slot) => slot.sessions);
}

class JiopProgramme {
  JiopProgramme._(this.days, this.agenda);

  factory JiopProgramme.from(List<AgendaItem> agenda) {
    final sorted = List<AgendaItem>.of(agenda);
    final position = {
      for (var i = 0; i < agenda.length; i++) agenda[i]: agenda[i].id ?? i,
    };
    sorted.sort((a, b) {
      final byTime = a.startAt.compareTo(b.startAt);
      return byTime != 0 ? byTime : position[a]!.compareTo(position[b]!);
    });

    final roundTables = sorted.where(
      (item) => formatOf(item) == JiopFormat.roundTable,
    );
    final talks = <AgendaItem, List<AgendaItem>>{};
    final nested = <AgendaItem>{};
    for (final item in sorted) {
      if (item.type != 'session') continue;
      for (final parent in roundTables) {
        final inside =
            !identical(parent, item) &&
            !item.startAt.isBefore(parent.startAt) &&
            !item.endAt.isAfter(parent.endAt) &&
            (item.room ?? '') == (parent.room ?? '');
        if (inside) {
          talks.putIfAbsent(parent, () => []).add(item);
          nested.add(item);
          break;
        }
      }
    }

    final days = <JiopDay>[];
    for (final item in sorted) {
      if (nested.contains(item)) continue;
      final date = DateTime(
        item.startAt.year,
        item.startAt.month,
        item.startAt.day,
      );
      if (days.isEmpty || days.last.date != date) days.add(JiopDay(date, []));
      final session = JiopSession(
        item,
        formatOf(item),
        talks: talks[item] ?? const [],
      );
      final slots = days.last.slots;
      if (slots.isNotEmpty &&
          slots.last.startAt == item.startAt &&
          slots.last.endAt == item.endAt) {
        slots.last.sessions.add(session);
      } else {
        slots.add(JiopSlot(item.startAt, item.endAt, [session]));
      }
    }
    return JiopProgramme._(days, sorted);
  }

  final List<JiopDay> days;

  /// Every line of the programme, talks included, in time order.
  final List<AgendaItem> agenda;

  bool get isEmpty => days.isEmpty;

  Iterable<JiopSession> get sessions => days.expand((day) => day.sessions);

  int count(JiopFormat format) =>
      sessions.where((session) => session.format == format).length;

  /// Days on which surgery is broadcast live.
  int get liveDays => days
      .where((day) => day.sessions.any((s) => s.format == JiopFormat.live))
      .length;

  /// The year of the last session, which tells which edition this is.
  int? get year => agenda.isEmpty ? null : agenda.last.startAt.year;

  /// True while the published programme is the one of an earlier edition.
  bool isBefore(DateTime? congressStart) =>
      congressStart != null &&
      agenda.isNotEmpty &&
      agenda.every(
        (item) => item.endAt.isBefore(
          DateTime.utc(
            congressStart.year,
            congressStart.month,
            congressStart.day,
          ),
        ),
      );

  /// Sessions running at [now], a wall-clock time (see [wallClock]).
  List<AgendaItem> runningAt(DateTime now) => [
    for (final session in sessions)
      if (!session.item.startAt.isAfter(now) && session.item.endAt.isAfter(now))
        session.item,
  ];

  /// The sessions of the next slot after [now].
  List<AgendaItem> nextAfter(DateTime now) {
    for (final slot in days.expand((day) => day.slots)) {
      if (slot.startAt.isAfter(now)) {
        return [for (final session in slot.sessions) session.item];
      }
    }
    return const [];
  }

  /// The day to open first: today during the congress, otherwise the first.
  int dayIndexAt(DateTime now) {
    final index = days.indexWhere(
      (day) =>
          day.date.year == now.year &&
          day.date.month == now.month &&
          day.date.day == now.day,
    );
    return index < 0 ? 0 : index;
  }

  /// The days narrowed to [filter] and [query]. A round table is kept with
  /// only the talks that match, or with all of them when it matches itself.
  List<JiopDay> where({
    JiopFilter filter = JiopFilter.all,
    String query = '',
    Set<String> mine = const {},
  }) {
    final needle = foldText(query.trim());
    if (filter == JiopFilter.all && needle.isEmpty) return days;
    bool wanted(AgendaItem item) =>
        (filter != JiopFilter.mine || mine.contains(item.storageKey)) &&
        (needle.isEmpty || _haystack(item).contains(needle));

    final result = <JiopDay>[];
    for (final day in days) {
      final slots = <JiopSlot>[];
      for (final slot in day.slots) {
        final sessions = <JiopSession>[];
        for (final session in slot.sessions) {
          if (!_accepts(filter, session.format)) continue;
          if (wanted(session.item)) {
            sessions.add(session);
            continue;
          }
          final talks = session.talks.where(wanted).toList();
          if (talks.isNotEmpty) {
            sessions.add(
              JiopSession(session.item, session.format, talks: talks),
            );
          }
        }
        if (sessions.isNotEmpty) {
          slots.add(JiopSlot(slot.startAt, slot.endAt, sessions));
        }
      }
      if (slots.isNotEmpty) result.add(JiopDay(day.date, slots));
    }
    return result;
  }

  /// Everything [name] takes part in, as a speaker, moderator or surgeon.
  List<AgendaItem> forPerson(String name) {
    final key = personKey(name);
    if (key == null) return const [];
    return [
      for (final item in agenda)
        if (peopleIn(item).contains(key)) item,
    ];
  }

  /// The top-level session [item] belongs to.
  JiopSession? sessionOf(AgendaItem item) {
    for (final session in sessions) {
      if (identical(session.item, item) || session.talks.contains(item)) {
        return session;
      }
    }
    return null;
  }

  static bool _accepts(JiopFilter filter, JiopFormat format) =>
      switch (filter) {
        JiopFilter.all || JiopFilter.mine => true,
        JiopFilter.live => format == JiopFormat.live,
        JiopFilter.workshops => format == JiopFormat.workshop,
        JiopFilter.roundTables => format == JiopFormat.roundTable,
      };
}

JiopFormat formatOf(AgendaItem item) {
  final type = item.type?.toLowerCase() ?? '';
  final title = foldText(item.title);
  if (type == 'break' || type == 'lunch') return JiopFormat.pause;
  if (type == 'workshop') return JiopFormat.workshop;
  if (type == 'panel' || title.startsWith('table ronde')) {
    return JiopFormat.roundTable;
  }
  if (type.contains('live') ||
      title.contains('live surgery') ||
      (type == 'keynote' && title.contains('en direct'))) {
    return JiopFormat.live;
  }
  return JiopFormat.other;
}

/// The API stores the congress clock without a time zone, so "now" is compared
/// with the same hour and minute expressed in UTC.
DateTime wallClock(DateTime now) => DateTime.utc(
  now.year,
  now.month,
  now.day,
  now.hour,
  now.minute,
  now.second,
);

/// Where [now] stands relative to a congress running from [start] to [end].
JiopPhase phaseAt(DateTime now, DateTime start, DateTime end) {
  final today = DateTime(now.year, now.month, now.day);
  if (today.isBefore(DateTime(start.year, start.month, start.day))) {
    return JiopPhase.before;
  }
  if (today.isAfter(DateTime(end.year, end.month, end.day))) {
    return JiopPhase.after;
  }
  return JiopPhase.during;
}

/// Keeps ":", ";", "?", "!" and guillemets on the line of their word.
String frenchSpacing(String text) => text
    .replaceAllMapped(RegExp(' ([:;?!»])'), (m) => '\u00A0${m[1]}')
    .replaceAll('« ', '«\u00A0');

(String?, String) _codeAndTitle(String title) {
  final match = RegExp(
    r'^(AT\s?\d{1,3}|Table ronde(?:\s?\d{1,2})?)\s*[·:–—-]\s*(.+)$',
    caseSensitive: false,
    dotAll: true,
  ).firstMatch(title.trim());
  if (match == null) return (null, title.trim());
  return (match.group(1), match.group(2)!.trim());
}

String _haystack(AgendaItem item) => foldText(
  [
    item.title,
    item.speakerName,
    item.room,
    item.description,
  ].whereType<String>().join(' '),
);

const _accents = {
  'à': 'a', 'â': 'a', 'ä': 'a', 'á': 'a', 'ã': 'a', 'å': 'a', //
  'ç': 'c', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
  'î': 'i', 'ï': 'i', 'í': 'i', 'ì': 'i', 'ñ': 'n', //
  'ô': 'o', 'ö': 'o', 'ó': 'o', 'ò': 'o', 'õ': 'o', //
  'û': 'u', 'ù': 'u', 'ü': 'u', 'ú': 'u', 'ÿ': 'y', 'ý': 'y', //
  'œ': 'oe', 'æ': 'ae', '’': "'",
};

/// Lower case without accents, for search and comparison.
String foldText(String value) {
  final buffer = StringBuffer();
  for (final char in value.toLowerCase().split('')) {
    buffer.write(_accents[char] ?? char);
  }
  return buffer.toString();
}

/// First initial and surname, so that "Dr Mohamed Zidi" and "M. Zidi" are the
/// same person. Null when [name] is not a person's name.
String? personKey(String name) {
  final words = foldText(name)
      .replaceAll(RegExp(r"['\-]"), '')
      .split(RegExp(r'[\s.]+'))
      .where((word) => word.isNotEmpty)
      .toList();
  const titles = {'dr', 'pr', 'prof', 'docteur', 'professeur'};
  while (words.isNotEmpty && titles.contains(words.first)) {
    words.removeAt(0);
  }
  if (words.length < 2 || words.length > 5) return null;
  final initial = words.first[0];
  var index = 0;
  while (index < words.length - 1 && words[index].length == 1) {
    index++;
  }
  if (index == 0) index = 1;
  return '$initial|${words.sublist(index).join()}';
}

/// Keys of everyone named in the speaker field or in the description.
Set<String> peopleIn(AgendaItem item) => {
  for (final part in [
    ...?item.speakerName?.split(RegExp(r'[,;/&]| et ')),
    ...?item.description?.split(RegExp(r'[,;:\n•·]')),
  ])
    ?personKey(part),
};

/// The names of [item]'s speaker field, one by one.
List<String> speakersOf(AgendaItem item) => [
  for (final name in item.speakerName?.split(RegExp(r'[,;]')) ?? const [])
    if (name.trim().isNotEmpty) name.trim(),
];
