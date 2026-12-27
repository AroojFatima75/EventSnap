// Host tools: review queue and guest list.
import 'package:flutter/material.dart' hide Page;

import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen(this.event, {super.key});
  final Event event;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  List<Photo>? _pending;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() => guard(context, () async {
        final photos = await AppScope.of(context).photos(widget.event.id);
        if (mounted) setState(() => _pending = photos.where((p) => p.pending).toList());
      });

  Future<void> _act(Future<void> Function() action) async {
    await guard(context, action);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    final pending = _pending;
    return Page(
      title: 'Review queue',
      children: [
        if (pending == null) const Center(child: CircularProgressIndicator()),
        if (pending != null && pending.isEmpty) const Center(child: Text('All caught up.')),
        for (final p in pending ?? <Photo>[])
          Card(
            child: ListTile(
              leading: SizedBox.square(dimension: 56, child: PhotoImage(p)),
              title: Text(p.uploader),
              subtitle: Text(p.caption),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Approve',
                    icon: const Icon(Icons.check_circle, color: Colors.green),
                    onPressed: () => _act(() => repo.approve(p)),
                  ),
                  IconButton(
                    tooltip: 'Reject',
                    icon: const Icon(Icons.cancel, color: coral),
                    onPressed: () => _act(() => repo.deletePhoto(p)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class GuestsScreen extends StatefulWidget {
  const GuestsScreen(this.event, {super.key});
  final Event event;

  @override
  State<GuestsScreen> createState() => _GuestsScreenState();
}

class _GuestsScreenState extends State<GuestsScreen> {
  late final Future<List<Guest>> _guests = AppScope.of(context).guests(widget.event.id);

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Guest>>(
        future: _guests,
        builder: (context, snapshot) => Page(
          title: 'Guests',
          children: [
            if (snapshot.hasError) Text('${snapshot.error}'),
            if (snapshot.connectionState != ConnectionState.done)
              const Center(child: CircularProgressIndicator()),
            if (snapshot.data?.isEmpty ?? false) const Center(child: Text('No guests yet.')),
            for (final g in snapshot.data ?? <Guest>[])
              Card(
                child: ListTile(
                  leading: const CircleAvatar(backgroundColor: lilac, child: Icon(Icons.person, color: plum)),
                  title: Text(g.name),
                  subtitle: Text('${g.photoCount} photos'),
                ),
              ),
          ],
        ),
      );
}
