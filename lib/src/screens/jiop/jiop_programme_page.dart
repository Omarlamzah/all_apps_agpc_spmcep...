import 'package:flutter/material.dart';

import '../../config/app_brand.dart';
import 'jiop_info.dart';
import 'jiop_pdf_page.dart';
import 'jiop_programme.dart';
import 'jiop_session_sheet.dart';
import 'jiop_store.dart';
import 'jiop_theme.dart';
import 'jiop_widgets.dart';

class JiopProgrammePage extends StatefulWidget {
  const JiopProgrammePage({this.clock = DateTime.now, super.key});

  final DateTime Function() clock;

  @override
  State<JiopProgrammePage> createState() => _JiopProgrammePageState();
}

class _JiopProgrammePageState extends State<JiopProgrammePage> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  final _header = GlobalKey();

  /// The chosen day; today or the first one until the reader picks.
  DateTime? _day;

  /// The filter in use when [_day] was picked.
  JiopFilter? _dayFilter;
  JiopFilter? _shownFilter;

  /// Round tables whose talks are shown.
  final Set<String> _opened = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The filter can also be set from the home page.
    final filter = JiopScope.of(context).filter;
    if (_shownFilter != null && _shownFilter != filter) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _toListTop());
    }
    _shownFilter = filter;
  }

  void _pickDay(DateTime day) => setState(() {
    _day = day;
    _dayFilter = _shownFilter;
  });

  /// The reader's day, or the nearest one with something under a new filter.
  DateTime _dayAmong(JiopProgramme programme, List<JiopDay> narrowed) {
    final picked = programme.days.any((d) => d.date == _day);
    final day = picked
        ? _day!
        : programme.days[programme.dayIndexAt(widget.clock())].date;
    if ((picked && _dayFilter == _shownFilter) ||
        narrowed.isEmpty ||
        narrowed.any((d) => d.date == day)) {
      return day;
    }
    return narrowed
        .firstWhere((d) => d.date.isAfter(day), orElse: () => narrowed.first)
        .date;
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Back to the first line of the list, under the days and filters.
  void _toListTop() {
    final header = _header.currentContext?.size?.height ?? 0;
    if (_scroll.hasClients && _scroll.offset > header) {
      _scroll.jumpTo(header);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = JiopScope.of(context);
    final programme = store.programme;
    final year = store.info.start.year;
    final pdf = store.brand.programPdfUrl;
    final openPdf = pdf == null
        ? null
        : () => openProgrammePdf(
            context,
            pdf,
            programme.year == null
                ? 'Programme'
                : 'Programme ${programme.year}',
          );

    if (programme.isEmpty) {
      return SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(jiopGutter, 18, jiopGutter, 0),
          children: [
            const PageTitle('Programme'),
            EmptyNote(
              title: 'Programme à venir',
              text: 'Le programme $year sera publié ici.',
              action: openPdf == null ? null : 'Ouvrir le PDF',
              onAction: openPdf,
            ),
          ],
        ),
      );
    }

    final filter = store.filter;
    final query = _search.text;
    final narrowed = programme.where(
      filter: filter,
      query: query,
      mine: store.mine,
    );
    // A search and "Mon agenda" list every day; other filters keep to one.
    final everyDay = query.trim().isNotEmpty || filter == JiopFilter.mine;
    final day = _dayAmong(programme, narrowed);
    final shown = everyDay
        ? narrowed
        : narrowed.where((d) => d.date == day).toList();

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        controller: _scroll,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              key: _header,
              padding: const EdgeInsets.fromLTRB(jiopGutter, 18, jiopGutter, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PageTitle(
                    'Programme',
                    trailing: openPdf == null
                        ? null
                        : TextButton.icon(
                            onPressed: openPdf,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.only(left: 8),
                            ),
                            icon: const Icon(Icons.picture_as_pdf_rounded),
                            label: const Text('PDF'),
                          ),
                  ),
                  const SizedBox(height: 14),
                  JiopSearchField(
                    controller: _search,
                    hint: 'Titre, intervenant ou salle',
                    onChanged: (_) => setState(() {}),
                  ),
                  if (store.programmeChanged) ...[
                    const SizedBox(height: 12),
                    _ChangeNotice(onDismiss: store.dismissProgrammeChange),
                  ],
                  if (store.showsPreviousEdition) ...[
                    const SizedBox(height: 12),
                    EditionNotice(
                      label: store.previousEditionLabel,
                      text: 'Le programme $year sera publié ici.',
                    ),
                  ],
                ],
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _BarDelegate(
              height: everyDay ? 62 : 134,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (!everyDay)
                    _DayTabs(
                      days: programme.days,
                      selected: day,
                      onSelected: (value) {
                        _pickDay(value);
                        _toListTop();
                      },
                    ),
                  _Filters(
                    filter: filter,
                    saved: store.mine.length,
                    onSelected: (value) => store.filter = value,
                  ),
                ],
              ),
            ),
          ),
          for (final d in shown) ...[
            if (everyDay)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    jiopGutter,
                    22,
                    jiopGutter,
                    4,
                  ),
                  child: Text(
                    longDay(d.date).toUpperCase(),
                    style: JiopType.chart(24),
                  ),
                ),
              ),
            SliverList.builder(
              itemCount: d.slots.length,
              itemBuilder: (context, index) => _SlotTile(
                slot: d.slots[index],
                opened: _opened,
                expandAll: everyDay,
                onToggle: (key) => setState(
                  () => _opened.contains(key)
                      ? _opened.remove(key)
                      : _opened.add(key),
                ),
              ),
            ),
          ],
          if (shown.isEmpty)
            SliverToBoxAdapter(child: _nothing(store, query, day)),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  Widget _nothing(JiopStore store, String query, DateTime day) {
    if (query.trim().isNotEmpty) {
      return EmptyNote(
        title: 'Aucun résultat pour « ${query.trim()} »',
        text: "Essayez le nom d'un intervenant ou un mot du titre.",
        action: 'Effacer la recherche',
        onAction: () => setState(() {
          _search.clear();
          store.filter = JiopFilter.all;
        }),
      );
    }
    if (store.filter == JiopFilter.mine) {
      return EmptyNote(
        title: 'Votre agenda est vide',
        text: "Touchez l'étoile d'une session pour la retrouver ici.",
        action: 'Voir le programme',
        onAction: () => store.filter = JiopFilter.all,
      );
    }
    final other = store.programme
        .where(filter: store.filter)
        .where((d) => d.date != day)
        .firstOrNull;
    return EmptyNote(
      title: 'Rien ce jour-là',
      text: 'Ce format est programmé un autre jour.',
      action: other == null ? 'Tout afficher' : longDay(other.date),
      onAction: () =>
          other == null ? store.filter = JiopFilter.all : _pickDay(other.date),
    );
  }
}

