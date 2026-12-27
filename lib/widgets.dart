import 'package:flutter/material.dart';

import 'data/repo.dart';
import 'models.dart';
import 'theme.dart';

/// Gives every screen access to the data layer.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.repo, required super.child});
  final Repo repo;

  static Repo of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.repo;

  @override
  bool updateShouldNotify(AppScope oldWidget) => repo != oldWidget.repo;
}

void showMessage(BuildContext context, Object message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$message')));
}

/// Runs an action and shows any error. Returns true on success.
Future<bool> guard(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } catch (e) {
    if (context.mounted) showMessage(context, e);
    return false;
  }
}

/// A button that shows a spinner and blocks double taps.
class BusyButton extends StatefulWidget {
  const BusyButton({super.key, required this.label, required this.onPressed});
  final String label;
  final Future<void> Function()? onPressed;

  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  var _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await guard(context, widget.onPressed!);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: _busy || widget.onPressed == null ? null : _run,
        child: _busy
            ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator())
            : Text(widget.label),
      );
}

/// Keeps content phone-width on large browser windows.
class Page extends StatelessWidget {
  const Page({super.key, this.title, required this.children, this.bottom});
  final String? title;
  final List<Widget> children;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: title == null ? null : AppBar(title: Text(title!)),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(padding: const EdgeInsets.all(20), children: children),
                  ),
                  if (bottom != null)
                    Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 16), child: bottom),
                ],
              ),
            ),
          ),
        ),
      );
}

class PhotoImage extends StatelessWidget {
  const PhotoImage(this.photo, {super.key, this.fit = BoxFit.cover});
  final Photo photo;
  final BoxFit fit;

  Widget _broken(BuildContext context, Object error, StackTrace? stack) =>
      const ColoredBox(color: lilac, child: Icon(Icons.broken_image_outlined));

  @override
  Widget build(BuildContext context) {
    if (photo.bytes != null) {
      return Image.memory(photo.bytes!, fit: fit, errorBuilder: _broken);
    }
    if (photo.asset != null) {
      return Image.asset(photo.asset!, fit: fit, errorBuilder: _broken);
    }
    return Image.network(photo.url!, fit: fit, errorBuilder: _broken);
  }
}

/// A rounded picture from the app's own assets.
class Cover extends StatelessWidget {
  const Cover(this.number, {super.key, this.height = 180, this.width = double.infinity});
  final int number;
  final double height;
  final double width;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.asset('assets/demo/photo$number.jpg',
            height: height, width: width, fit: BoxFit.cover),
      );
}

String formatDate(DateTime d) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  return '${d.day} ${months[d.month - 1]} ${d.year}, $hour:$minute ${d.hour < 12 ? 'AM' : 'PM'}';
}
