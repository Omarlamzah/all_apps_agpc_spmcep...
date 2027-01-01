import 'package:flutter/material.dart';

import '../../config/app_brand.dart';
import 'jiop_info.dart';
import 'jiop_programme.dart';
import 'jiop_session_sheet.dart';
import 'jiop_store.dart';
import 'jiop_theme.dart';
import 'jiop_widgets.dart';

enum _Origin { all, international, national }

class JiopSpeakersPage extends StatefulWidget {
  const JiopSpeakersPage({super.key});

  @override
  State<JiopSpeakersPage> createState() => _JiopSpeakersPageState();
}

class _JiopSpeakersPageState extends State<JiopSpeakersPage> {
  final _search = TextEditingController();
  _Origin _origin = _Origin.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static bool _isInternational(EventSpeaker speaker) =>
      speaker.category.toLowerCase() == 'international';

  @override
  Widget build(BuildContext context) {
    final store = JiopScope.of(context);
    final speakers = List<EventSpeaker>.of(store.brand.speakers)
      ..sort((a, b) => _sortKey(a).compareTo(_sortKey(b)));
    final international = speakers.where(_isInternational).length;
    final needle = foldText(_search.text.trim());
    final shown = [
      for (final speaker in speakers)
        if ((_origin == _Origin.all ||
                _isInternational(speaker) ==
                    (_origin == _Origin.international)) &&
            (needle.isEmpty ||
                foldText(
                  [
                    speaker.name,
                    speaker.title,
                    speaker.country,
                  ].whereType<String>().join(' '),
                ).contains(needle)))
          speaker,
    ];
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(jiopGutter, 18, jiopGutter, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PageTitle('Intervenants'),
                  if (speakers.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    JiopSearchField(
                      controller: _search,
                      hint: 'Nom ou fonction',
                      onChanged: (_) => setState(() {}),
                    ),
                    if (store.speakersArePrevious) ...[
                      const SizedBox(height: 12),
                      EditionNotice(
                        label: store.previousEditionLabel,
                        text:
                            'Les intervenants ${store.info.start.year} '
                            'seront annoncés ici.',
                      ),
                    ],
                    if (international > 0 &&
                        international < speakers.length) ...[
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        children: [
                          JiopChip(
                            label: 'Tous',
                            selected: _origin == _Origin.all,
                            onTap: () => setState(() => _origin = _Origin.all),
                          ),
                          JiopChip(
                            label: 'Internationaux',
                            selected: _origin == _Origin.international,
                            onTap: () =>
                                setState(() => _origin = _Origin.international),
                          ),
                          JiopChip(
                            label: 'Nationaux',
                            selected: _origin == _Origin.national,
                            onTap: () =>
                                setState(() => _origin = _Origin.national),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      shown.length == 1
                          ? '1 intervenant'
                          : '${shown.length} intervenants',
                      style: JiopType.detail,
                    ),
                    const SizedBox(height: 4),
                  ],
                ],
              ),
            ),
          ),
          if (speakers.isEmpty)
            SliverToBoxAdapter(
              child: EmptyNote(
                title: 'Intervenants à venir',
                text:
                    'Les intervenants ${store.info.start.year} seront '
                    'annoncés ici.',
              ),
            )
          else if (shown.isEmpty)
            SliverToBoxAdapter(
              child: EmptyNote(
                title: 'Aucun intervenant trouvé',
                text: 'Essayez le nom de famille seul.',
                action: 'Effacer la recherche',
                onAction: () => setState(() {
                  _search.clear();
                  _origin = _Origin.all;
                }),
              ),
            )
          else
            SliverList.separated(
              itemCount: shown.length,
              separatorBuilder: (_, _) => const Divider(
                height: 1,
                indent: jiopGutter + 72,
                color: JiopColors.rule,
              ),
              itemBuilder: (context, index) =>
                  _SpeakerRow(speaker: shown[index], store: store),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  static String _sortKey(EventSpeaker speaker) =>
      personKey(speaker.name)?.split('|').last ?? foldText(speaker.name);
}

/// "Président des JIOP", or the country when no function is published.
String? _subtitle(EventSpeaker speaker) {
  final parts = [
    speaker.title?.trim(),
    speaker.country?.trim(),
  ].whereType<String>().where((part) => part.isNotEmpty);
  return parts.isEmpty ? null : parts.join(' · ');
}

class _SpeakerRow extends StatelessWidget {
  const _SpeakerRow({required this.speaker, required this.store});