class _BarDelegate extends SliverPersistentHeaderDelegate {
  const _BarDelegate({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      DecoratedBox(
        decoration: const BoxDecoration(
          color: JiopColors.paper,
          border: Border(bottom: BorderSide(color: JiopColors.rule)),
        ),
        child: child,
      );

  @override
  bool shouldRebuild(_BarDelegate old) => true;
}

class _DayTabs extends StatelessWidget {
  const _DayTabs({
    required this.days,
    required this.selected,
    required this.onSelected,
  });

  final List<JiopDay> days;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: jiopGutter),
    child: Row(
      children: [
        for (final (index, day) in days.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(child: _tab(day.date)),
        ],
      ],
    ),
  );

  Widget _tab(DateTime date) {
    final active = date == selected;
    final color = active ? Colors.white : JiopColors.ink;
    return Semantics(
      button: true,
      selected: active,
      label: longDay(date),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelected(date),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 62,
          decoration: BoxDecoration(
            color: active ? JiopColors.royal : JiopColors.sheet,
            borderRadius: BorderRadius.circular(jiopRadius),
            border: Border.all(
              color: active ? JiopColors.royal : JiopColors.rule,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                ChartText('${date.day}', size: 38, color: color),
                const SizedBox(width: 7),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ChartText(
                      weekdays[date.weekday - 1].substring(0, 3),
                      size: 16,
                      color: color,
                    ),
                    const SizedBox(height: 5),
                    ChartText(months[date.month - 1], size: 14, color: color),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Filters extends StatefulWidget {
  const _Filters({
    required this.filter,
    required this.saved,
    required this.onSelected,
  });

  final JiopFilter filter;
  final int saved;
  final ValueChanged<JiopFilter> onSelected;

  @override
  State<_Filters> createState() => _FiltersState();
}

class _FiltersState extends State<_Filters> {
  final _selected = GlobalKey();

  @override
  void didUpdateWidget(_Filters old) {
    super.didUpdateWidget(old);
    if (old.filter == widget.filter) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chip = _selected.currentContext;
      // Only the row of chips moves, not the page around it.
      if (chip == null) return;
      Scrollable.of(chip).position.ensureVisible(
        chip.findRenderObject()!,
        alignment: .5,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.2,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(jiopGutter, 7, jiopGutter, 5),
      child: Row(
        children: [
          for (final (value, label, color) in [
            (JiopFilter.all, 'Tout', JiopColors.ink),
            (JiopFilter.live, 'Chirurgie en direct', JiopColors.lid),
            (JiopFilter.workshops, 'Ateliers', JiopColors.iris),
            (JiopFilter.roundTables, 'Tables rondes', JiopColors.royal),
            (
              JiopFilter.mine,
              widget.saved == 0 ? 'Mon agenda' : 'Mon agenda (${widget.saved})',
              JiopColors.ink,
            ),
          ]) ...[
            JiopChip(
              key: widget.filter == value ? _selected : null,
              label: label,
              color: color,
              selected: widget.filter == value,
              onTap: () => widget.onSelected(value),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    ),
  );
}

class _ChangeNotice extends StatelessWidget {
  const _ChangeNotice({required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
    decoration: BoxDecoration(
      color: JiopColors.ink,
      borderRadius: BorderRadius.circular(jiopRadius),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            'Le programme a changé depuis votre dernière visite.',
            style: JiopType.detail.copyWith(color: Colors.white),
          ),
        ),
        IconButton(
          tooltip: 'Fermer',
          onPressed: onDismiss,
          color: Colors.white,
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    ),
  );
}

/// The sessions of one time slot, with the hours on the left.
class _SlotTile extends StatelessWidget {
  const _SlotTile({
    required this.slot,
    required this.opened,
    required this.expandAll,
    required this.onToggle,
  });

  final JiopSlot slot;
  final Set<String> opened;
  final bool expandAll;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    if (slot.sessions.every((s) => s.format == JiopFormat.pause)) {
      return _PauseRow(session: slot.sessions.first);
    }
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: JiopColors.rule)),
      ),
      padding: const EdgeInsets.fromLTRB(jiopGutter, 18, 10, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: ChartText.widthFor(context, 70),
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ChartText(clock(slot.startAt), size: 20, scalable: true),
                if (slot.endAt != slot.startAt) ...[
                  const SizedBox(height: 7),
                  ChartText(
                    clock(slot.endAt),
                    size: 15,
                    color: JiopColors.inkSoft,
                    scalable: true,
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (index, session) in slot.sessions.indexed) ...[
                  if (index > 0) const SizedBox(height: 14),
                  switch (session.format) {
                    JiopFormat.live => _LiveSession(session: session),
                    JiopFormat.roundTable => _RoundTable(
                      session: session,
                      isOpen:
                          expandAll || opened.contains(session.item.storageKey),
                      onToggle: expandAll
                          ? null
                          : () => onToggle(session.item.storageKey),
                    ),
                    _ => _SimpleSession(session: session),
                  },
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PauseRow extends StatelessWidget {
  const _PauseRow({required this.session});

  final JiopSession session;

  @override
  Widget build(BuildContext context) {
    final item = session.item;
    final lunch = item.type == 'lunch';
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFE9EEF7),
        border: Border(bottom: BorderSide(color: JiopColors.rule)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: jiopGutter, vertical: 11),
      child: Row(
        children: [
          SizedBox(
            width: ChartText.widthFor(context, 70),
            child: ChartText(
              clock(item.startAt),
              size: 17,
              color: JiopColors.inkSoft,
              scalable: true,
            ),
          ),
          Expanded(
            child: Text(
              item.startAt == item.endAt
                  ? frenchSpacing(item.title)
                  : "${frenchSpacing(item.title)}, jusqu'à ${clock(item.endAt)}",
              style: JiopType.detail,
            ),
          ),
          if (lunch || foldText(item.title).contains('cafe'))
            Icon(
              lunch ? Icons.restaurant_rounded : Icons.local_cafe_rounded,
              size: 18,
              color: JiopColors.inkSoft,
            ),
        ],
      ),
    );
  }
}

/// A workshop, a ceremony or any session without parts.
class _SimpleSession extends StatelessWidget {
  const _SimpleSession({required this.session});

  final JiopSession session;

  @override
  Widget build(BuildContext context) {
    final item = session.item;
    final isWorkshop = session.format == JiopFormat.workshop;
    final code = session.code;
    final speaker = item.speakerName?.trim() ?? '';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: InkWell(
            onTap: () => showSessionSheet(context, item),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isWorkshop)
                  Padding(
                    padding: const EdgeInsets.only(top: 1, bottom: 5),
                    child: Row(
                      children: [
                        if (code != null) ...[
                          ChartText(
                            code,
                            size: 19,
                            color: JiopColors.iris,
                            scalable: true,
                          ),
                          const SizedBox(width: 9),
                        ],
                        Expanded(
                          child: Text(
                            roomOf(item) ?? '',
                            style: JiopType.detail.copyWith(
                              height: 1.1,
                              color: JiopColors.iris,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(session.title, style: JiopType.title),
                if (speaker.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(speaker, style: JiopType.detail),
                  ),
              ],
            ),
          ),
        ),
        StarButton(item: item),
      ],
    );
  }
}

class _RoundTable extends StatelessWidget {
  const _RoundTable({
    required this.session,
    required this.isOpen,
    required this.onToggle,
  });

  final JiopSession session;
  final bool isOpen;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final item = session.item;
    final talks = session.talks;
    final papers = talks.where((t) => t.speakerName?.isNotEmpty ?? false);
    final moderators = item.speakerName?.trim() ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: InkWell(
                onTap: () => showSessionSheet(context, item),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ChartText(
                      session.code ?? 'Table ronde',
                      size: 19,
                      color: JiopColors.royal,
                      scalable: true,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      session.title,
                      style: JiopType.title.copyWith(fontSize: 19),
                    ),
                    if (moderators.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          '${item.speakerTitle ?? 'Modérateurs'} : $moderators',
                          style: JiopType.detail,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            StarButton(item: item),
          ],
        ),
        if (papers.isNotEmpty && onToggle != null)
          Semantics(
            expanded: isOpen,
            child: TextButton.icon(
              onPressed: onToggle,
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              iconAlignment: IconAlignment.end,
              icon: AnimatedRotation(
                turns: isOpen ? .5 : 0,
                duration: const Duration(milliseconds: 180),
                child: const Icon(Icons.expand_more_rounded),
              ),
              label: Text(
                papers.length == 1
                    ? '1 communication'
                    : '${papers.length} communications',
              ),
            ),
          ),
        AnimatedSize(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topLeft,
          child: isOpen
              ? Column(
                  children: [for (final talk in talks) TalkRow(talk: talk)],
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// Live surgery, the signature of the congress, stands out of the list.
class _LiveSession extends StatelessWidget {
  const _LiveSession({required this.session});

  final JiopSession session;

  @override
  Widget build(BuildContext context) {
    final item = session.item;
    final store = JiopScope.of(context);
    final surgeons = speakersOf(item);
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: Material(
        color: JiopColors.ink,
        borderRadius: BorderRadius.circular(jiopRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showSessionSheet(context, item),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 4, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 11,
                      height: 11,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFF5A5F),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: ChartText(
                          'En direct du bloc',
                          size: 18,
                          color: Colors.white,
                          scalable: true,
                        ),
                      ),
                    ),
                    StarButton(item: item, color: Colors.white),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text(
                    session.title,
                    style: JiopType.title.copyWith(
                      fontSize: 19,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (surgeons.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final name in surgeons)
                        Portrait(
                          name: name,
                          size: 42,
                          onDark: true,
                          photoUrl: _photoOf(store.brand, name),
                        ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Text(
                      surgeons.length == 1 && item.speakerTitle != null
                          ? '${surgeons.single}, '
                                '${item.speakerTitle!.toLowerCase()}'
                          : surgeons.join(', '),
                      style: JiopType.detail.copyWith(
                        color: const Color(0xFFD3DEF8),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String? _photoOf(AppBrand brand, String name) {
    final key = personKey(name);
    return brand.speakers
        .where((speaker) => personKey(speaker.name) == key)
        .firstOrNull
        ?.photoUrl;
  }
}
