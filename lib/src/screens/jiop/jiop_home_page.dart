import 'dart:async';

import 'package:flutter/material.dart';

import '../../config/app_brand.dart';
import '../live_stream_screen.dart';
import 'jiop_about_page.dart';
import 'jiop_eye.dart';
import 'jiop_hero.dart';
import 'jiop_info.dart';
import 'jiop_programme.dart';
import 'jiop_session_sheet.dart';
import 'jiop_speakers_page.dart';
import 'jiop_store.dart';
import 'jiop_theme.dart';
import 'jiop_widgets.dart';

class JiopHomePage extends StatefulWidget {
  const JiopHomePage({
    required this.onRefresh,
    this.clock = DateTime.now,
    super.key,
  });

  final Future<void> Function() onRefresh;
  final DateTime Function() clock;

  @override
  State<JiopHomePage> createState() => _JiopHomePageState();
}

class _JiopHomePageState extends State<JiopHomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _opening = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  bool _started = false;

  late final ValueNotifier<DateTime> _now = ValueNotifier(widget.clock());
  late final Timer _ticker = Timer.periodic(
    const Duration(seconds: 1),
    (_) => _now.value = widget.clock(),
  );

  @override
  void initState() {
    super.initState();
    _ticker;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _opening.value = 1;
      return;
    }
    precacheImage(JiopHero.artwork, context).whenComplete(() {
      if (mounted) _opening.forward();
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    _opening.dispose();
    _now.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = JiopScope.of(context);
    final brand = store.brand;
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      color: JiopColors.royal,
      backgroundColor: Colors.white,
      edgeOffset: MediaQuery.paddingOf(context).top,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          JiopHero(
            brand: brand,
            edition: store.info.edition,
            now: _now,
            opening: _opening,
          ),
          JiopFocusIn(
            opening: _opening,
            child: Column(
              children: [
                _Identity(info: store.info),
                ValueListenableBuilder(
                  valueListenable: _now,
                  builder: (context, now, _) => _Moment(store: store, now: now),
                ),
              ],
            ),
          ),
          if (store.info.hasLive) _LiveRow(brand: brand),
          if (!store.programme.isEmpty) _ProgrammeChart(store: store),
          if (brand.speakers.isNotEmpty) _SpeakerStrip(store: store),
          if (brand.presidentMessage?.trim().isNotEmpty ?? false)
            _PresidentTeaser(store: store),
          if (brand.sponsors.isNotEmpty) _PartnerPreview(brand: brand),
        ],
      ),
    );
  }
}

/// Place and dates, in lines that shrink like those of an eye chart.
class _Identity extends StatelessWidget {
  const _Identity({required this.info});

  final JiopInfo info;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(jiopGutter, 6, jiopGutter, 0),
    child: Column(
      children: [
        FittedBox(fit: BoxFit.scaleDown, child: ChartText(info.city, size: 58)),
        const SizedBox(height: 13),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: ChartText(info.dates, size: 29, color: JiopColors.royal),
        ),
      ],
    ),
  );
}

/// The countdown before the congress, the running sessions during it, and the
/// next meeting after it.
class _Moment extends StatelessWidget {
  const _Moment({required this.store, required this.now});

  final JiopStore store;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final info = store.info;
    return Padding(
      padding: const EdgeInsets.fromLTRB(jiopGutter, 27, jiopGutter, 0),
      child: switch (phaseAt(now, info.start, info.end)) {
        JiopPhase.before => _Countdown(info: info, now: now),
        JiopPhase.during => _RunningNow(store: store, now: now),
        JiopPhase.after => _Farewell(info: info),
      },
    );
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.info, required this.now});

  final JiopInfo info;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    // The difference is taken between calendar clocks, so a change of legal
    // time (Morocco leaves UTC+1 during Ramadan) does not shift it.
    final left = wallClock(info.start).difference(wallClock(now));
    final days = left.inDays;
    final hours = left.inHours % 24;
    final minutes = left.inMinutes % 60;
    final seconds = left.inSeconds % 60;
    String two(int value) => value.toString().padLeft(2, '0');
    return Column(
      children: [
        Semantics(
          label:
              'Ouverture du congrès dans $days jours, $hours heures '
              'et $minutes minutes',
          child: ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _Figure(two(days), days > 1 ? 'jours' : 'jour', size: 106),
                  const SizedBox(width: 20),
                  _Figure(two(hours), 'heures', size: 72),
                  const SizedBox(width: 18),
                  _Figure(two(minutes), 'min', size: 50),
                  const SizedBox(width: 16),
                  _Figure(two(seconds), 's', size: 35, color: JiopColors.lid),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        _Actions(info: info),
      ],
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(
    this.digits,
    this.label, {
    required this.size,
    this.color = JiopColors.ink,
  });

  final String digits;
  final String label;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          // Fixed cells keep the figures still while they change.
          for (final digit in digits.characters)
            SizedBox(
              width: size * .52,
              child: Center(
                child: ChartText(digit, size: size, color: color),
              ),
            ),
        ],
      ),
      const SizedBox(height: 9),
      Text(
        label,
        textScaler: TextScaler.noScaling,
        style: JiopType.detail.copyWith(
          height: 1,
          fontWeight: FontWeight.w600,
          color: color == JiopColors.ink ? JiopColors.inkSoft : color,
        ),
      ),
    ],
  );
}

