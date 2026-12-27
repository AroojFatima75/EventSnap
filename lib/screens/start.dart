// Splash, onboarding, log in and sign up.
import 'package:flutter/material.dart' hide Page;

import '../config.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'home.dart';
import 'join.dart';

void goHome(BuildContext context) => Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => const HomeScreen()), (_) => false);

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final repo = AppScope.of(context);
    await Future.wait([
      guard(context, repo.init),
      Future<void>.delayed(const Duration(milliseconds: 900)),
    ]);
    if (!mounted) return;
    // A QR opened in the browser arrives as ?code=XXXXXX
    final code = extractCode(Uri.base.queryParameters['code'] ?? '');
    final Widget next = code != null
        ? JoinScreen(initialCode: code)
        : repo.user != null
            ? const HomeScreen()
            : const OnboardingScreen();
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: plum,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.center_focus_strong, color: coral, size: 96),
              SizedBox(height: 16),
              Text('EventSnap',
                  style: TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
              Text('Scan. Snap. Share.', style: TextStyle(color: coral)),
            ],
          ),
        ),
      );
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _slides = [
    (6, 'Scan once. You\'re in.', 'Guests scan the event QR and join in seconds.'),
    (1, 'One album. Every angle.', 'Photos from all guests in one shared gallery.'),
    (3, 'You stay in control.', 'Approve photos, set limits and remove anything.'),
  ];
  final _controller = PageController();
  var _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Expanded(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (p) => setState(() => _page = p),
                    children: [
                      for (final (image, title, text) in _slides)
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(child: Cover(image, height: 360)),
                            const SizedBox(height: 32),
                            Text(title,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.headlineMedium),
                            const SizedBox(height: 12),
                            Text(text, textAlign: TextAlign.center),
                          ],
                        ),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _slides.length; i++)
                      Container(
                        width: i == _page ? 24 : 8,
                        height: 8,
                        margin: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: i == _page ? coral : lilac,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => _open(const AuthScreen()),
                  child: const Text('Host an event'),
                ),
                TextButton(
                  onPressed: () => _open(const JoinScreen()),
                  child: const Text('Join as a guest'),
                ),
              ],
            ),
          ),
        ),
      );
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController(text: isDemo ? 'sara@example.com' : '');
  final _password = TextEditingController(text: isDemo ? 'demo1234' : '');
  var _signUp = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final repo = AppScope.of(context);
    if (_signUp) {
      await repo.signUp(_name.text.trim(), _email.text.trim(), _password.text);
    } else {
      await repo.signIn(_email.text.trim(), _password.text);
    }
    if (mounted) goHome(context);
  }

  @override
  Widget build(BuildContext context) => Page(
        title: _signUp ? 'Create account' : 'Welcome back',
        children: [
          const Cover(5),
          const SizedBox(height: 16),
          Form(
            key: _form,
            child: Column(
              children: [
                if (_signUp) ...[
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'Name'),
                    validator: (v) => v!.trim().isEmpty ? 'Enter your name' : null,
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (v) => v!.contains('@') ? null : 'Enter a valid email',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                  validator: (v) => v!.length < 6 ? 'At least 6 characters' : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          BusyButton(label: _signUp ? 'Sign up' : 'Log in', onPressed: _submit),
          TextButton(
            onPressed: () => setState(() => _signUp = !_signUp),
            child: Text(_signUp ? 'Have an account? Log in' : 'New here? Create an account'),
          ),
        ],
      );
}
