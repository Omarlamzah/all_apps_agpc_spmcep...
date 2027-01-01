import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/app_brand.dart';
import '../../data/agenda_services.dart';
import 'jiop_info.dart';
import 'jiop_programme.dart';
import 'jiop_speakers_page.dart';
import 'jiop_store.dart';
import 'jiop_theme.dart';
import 'jiop_widgets.dart';

/// Opens the details of [item], a session or a single talk.
Future<void> showSessionSheet(BuildContext context, AgendaItem item) =>
    showJiopSheet(
      context,
      (_) => _SessionDetails(item: item, pageContext: context),
    );

Future<void> showJiopSheet(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => JiopScope.share(
        context,
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * .86,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              jiopGutter,
              0,
              jiopGutter,
              24 + MediaQuery.paddingOf(sheetContext).bottom,
            ),
            child: Builder(builder: builder),
          ),
        ),
      ),
    );

class _SessionDetails extends StatefulWidget {
  const _SessionDetails({required this.item, required this.pageContext});

  final AgendaItem item;

  /// Outlives the sheet; used to open another one in its place.
  final BuildContext pageContext;

  @override
  State<_SessionDetails> createState() => _SessionDetailsState();
}

class _SessionDetailsState extends State<_SessionDetails> {
  static const _actions = AgendaActions();
  String? _notice;

  void _toggle(JiopStore store) {
    HapticFeedback.selectionClick();
    final conflict = store.toggle(widget.item);
    setState(() {
      _notice = conflict == null
          ? null
          : frenchSpacing(
              'Au même moment dans votre agenda : « ${conflict.title} ».',
            );
    });
  }

  Future<void> _run(Future<bool> Function() action, String failure) async {
    var done = false;
    try {
      done = await action();
    } catch (_) {
      done = false;
    }
    if (mounted) setState(() => _notice = done ? null : failure);
  }

  @override
  Widget build(BuildContext context) {
    final store = JiopScope.of(context);
    final item = widget.item;
    final parent = store.programme.sessionOf(item);
    final isTalk = parent != null && !identical(parent.item, item);
    final session = isTalk ? JiopSession(item, JiopFormat.other) : parent;
    final format = isTalk ? JiopFormat.roundTable : formatOf(item);
    final color = colorOfFormat(format);
    final people = speakersOf(item);
    final talks = isTalk ? const <AgendaItem>[] : parent?.talks ?? const [];
    final saved = store.isMine(item);
    final upcoming = item.endAt.isAfter(wallClock(DateTime.now()));
    final overline = isTalk
        ? parent.code ?? parent.title
        : switch (format) {
            JiopFormat.workshop => 'Atelier ${session?.code ?? ''}'.trim(),
            JiopFormat.roundTable => session?.code ?? 'Table ronde',
            _ => nameOfFormat(format),
          };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          overline.toUpperCase(),
          semanticsLabel: overline,
          style: JiopType.chart(20, color: color),
        ),
        const SizedBox(height: 4),
        Semantics(
          header: true,
          child: Text(
            session?.title ?? frenchSpacing(item.title),
            style: JiopType.title.copyWith(fontSize: 22, height: 1.25),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '${longDay(item.startAt)} ${item.startAt.year}, ${hours(item)}',
          style: JiopType.body,
        ),
        if (roomOf(item) case final room?) Text(room, style: JiopType.body),
        if (people.isNotEmpty) ...[
          const SizedBox(height: 18),
          if (item.speakerTitle?.trim().isNotEmpty ?? false)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                item.speakerTitle!,
                style: JiopType.detail.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          for (final name in people)
            _PersonRow(name: name, pageContext: widget.pageContext),
        ],
        if (item.description?.trim().isNotEmpty ?? false) ...[
          const SizedBox(height: 14),
          _Description(item.description!),
        ],
        if (talks.isNotEmpty) ...[
          const SizedBox(height: 18),
          for (final talk in talks)
            TalkRow(talk: talk, pageContext: widget.pageContext),
        ],
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          child: saved
              ? OutlinedButton.icon(
                  onPressed: () => _toggle(store),
                  icon: const Icon(Icons.star_rounded),
                  label: const Text('Retirer de mon agenda'),
                )
              : FilledButton.icon(
                  onPressed: () => _toggle(store),
                  icon: const Icon(Icons.star_outline_rounded),
                  label: const Text('Ajouter à mon agenda'),
                ),
        ),
        const SizedBox(height: 4),
        Wrap(
          children: [
            // A calendar only makes sense for sessions still to come.
            if (upcoming)
              TextButton.icon(
                onPressed: () => _run(
                  () => _actions.addSessionToCalendar(item, store.brand),
                  "Le calendrier ne s'est pas ouvert sur cet appareil.",
                ),
                icon: const Icon(Icons.event_available_rounded),
                label: const Text('Calendrier'),
              ),
            TextButton.icon(
              onPressed: () => _run(
                () => _actions.shareSession(
                  item,
                  store.brand,
                  link: store.info.registrationUri.toString(),
                ),
                "WhatsApp ne s'est pas ouvert sur cet appareil.",
              ),
              icon: const Icon(Icons.share_rounded),
              label: const Text('Partager sur WhatsApp'),
            ),
          ],
        ),
        if (_notice != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _notice!,
                style: JiopType.detail.copyWith(color: JiopColors.lid),
              ),
            ),
          ),
      ],
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({required this.name, required this.pageContext});

  final String name;
  final BuildContext pageContext;

  @override
  Widget build(BuildContext context) {
    final key = personKey(name);
    final speaker = JiopScope.of(
      context,
    ).brand.speakers.where((s) => personKey(s.name) == key).firstOrNull;
    return InkWell(
      onTap: speaker == null
          ? null
          : () {
              Navigator.of(context).pop();
              showSpeakerSheet(pageContext, speaker);
            },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Portrait(name: name, photoUrl: speaker?.photoUrl, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: JiopType.body.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  if (speaker?.title?.trim().isNotEmpty ?? false)
                    Text(speaker!.title!, style: JiopType.detail),
                ],
              ),
            ),
            if (speaker != null)
              const Icon(
                Icons.chevron_right_rounded,
                color: JiopColors.inkSoft,
              ),
          ],
        ),
      ),
    );
  }
}