class _Actions extends StatelessWidget {
  const _Actions({required this.info});

  final JiopInfo info;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: FilledButton(
          onPressed: () => openLink(context, info.registrationUri),
          child: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text("S'inscrire"),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: OutlinedButton(
          onPressed: () => JiopScope.open(context, JiopTab.programme),
          child: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('Programme'),
          ),
        ),
      ),
    ],
  );
}

class _RunningNow extends StatelessWidget {
  const _RunningNow({required this.store, required this.now});

  final JiopStore store;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final clockNow = wallClock(now);
    final running = store.programme.runningAt(clockNow);
    final next = store.programme.nextAfter(clockNow);
    if (running.isEmpty && next.isEmpty) {
      return Column(
        children: [
          Text(
            'Le congrès est ouvert. Bienvenue à ${store.info.city} !',
            textAlign: TextAlign.center,
            style: JiopType.title,
          ),
          const SizedBox(height: 20),
          _Actions(info: store.info),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (running.isNotEmpty) ...[
          const _MomentLabel('En ce moment', color: JiopColors.lid),
          for (final item in running)
            _MomentRow(item: item, time: "jusqu'à ${clock(item.endAt)}"),
        ],
        if (running.isNotEmpty && next.isNotEmpty) const SizedBox(height: 22),
        if (next.isNotEmpty) ...[
          const _MomentLabel('À suivre'),
          for (final item in next)
            _MomentRow(item: item, time: 'à ${clock(item.startAt)}'),
        ],
      ],
    );
  }
}

class _MomentLabel extends StatelessWidget {
  const _MomentLabel(this.text, {this.color = JiopColors.ink});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(text.toUpperCase(), style: JiopType.chart(23, color: color)),
  );
}

class _MomentRow extends StatelessWidget {
  const _MomentRow({required this.item, required this.time});

  final AgendaItem item;
  final String time;

  @override
  Widget build(BuildContext context) {
    final session = JiopSession(item, formatOf(item));
    return InkWell(
      onTap: () => showSessionSheet(context, item),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: JiopColors.rule)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(session.title, style: JiopType.title),
            const SizedBox(height: 3),
            Text([?roomOf(item), time].join(' · '), style: JiopType.detail),
          ],
        ),
      ),
    );
  }
}

class _Farewell extends StatelessWidget {
  const _Farewell({required this.info});

  final JiopInfo info;

  @override
  Widget build(BuildContext context) {
    final next = jiopEditions
        .where((edition) => edition.year == info.end.year + 1)
        .firstOrNull;
    return Column(
      children: [
        Text(
          "Merci d'avoir participé au ${info.edition} congrès des JIOP.",
          textAlign: TextAlign.center,
          style: JiopType.title,
        ),
        if (next != null) ...[
          const SizedBox(height: 6),
          Text(
            'Rendez-vous à ${next.place}, les '
            '${next.dates.replaceFirst(' – ', ' et ')} ${next.year}.',
            textAlign: TextAlign.center,
            style: JiopType.body,
          ),
        ],
        const SizedBox(height: 20),
        OutlinedButton(
          onPressed: () => JiopScope.open(context, JiopTab.programme),
          child: const Text('Revoir le programme'),
        ),
      ],
    );
  }
}

class _LiveRow extends StatelessWidget {
  const _LiveRow({required this.brand});

  final AppBrand brand;

