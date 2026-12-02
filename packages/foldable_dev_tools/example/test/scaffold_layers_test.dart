// A FoldableScaffold built in FoldableShellRoute.buildPanes: the layers the
// Scaffold draws above its body (floating action button, drawers and their
// scrim, snack bars, bottom bar) are above the pages of the router, which
// are drawn in the body, and get the taps.
import 'package:flutter/gestures.dart' show HitTestResult;
import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_router/foldable_router.dart';
import 'package:foldable_scaffold/foldable_scaffold.dart';
import 'package:material_ui/material_ui.dart';

class _Shell extends FoldableShellRoute {
  const _Shell();

  @override
  List<FoldableShellChildRoute> get branches => const [_ListRoute()];

  @override
  Widget buildShell(BuildContext context, FoldableShellState shell) =>
      Material(child: shell.child);

  @override
  Widget? buildPanes(BuildContext context, FoldablePanes panes) {
    return FoldableBreakpointsScope(
      breakpoints: const FoldableBreakpoints(split: 840),
      child: FoldableScaffold(
        appBar: AppBar(
          title: const Text('Shell'),
          actions: [
            Builder(
              builder: (context) => IconButton(
                tooltip: 'Open the end drawer',
                icon: const Icon(Icons.tune),
                onPressed: () => Scaffold.of(context).openEndDrawer(),
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          key: const Key('fab'),
          onPressed: () => fabTaps++,
          child: const Icon(Icons.add),
        ),
        drawer: const Drawer(child: Center(child: Text('Start drawer'))),
        endDrawer: Drawer(
          child: Center(
            child: TextButton(
              key: const Key('end-drawer-button'),
              onPressed: () => endDrawerTaps++,
              child: const Text('End drawer'),
            ),
          ),
        ),
        body: panes.primary,
        secondaryBody: panes.hasSecondary ? panes.secondary : null,
        hasSecondaryBody: panes.hasSecondary,
      ),
    );
  }
}

class _ListRoute extends FoldableShellChildRoute {
  const _ListRoute();

  @override
  String get segment => '';

  @override
  FoldableShellParent get parent => const _Shell();

  @override
  Widget build(BuildContext context) => const _Page(label: 'list');
}

class _DetailRoute extends FoldableShellChildRoute {
  const _DetailRoute();

  @override
  String get segment => 'detail';

  @override
  FoldableShellParent get parent => const _ListRoute();

  @override
  Widget build(BuildContext context) => const _Page(label: 'detail');
}

int fabTaps = 0;
int endDrawerTaps = 0;
int pageTaps = 0;

/// A page that fills its pane and counts the taps it gets.
class _Page extends StatelessWidget {
  const _Page({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => pageTaps++,
        child: Center(child: Text(label)),
      ),
    );
  }
}

late FoldableRouter router;

Future<void> pumpApp(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  fabTaps = 0;
  endDrawerTaps = 0;
  pageTaps = 0;
  router = FoldableRouter(
    initial: const _Shell(),
    routes: {'/detail': (_) => const _DetailRoute()},
    notFoundBuilder: (context, uri) => const SizedBox(),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(routerConfig: router.routerConfig),
  );
  await tester.pumpAndSettle();
}

/// Whether a tap in the middle of [finder] reaches it (and not a page above).
bool isHit(WidgetTester tester, Finder finder) {
  final RenderBox box = tester.renderObject<RenderBox>(finder);
  final Offset center = box.localToGlobal(box.size.center(Offset.zero));
  final HitTestResult result = tester.hitTestOnBinding(center);
  return result.path.any((entry) => entry.target == box);
}

void main() {
  for (final (name, size) in [
    ('one pane', const Size(500, 800)),
    ('two panes', const Size(1200, 800)),
  ]) {
    testWidgets('$name: the floating action button is above the pages', (
      tester,
    ) async {
      await pumpApp(tester, size);
      await router.open(const _DetailRoute());
      await tester.pumpAndSettle();

      expect(isHit(tester, find.byKey(const Key('fab'))), isTrue);
      await tester.tap(find.byKey(const Key('fab')));
      expect(fabTaps, 1);
      expect(pageTaps, 0);

      // The pages still get the taps everywhere else.
      await tester.tap(find.text('detail'));
      expect(pageTaps, 1);
    });

    testWidgets('$name: the end drawer and its scrim are above the pages', (
      tester,
    ) async {
      await pumpApp(tester, size);
      await router.open(const _DetailRoute());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open the end drawer'));
      await tester.pumpAndSettle();
      expect(isHit(tester, find.byKey(const Key('end-drawer-button'))), isTrue);
      await tester.tap(find.byKey(const Key('end-drawer-button')));
      expect(endDrawerTaps, 1);

      // A tap on the scrim, over a page, closes the drawer instead of
      // reaching the page.
      await tester.tapAt(const Offset(20, 400));
      await tester.pumpAndSettle();
      expect(pageTaps, 0);
      expect(find.text('End drawer'), findsNothing);
    });
  }

  testWidgets('the start drawer is above the pages', (tester) async {
    await pumpApp(tester, const Size(500, 800));
    await router.open(const _DetailRoute());
    await tester.pumpAndSettle();

    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();

    expect(isHit(tester, find.text('Start drawer')), isTrue);
  });

  testWidgets('a snack bar of the shell scaffold is above the pages', (
    tester,
  ) async {
    await pumpApp(tester, const Size(500, 800));
    await router.open(const _DetailRoute());
    await tester.pumpAndSettle();

    ScaffoldMessenger.of(
      tester.element(find.byKey(const Key('fab'))),
    ).showSnackBar(
      SnackBar(
        content: const Text('Saved'),
        action: SnackBarAction(label: 'Undo', onPressed: () {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(isHit(tester, find.text('Undo').first), isTrue);
  });
}
