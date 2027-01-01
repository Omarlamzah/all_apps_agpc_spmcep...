import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import 'jiop_frame.dart';
import 'jiop_theme.dart';
import 'jiop_widgets.dart';

void openProgrammePdf(BuildContext context, String url, String title) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JiopPdfPage(url: url, title: title),
      ),
    );

class JiopPdfPage extends StatefulWidget {
  const JiopPdfPage({required this.url, required this.title, super.key});

  final String url;
  final String title;

  @override
  State<JiopPdfPage> createState() => _JiopPdfPageState();
}

class _JiopPdfPageState extends State<JiopPdfPage> {
  int _attempt = 0;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.parse(widget.url);
    return JiopSubPage(
      title: widget.title,
      action: IconButton(
        tooltip: 'Ouvrir dans une autre application',
        icon: const Icon(Icons.open_in_new_rounded),
        onPressed: () => openLink(context, uri),
      ),
      child: PdfViewer.uri(
        uri,
        key: ValueKey(_attempt),
        params: PdfViewerParams(
          backgroundColor: const Color(0xFFDCE3F0),
          loadingBannerBuilder: (context, downloaded, total) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  value: total == null || total == 0
                      ? null
                      : downloaded / total,
                  color: JiopColors.royal,
                ),
                const SizedBox(height: 14),
                const Text('Chargement du PDF', style: JiopType.detail),
              ],
            ),
          ),
          errorBannerBuilder: (context, _, _, _) => Center(
            child: EmptyNote(
              title: "Le PDF ne s'ouvre pas",
              text: 'Vérifiez votre connexion et réessayez.',
              action: 'Réessayer',
              onAction: () => setState(() => _attempt++),
            ),
          ),
        ),
      ),
    );
  }
}
