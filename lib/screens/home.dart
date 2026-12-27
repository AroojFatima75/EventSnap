// Dashboard with live / upcoming / past events, and the profile.
import 'package:flutter/material.dart' hide Page;

import '../config.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'create_event.dart';
import 'event.dart';
import 'join.dart';
import 'start.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Event>? _events;
  var _tab = 0;
  var _filter = 'Live';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await guard(context, () async {
      final events = await AppScope.of(context).myEvents();
      if (mounted) setState(() => _events = events);
    });
    if (mounted && _events == null) setState(() => _events = []);
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) await _load();
  }

  String _status(Event e) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(e.startsAt.year, e.startsAt.month, e.startsAt.day);
    return day == today ? 'Live' : (day.isAfter(today) ? 'Upcoming' : 'Past');
  }

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).user ?? AppUser(id: '', name: '');
    return Scaffold(
      body: SafeArea(child: _tab == 0 ? _home(user) : _profile(user)),
      floatingActionButton: FloatingActionButton(
        backgroundColor: coral,
        foregroundColor: Colors.white,
        tooltip: 'Scan to join',
        onPressed: () => _open(const JoinScreen()),
        child: const Icon(Icons.qr_code_scanner),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        backgroundColor: Colors.white,
        indicatorColor: lilac,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Me'),
        ],
      ),
    );
  }

  Widget _home(AppUser user) {
    final events = _events;
    if (events == null) return const Center(child: CircularProgressIndicator());
    final shown = events.where((e) => _status(e) == _filter).toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Hi, ${user.name.split(' ').first}',
              style: Theme.of(context).textTheme.headlineMedium),
          Text(isDemo ? 'Demo mode: sample data' : '${events.length} events'),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              for (final f in const ['Live', 'Upcoming', 'Past'])
                ChoiceChip(
                  label: Text(f),
                  selected: _filter == f,
                  onSelected: (_) => setState(() => _filter = f),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (shown.isEmpty)
            const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('No events here yet.'))),
          for (final e in shown)
            Card(
              child: ListTile(
                leading: Cover(
                  switch (e.type) {
                    'Birthday' => 4,
                    'Campus' => 6,
                    'Wedding' => e.name.contains('Mehndi') ? 3 : 1,
                    _ => 5,
                  },
                  height: 56,
                  width: 56,
                ),
                title: Text(e.name),
                subtitle: Text('${formatDate(e.startsAt)}\n${e.photoCount} photos · ${e.guestCount} guests'),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(EventScreen(eventId: e.id)),
              ),
            ),
          const SizedBox(height: 16),
          if (!user.isGuest)
            FilledButton(
              onPressed: () => _open(const CreateEventScreen()),
              child: const Text('Create new event'),
            ),
          const SizedBox(height: 64),
        ],
      ),
    );
  }

  Widget _profile(AppUser user) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          CircleAvatar(
            radius: 48,
            backgroundColor: plum,
            child: Text(user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                style: const TextStyle(color: Colors.white, fontSize: 36)),
          ),
          const SizedBox(height: 12),
          Text(user.name, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
          Text(user.isGuest ? 'Guest' : user.email, textAlign: TextAlign.center),
          const SizedBox(height: 32),
          BusyButton(
            label: 'Log out',
            onPressed: () async {
              await AppScope.of(context).signOut();
              if (!mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute<void>(builder: (_) => const OnboardingScreen()), (_) => false);
            },
          ),
        ],
      );
}
