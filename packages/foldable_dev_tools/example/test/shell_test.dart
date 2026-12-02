import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:foldable_router/foldable_router.dart';

import 'package:foldable_dev_tools_example/session.dart';
import 'package:foldable_dev_tools_example/pages/home_page.dart';
import 'package:foldable_dev_tools_example/pages/users_pages.dart';
import 'package:foldable_dev_tools_example/main.dart';

const Size _wide = Size(1200, 800);
const Size _narrow = Size(500, 800);

late FoldableRouter router;

/// Redirects of the example wait on timers (`session.restore` 1 s,
/// `session.check` 800 ms): pump the fake clock past them while the
/// navigation is pending, then settle the page transitions.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

Future<void> openRoute(WidgetTester tester, FoldableRoute route) async {
  final Future<void> future = router.open(route);
  await settle(tester);
  await future;
}

Future<void> pumpApp(WidgetTester tester, {required Size size}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  router = createRouter();
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router.routerConfig,
      builder: (context, child) => SizedBox.fromSize(size: size, child: child!),
    ),
  );
  // The Home branch restore (pendingBuilder) runs on first launch.
  await settle(tester);
}

FoldablePaneLayout paneLayoutOf(WidgetTester tester) =>
    tester.widget<FoldablePaneLayout>(find.byType(FoldablePaneLayout).first);

