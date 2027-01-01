import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:url_launcher/url_launcher.dart';

import 'jiop_eye.dart';
import 'jiop_programme.dart';
import 'jiop_theme.dart';

/// Side margin of every page.
const jiopGutter = 24.0;

/// Corner of every panel.
const jiopRadius = 16.0;

/// One line of [JiopType.chart] whose box is exactly the height of its
/// capitals, so that lines of different sizes sit on the same baseline.
class ChartText extends StatelessWidget {
  const ChartText(
    this.text, {
    required this.size,
    this.color = JiopColors.ink,
    this.scalable = false,
    super.key,
  });

  final String text;
  final double size;
  final Color color;

  /// Follow the reader's text size. Off for text that is already large.
  final bool scalable;

  static const maxScale = 1.3;

  /// [width] grown with the text it holds.
  static double widthFor(BuildContext context, double width) =>
      MediaQuery.textScalerOf(
        context,
      ).clamp(maxScaleFactor: maxScale).scale(width);

  @override
  Widget build(BuildContext context) {
    final scaler = scalable
        ? MediaQuery.textScalerOf(context).clamp(maxScaleFactor: maxScale)
        : TextScaler.noScaling;
    final capHeight = scaler.scale(size) * .7;
    return SizedBox(
      height: capHeight,
      child: OverflowBox(
        fit: OverflowBoxFit.deferToChild,
        alignment: Alignment.topCenter,
        maxHeight: double.infinity,
        child: Baseline(
          baseline: capHeight,
          baselineType: TextBaseline.alphabetic,
          child: Text(
            text.toUpperCase(),
            maxLines: 1,
            softWrap: false,
            semanticsLabel: text,
            textScaler: scaler,
            style: JiopType.chart(size, color: color),
          ),
        ),
      ),
    );
  }
}

/// A title that shrinks rather than break in the middle of a word.
class _OneLine extends StatelessWidget {
  const _OneLine(this.text, {required this.size});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(
      text.toUpperCase(),
      semanticsLabel: text,
      style: JiopType.chart(size),
    ),
  );
}

/// Title of a section, with an optional action on its right.
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {this.action, this.onAction, super.key});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(
        child: Semantics(header: true, child: _OneLine(title, size: 25)),
      ),
      if (action != null)
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.only(left: 8),
            alignment: Alignment.centerRight,
          ),
          child: Text(action!),
        ),
    ],
  );
}

/// Says that what follows belongs to an earlier congress.
class EditionNotice extends StatelessWidget {
  const EditionNotice({required this.label, required this.text, super.key});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
    decoration: BoxDecoration(
      color: const Color(0xFFE4EBF8),
      borderRadius: BorderRadius.circular(jiopRadius),
    ),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label. ',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(text: text),
        ],
      ),
      style: JiopType.detail.copyWith(color: JiopColors.ink),
    ),
  );
}

/// Round portrait, or the person's initials when there is no photo.
class Portrait extends StatelessWidget {
  const Portrait({
    required this.name,
    required this.size,
    this.photoUrl,
    this.onDark = false,
    super.key,
  });

  final String name;
  final double size;
  final String? photoUrl;
  final bool onDark;

  static String initialsOf(String name) {
    final key = personKey(name);
    if (key == null) {
      return name.isEmpty ? '' : name.characters.first.toUpperCase();
    }
    final parts = key.split('|');
    return '${parts[0]}${parts[1].characters.first}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: onDark ? const Color(0xFF2B4186) : const Color(0xFFDFE8F7),
      child: Center(
        child: ExcludeSemantics(
          child: ChartText(
            initialsOf(name),
            size: size * .36,
            color: onDark ? Colors.white : JiopColors.royal,
          ),
        ),
      ),
    );
    final url = photoUrl?.trim() ?? '';
    return SizedBox.square(
      dimension: size,
      child: ClipOval(
        child: url.isEmpty
            ? fallback
            : Image.network(
                url,
                fit: BoxFit.cover,
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                semanticLabel: name,
                errorBuilder: (_, _, _) => fallback,
                frameBuilder: (_, child, frame, loaded) =>
                    frame == null && !loaded ? fallback : child,
              ),
      ),
    );
  }
}

/// What a page shows when it has nothing to list.
class EmptyNote extends StatelessWidget {
  const EmptyNote({
    required this.title,
    required this.text,
    this.action,
    this.onAction,
    super.key,
  });

  final String title;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(36, 44, 36, 44),
    child: Column(
      children: [
        const SizedBox(
          width: 76,
          height: 76 * JiopLidsPainter.aspect,
          child: CustomPaint(painter: JiopLidsPainter(openness: .12)),
        ),
        const SizedBox(height: 14),
        Text(title, textAlign: TextAlign.center, style: JiopType.title),
        const SizedBox(height: 6),
        Text(text, textAlign: TextAlign.center, style: JiopType.detail),
        if (action != null) ...[
          const SizedBox(height: 18),
          OutlinedButton(onPressed: onAction, child: Text(action!)),
        ],
      ],
    ),
  );
}

Color colorOfFormat(JiopFormat format) => switch (format) {
  JiopFormat.live => JiopColors.lid,
  JiopFormat.workshop => JiopColors.iris,
  JiopFormat.roundTable => JiopColors.royal,
  JiopFormat.pause => JiopColors.inkSoft,
  JiopFormat.other => JiopColors.ink,
};

String nameOfFormat(JiopFormat format) => switch (format) {
  JiopFormat.live => 'Chirurgie en direct',
  JiopFormat.workshop => 'Atelier',
  JiopFormat.roundTable => 'Table ronde',
  JiopFormat.pause => 'Pause',
  JiopFormat.other => 'Session',
};

void showJiopMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));

Future<void> openLink(BuildContext context, Uri uri) async {
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    opened = false;
  }
  if (opened || !context.mounted) return;
  showJiopMessage(
    context,
    uri.scheme == 'tel'
        ? "Cet appareil ne peut pas appeler. Le numéro : ${uri.path}"
        : "Le lien ne s'est pas ouvert. Vérifiez votre connexion et réessayez.",
  );
}

/// Name of a tab, at the top of its page.
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {this.trailing, super.key});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 48),
    child: Row(
      children: [
        Expanded(
          child: Semantics(header: true, child: _OneLine(title, size: 36)),
        ),
        ?trailing,
      ],
    ),
  );
}

class JiopSearchField extends StatelessWidget {
  const JiopSearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(26)),
      borderSide: BorderSide(color: Color(0xFF8C98B5)),
    );
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: JiopType.body.copyWith(height: 1.2),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: JiopType.body.copyWith(
          height: 1.2,
          color: JiopColors.inkSoft,
        ),
        filled: true,
        fillColor: JiopColors.sheet,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        prefixIcon: const Icon(Icons.search_rounded, color: JiopColors.royal),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Effacer la recherche',
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
              ),
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: JiopColors.royal, width: 2),
        ),
      ),
    );
  }
}

/// A filter that can be on or off.
class JiopChip extends StatelessWidget {
  const JiopChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color = JiopColors.royal,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        // The chip is 38 high; the padding makes the target 48.
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? color : JiopColors.sheet,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: selected ? color : JiopColors.rule),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : JiopColors.ink,
            ),
          ),
        ),
      ),
    ),
  );
}
