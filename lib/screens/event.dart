// Event gallery. The host also gets stats, QR, review and guests.
import 'dart:async';

import 'package:flutter/material.dart' hide Page;

import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'manage.dart';
import 'photo_view.dart';
import 'qr_ticket.dart';
import 'upload.dart';

class EventScreen extends StatefulWidget {
  const EventScreen({super.key, required this.eventId});
  final String eventId;

  @override
  State<EventScreen> createState() => _EventScreenState();
}

class _EventScreenState extends State<EventScreen> {
  Event? _event;
  List<Photo> _photos = [];
  String? _error;
  var _filter = 'All';
  var _loading = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    // Picks up other guests' photos.
    _timer = Timer.periodic(const Duration(seconds: 8), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    try {
      final repo = AppScope.of(context);
      final event = await repo.getEvent(widget.eventId);
      final photos = await repo.photos(widget.eventId);
      if (mounted) {
        setState(() {
          _event = event;
          _photos = photos;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      _loading = false;
    }
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final event = _event;
    if (event == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: _error == null ? const CircularProgressIndicator() : Text(_error!)),
      );
    }
    final me = AppScope.of(context).user!;
    final isHost = event.hostId == me.id;
    final approved = _photos.where((p) => !p.pending).toList();
    final shown = switch (_filter) {
      'Top liked' => [...approved]..sort((a, b) => b.likes.compareTo(a.likes)),
      'My uploads' => _photos.where((p) => p.userId == me.id).toList(),
      _ => approved,
    };
    final pending = _photos.where((p) => p.pending).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(event.name),
        actions: [
          IconButton(
            tooltip: 'Show QR code',
            icon: const Icon(Icons.qr_code_2),
            onPressed: () => _open(QrTicketScreen(event)),
          ),
          if (isHost)
            IconButton(
              tooltip: 'Guests',
              icon: const Icon(Icons.group_outlined),
              onPressed: () => _open(GuestsScreen(event)),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: coral,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('Add photos'),
        onPressed: () => _open(UploadScreen(event)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${approved.length} photos · ${event.guestCount} guests'),
                    if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
                    if (isHost && pending > 0)
                      Card(
                        child: ListTile(
                          title: const Text('Review pending'),
                          trailing: Text('$pending', style: const TextStyle(color: coral, fontSize: 20)),
                          onTap: () => _open(ReviewScreen(event)),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final f in const ['All', 'Top liked', 'My uploads'])
                          ChoiceChip(
                            label: Text(f),
                            selected: _filter == f,
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (shown.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(padding: EdgeInsets.all(48), child: Center(child: Text('No photos yet.'))),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220, mainAxisSpacing: 10, crossAxisSpacing: 10),
                itemCount: shown.length,
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () => _open(PhotoViewScreen(event: event, photos: shown, index: i)),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        PhotoImage(shown[i]),
                        if (shown[i].pending)
                          const Align(
                              alignment: Alignment.topRight,
                              child: Padding(padding: EdgeInsets.all(6), child: Chip(label: Text('Pending')))),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
