import 'package:material_ui/material_ui.dart';
import 'package:foldable_router/foldable_router.dart';

import '../routes.dart';
import '../session.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? _color;

  Future<void> _pickColor() async {
    // push adds one page and completes with the value given to pop.
    final picked = await FoldableRouter.of(
      context,
    ).push<String>(const ColorPickerRoute());
    if (mounted && picked != null) setState(() => _color = picked);
  }

  @override
  Widget build(BuildContext context) {
    final router = FoldableRouter.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('foldable_dev_tools example')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Section(
              'open',
              'The app runs inside a shell (ScaffoldShellRoute) drawn by a '
                  'FoldableScaffold. '
                  'open replaces the stack with the route and its parents; '
                  'inside the shell it only replaces the stack of the branch '
                  'that route belongs to. Watch the stack below.',
            ),
            FilledButton(
              key: const Key('open-user'),
              onPressed: () => router.open(const UserRoute(id: '7')),
              child: const Text("open(UserRoute(id: '7'))"),
            ),
            OutlinedButton(
              key: const Key('open-users'),
              onPressed: () => router.open(const UsersRoute()),
              child: const Text('open(UsersRoute())'),
            ),
            const _Section(
              'Auth guard',
              'ProfileRoute has an async redirect (800 ms). It also guards '
                  'its child SettingsRoute. This page stays while it runs.',
            ),
            ListenableBuilder(
              listenable: session,
              builder: (context, _) => Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  Text(
                    session.loggedIn ? 'Logged in' : 'Logged out',
                    key: const Key('session'),
                  ),
                  if (session.loggedIn)
                    TextButton(
                      key: const Key('logout'),
                      onPressed: () {
                        session.logout();
                        router.refresh();
                      },
                      child: const Text('Log out'),
                    )
                  else
                    TextButton(
                      key: const Key('open-login'),
                      onPressed: () => router.open(const LoginRoute()),
                      child: const Text('open(LoginRoute())'),
                    ),
                ],
              ),
            ),
            FilledButton(
              key: const Key('open-profile'),
              onPressed: () => router.open(const ProfileRoute()),
              child: const Text('open(ProfileRoute())'),
            ),
            OutlinedButton(
              key: const Key('open-settings'),
              onPressed: () => router.open(const SettingsRoute()),
              child: const Text('open(SettingsRoute())'),
            ),
            const _Section(
              'push with result',
              'ColorPickerRoute lives outside the shell: push shows it '
                  'full-screen above the tab bar and answers with pop.',
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                FilledButton(
                  key: const Key('pick-color'),
                  onPressed: _pickColor,
                  child: const Text('push<String>(ColorPickerRoute())'),
                ),
                Text('Picked: ${_color ?? 'nothing yet'}'),
              ],
            ),
            const _Section(
              'Deep links',
              'openUri goes from a URI to a route with the same lookup as a '
                  'deep link or the web address bar; routeFor only looks it '
                  'up.',
            ),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton.tonal(
                  key: const Key('open-uri'),
                  onPressed: () =>
                      router.openUri(Uri.parse('/users/detail?id=42')),
                  child: const Text("openUri('/users/detail?id=42')"),
                ),
                OutlinedButton(
                  key: const Key('open-unknown-uri'),
                  onPressed: () => router.openUri(Uri.parse('/nope')),
                  child: const Text("openUri('/nope')"),
                ),
              ],
            ),
            const _Section(
              'Dialogs and the navigator key',
              'navigatorKey reaches the root navigator from anywhere: the '
                  'dialog opens above the shell and its panes. Close it with '
                  'Navigator.pop, not router.pop.',
            ),
            OutlinedButton(
              key: const Key('show-dialog'),
              onPressed: () => showDialog<void>(
                context: router.navigatorKey.currentContext!,
                builder: (context) => AlertDialog(
                  title: const Text('A dialog'),
                  content: Text('The router is at ${router.location}.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
              child: const Text('showDialog(navigatorKey.currentContext)'),
            ),
            const _Section(
              'Not found',
              'Every route instance is valid, so the not-found page is only '
                  'reached from a URL: on web, type /nope (or /users/detail '
                  'without ?id=) in the address bar.',
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.body);

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          Text(body, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
