import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_dev_tools/foldable_dev_tools.dart';
import 'package:foldable_router/foldable_router.dart';
import 'package:material_ui/material_ui.dart';

class HomeRoute extends FoldableFlatRoute {
  const HomeRoute();

  @override
  String get segment => '';

  @override
  Widget build(BuildContext context) => const _Probe(label: 'home');
}

class DetailRoute extends FoldableFlatRoute {
  const DetailRoute({required this.id});

  final int id;

  @override
  String get segment => 'detail';

  @override
  Map<String, Object?> get params => {'id': id};

  @override
  FoldableFlatRoute? get parent => const HomeRoute();

  @override
  Widget build(BuildContext context) => _Probe(label: 'detail $id');
}

class OtherRoute extends FoldableFlatRoute {
  const OtherRoute();

  @override
  String get segment => 'other';

  @override
  Widget build(BuildContext context) => const _Probe(label: 'other');
}

/// What the app sees: the last probe built records its context here.
BuildContext? probeContext;

class _Probe extends StatelessWidget {
  const _Probe({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    probeContext = context;
    return Material(child: Center(child: Text(label)));
  }
}

FoldableRouter createRouter() => FoldableRouter(
  initial: const HomeRoute(),
  routes: {
    '/detail': (params) => DetailRoute(id: params.getInt('id')),
    '/other': (params) => const OtherRoute(),
  },
  notFoundBuilder: (context, uri) => Text('not found $uri'),
);

Future<FoldableRouter> pumpApp(
  WidgetTester tester,
  FoldableDevToolsController controller, {
  bool withRouter = true,
}) async {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = createRouter();
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router.routerConfig,
      builder: (context, child) => FoldableDevTools(
        controller: controller,
        router: withRouter ? router : null,
        child: child!,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  group('FoldableDevToolsController', () {
    test('works out the kind of each navigation from the stack before', () {
      final controller = FoldableDevToolsController();
      addTearDown(controller.dispose);
      const home = HomeRoute();
      const detail = DetailRoute(id: 1);

      controller.recordNavigation(location: Uri.parse('/'), stack: [home]);
      controller.recordNavigation(
        location: Uri.parse('/detail?id=1'),
        stack: [home, detail],
      );
      controller.recordNavigation(location: Uri.parse('/'), stack: [home]);
      controller.recordNavigation(
        location: Uri.parse('/other'),
        stack: [const OtherRoute()],
      );
      controller.recordNavigation(
        location: Uri.parse('/detail?id=2'),
        stack: [home, const DetailRoute(id: 2)],
      );

      expect(controller.navigations.map((r) => r.kind), [
        FoldableNavigationKind.initial,
        FoldableNavigationKind.push,
        FoldableNavigationKind.pop,
        FoldableNavigationKind.replace,
        FoldableNavigationKind.replace,
      ]);
      expect(controller.navigations[1].location, Uri.parse('/detail?id=1'));
    });

    test('keeps the last maxNavigations navigations and can clear them', () {
      final controller = FoldableDevToolsController();
      addTearDown(controller.dispose);
      for (var i = 0; i < FoldableDevToolsController.maxNavigations + 5; i++) {
        controller.recordNavigation(
          location: Uri.parse('/detail?id=$i'),
          stack: [DetailRoute(id: i)],
        );
      }
      expect(
        controller.navigations,
        hasLength(FoldableDevToolsController.maxNavigations),
      );
      expect(controller.navigations.first.location, Uri.parse('/detail?id=5'));

      controller.clearNavigations();
      expect(controller.navigations, isEmpty);
    });

    test('setViewportSize keeps the name and the platform of the viewport', () {
      final controller = FoldableDevToolsController()
        ..viewport = FoldableViewport.foldableOpen;
      addTearDown(controller.dispose);

      controller.setViewportSize(const Size(700, 900));

      expect(controller.viewport!.name, FoldableViewport.foldableOpen.name);
      expect(controller.viewport!.platform, TargetPlatform.android);
      expect(controller.viewport!.size, const Size(700, 900));
    });

    test('reportPane only notifies when the layout changes', () {
      final controller = FoldableDevToolsController();
      addTearDown(controller.dispose);
      var notified = 0;
      controller.addListener(() => notified++);
      const info = FoldablePaneInfo(
        primaryVisible: true,
        secondaryVisible: true,
        canSplit: true,
        width: 900,
        height: 700,
        breakpoints: FoldableBreakpoints.handheld(),
      );

      controller.reportPane(info);
      controller.reportPane(
        const FoldablePaneInfo(
          primaryVisible: true,
          secondaryVisible: true,
          canSplit: true,
          width: 900,
          height: 700,
          breakpoints: FoldableBreakpoints.handheld(),
        ),
      );

      expect(notified, 1);
      expect(controller.pane, info);
    });
  });

  group('FoldableDevTools', () {
    testWidgets('logs the navigations of the router', (tester) async {
      final controller = FoldableDevToolsController();
      addTearDown(controller.dispose);
      final router = await pumpApp(tester, controller);

      expect(controller.navigations.map((r) => r.kind), [
        FoldableNavigationKind.initial,
      ]);

      router.push(const DetailRoute(id: 3));
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
      await router.open(const OtherRoute());
      await tester.pumpAndSettle();

      expect(controller.navigations.map((r) => r.kind), [
        FoldableNavigationKind.initial,
        FoldableNavigationKind.push,
        FoldableNavigationKind.pop,
        FoldableNavigationKind.replace,
      ]);
      expect(controller.navigations[1].location, Uri.parse('/detail?id=3'));
      expect(controller.navigations[1].stack, [
        const HomeRoute(),
        const DetailRoute(id: 3),
      ]);
    });

    testWidgets('logs nothing without a router', (tester) async {
      final controller = FoldableDevToolsController();
      addTearDown(controller.dispose);
      final router = await pumpApp(tester, controller, withRouter: false);

      router.push(const DetailRoute(id: 1));
      await tester.pumpAndSettle();

      expect(controller.navigations, isEmpty);
    });

    testWidgets('a viewport gives the app its size and its platform', (
      tester,
    ) async {
      final controller = FoldableDevToolsController();
      addTearDown(controller.dispose);
      await pumpApp(tester, controller);
      final TargetPlatform host = Theme.of(probeContext!).platform;

      controller.viewport = FoldableViewport.tablet;
      await tester.pumpAndSettle();
      expect(MediaQuery.sizeOf(probeContext!), FoldableViewport.tablet.size);
      // At the origin, as a device window: display features are in window
      // coordinates, and the scaffold compares them with global positions.
      expect(tester.getTopLeft(find.byType(_Probe)), Offset.zero);
      expect(Theme.of(probeContext!).platform, TargetPlatform.iOS);

      // A desktop viewport keeps the platform of the app.
      controller.viewport = FoldableViewport.desktop;
      await tester.pumpAndSettle();
      expect(MediaQuery.sizeOf(probeContext!), FoldableViewport.desktop.size);
      expect(Theme.of(probeContext!).platform, host);

      controller.viewport = null;
      await tester.pumpAndSettle();
      expect(MediaQuery.sizeOf(probeContext!), const Size(1400, 1000));
    });

    testWidgets('a vertical hinge is reported as Android would', (
      tester,
    ) async {
      final controller = FoldableDevToolsController()
        ..viewport = FoldableViewport.foldableOpen
        ..showHinge = true
        ..hingeThickness = 20;
      addTearDown(controller.dispose);
      await pumpApp(tester, controller);

      final List<DisplayFeature> features = MediaQuery.displayFeaturesOf(
        probeContext!,
      );
      expect(features, hasLength(1));
      expect(features.single.type, DisplayFeatureType.hinge);
      expect(features.single.bounds, const Rect.fromLTWH(335, 0, 20, 840));

      final FoldableFold fold = FoldableFold.maybeOf(probeContext!)!;
      expect(fold.isVertical, isTrue);
      expect(fold.isSeparating, isTrue);
    });

    testWidgets('a horizontal half-open fold is the tabletop posture', (
      tester,
    ) async {
      final controller = FoldableDevToolsController()
        ..viewport = FoldableViewport.foldableOpenLandscape
        ..showHinge = true
        ..hingeMode = FoldableHingeMode.foldHalfOpen
        ..hingeAxis = Axis.horizontal
        ..hingePosition = 0.5;
      addTearDown(controller.dispose);
      await pumpApp(tester, controller);

      final DisplayFeature feature = MediaQuery.displayFeaturesOf(
        probeContext!,
      ).single;
      expect(feature.type, DisplayFeatureType.fold);
      expect(feature.state, DisplayFeatureState.postureHalfOpened);
      expect(feature.bounds, const Rect.fromLTWH(0, 345, 884, 0));

      final FoldableFold fold = FoldableFold.maybeOf(probeContext!)!;
      expect(fold.isHorizontal, isTrue);
      expect(fold.paneAxis, Axis.vertical);
    });

    testWidgets('slow motion dilates time and puts it back', (tester) async {
      final controller = FoldableDevToolsController();
      addTearDown(controller.dispose);
      await pumpApp(tester, controller);

      controller.slowMotion = true;
      expect(timeDilation, controller.slowMotionFactor);
      controller.slowMotion = false;
      expect(timeDilation, 1);

      controller.slowMotion = true;
      expect(timeDilation, controller.slowMotionFactor);
      // Removing the overlay restores the normal speed.
      await tester.pumpWidget(const SizedBox());
      expect(timeDilation, 1);
    });

    testWidgets('the button opens the panel', (tester) async {
      final controller = FoldableDevToolsController();
      addTearDown(controller.dispose);
      await pumpApp(tester, controller);

      await tester.tap(find.byTooltip('Foldable dev tools'));
      await tester.pumpAndSettle();

      expect(controller.isOpen, isTrue);
      expect(find.text('Viewport'), findsOneWidget);
      expect(find.text('Navigation'), findsOneWidget);
      expect(find.textContaining('initial /'), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(controller.isOpen, isFalse);
    });

    testWidgets('enabled: false shows only the app', (tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = FoldableDevToolsController()
        ..viewport = FoldableViewport.phone;
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => FoldableDevTools(
            controller: controller,
            enabled: false,
            child: child!,
          ),
          home: const _Probe(label: 'home'),
        ),
      );

      expect(find.byTooltip('Foldable dev tools'), findsNothing);
      expect(MediaQuery.sizeOf(probeContext!), const Size(800, 600));
    });
  });
}
