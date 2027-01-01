import 'package:flutter/material.dart';

import '../../config/app_brand.dart';
import '../eposter_library_screen.dart';
import 'jiop_frame.dart';
import 'jiop_info.dart';
import 'jiop_speakers_page.dart';
import 'jiop_store.dart';
import 'jiop_theme.dart';
import 'jiop_programme.dart';
import 'jiop_widgets.dart';

/// The association behind the congress, and everything practical.
class JiopAboutPage extends StatelessWidget {
  const JiopAboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = JiopScope.of(context);
    final brand = store.brand;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(jiopGutter, 26, jiopGutter, 44),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Image.asset(
              'assets/branding/jiop.png',
              height: 64,
              semanticLabel: 'JIOP',
              filterQuality: FilterQuality.medium,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            "Créée en 2015 par un groupe d'ophtalmologistes du secteur privé, "
            "l'association des Journées Internationales d'Ophtalmologie "
            'Pratique partage les connaissances pratiques en pathologie et en '
            'chirurgie ophtalmologiques entre confrères nationaux et '
            'internationaux.',
            style: JiopType.body,
          ),
          const SizedBox(height: 26),
          _Practical(store: store),
          if (brand.presidentMessage?.trim().isNotEmpty ?? false) ...[
            const SizedBox(height: 14),
            _LinkRow(
              icon: Icons.format_quote_rounded,
              title: 'Mot du président',
              detail: brand.presidentName,
              onTap: () => openPresidentMessage(context),
            ),
          ],
          if (brand.supports(AppFeature.eposters))
            _LinkRow(
              icon: Icons.collections_rounded,
              title: 'E-posters',
              detail: 'Consulter les posters électroniques',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EposterLibraryScreen(brand: brand),
                ),
              ),
            ),
          if (brand.sponsors.isNotEmpty)
            _LinkRow(
              icon: Icons.handshake_rounded,
              title: 'Partenaires',
              detail: brand.sponsors.length == 1
                  ? '1 entreprise'
                  : '${brand.sponsors.length} entreprises',
              onTap: () => openPartners(context),
            ),
          _LinkRow(
            icon: Icons.privacy_tip_rounded,
            title: 'Confidentialité',
            detail: 'Vos données dans cette application',
            onTap: () => openLink(context, jiopPrivacyUri),
          ),
          if (brand.boardMembers.isNotEmpty) ...[
            const SizedBox(height: 40),
            const SectionHeading('Le bureau'),
            const SizedBox(height: 8),
            for (final member in brand.boardMembers)
              _BoardRow(member: member, store: store),
          ],
          const SizedBox(height: 40),
          const SectionHeading('Nos missions'),
          const SizedBox(height: 10),
          for (final (title, text) in jiopMissions)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$title. ',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: JiopColors.royal,
                      ),
                    ),
                    TextSpan(text: text),
                  ],
                ),
                style: JiopType.body,
              ),
            ),
          const SizedBox(height: 30),
          const SectionHeading('Les éditions'),
          const SizedBox(height: 4),
          _Editions(info: store.info),
        ],
      ),
    );
  }
}

class _Practical extends StatelessWidget {
  const _Practical({required this.store});

  final JiopStore store;

  @override
  Widget build(BuildContext context) {
    final info = store.info;
    final website = info.websiteUri;
    return Column(
      children: [
        _LinkRow(
          icon: Icons.how_to_reg_rounded,
          title: "S'inscrire au ${info.edition} congrès",
          detail: info.dates,
          onTap: () => openLink(context, info.registrationUri),
        ),
        _LinkRow(
          icon: Icons.place_rounded,
          title: info.venue ?? info.city,
          detail: info.venue == null
              ? "L'adresse du congrès sera publiée ici"
              : info.city,
          onTap: info.venue == null
              ? null
              : () => openLink(context, info.mapUri),
        ),
        _LinkRow(
          icon: Icons.call_rounded,
          title: info.phone,
          detail: 'Appeler le secrétariat',
          onTap: () => openLink(
            context,
            Uri(scheme: 'tel', path: info.phone.replaceAll(' ', '')),
          ),
        ),
        if (info.email != null)
          _LinkRow(
            icon: Icons.mail_rounded,
            title: info.email!,
            detail: 'Écrire au secrétariat',
            onTap: () =>
                openLink(context, Uri(scheme: 'mailto', path: info.email)),
          ),
        if (website != null)
          _LinkRow(
            icon: Icons.language_rounded,
            title: website.host.replaceFirst('www.', ''),
            detail: "Site de l'association",
            onTap: () => openLink(context, website),
          ),
      ],
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.detail,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: JiopColors.rule)),
      ),
      child: Row(
        children: [
          Icon(icon, color: JiopColors.royal, size: 26),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: JiopType.title.copyWith(height: 1.25)),
                if (detail != null) Text(detail!, style: JiopType.detail),
              ],
            ),
          ),
          if (onTap != null)
            const Icon(Icons.chevron_right_rounded, color: JiopColors.inkSoft),
        ],
      ),
    ),
  );
}

class _BoardRow extends StatelessWidget {
  const _BoardRow({required this.member, required this.store});