  final EventSpeaker speaker;
  final JiopStore store;

  @override
  Widget build(BuildContext context) {
    final count = store.programme.forPerson(speaker.name).length;
    final subtitle = _subtitle(speaker);
    return InkWell(
      onTap: () => showSpeakerSheet(context, speaker),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: jiopGutter,
          vertical: 10,
        ),
        child: Row(
          children: [
            Portrait(name: speaker.name, photoUrl: speaker.photoUrl, size: 56),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(speaker.name, style: JiopType.title),
                  if (subtitle != null) Text(subtitle, style: JiopType.detail),
                ],
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 12),
              Text(
                count == 1 ? '1 session' : '$count sessions',
                style: JiopType.detail,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Opens the profile of [speaker] with the sessions they take part in.
Future<void> showSpeakerSheet(
  BuildContext context,
  EventSpeaker speaker,
) => showJiopSheet(context, (sheetContext) {
  final store = JiopScope.of(sheetContext);
  final sessions = store.programme.forPerson(speaker.name);
  final subtitle = _subtitle(speaker);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Portrait(name: speaker.name, photoUrl: speaker.photoUrl, size: 104),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    speaker.name,
                    style: JiopType.title.copyWith(fontSize: 24),
                  ),
                ),
                if (subtitle != null) Text(subtitle, style: JiopType.detail),
              ],
            ),
          ),
        ],
      ),
      if (speaker.bio?.trim().isNotEmpty ?? false) ...[
        const SizedBox(height: 18),
        Text(speaker.bio!.trim(), style: JiopType.body),
      ],
      const SizedBox(height: 22),
      if (sessions.isEmpty)
        const Text(
          'Aucune session publiée pour cet intervenant.',
          style: JiopType.detail,
        )
      else ...[
        Text('AU PROGRAMME ${store.programme.year}', style: JiopType.chart(21)),
        const SizedBox(height: 6),
        for (final item in sessions)
          _SpeakerSession(
            item: item,
            store: store,
            onTap: () {
              Navigator.of(sheetContext).pop();
              showSessionSheet(context, item);
            },
          ),
      ],
    ],
  );
});

class _SpeakerSession extends StatelessWidget {
  const _SpeakerSession({
    required this.item,
    required this.store,
    required this.onTap,
  });

  final AgendaItem item;
  final JiopStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final session = store.programme.sessionOf(item);
    final isTalk = session != null && !identical(session.item, item);
    final format = session?.format ?? JiopFormat.other;
    final kind = switch (format) {
      _ when isTalk => session.code ?? 'Table ronde',
      JiopFormat.roundTable =>
        '${session?.code ?? 'Table ronde'}, ${_role(item)}',
      JiopFormat.workshop => 'Atelier ${session?.code ?? ''}'.trim(),
      _ => nameOfFormat(format),
    };
    final title = isTalk
        ? frenchSpacing(item.title)
        : session?.title ?? frenchSpacing(item.title);
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: JiopColors.rule)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              kind,
              style: JiopType.detail.copyWith(
                color: colorOfFormat(format),
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(title, style: JiopType.body.copyWith(height: 1.32)),
            Text(
              '${longDay(item.startAt)}, ${hours(item)}',
              style: JiopType.detail,
            ),
          ],
        ),
      ),
    );
  }

  static String _role(AgendaItem item) =>
      item.speakerTitle?.toLowerCase().startsWith('modérateur') ?? false
      ? 'modération'
      : 'participation';
}
