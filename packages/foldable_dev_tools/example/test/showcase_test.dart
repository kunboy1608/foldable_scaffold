// The Showcase panel: every option changes the running app the way the
// package documents it.
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_dev_tools_example/main.dart';
import 'package:foldable_dev_tools_example/pages/home_page.dart';
import 'package:foldable_dev_tools_example/pages/users_pages.dart';
import 'package:foldable_dev_tools_example/session.dart';
import 'package:foldable_dev_tools_example/showcase.dart';
import 'package:foldable_router/foldable_router.dart';
import 'package:foldable_scaffold/foldable_scaffold.dart';
import 'package:material_ui/material_ui.dart';

const Size _wide = Size(1200, 800);
const Size _narrow = Size(500, 800);

late FoldableRouter router;

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

Future<void> pumpApp(WidgetTester tester, {required Size size}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  router = createRouter();
  addTearDown(router.dispose);
  await tester.pumpWidget(DevToolsExampleApp(router: router));
  await settle(tester);
}

Future<void> openRoute(WidgetTester tester, FoldableRoute route) async {
  final Future<void> future = router.open(route);
  await settle(tester);
  await future;
}

Future<void> apply(WidgetTester tester, VoidCallback change) async {
  change();
  await settle(tester);
}

FoldablePaneLayout paneLayout(WidgetTester tester) =>
    tester.widget<FoldablePaneLayout>(find.byType(FoldablePaneLayout).first);

