// The dev tools on top of the example app: the panel, the simulated devices
// and hinge, the pane report and the navigation log.
import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_dev_tools/foldable_dev_tools.dart';
import 'package:foldable_dev_tools_example/main.dart';
import 'package:foldable_dev_tools_example/pages/home_page.dart';
import 'package:foldable_dev_tools_example/pages/users_pages.dart';
import 'package:foldable_dev_tools_example/session.dart';
import 'package:foldable_router/foldable_router.dart';
import 'package:material_ui/material_ui.dart';

late FoldableRouter router;
late FoldableDevToolsController controller;

/// Redirects of the example wait on timers (`session.restore` 1 s): pump the
/// fake clock past them, then settle the transitions.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

Future<void> pumpApp(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(1400, 1000);
  addTearDown(tester.view.reset);
  router = createRouter();
  addTearDown(router.dispose);
  controller = FoldableDevToolsController();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    DevToolsExampleApp(router: router, controller: controller),
  );
  await settle(tester);
}

Future<void> openRoute(WidgetTester tester, FoldableRoute route) async {
  final Future<void> future = router.open(route);
  await settle(tester);
  await future;
}

Future<void> showViewport(
  WidgetTester tester,
  FoldableViewport viewport,
) async {
  controller.viewport = viewport;
  await settle(tester);
}

void main() {
  setUp(session.reset);
  tearDown(session.reset);

  testWidgets('the panel opens from the bug button', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Foldable dev tools'));
    await tester.pumpAndSettle();

    expect(controller.isOpen, isTrue);
    for (final section in ['Viewport', 'Hinge', 'Motion', 'Panes']) {
      expect(find.text(section), findsOneWidget);
    }
    expect(find.text('Mode: Single, body'), findsOneWidget);
  });

  testWidgets('the navigation log follows the router', (tester) async {
    await pumpApp(tester);
    expect(controller.navigations.first.kind, FoldableNavigationKind.initial);
    expect(controller.navigations.last.location, Uri.parse('/'));

    await openRoute(tester, const UsersRoute());
    expect(controller.navigations.last.kind, FoldableNavigationKind.replace);
    expect(controller.navigations.last.location, Uri.parse('/users'));

    await openRoute(tester, const UserRoute(id: '7'));
    expect(controller.navigations.last.kind, FoldableNavigationKind.push);
    expect(
      controller.navigations.last.location,
      Uri.parse('/users/detail?id=7'),
    );

    router.pop();
    await settle(tester);
    expect(controller.navigations.last.kind, FoldableNavigationKind.pop);
  });

  testWidgets('the observer reports the panes of the Users tab', (
    tester,
  ) async {
    await pumpApp(tester);
    await openRoute(tester, const UserRoute(id: '7'));

    // 1400 wide: the Users tab splits from 840.
    expect(controller.pane!.primaryVisible, isTrue);
    expect(controller.pane!.secondaryVisible, isTrue);
    expect(controller.pane!.axis, Axis.horizontal);
    expect(controller.pane!.breakpoints!.split, 840);

    // A phone: one pane, the detail on top of the list.
    await showViewport(tester, FoldableViewport.phone);
    expect(controller.pane!.primaryVisible, isFalse);
    expect(controller.pane!.secondaryVisible, isTrue);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(UserPage), findsOneWidget);
  });

  testWidgets('a half-open hinge splits an open foldable at the fold', (
    tester,
  ) async {
    await pumpApp(tester);
    await showViewport(tester, FoldableViewport.foldableOpen);
    await openRoute(tester, const UserRoute(id: '7'));

    // 690 wide: under 840, one pane.
    expect(controller.pane!.primaryVisible, isFalse);

    controller
      ..showHinge = true
      ..hingeMode = FoldableHingeMode.foldHalfOpen;
    await settle(tester);

    expect(controller.pane!.fold, isNotNull);
    expect(controller.pane!.fold!.isSeparating, isTrue);
    expect(controller.pane!.primaryVisible, isTrue);
    expect(controller.pane!.secondaryVisible, isTrue);
  });

  testWidgets('a horizontal hinge stacks the panes', (tester) async {
    await pumpApp(tester);
    await showViewport(tester, FoldableViewport.foldableOpenLandscape);
    await openRoute(tester, const UserRoute(id: '7'));

    controller
      ..showHinge = true
      ..hingeAxis = Axis.horizontal;
    await settle(tester);

    expect(controller.pane!.fold!.isHorizontal, isTrue);
    expect(controller.pane!.primaryVisible, isTrue);
    expect(controller.pane!.secondaryVisible, isTrue);
    expect(controller.pane!.axis, Axis.vertical);
    expect(
      tester.getRect(find.byType(UsersPage)).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(UserPage)).top),
    );
  });

  testWidgets('a device preset gives the app its platform', (tester) async {
    await pumpApp(tester);

    await showViewport(tester, FoldableViewport.tablet);
    expect(
      Theme.of(tester.element(find.byType(HomePage))).platform,
      TargetPlatform.iOS,
    );
  });

  testWidgets('slow motion slows the app down and is undone', (tester) async {
    await pumpApp(tester);

    controller.slowMotion = true;
    expect(timeDilation, controller.slowMotionFactor);

    await tester.pumpWidget(const SizedBox());
    expect(timeDilation, 1);
  });
}
