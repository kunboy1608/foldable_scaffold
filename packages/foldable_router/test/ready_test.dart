import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_router/foldable_router.dart';

/// What the app knows about the user: null until the session is restored.
final ValueNotifier<bool?> loggedIn = ValueNotifier<bool?>(null);

/// How many times a redirect ran, and what it saw.
final List<bool?> redirectsSaw = <bool?>[];

class HomeRoute extends FoldableFlatRoute {
  const HomeRoute();
  @override
  String get segment => 'home';
  @override
  FoldableRoute? redirect(BuildContext context, RouteState state) {
    redirectsSaw.add(loggedIn.value);
    return loggedIn.value == true ? null : const LoginRoute();
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('home page')));
}

class LoginRoute extends FoldableFlatRoute {
  const LoginRoute();
  @override
  String get segment => 'login';
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('login page')));
}

class OtherRoute extends FoldableFlatRoute {
  const OtherRoute();
  @override
  String get segment => 'other';
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('other page')));
}

Future<FoldableRouter> pumpApp(
  WidgetTester tester, {
  FoldableReadyCallback? ready,
  String? deepLink,
}) async {
  if (deepLink != null) {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = deepLink;
    addTearDown(
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
    );
  }
  final router = FoldableRouter(
    initial: const HomeRoute(),
    routes: {
      '/home': (_) => const HomeRoute(),
      '/login': (_) => const LoginRoute(),
      '/other': (_) => const OtherRoute(),
    },
    notFoundBuilder: (context, uri) => Text('not found: $uri'),
    pendingBuilder: (context) => const Text('pending'),
    ready: ready,
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(routerConfig: router.routerConfig),
  );
  await tester.pump();
  return router;
}

void main() {
  setUp(() {
    loggedIn.value = null;
    redirectsSaw.clear();
  });

  testWidgets('pendingBuilder stays until ready completes', (tester) async {
    final gate = Completer<void>();
    BuildContext? seen;
    var calls = 0;
    final router = await pumpApp(
      tester,
      ready: (context) {
        calls++;
        seen = context;
        return gate.future;
      },
    );

    await tester.pump(const Duration(seconds: 5));
    expect(find.text('pending'), findsOneWidget);
    expect(router.stack, isEmpty);
    expect(router.isNavigating.value, isTrue);
    // The redirects have not run yet: they wait for the app.
    expect(redirectsSaw, isEmpty);
    expect(calls, 1);
    expect(seen, isNotNull);

    loggedIn.value = true;
    gate.complete();
    await tester.pumpAndSettle();

    expect(find.text('pending'), findsNothing);
    expect(find.text('home page'), findsOneWidget);
    expect(redirectsSaw, [true]);
    expect(router.isNavigating.value, isFalse);
    expect(calls, 1);
  });

  testWidgets('the redirects see the state ready waited for', (tester) async {
    final gate = Completer<void>();
    await pumpApp(tester, ready: (_) => gate.future);

    loggedIn.value = false;
    gate.complete();
    await tester.pumpAndSettle();

    expect(find.text('login page'), findsOneWidget);
    expect(redirectsSaw, [false]);
  });

  testWidgets('a synchronous ready does not hold the launch', (tester) async {
    var calls = 0;
    await pumpApp(
      tester,
      ready: (_) {
        calls++;
        loggedIn.value = true;
      },
    );
    await tester.pumpAndSettle();

    expect(find.text('home page'), findsOneWidget);
    expect(calls, 1);
  });

  testWidgets('ready is called once, later navigations do not wait', (
    tester,
  ) async {
    var calls = 0;
    final router = await pumpApp(
      tester,
      ready: (_) async {
        calls++;
        loggedIn.value = true;
      },
    );
    await tester.pumpAndSettle();
    expect(find.text('home page'), findsOneWidget);

    unawaited(router.open(const OtherRoute()));
    await tester.pump();
    // Committed in the same frame: nothing waited for ready again.
    expect(router.stack.last, const OtherRoute());
    await tester.pumpAndSettle();
    expect(find.text('other page'), findsOneWidget);
    expect(calls, 1);
  });

  testWidgets('a navigation started while waiting replaces the launch', (
    tester,
  ) async {
    final gate = Completer<void>();
    final router = await pumpApp(tester, ready: (_) => gate.future);

    unawaited(router.open(const OtherRoute()));
    await tester.pump();
    expect(find.text('pending'), findsOneWidget);

    loggedIn.value = true;
    gate.complete();
    await tester.pumpAndSettle();

    expect(find.text('other page'), findsOneWidget);
    expect(router.stack, [const OtherRoute()]);
    // The launch route was superseded before its redirects ran.
    expect(redirectsSaw, isEmpty);
  });

  testWidgets('a deep link waits too', (tester) async {
    final gate = Completer<void>();
    await pumpApp(tester, deepLink: '/other', ready: (_) => gate.future);

    expect(find.text('pending'), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('other page'), findsOneWidget);
  });

  testWidgets('an unknown deep link shows not found only once ready', (
    tester,
  ) async {
    final gate = Completer<void>();
    await pumpApp(tester, deepLink: '/nowhere', ready: (_) => gate.future);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('pending'), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('not found: /nowhere'), findsOneWidget);
  });

  testWidgets('an error of ready is reported and the launch goes on', (
    tester,
  ) async {
    final gate = Completer<void>();
    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previous);

    await pumpApp(tester, ready: (_) => gate.future);
    gate.completeError(StateError('no session'));
    await tester.pumpAndSettle();
    FlutterError.onError = previous;

    expect(errors, hasLength(1));
    expect(errors.single.exception, isA<StateError>());
    expect(errors.single.library, 'foldable_router');
    // Not logged in: the redirect of the launch route sends to login.
    expect(find.text('login page'), findsOneWidget);
  });

  testWidgets('without ready the launch is not delayed', (tester) async {
    loggedIn.value = true;
    final router = await pumpApp(tester);
    expect(router.stack, [const HomeRoute()]);
  });
}
