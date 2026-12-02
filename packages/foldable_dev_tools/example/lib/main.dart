import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:foldable_dev_tools/foldable_dev_tools.dart';
import 'package:foldable_router/foldable_router.dart';
import 'package:foldable_scaffold/foldable_scaffold.dart';
import 'package:material_ui/material_ui.dart';

import 'routes.dart';

export 'routes.dart';
export 'shell.dart';

/// `foldable_router` and `foldable_scaffold` together, under the dev tools.
///
/// Three tabs (Home, Users, Profile) in a shell drawn by a `FoldableScaffold`
/// (see `shell.dart`): the Users tab shows the list and the detail side by
/// side from 840 wide or on a fold, the others keep one pane. Open the dev
/// tools with the bug button in the corner: pick a device, add a hinge, slow
/// the animations down and watch the panes and the navigation log.
void main() {
  usePathUrlStrategy();
  runApp(DevToolsExampleApp(router: createRouter()));
}

class DevToolsExampleApp extends StatelessWidget {
  const DevToolsExampleApp({super.key, required this.router, this.controller});

  final FoldableRouter router;

  /// The state of the dev tools, for tests. One is created when omitted.
  final FoldableDevToolsController? controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'foldable_dev_tools example',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      darkTheme: ThemeData.dark(useMaterial3: true),
      routerConfig: router.routerConfig,
      builder: (context, child) => FoldableDevTools(
        controller: controller,
        router: router,
        // On iOS: the fold and the side where the device wants its vertical
        // bars (iPhone Duo), read by every FoldableScaffold below. Elsewhere
        // it does nothing.
        child: FoldablePlatformScope(child: child!),
      ),
    );
  }
}