  @override
  Widget build(BuildContext context) {
    final live = brand.liveStream!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(jiopGutter, 28, jiopGutter, 0),
      child: Material(
        color: JiopColors.lid,
        borderRadius: BorderRadius.circular(jiopRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => LiveStreamScreen(brand: brand),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (live.isLive ? 'En direct' : 'Vidéo').toUpperCase(),
                        style: JiopType.chart(22, color: Colors.white),
                      ),
                      Text(
                        live.title == 'Direct'
                            ? 'Chirurgie transmise depuis le bloc'
                            : live.title,
                        style: JiopType.detail.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.play_circle_fill_rounded,
                  color: Colors.white,
                  size: 40,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The programme in figures, set as an eye chart: each line is smaller than
/// the one above because it counts fewer items. Every line opens its list.
class _ProgrammeChart extends StatelessWidget {
  const _ProgrammeChart({required this.store});

  final JiopStore store;

  @override
  Widget build(BuildContext context) {
    final programme = store.programme;
    final speakers = store.brand.speakers.length;
    final workshops = programme.count(JiopFormat.workshop);
    final tables = programme.count(JiopFormat.roundTable);
    final live = programme.liveDays;
    void open(JiopFilter filter) =>
        JiopScope.open(context, JiopTab.programme, filter: filter);
    final lines = [
      if (speakers > 0)
        (
          speakers,
          'intervenant',
          () => JiopScope.open(context, JiopTab.speakers),
        ),
      if (workshops > 0)
        (workshops, 'atelier', () => open(JiopFilter.workshops)),
      if (tables > 0)
        (tables, 'table ronde', () => open(JiopFilter.roundTables)),
      if (live > 0) (live, 'jour de live surgery', () => open(JiopFilter.live)),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    const sizes = [43.0, 33.0, 25.0, 19.0];
    return Padding(
      padding: const EdgeInsets.fromLTRB(jiopGutter, 44, jiopGutter, 0),
      child: Column(
        children: [
          SectionHeading(
            'Le programme',
            action: 'Ouvrir',
            onAction: () => open(JiopFilter.all),
          ),
          if (store.showsPreviousEdition) ...[
            const SizedBox(height: 8),
            EditionNotice(
              label: store.previousEditionLabel,
              text: 'Le programme ${store.info.start.year} sera publié ici.',
            ),
          ],
          const SizedBox(height: 14),
          Material(
            color: JiopColors.sheet,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(jiopRadius),
              side: const BorderSide(color: JiopColors.rule),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(
                children: [
                  for (final (index, line) in lines.indexed)
                    InkWell(
                      onTap: line.$3,
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(minHeight: 50),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 11,
                        ),
                        alignment: Alignment.center,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: ChartText(
                            '${line.$1} ${_plural(line.$2, line.$1)}',
                            size: sizes[index],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _plural(String label, int count) => count < 2
      ? label
      : switch (label) {
          'table ronde' => 'tables rondes',
          'jour de live surgery' => 'jours de live surgery',
          _ => '${label}s',
        };
}

class _SpeakerStrip extends StatelessWidget {
  const _SpeakerStrip({required this.store});

  final JiopStore store;

  @override
  Widget build(BuildContext context) {
    final speakers = store.brand.speakers;
    // The busiest speakers first, among those with a photo when there are any.
    int sessions(EventSpeaker s) => store.programme.forPerson(s.name).length;
    final pictured = speakers.where((s) => s.photoUrl != null).toList();
    final ranked = pictured.length >= 4 ? pictured : List.of(speakers);
    ranked.sort((a, b) => sessions(b).compareTo(sessions(a)));
    final shown = ranked.take(16);
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: jiopGutter),
            child: SectionHeading(
              'Intervenants',
              action: 'Voir les ${speakers.length}',
              onAction: () => JiopScope.open(context, JiopTab.speakers),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final speaker in shown)
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => showSpeakerSheet(context, speaker),
                    child: Container(
                      width: 112,
                      padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
                      child: Column(
                        children: [
                          Portrait(
                            name: speaker.name,
                            photoUrl: speaker.photoUrl,
                            size: 88,
                          ),
                          const SizedBox(height: 9),
                          Text(
                            speaker.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: JiopType.detail.copyWith(
                              color: JiopColors.ink,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PresidentTeaser extends StatelessWidget {
  const _PresidentTeaser({required this.store});

  final JiopStore store;

  @override
  Widget build(BuildContext context) {
    final brand = store.brand;
    return Padding(
      padding: const EdgeInsets.fromLTRB(jiopGutter, 36, jiopGutter, 0),
      child: Material(
        color: JiopColors.ink,
        borderRadius: BorderRadius.circular(jiopRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openPresidentMessage(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 22, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Portrait(
                      name: brand.presidentName ?? 'JIOP',
                      photoUrl: brand.presidentPhotoUrl,
                      size: 68,
                      onDark: true,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MOT DU PRÉSIDENT',
                            style: JiopType.chart(22, color: Colors.white),
                          ),
                          if (brand.presidentName != null)
                            Text(
                              brand.presidentName!,
                              style: JiopType.detail.copyWith(
                                color: const Color(0xFFC9D6F5),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  frenchSpacing(brand.presidentMessage!.trim()),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: JiopType.body.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 14),
                Text(
                  'Lire le message',
                  style: JiopType.body.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PartnerPreview extends StatelessWidget {
  const _PartnerPreview({required this.brand});

  final AppBrand brand;

  @override
  Widget build(BuildContext context) {
    final sponsors = brand.sponsors;
    final firstLevel = sponsors
        .where((sponsor) => sponsor.level == sponsors.first.level)
        .toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(jiopGutter, 40, jiopGutter, 0),
      child: Column(
        children: [
          SectionHeading(
            'Partenaires',
            action: 'Voir les ${sponsors.length}',
            onAction: () => openPartners(context),
          ),
          const SizedBox(height: 10),
          PartnerGrid(partners: firstLevel),
        ],
      ),
    );
  }
}