  final EventBoardMember member;
  final JiopStore store;

  @override
  Widget build(BuildContext context) {
    final key = personKey(member.name);
    final speaker = store.brand.speakers
        .where((speaker) => personKey(speaker.name) == key)
        .firstOrNull;
    return InkWell(
      onTap: speaker == null ? null : () => showSpeakerSheet(context, speaker),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Portrait(name: member.name, photoUrl: member.photoUrl, size: 72),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(member.name, style: JiopType.title),
                  Text(member.role, style: JiopType.detail),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Editions extends StatelessWidget {
  const _Editions({required this.info});

  final JiopInfo info;

  @override
  Widget build(BuildContext context) {
    final current = JiopEdition(
      info.edition,
      info.start.year,
      info.dates.replaceFirst(' ${info.start.year}', ''),
      [?info.venue, info.city].join(', '),
    );
    final editions = [
      current,
      ...jiopEditions.where((edition) => edition.year != current.year),
    ]..sort((a, b) => b.year.compareTo(a.year));
    return Column(
      children: [
        for (final edition in editions)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: JiopColors.rule)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 74,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ChartText(
                      '${edition.year}',
                      size: 25,
                      color: edition.year == current.year
                          ? JiopColors.lid
                          : JiopColors.ink,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        edition.place,
                        style: JiopType.body.copyWith(
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${edition.number} édition, ${edition.dates}',
                        style: JiopType.detail,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Logos on white, three per row.
class PartnerGrid extends StatelessWidget {
  const PartnerGrid({required this.partners, super.key});

  final List<EventSponsor> partners;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 10.0;
      final width = (constraints.maxWidth - 2 * gap) / 3;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final partner in partners)
            _PartnerTile(partner: partner, width: width),
        ],
      );
    },
  );
}

class _PartnerTile extends StatelessWidget {
  const _PartnerTile({required this.partner, required this.width});

  final EventSponsor partner;
  final double width;

  @override
  Widget build(BuildContext context) {
    final name = Center(
      child: Text(
        partner.name,
        textAlign: TextAlign.center,
        style: JiopType.detail.copyWith(
          color: JiopColors.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final logo = partner.logoUrl?.trim() ?? '';
    final site = Uri.tryParse(partner.websiteUrl?.trim() ?? '');
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: JiopColors.rule),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: site == null || !site.hasScheme
            ? null
            : () => openLink(context, site),
        child: Container(
          width: width,
          height: 84,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: logo.isEmpty
              ? name
              : Image.network(
                  logo,
                  fit: BoxFit.contain,
                  semanticLabel: partner.name,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, _, _) => name,
                ),
        ),
      ),
    );
  }
}

void openPartners(BuildContext context) {
  final page = JiopScope.share(context, const _PartnersPage());
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}

class _PartnersPage extends StatelessWidget {
  const _PartnersPage();

  @override
  Widget build(BuildContext context) {
    final store = JiopScope.of(context);
    final levels = <String, List<EventSponsor>>{};
    for (final sponsor in store.brand.sponsors) {
      levels.putIfAbsent(sponsor.level?.trim() ?? '', () => []).add(sponsor);
    }
    return JiopSubPage(
      title: 'Partenaires',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(jiopGutter, 20, jiopGutter, 40),
        children: [
          if (store.showsPreviousEdition)
            EditionNotice(
              label: store.previousEditionLabel,
              text: 'Merci aux partenaires de cette édition.',
            ),
          for (final MapEntry(key: level, value: partners)
              in levels.entries) ...[
            const SizedBox(height: 24),
            if (level.isNotEmpty) ...[
              Text(level.toUpperCase(), style: JiopType.chart(22)),
              const SizedBox(height: 8),
            ],
            PartnerGrid(partners: partners),
          ],
        ],
      ),
    );
  }
}

void openPresidentMessage(BuildContext context) {
  final page = JiopScope.share(context, const _PresidentPage());
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}

class _PresidentPage extends StatelessWidget {
  const _PresidentPage();

  @override
  Widget build(BuildContext context) {
    final store = JiopScope.of(context);
    final brand = store.brand;
    final message = brand.presidentMessage?.trim() ?? '';
    final named = editionNamedIn(message);
    final name = brand.presidentName?.trim() ?? '';
    return JiopSubPage(
      title: 'Mot du président',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(jiopGutter, 24, jiopGutter, 44),
        children: [
          Row(
            children: [
              Portrait(
                name: name,
                photoUrl: brand.presidentPhotoUrl,
                size: 104,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: JiopType.title.copyWith(fontSize: 21)),
                    const Text('Président des JIOP', style: JiopType.detail),
                  ],
                ),
              ),
            ],
          ),
          if (named != null && named != store.info.edition) ...[
            const SizedBox(height: 20),
            EditionNotice(
              label: '$named édition',
              text: 'Message publié pour cette édition.',
            ),
          ],
          const SizedBox(height: 20),
          for (final paragraph in message.split(RegExp(r'\n\s*\n')))
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                frenchSpacing(paragraph.trim()),
                style: JiopType.body.copyWith(fontSize: 17, height: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}