void main() {
  setUp(() {
    session.reset();
    showcase.reset();
  });
  tearDown(() {
    session.reset();
    showcase.reset();
  });

  testWidgets('the tune button opens the Showcase panel', (tester) async {
    await pumpApp(tester, size: _wide);

    await tester.tap(find.byKey(const Key('open-showcase')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('showcase-panel')), findsOneWidget);
    expect(find.text('extendBody'), findsOneWidget);
    expect(find.text('navigationPlacement'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Bottom').first);
    await tester.pumpAndSettle();
    expect(showcase.navigation, NavigationChoice.bottom);
  });

  testWidgets('extendBody: the page reaches under the navigation bar', (
    tester,
  ) async {
    await pumpApp(tester, size: _narrow);
    await openRoute(tester, const UsersRoute());
    final Rect bar = tester.getRect(find.byType(NavigationBar));

    expect(tester.getRect(find.byType(UsersPage)).bottom, bar.top);

    await apply(tester, () => showcase.extendBody = ExtendBodyChoice.bottom);
    expect(tester.getRect(find.byType(UsersPage)).bottom, _narrow.height);
    // The bar is still painted over the page and gets the taps.
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await settle(tester);
    expect(router.stack.last, isNot(isA<UsersRoute>()));
  });

  testWidgets('extendBody: sides reach under the rail', (tester) async {
    await pumpApp(tester, size: const Size(1000, 800));
    final Rect rail = tester.getRect(find.byType(NavigationRail));
    expect(tester.getRect(find.byType(HomePage)).left, rail.right);

    await apply(tester, () => showcase.extendBody = ExtendBodyChoice.sides);
    expect(tester.getRect(find.byType(HomePage)).left, 0);
  });

  testWidgets('extendBodyBehindAppBar: the page starts at the top', (
    tester,
  ) async {
    await pumpApp(tester, size: _narrow);
    expect(tester.getRect(find.byType(HomePage)).top, greaterThan(0));

    await apply(tester, () => showcase.extendBodyBehindAppBar = true);
    expect(tester.getRect(find.byType(HomePage)).top, 0);
  });

  testWidgets('navigationPlacement moves or hides the navigation', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(1000, 800));
    expect(tester.getRect(find.byType(NavigationRail)).left, 0);

    await apply(tester, () => showcase.navigation = NavigationChoice.end);
    expect(tester.getRect(find.byType(NavigationRail)).right, 1000);

    await apply(tester, () => showcase.navigation = NavigationChoice.bottom);
    expect(find.byType(NavigationRail), findsNothing);
    expect(tester.getRect(find.byType(NavigationBar)).bottom, 800);

    await apply(tester, () => showcase.navigation = NavigationChoice.top);
    expect(
      tester.getRect(find.byType(NavigationBar)).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(HomePage)).top),
    );

    await apply(tester, () => showcase.navigation = NavigationChoice.hidden);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('focusOnPrimaryBody keeps the list in one pane', (tester) async {
    await pumpApp(tester, size: _narrow);
    await openRoute(tester, const UserRoute(id: '7'));
    expect(paneLayout(tester).primaryVisible, isFalse);

    await apply(tester, () => showcase.focusOnPrimaryBody = true);
    expect(paneLayout(tester).primaryVisible, isTrue);
    expect(paneLayout(tester).secondaryVisible, isFalse);
  });

  testWidgets('platform breakpoints keep a short window in one pane', (
    tester,
  ) async {
    // Tests run as Android: 1000x500 is wide, but under 600 on its short side.
    await pumpApp(tester, size: const Size(1000, 500));
    await openRoute(tester, const UserRoute(id: '7'));
    expect(paneLayout(tester).secondaryVisible, isTrue);
    expect(paneLayout(tester).primaryVisible, isTrue);

    await apply(tester, () => showcase.platformBreakpoints = true);
    expect(paneLayout(tester).primaryVisible, isFalse);
  });

  testWidgets('followFold off ignores a half-open fold', (tester) async {
    addTearDown(tester.view.resetDisplayFeatures);
    tester.view.displayFeatures = [
      const DisplayFeature(
        bounds: Rect.fromLTWH(345, 0, 0, 840),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      ),
    ];
    await pumpApp(tester, size: const Size(690, 840));
    await openRoute(tester, const UserRoute(id: '7'));
    expect(paneLayout(tester).primaryVisible, isTrue);
    expect(paneLayout(tester).secondaryVisible, isTrue);

    await apply(tester, () => showcase.followFold = false);
    expect(paneLayout(tester).primaryVisible, isFalse);
  });

  testWidgets('the controller reports and moves the divider', (tester) async {
    await pumpApp(tester, size: _wide);
    await openRoute(tester, const UserRoute(id: '7'));
    final FoldableScaffoldController controller = tabControllers[1];
    expect(controller.isSplit, isTrue);
    expect(controller.isStacked, isFalse);
    final double? start = controller.secondaryWidth;

    controller.setSecondaryWidth(360);
    await settle(tester);
    expect(controller.secondaryWidth, 360);

    await tester.tap(find.byTooltip('Reset the divider'));
    await settle(tester);
    expect(controller.secondaryWidth, start);
  });

  testWidgets('the custom divider theme reaches the scaffold', (tester) async {
    await pumpApp(tester, size: _wide);
    await openRoute(tester, const UserRoute(id: '7'));
    FoldableScaffold scaffold() =>
        tester.widget<FoldableScaffold>(find.byType(FoldableScaffold));
    expect(scaffold().theme, isNull);

    await apply(tester, () => showcase.customDivider = true);
    expect(scaffold().theme!.handleSize, const Size(6, 80));
  });

  testWidgets('the floating action button opens user 42', (tester) async {
    await pumpApp(tester, size: _narrow);
    await openRoute(tester, const UsersRoute());
    expect(find.byKey(const Key('users-fab')), findsNothing);

    await apply(tester, () => showcase.floatingActionButton = true);
    await tester.tap(find.byKey(const Key('users-fab')));
    await settle(tester);
    expect(router.stack.last, const UserRoute(id: '42'));
  });

  testWidgets('pageTransitions: None shows the page at once', (tester) async {
    await pumpApp(tester, size: _narrow);
    await apply(tester, () => showcase.transitions = TransitionChoice.none);
    await openRoute(tester, const UsersRoute());

    router.open(const UserRoute(id: '7'));
    await tester.pump();
    await tester.pump();
    expect(tester.getRect(find.byType(UserPage)).left, 0);
    expect(tester.hasRunningAnimations, isFalse);
    await settle(tester);
  });

  testWidgets('isNavigating shows a progress bar while a guard runs', (
    tester,
  ) async {
    await pumpApp(tester, size: _narrow);

    // The guard of Profile asks the "server" (800 ms).
    router.open(const ProfileRoute());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('navigating')), findsOneWidget);

    await settle(tester);
    expect(find.byKey(const Key('navigating')), findsNothing);
  });

  testWidgets('openUri, the navigator key and close', (tester) async {
    await pumpApp(tester, size: _narrow);

    await tester.ensureVisible(find.byKey(const Key('show-dialog')));
    await tester.tap(find.byKey(const Key('show-dialog')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('open-uri')));
    await tester.tap(find.byKey(const Key('open-uri')));
    await settle(tester);
    expect(router.stack.last, const UserRoute(id: '42'));

    await tester.ensureVisible(find.byKey(const Key('close-user')));
    await tester.tap(find.byKey(const Key('close-user')));
    await settle(tester);
    expect(router.stack.last, const UsersRoute());
  });
}
