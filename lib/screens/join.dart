// Guest join: scan the QR or type the code.
import 'package:flutter/material.dart' hide Page;
import 'package:mobile_scanner/mobile_scanner.dart';

import '../models.dart';
import '../widgets.dart';
import 'event.dart';
import 'start.dart';

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key, this.initialCode});
  final String? initialCode;

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  late final _code = TextEditingController(text: widget.initialCode ?? '');
  late final _name = TextEditingController(text: AppScope.of(context).user?.name ?? '');

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final code = await Navigator.of(context)
        .push(MaterialPageRoute<String>(builder: (_) => const ScannerScreen()));
    if (code != null && mounted) setState(() => _code.text = code);
  }

  Future<void> _join() async {
    final code = extractCode(_code.text);
    if (code == null) throw AppException('Enter the 6 character event code.');
    if (_name.text.trim().isEmpty) throw AppException('Enter your name.');
    final event = await AppScope.of(context).joinEvent(code, _name.text.trim());
    if (!mounted) return;
    final navigator = Navigator.of(context);
    goHome(context);
    navigator.push(MaterialPageRoute<void>(builder: (_) => EventScreen(eventId: event.id)));
  }

  @override
  Widget build(BuildContext context) => Page(
        title: 'Join an event',
        children: [
          const Cover(1),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _scan,
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Scan the event QR'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(labelText: 'Event code'),
          ),
          const SizedBox(height: 12),
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Your name')),
          const SizedBox(height: 20),
          BusyButton(label: 'Join & add photos', onPressed: _join),
          const SizedBox(height: 8),
          const Text('No account needed', textAlign: TextAlign.center),
        ],
      );
}

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  var _done = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Scan to join')),
        body: MobileScanner(
          onDetect: (capture) {
            if (_done) return;
            for (final barcode in capture.barcodes) {
              final code = extractCode(barcode.rawValue ?? '');
              if (code != null) {
                _done = true;
                Navigator.of(context).pop(code);
                return;
              }
            }
          },
        ),
      );
}