void main() {
  setUp(session.reset);
  tearDown(session.reset);

  testWidgets(
    'wide window: the Users list and the detail show together (two panes)',
    (WidgetTester tester) async {
      await pumpApp(tester, size: _wide);
      await openRoute(tester, const UsersRoute());

      // Nobody selected yet: the right pane shows the empty hint.
      expect(paneLayoutOf(tester).secondaryVisible, isTrue);
      expect(find.byKey(const Key('no-user-selected')), findsOneWidget);

      await openRoute(tester, const UserRoute(id: '7'));

      expect(find.text('User 7'), findsWidgets);
      expect(find.text('User 1'), findsOneWidget);
      expect(paneLayoutOf(tester).secondaryVisible, isTrue);
    },
  );

  testWidgets(
    'narrow window: the detail is full screen, pop goes back to the list',
    (WidgetTester tester) async {
      await pumpApp(tester, size: _narrow);
      await openRoute(tester, const UsersRoute());

      await openRoute(tester, const UserRoute(id: '7'));

      expect(find.text('User 7'), findsWidgets);
      expect(router.stack.last is UserRoute, isTrue);

      // One pane: the detail is the top page; back (system button) pops one page.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(router.stack.last is UsersRoute, isTrue);
      expect(find.text('User 1'), findsOneWidget);
    },
  );

  testWidgets('Profile guard: redirects to Login when signed out', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, size: _wide);

    await openRoute(tester, const ProfileRoute());

    expect(router.stack.last is LoginRoute, isTrue);
    expect(find.text('You need to log in to see /profile'), findsOneWidget);

    // Sign in, then open Profile (the guard runs again and now lets it through).
    await tester.tap(find.byKey(const Key('login')));
    await settle(tester);
    expect(router.stack.last is ProfileRoute, isTrue);
    expect(find.text('Only visible when logged in.'), findsOneWidget);
  });

  testWidgets('switching branch keeps the stack of the previous branch', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, size: _wide);
    await openRoute(tester, const UsersRoute());
    await openRoute(tester, const UserRoute(id: '42'));
    expect(find.text('User 42'), findsWidgets);

    // Go to Profile (the guard leads to Login), then back to Users: the Users
    // tab was not shown but its stack is still there.
    await openRoute(tester, const ProfileRoute());
    expect(router.stack.last is LoginRoute, isTrue);

    await router.open(const UsersRoute());
    await tester.pumpAndSettle();
    expect(router.stack.last is UsersRoute, isTrue);
    expect(find.text('User 1'), findsOneWidget);
  });

  testWidgets('push/pop a full-screen page above the shell: ColorPicker', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, size: _wide);
    await openRoute(tester, const UsersRoute());

    // The button in the app bar of the scaffold pushes ColorPickerRoute full screen.
    await tester.tap(find.byIcon(Icons.palette_outlined));
    await tester.pumpAndSettle();
    expect(router.stack.last is ColorPickerRoute, isTrue);
    expect(find.text('Pick a colour'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    // Back to the branch that was open, on the shell.
    expect(router.stack.last is UsersRoute, isTrue);
    expect(find.text('User 1'), findsOneWidget);
  });

  for (final (name, size, bar) in [
    ('narrow', _narrow, NavigationBar),
    ('wide', _wide, NavigationRail),
  ]) {
    testWidgets('$name window: every tab has the navigation', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, size: size);
      expect(find.byType(bar), findsOneWidget);

      await openRoute(tester, const UsersRoute());
      expect(find.byType(bar), findsOneWidget);

      session.login();
      await openRoute(tester, const SettingsRoute());
      expect(router.stack.last is SettingsRoute, isTrue);
      expect(find.byType(bar), findsOneWidget);
      // The Profile tab always has one pane: only the top page shows.
      expect(paneLayoutOf(tester).primaryVisible, isFalse);
      expect(find.text('Settings (protected by parent)'), findsOneWidget);

      // Select the tab with the navigation of the scaffold.
      await tester.tap(find.text('Home').last);
      await settle(tester);
      expect(router.stack.last is HomeRoute, isTrue);
      expect(find.byType(bar), findsOneWidget);
    });
  }

  testWidgets(
    'narrow window: the Users tab with nobody selected still shows the list',
    (WidgetTester tester) async {
      await pumpApp(tester, size: _narrow);
      await openRoute(tester, const UsersRoute());

      expect(find.text('User 1'), findsOneWidget);
      expect(find.byKey(const Key('no-user-selected')), findsNothing);
    },
  );

  testWidgets(
    'resizing the window narrow then wide: the navigation always shows, never covered by a page',
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
    (WidgetTester tester) async {
      await pumpApp(tester, size: const Size(1280, 720));

      // Resize step by step over many frames, like dragging a real window.
      Future<void> resize(double from, double to) async {
        for (var i = 1; i <= 20; i++) {
          tester.view.physicalSize = Size(from + (to - from) * i / 20, 720);
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pumpAndSettle();
      }

      void expectNavigationClear(Type navigation, Type page) {
        final Rect nav = tester.getRect(find.byType(navigation));
        final Rect content = tester.getRect(find.byType(page));
        expect(
          nav.overlaps(content),
          isFalse,
          reason: '$page covers $navigation',
        );
      }

      expectNavigationClear(NavigationRail, HomePage);
      await resize(1280, 400);
      expectNavigationClear(NavigationBar, HomePage);
      await resize(400, 1280);
      expectNavigationClear(NavigationRail, HomePage);

      await openRoute(tester, const UserRoute(id: '7'));
      expectNavigationClear(NavigationRail, UsersPage);
      expectNavigationClear(NavigationRail, UserPage);

      // Shrink while User 7 is open: the list slides out (instead of being
      // squeezed to a few pixels), the detail takes the whole area, the bottom
      // bar is at the bottom.
      await resize(1280, 400);
      expectNavigationClear(NavigationBar, UserPage);
      expect(find.byType(UsersPage), findsNothing);
      await resize(400, 1280);
      expectNavigationClear(NavigationRail, UsersPage);
      expectNavigationClear(NavigationRail, UserPage);

      // The navigation can be tapped after all the resizes.
      await tester.tap(find.text('Home').last);
      await settle(tester);
      expect(router.stack.last is HomeRoute, isTrue);
    },
  );

  testWidgets(
    'buttons inside the pages (shared with main.dart) keep the shell of this app',
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
    (WidgetTester tester) async {
      await pumpApp(tester, size: const Size(1280, 720));
      expect(find.byType(NavigationRail), findsOneWidget);

      // The button of HomePage: open(UserRoute(id: '7')).
      await tester.tap(find.text("open(UserRoute(id: '7'))"));
      await settle(tester);
      expect(router.stack.first, const ScaffoldShellRoute());
      expect(router.stack.last, const UserRoute(id: '7'));
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      // A row of UsersPage: open(UserRoute(id: '42')).
      await tester.tap(find.text('User 42').first);
      await settle(tester);
      expect(router.stack.first, const ScaffoldShellRoute());
      expect(router.stack.last, const UserRoute(id: '42'));
      expect(find.byType(NavigationRail), findsOneWidget);
    },
  );

  for (final (name, size) in [('narrow', _narrow), ('wide', _wide)]) {
    testWidgets(
      '$name window: the on-screen keyboard does not cover the field at the bottom of the page',
      (WidgetTester tester) async {
        await pumpApp(tester, size: size);
        await openRoute(tester, const UserRoute(id: '7'));

        final Finder note = find.byKey(const Key('user-note'));
        await tester.tap(note);
        await tester.pump();

        // The keyboard shows: the window keeps size.height - 300 above it.
        const double keyboard = 300;
        tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(note).bottom,
          lessThanOrEqualTo(size.height - keyboard),
        );
        // The page does not subtract the keyboard again: the scaffold already shrank the panes.
        expect(MediaQuery.viewInsetsOf(tester.element(note)).bottom, 0);
        expect(
          tester.getRect(find.byType(UserPage)).bottom,
          lessThanOrEqualTo(size.height - keyboard),
        );
        if (size == _wide) {
          // Two panes: the list on the left shrinks too, it is not covered.
          expect(
            tester.getRect(find.byType(UsersPage)).bottom,
            lessThanOrEqualTo(size.height - keyboard),
          );
        }

        // The keyboard hides: the page gets its height back.
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byType(UserPage)).bottom,
          greaterThan(size.height - keyboard),
        );
      },
    );
  }

  testWidgets(
    'two panes on a foldable: as the keyboard slides in, the field keeps focus and moves up smoothly',
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
    (WidgetTester tester) async {
      // The inner display of a foldable opened flat, the fold in the middle.
      const Size size = Size(884, 1104);
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = size;
      tester.view.displayFeatures = const [
        DisplayFeature(
          bounds: Rect.fromLTRB(442, 0, 442, 1104),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureFlat,
        ),
      ];
      tester.view.padding = const FakeViewPadding(top: 40, bottom: 48);
      tester.view.viewPadding = const FakeViewPadding(top: 40, bottom: 48);
      addTearDown(tester.view.reset);
      router = createRouter();
      await tester.pumpWidget(DevToolsExampleApp(router: router));
      await settle(tester);
      await openRoute(tester, const UserRoute(id: '7'));
      expect(paneLayoutOf(tester).primaryVisible, isTrue);
      expect(paneLayoutOf(tester).secondaryVisible, isTrue);

      final Finder note = find.byKey(const Key('user-note'));
      EditableTextState field() => tester.state<EditableTextState>(
        find.descendant(of: note, matching: find.byType(EditableText)),
      );
      await tester.tapAt(tester.getRect(note).centerLeft + const Offset(20, 0));
      await tester.pump();
      final EditableTextState first = field();
      expect(first.widget.focusNode.hasFocus, isTrue);
      final double top = tester.getRect(note).top;

      // The keyboard slides up over many frames, as on a real device.
      for (var i = 1; i <= 10; i++) {
        tester.view.viewInsets = FakeViewPadding(bottom: 35.0 * i);
        await tester.pump(const Duration(milliseconds: 16));
        // The page is not rebuilt (losing focus would drop the keyboard), and
        // the field moves up by exactly what the keyboard took, without a
        // jump.
        expect(identical(field(), first), isTrue, reason: 'khung $i');
        expect(first.widget.focusNode.hasFocus, isTrue, reason: 'khung $i');
        expect(tester.getRect(note).top, top - 35.0 * i, reason: 'khung $i');
      }
      await tester.pumpAndSettle();
      expect(first.widget.focusNode.hasFocus, isTrue);
    },
  );

  testWidgets(
    'two panes: the search field in the left pane keeps focus when the keyboard shows, and filters the list',
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
    (WidgetTester tester) async {
      await pumpApp(tester, size: _wide);
      await openRoute(tester, const UserRoute(id: '7'));
      expect(paneLayoutOf(tester).primaryVisible, isTrue);

      final Finder search = find.byKey(const Key('users-search'));
      EditableTextState field() => tester.state<EditableTextState>(
        find.descendant(of: search, matching: find.byType(EditableText)),
      );
      await tester.tap(search);
      await tester.pump();
      final EditableTextState first = field();
      for (var i = 1; i <= 8; i++) {
        tester.view.viewInsets = FakeViewPadding(bottom: 35.0 * i);
        await tester.pump(const Duration(milliseconds: 16));
        expect(identical(field(), first), isTrue, reason: 'khung $i');
        expect(first.widget.focusNode.hasFocus, isTrue, reason: 'khung $i');
      }
      await tester.pumpAndSettle();

      await tester.enterText(search, '42');
      await tester.pump();
      expect(find.text('User 42'), findsOneWidget);
      expect(find.text('User 1'), findsNothing);
      // The detail on the right does not change.
      expect(router.stack.last, const UserRoute(id: '7'));
      tester.view.resetViewInsets();
    },
  );

  for (final (name, route, key) in [
    ('Settings (one-pane tab)', const SettingsRoute(), 'settings-name'),
    ('Login (page above the shell)', const LoginRoute(), 'login-name'),
  ]) {
    testWidgets(
      'narrow window: the keyboard does not cover the field of $name',
      (WidgetTester tester) async {
        session.login();
        await pumpApp(tester, size: _narrow);
        await openRoute(tester, route);
        final Finder input = find.byKey(Key(key));
        await tester.tap(input);
        await tester.pump();
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(tester.getRect(input).bottom, lessThanOrEqualTo(800 - 300));
        final EditableTextState editable = tester.state<EditableTextState>(
          find.descendant(of: input, matching: find.byType(EditableText)),
        );
        expect(editable.widget.focusNode.hasFocus, isTrue);
      },
    );
  }
}
