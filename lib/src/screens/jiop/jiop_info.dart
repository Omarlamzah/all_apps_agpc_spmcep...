import '../../config/app_brand.dart';
import 'jiop_programme.dart';

/// Facts about the congress. The API always wins; the values printed on the
/// 2027 poster and on the registration form fill what it leaves empty.
class JiopInfo {
  const JiopInfo(this.brand);

  final AppBrand brand;

  DateTime get start => brand.startDate ?? DateTime(2027, 3, 19);

  DateTime get end {
    final end = brand.endDate ?? (brand.startDate ?? DateTime(2027, 3, 20));
    return end.isBefore(start) ? start : end;
  }

  /// The first congress was held in 2015 and every year has its edition.
  String get edition => editionOf(start.year);

  static String editionOf(int year) => year <= 2015 ? '1re' : '${year - 2014}e';

  String get city {
    final location = brand.location.trim();
    if (location.isEmpty || location == 'Morocco') return 'Marrakech';
    if (foldText(location).contains('marrakech')) return 'Marrakech';
    return location.split(',').first.trim();
  }

  String? get venue {
    final name = brand.venueName?.trim() ?? '';
    return name.isEmpty ? null : name;
  }

  Uri get mapUri =>
      Uri.tryParse(brand.mapUrl?.trim() ?? '')?.takeIfAbsolute() ??
      Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': venue == null ? '$city, Maroc' : '$venue, $city',
      });

  Uri get registrationUri =>
      Uri.tryParse(brand.registrationUrl?.trim() ?? '')?.takeIfAbsolute() ??
      Uri.parse(
        'https://itechevent.com/events_inscri_2027/jiop_13_edition_2027/',
      );

  Uri? get websiteUri =>
      Uri.tryParse(brand.websiteUrl?.trim() ?? '')?.takeIfAbsolute();

  String get phone {
    final phone = brand.contactPhone?.trim() ?? '';
    return phone.isEmpty ? '+212 669 938 193' : phone;
  }

  String? get email {
    final email = brand.contactEmail?.trim() ?? '';
    return email.isEmpty ? null : email;
  }

  /// "19 – 20 mars 2027", or "30 mai – 1 juin 2027" across two months.
  String get dates {
    final last = '${end.day} ${months[end.month - 1]} ${end.year}';
    if (start == end) return last;
    if (start.month == end.month) return '${start.day} – $last';
    return '${start.day} ${months[start.month - 1]} – $last';
  }

  bool get hasLive =>
      brand.supports(AppFeature.liveStream) &&
      (brand.liveStream?.isAvailable ?? false);
}

extension on Uri {
  Uri? takeIfAbsolute() => hasScheme && host.isNotEmpty ? this : null;
}

/// Privacy policy, also given to the Play Store.
final jiopPrivacyUri = Uri.parse(
  'https://events.itechevent.com/api/public/confidentialite-jiop.html',
);

const months = [
  'janvier', 'février', 'mars', 'avril', 'mai', 'juin', //
  'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
];

const weekdays = [
  'lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche', //
];

String clock(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:'
    '${value.minute.toString().padLeft(2, '0')}';

/// "08:30 – 09:00", or a single time when the end is not published.
String hours(AgendaItem item) => item.startAt == item.endAt
    ? clock(item.startAt)
    : '${clock(item.startAt)} – ${clock(item.endAt)}';

/// "Salle Anfa", whether or not the published name says "Salle".
String? roomOf(AgendaItem item) {
  final room = item.room?.trim() ?? '';
  if (room.isEmpty) return null;
  final named = RegExp(
    r'^(salle|salon|amphi|auditorium|hall|espace|bloc)',
    caseSensitive: false,
  ).hasMatch(room);
  return named ? room : 'Salle $room';
}

String longDay(DateTime date) {
  final day =
      '${weekdays[date.weekday - 1]} ${date.day} '
      '${months[date.month - 1]}';
  return '${day[0].toUpperCase()}${day.substring(1)}';
}

class JiopEdition {
  const JiopEdition(this.number, this.year, this.dates, this.place);

  final String number;
  final int year;
  final String dates;
  final String place;
}

/// Published on jiopmaroc.ma, completed by the 2026 programme (pages 22-23).
const jiopEditions = [
  JiopEdition('14e', 2028, '10 – 11 mars', 'Casablanca'),
  JiopEdition('12e', 2026, '4 – 6 juin', 'DoubleTree by Hilton, Casablanca'),
  JiopEdition('11e', 2025, '4 – 5 avril', 'Savoy Le Grand, Marrakech'),
  JiopEdition('10e', 2024, '30 mai – 1 juin', 'Hyatt Regency, Casablanca'),
  JiopEdition('9e', 2023, '26 – 27 mai', 'Hôtel Farah, Casablanca'),
  JiopEdition('7e', 2021, '11 – 13 mars', 'En ligne'),
  JiopEdition('6e', 2020, '3 – 4 avril', 'Hyatt Regency, Casablanca'),
  JiopEdition('5e', 2019, '15 – 16 mars', 'Sofitel Tour Blanche, Casablanca'),
  JiopEdition('4e', 2018, '23 – 24 mars', 'Hyatt Regency, Casablanca'),
  JiopEdition('3e', 2017, '24 – 25 mars', 'Hyatt Regency, Casablanca'),
  JiopEdition('2e', 2016, '25 – 26 mars', 'Hyatt Regency, Casablanca'),
  JiopEdition('1re', 2015, '3 – 4 avril', 'Golden Tulip Farah, Casablanca'),
];

const jiopMissions = [
  (
    'Former',
    'Contribuer à la formation continue de qualité des ophtalmologistes.',
  ),
  (
    'Échanger',
    'Partager le savoir-faire pratique par des mises au point, des ateliers '
        'et de la chirurgie transmise.',
  ),
  (
    'Simplifier',
    "Rendre l'acte chirurgical et la gestion des cas plus réalistes, simples "
        'et reproductibles.',
  ),
  ('Progresser', "Développer une expertise en ophtalmologie."),
];

/// City of the edition held in [year], for the "previous edition" notices.
String? cityOfEdition(int? year) {
  for (final edition in jiopEditions) {
    if (edition.year == year) return edition.place.split(', ').last;
  }
  return null;
}

/// The edition a text is about when it names one, e.g. "12e".
String? editionNamedIn(String text) => RegExp(
  r'\b(\d{1,2})\s?(?:e|è|ème|eme)\s+édition',
  caseSensitive: false,
).firstMatch(text)?.group(1)?.let((number) => '${number}e');

extension<T> on T {
  R let<R>(R Function(T value) apply) => apply(this);
}
