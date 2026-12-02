import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_router/foldable_router.dart';
import 'package:material_ui/material_ui.dart';

/// A layout that declares its panes the way `FoldableScaffold` does: when it
/// may split ([canSplit]) both panes show as soon as the stack has a second
/// page; otherwise only one pane shows at a time. The router learns this from
/// the frames after the frame that built them.
class DeclaredShell extends FoldableShellRoute {
  const DeclaredShell();

  @override
  List<FoldableShellChildRoute> get branches => const [ListRoute()];

  @override
  Widget buildShell(BuildContext context, FoldableShellState shell) =>
      Material(child: shell.child);

  @override
  Widget? buildPanes(BuildContext context, FoldablePanes panes) {
    final bool split = canSplit && panes.hasSecondary;
    final bool primaryVisible = split || !panes.hasSecondary;
    final bool secondaryVisible = panes.hasSecondary;
    return FoldableScaffoldScope(
      canSplit: canSplit,
      child: FoldablePaneLayout(
        primaryVisible: primaryVisible,
        secondaryVisible: secondaryVisible,
        child: Row(
          children: <Widget>[
            if (primaryVisible)
              Expanded(child: panes.primary)
            else
              SizedBox(width: 0, child: panes.primary),
            if (secondaryVisible) Expanded(child: panes.secondary),
          ],
        ),
      ),
    );
  }
}

/// Whether the layout is wide enough to show two panes.
bool canSplit = true;

class ListRoute extends FoldableShellChildRoute {
  const ListRoute();

  @override
  String get segment => 'list';

  @override
  FoldableShellParent get parent => const DeclaredShell();

  @override
  Widget build(BuildContext context) => const _Page(label: 'list');
}

class DetailRoute extends FoldableShellChildRoute {
  const DetailRoute();

  @override
  String get segment => 'detail';

  @override
  FoldableShellParent get parent => const ListRoute();

  @override
  Widget build(BuildContext context) => const _Page(label: 'detail');
}

class DeepRoute extends FoldableShellChildRoute {
  const DeepRoute();

  @override
  String get segment => 'deep';

  @override
  FoldableShellParent get parent => const DetailRoute();

  @override
  Widget build(BuildContext context) => const _Page(label: 'deep');
}

class _Page extends StatelessWidget {
  const _Page({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Scaffold(
    key: Key('page $label'),
    appBar: AppBar(title: Text(label)),
    body: Column(children: <Widget>[Text(label), const _TestHero()]),
  );
}

/// The same hero on every page, whose shuttle is easy to detect mid-flight.
class _TestHero extends StatelessWidget {
  const _TestHero();

  @override
  Widget build(BuildContext context) => Hero(
    tag: 'hero',
    flightShuttleBuilder: (context, animation, direction, from, to) =>
        const SizedBox(key: Key('hero shuttle'), width: 40, height: 40),
    child: const SizedBox(width: 40, height: 40),
  );
}

void main() {
  setUp(() => canSplit = true);

  Future<FoldableRouter> pumpRouter(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1000, 800);
    addTearDown(tester.view.reset);
    final router = FoldableRouter(
      initial: const ListRoute(),
      routes: <String, FoldableRouteFactory>{
        '/list': (params) => const ListRoute(),
        '/list/detail': (params) => const DetailRoute(),
        '/list/detail/deep': (params) => const DeepRoute(),
      },
      notFoundBuilder: (context, uri) => const SizedBox.shrink(),
    );
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: router.routerConfig),
    );
    await tester.pumpAndSettle();
    return router;
  }

  /// Pumps the frames of a page change and checks whether a hero shuttle was
  /// drawn in any of them.
  Future<void> expectFlight(WidgetTester tester, {required bool flies}) async {
    var flew = false;
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      flew |= find.byKey(const Key('hero shuttle')).evaluate().isNotEmpty;
    }
    expect(flew, flies);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hero shuttle')), findsNothing);
  }

  testWidgets('no flight when the push from the root page opens the second '
      'pane', (tester) async {
    final router = await pumpRouter(tester);

    router.open(const DetailRoute());
    await expectFlight(tester, flies: false);
    expect(find.byKey(const Key('page list')), findsOneWidget);
    expect(find.byKey(const Key('page detail')), findsOneWidget);
  });

  testWidgets('no flight when a push happens in two panes', (tester) async {
    final router = await pumpRouter(tester);
    router.open(const DetailRoute());
    await tester.pumpAndSettle();

    router.open(const DeepRoute());
    await expectFlight(tester, flies: false);
  });

  testWidgets('no flight when the pop back to the root page closes the '
      'second pane', (tester) async {
    final router = await pumpRouter(tester);
    router.open(const DetailRoute());
    await tester.pumpAndSettle();

    router.pop();
    await expectFlight(tester, flies: false);
    expect(router.stack.last, const ListRoute());
  });

  testWidgets('no flight when the back button of the right page closes the '
      'second pane', (tester) async {
    final router = await pumpRouter(tester);
    router.open(const DetailRoute());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BackButton));
    await expectFlight(tester, flies: false);
    expect(router.stack.last, const ListRoute());
  });

  testWidgets('no flight when a pop happens in two panes', (tester) async {
    final router = await pumpRouter(tester);
    router.open(const DetailRoute());
    await tester.pumpAndSettle();
    router.open(const DeepRoute());
    await tester.pumpAndSettle();

    router.pop();
    await expectFlight(tester, flies: false);
  });

  testWidgets('the hero flies when the layout cannot split', (tester) async {
    canSplit = false;
    final router = await pumpRouter(tester);

    router.open(const DetailRoute());
    await expectFlight(tester, flies: true);

    router.pop();
    await expectFlight(tester, flies: true);
  });
}
