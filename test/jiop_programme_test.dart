import 'dart:convert';
import 'dart:io';

import 'package:congress_app/src/config/app_brand.dart';
import 'package:congress_app/src/screens/jiop/jiop_programme.dart';
import 'package:flutter_test/flutter_test.dart';

AppBrand jiopFixture() {
  final source = File('test/fixtures/jiop_config.json').readAsStringSync();
  final payload = jsonDecode(source) as Map<String, dynamic>;
  return AppBrand.fromApiJson(payload['data'] as Map<String, dynamic>);
}

AgendaItem item(
  String title,
  String start,
  String end, {
  String type = 'session',
  String? speaker,
  String? description,
  String room = 'Plénière',
  int? id,
}) => AgendaItem(
  id: id,
  title: title,
  startAt: DateTime.parse('${start}Z'),
  endAt: DateTime.parse('${end}Z'),
  type: type,
  speakerName: speaker,
  description: description,
  room: room,
);

void main() {
  final brand = jiopFixture();
  final programme = JiopProgramme.from(brand.agenda);

  group('programme served by the API after the SQL import', () {
    test('is grouped into three days with every format', () {
      expect(programme.days.map((day) => day.date), [
        DateTime(2026, 6, 4),
        DateTime(2026, 6, 5),
        DateTime(2026, 6, 6),
      ]);
      expect(programme.count(JiopFormat.workshop), 40);
      expect(programme.count(JiopFormat.roundTable), 12);
      expect(programme.count(JiopFormat.live), 4);
      expect(programme.count(JiopFormat.pause), 9);
      expect(programme.liveDays, 2);
    });

    test('attaches each talk to its round table and loses none', () {
      final tables = programme.sessions
          .where((session) => session.format == JiopFormat.roundTable)
          .toList();
      expect(tables.map((table) => table.talks.length), [
        11, 6, 6, 6, 6, 7, 6, 6, 4, 6, 7, 0, //
      ]);
      expect(tables.first.code, 'Table ronde 1');
      expect(tables.first.title, 'JIOP accueillent ANJOM');
      expect(tables[4].talks.first.title, 'Traction maculaire diabétique');

      final shown = programme.sessions.fold<int>(
        0,
        (total, session) => total + 1 + session.talks.length,
      );
      expect(shown, brand.agenda.length);
    });

    test('puts parallel workshops in one slot, in room order', () {
      final slot = programme.days[1].slots.firstWhere(
        (slot) => slot.sessions.first.format == JiopFormat.workshop,
      );
      expect(slot.sessions.map((session) => session.code), [
        'AT1', 'AT2', 'AT3', 'AT4', //
      ]);
      expect(slot.sessions.map((session) => session.item.room), [
        'Anfa', 'El Verde', 'Oud', 'Safran', //
      ]);
    });

    test('is recognised as a previous edition until 2027 sessions exist', () {
      expect(programme.isBefore(brand.startDate), isTrue);
      expect(programme.year, 2026);

      final updated = JiopProgramme.from([
        ...brand.agenda,
        item('Ouverture', '2027-03-19 09:00:00', '2027-03-19 09:10:00'),
      ]);
      expect(updated.isBefore(brand.startDate), isFalse);
      expect(JiopProgramme.from(const []).isBefore(brand.startDate), isFalse);
    });

    test('finds every published speaker who has a session', () {
      final idle = [
        for (final speaker in brand.speakers)
          if (programme.forPerson(speaker.name).isEmpty) speaker.name,
      ];
      expect(idle, ['M. Bahloul', 'K. Barja']);
      for (final member in brand.boardMembers) {
        expect(programme.forPerson(member.name), isNotEmpty);
      }
    });

    test('filters by format', () {
      Iterable<JiopSession> kept(JiopFilter filter) =>
          programme.where(filter: filter).expand((day) => day.sessions);
      expect(kept(JiopFilter.workshops), hasLength(40));
      expect(kept(JiopFilter.roundTables), hasLength(12));
      expect(kept(JiopFilter.live), hasLength(4));
      expect(kept(JiopFilter.mine), isEmpty);
    });

    test('searches without accents and keeps only the matching talks', () {
      final days = programme.where(query: 'EPUISEMENT');
      expect(days.single.sessions.single.code, 'AT16');

      final talk = programme.where(query: 'Yamane').single.sessions.single;
      expect(talk.code, 'Table ronde 6');
      expect(talk.talks.single.speakerName, 'M. Ezz Eldin');

      final table = programme.where(query: 'accueillent SIOM');
      expect(table.single.sessions.single.talks, hasLength(6));
      expect(programme.where(query: 'zzz'), isEmpty);
    });

    test('shows a saved talk inside its round table', () {
      final talk = brand.agenda.firstWhere(
        (item) => item.title.startsWith('La trans PKR'),
      );
      final mine = programme.where(
        filter: JiopFilter.mine,
        mine: {talk.storageKey},
      );
      expect(mine.single.sessions.single.talks, [talk]);
      expect(programme.sessionOf(talk)!.code, 'Table ronde 7');
    });
  });

  test('a talk in another room or outside the hours stays on its own', () {
    final programme = JiopProgramme.from([
      item(
        'Table ronde 1 : Rétine',
        '2027-03-19 09:00:00',
        '2027-03-19 10:00:00',
        type: 'panel',
      ),
      item('Dedans', '2027-03-19 09:00:00', '2027-03-19 09:10:00'),
      item(
        'Autre salle',
        '2027-03-19 09:10:00',
        '2027-03-19 09:20:00',
        room: 'Anfa',
      ),
      item('Déborde', '2027-03-19 09:50:00', '2027-03-19 10:05:00'),
    ]);
    expect(programme.sessions.map((session) => session.title), [
      'Rétine', 'Autre salle', 'Déborde', //
    ]);
    expect(programme.sessions.first.talks.single.title, 'Dedans');
  });

  test('knows what is running and what comes next', () {
    final day = programme.days[1];
    final now = DateTime.utc(2026, 6, 5, 8, 45);
    expect(programme.runningAt(now), hasLength(4));
    expect(
      programme.nextAfter(now).first.startAt,
      DateTime.utc(2026, 6, 5, 9, 2),
    );
    expect(programme.dayIndexAt(now), programme.days.indexOf(day));
    expect(programme.dayIndexAt(DateTime(2027)), 0);
    expect(programme.nextAfter(DateTime.utc(2026, 6, 7)), isEmpty);
  });

  test('phase follows the calendar days of the congress', () {
    final start = DateTime(2027, 3, 19);
    final end = DateTime(2027, 3, 20);
    expect(phaseAt(DateTime(2027, 3, 18, 23), start, end), JiopPhase.before);
    expect(phaseAt(DateTime(2027, 3, 19), start, end), JiopPhase.during);
    expect(phaseAt(DateTime(2027, 3, 20, 22), start, end), JiopPhase.during);
    expect(phaseAt(DateTime(2027, 3, 21), start, end), JiopPhase.after);
  });

  test('recognises the same person written in different ways', () {
    expect(personKey('M. Zidi'), personKey('Dr Mohamed Zidi'));
    expect(personKey('F. El Alami'), personKey('Fatine El Alami'));
    expect(personKey('I.T. Eladawi'), personKey('I.T Eladawi'));
    expect(personKey('O. Es-Samery'), personKey('O. Es Samery'));
    expect(personKey('Ramy Riad'), isNotNull);
    expect(personKey('M. Samir'), isNot(personKey('M. Sharaf')));
    expect(personKey('Modérateurs'), isNull);
  });

  test('a real keynote is not mistaken for live surgery', () {
    expect(
      formatOf(
        item(
          'Conférence inaugurale',
          '2027-03-19 09:00:00',
          '2027-03-19 09:30:00',
          type: 'keynote',
        ),
      ),
      JiopFormat.other,
    );
  });
}
