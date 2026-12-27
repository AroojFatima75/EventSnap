// Two steps: the basics, then house rules.
import 'package:flutter/material.dart' hide Page;

import '../models.dart';
import '../widgets.dart';
import 'qr_ticket.dart';

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _venue = TextEditingController();
  final _draft = EventDraft(name: '', venue: '', type: 'Wedding', startsAt: DateTime.now());

  @override
  void dispose() {
    _name.dispose();
    _venue.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _draft.startsAt,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(_draft.startsAt));
    if (time == null || !mounted) return;
    setState(() => _draft.startsAt =
        DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  @override
  Widget build(BuildContext context) => Page(
        title: 'New event',
        bottom: FilledButton(
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            _draft
              ..name = _name.text.trim()
              ..venue = _venue.text.trim();
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => HouseRulesScreen(_draft)));
          },
          child: const Text('Continue'),
        ),
        children: [
          Form(
            key: _form,
            child: TextFormField(
              controller: _name,
              maxLength: 80,
              decoration: const InputDecoration(labelText: 'Event name'),
              validator: (v) => v!.trim().isEmpty ? 'Enter the event name' : null,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final t in const ['Wedding', 'Birthday', 'Campus', 'Other'])
                ChoiceChip(
                  label: Text(t),
                  selected: _draft.type == t,
                  onSelected: (_) => setState(() => _draft.type = t),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              title: const Text('Date & time'),
              subtitle: Text(formatDate(_draft.startsAt)),
              trailing: const Icon(Icons.event),
              onTap: _pickDate,
            ),
          ),
          const SizedBox(height: 12),
          TextField(controller: _venue, decoration: const InputDecoration(labelText: 'Venue')),
        ],
      );
}

class HouseRulesScreen extends StatefulWidget {
  const HouseRulesScreen(this.draft, {super.key});
  final EventDraft draft;

  @override
  State<HouseRulesScreen> createState() => _HouseRulesScreenState();
}

class _HouseRulesScreenState extends State<HouseRulesScreen> {
  Widget _rule(String title, String subtitle, bool value, ValueChanged<bool> onChanged) => Card(
        child: SwitchListTile(
          title: Text(title),
          subtitle: Text(subtitle),
          value: value,
          onChanged: (v) => setState(() => onChanged(v)),
        ),
      );

  Future<void> _create() async {
    final event = await AppScope.of(context).createEvent(widget.draft);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => QrTicketScreen(event)), (r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    return Page(
      title: 'House rules',
      bottom: BusyButton(label: 'Create event', onPressed: _create),
      children: [
        _rule('Approve before showing', 'You review every guest photo', d.requireApproval,
            (v) => d.requireApproval = v),
        _rule('Allow downloads', 'Guests can copy photo links', d.allowDownloads,
            (v) => d.allowDownloads = v),
        _rule('Allow likes', 'Guests can react to moments', d.allowLikes, (v) => d.allowLikes = v),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text('Photos per guest: ${d.photoLimit}'),
                Slider(
                  value: d.photoLimit.toDouble(),
                  min: 5,
                  max: 100,
                  divisions: 19,
                  onChanged: (v) => setState(() => d.photoLimit = v.round()),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
