import 'package:flutter/material.dart' hide Page;
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../config.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

class QrTicketScreen extends StatelessWidget {
  const QrTicketScreen(this.event, {super.key});
  final Event event;

  @override
  Widget build(BuildContext context) {
    final link = joinLink(webUrl, event.code);
    const white = TextStyle(color: Colors.white);
    return Page(
      title: 'You\'re live!',
      bottom: FilledButton(
        onPressed: () async {
          await Clipboard.setData(
              ClipboardData(text: webUrl.isEmpty ? event.code : link));
          if (context.mounted) showMessage(context, 'Copied');
        },
        child: Text(webUrl.isEmpty ? 'Copy event code' : 'Copy join link'),
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: plum, borderRadius: BorderRadius.circular(28)),
          child: Column(
            children: [
              Text(event.name, style: white.copyWith(fontSize: 24, fontWeight: FontWeight.bold)),
              Text(formatDate(event.startsAt), style: white),
              const SizedBox(height: 20),
              ColoredBox(
                color: Colors.white,
                child: QrImageView(data: link, size: 240, padding: const EdgeInsets.all(14)),
              ),
              const SizedBox(height: 20),
              const Text('Scan to add your photos', style: white),
              SelectableText('Code: ${event.code}',
                  style: const TextStyle(color: coral, fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }
}