/// Description lines, with "Label : value" labels in bold.
class _Description extends StatelessWidget {
  const _Description(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final line in text.trim().split('\n'))
        if (line.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Text.rich(_format(line.trim()), style: JiopType.body),
          ),
    ],
  );

  static TextSpan _format(String line) {
    final colon = line.indexOf(' : ');
    if (colon < 0 || colon > 45) return TextSpan(text: frenchSpacing(line));
    return TextSpan(
      children: [
        TextSpan(
          text: frenchSpacing(line.substring(0, colon + 2)),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        TextSpan(text: frenchSpacing(line.substring(colon + 2))),
      ],
    );
  }
}

/// One talk of a round table.
class TalkRow extends StatelessWidget {
  const TalkRow({required this.talk, this.pageContext, super.key});

  final AgendaItem talk;

  /// Set when the row is in a sheet, which then gives way to the talk's own.
  final BuildContext? pageContext;

  @override
  Widget build(BuildContext context) {
    final speakers = talk.speakerName?.trim() ?? '';
    final isDiscussion = speakers.isEmpty;
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: ChartText.widthFor(context, 54),
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: ChartText(
                clock(talk.startAt),
                size: 15,
                color: JiopColors.royal,
                scalable: true,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  frenchSpacing(talk.title),
                  style: JiopType.body.copyWith(
                    height: 1.32,
                    color: isDiscussion ? JiopColors.inkSoft : JiopColors.ink,
                  ),
                ),
                if (speakers.isNotEmpty) Text(speakers, style: JiopType.detail),
              ],
            ),
          ),
        ],
      ),
    );
    if (isDiscussion) return content;
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () {
              final page = pageContext;
              if (page != null) Navigator.of(context).pop();
              showSessionSheet(page ?? context, talk);
            },
            child: content,
          ),
        ),
        StarButton(item: talk),
      ],
    );
  }
}

/// Saves a session in "Mon agenda".
class StarButton extends StatelessWidget {
  const StarButton({required this.item, this.color, super.key});

  final AgendaItem item;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final store = JiopScope.of(context);
    final saved = store.isMine(item);
    return IconButton(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      color: color ?? (saved ? JiopColors.royal : JiopColors.inkSoft),
      icon: Icon(saved ? Icons.star_rounded : Icons.star_outline_rounded),
      isSelected: saved,
      tooltip: saved ? 'Retirer de mon agenda' : 'Ajouter à mon agenda',
      onPressed: () {
        HapticFeedback.selectionClick();
        final conflict = store.toggle(item);
        if (conflict != null) {
          showJiopMessage(
            context,
            frenchSpacing('Ajoutée. Au même moment : « ${conflict.title} ».'),
          );
        }
      },
    );
  }
}
