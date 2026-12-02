# foldable_router

A small Navigation 2.0 router for Flutter. Routes are plain Dart classes, their
constructor fields are the parameters, and guards are (optionally async)
`redirect` methods. No code generation. Besides Flutter it only depends on
[`foldable_core`](https://pub.dev/packages/foldable_core) (the pane signals it
shares with `foldable_scaffold`, re-exported) and
[`material_ui`](https://pub.dev/packages/material_ui) (the default page
transitions).

## Usage

Declare routes by subclassing `FoldableFlatRoute` (or, inside a shell,
`FoldableShellChildRoute`: see [Two kinds of routes](#two-kinds-of-routes)).
Paths are static; parameters travel in the query string
(`/users/detail?id=7`).

A route declares only its own `segment`; its `fullPath` (the URL path, and the
key in the `routes` table) is the segments of its `parent` chain joined with
`/`, so renaming a parent updates the URL of all its children.

```dart
class UsersRoute extends FoldableFlatRoute {
  const UsersRoute();

  @override
  String get segment => 'users';

  @override
  Widget build(BuildContext context) => const UsersPage();
}

class UserRoute extends FoldableFlatRoute {
  const UserRoute({required this.id});

  final String id;

  @override
  String get segment => 'detail'; // full path: /users/detail

  @override
  Map<String, Object?> get params => {'id': id};

  @override
  FoldableFlatRoute? get parent => const UsersRoute();

  @override
  FutureOr<FoldableRoute?> redirect(
    BuildContext context,
    RouteState state,
  ) async => await auth.isSignedIn() ? null : const LoginRoute();

  @override
  Widget build(BuildContext context) => UserPage(id: id);
}
```

Create the router. The `routes` table turns a URL (deep link, web address bar)
back into a route instance:

```dart
final router = FoldableRouter(
  initial: const HomeRoute(),
  routes: {
    '/users': (params) => const UsersRoute(),
    '/users/detail': (params) => UserRoute(id: params.getString('id')),
    '/login': (params) => const LoginRoute(),
  },
  notFoundBuilder: (context, uri) => NotFoundPage(uri: uri),
  pendingBuilder: (context) => const SplashPage(), // optional
  // Optional: keep SplashPage until the app knows enough to navigate.
  ready: (context) => context.read<SessionStore>().restore(),
);

void main() => runApp(MaterialApp.router(routerConfig: router.routerConfig));
```

Navigate:

```dart
// Replaces the stack with the parent chain: [UsersRoute, UserRoute].
await router.open(const UserRoute(id: '7'));

// Adds exactly one page and waits for its result.
final picked = await router.push<String>(const UserRoute(id: '7'));
router.pop('result'); // or FoldableRouter.of(context).pop('result')

// Re-run the redirects of the current stack, e.g. after sign-out.
await router.refresh();
```

Observe the stack. The router is a `Listenable` that notifies whenever
`router.stack` / `router.location` change. `FoldableRouter.of(context)` does
not rebuild the calling widget on such a change, so listen explicitly:

```dart
ListenableBuilder(
  listenable: router,
  builder: (context, _) => Text(
    // location: URI of the top page (what the address bar shows), the
    // unknown URI on the not-found page, null before the first navigation.
    '${router.location}  (${router.stack.length} pages)',
  ),
);
```

Go from a URI to a route, with the same lookup as deep links:

```dart
// null when the path is not in `routes` or the factory throws.
final route = router.routeFor(Uri.parse('/users/detail?id=7'));

// Like a URL from the platform: opens the route (redirects apply) or shows
// notFoundBuilder. Errors come through the future, as for `open`.
await router.openUri(Uri.parse('/users/detail?id=7'));
```

A runnable demo of all of the above lives in [`example/`](example/) (`cd example && fvm flutter run -d chrome`).

## Parameters

`params` is a `Map<String, Object?>`. A value may be a `String`, an `int`,
a `double`, a `bool` or a `DateTime`; `null` entries are left out. Any other
type, or a non-finite `double` (NaN, infinity), throws an `ArgumentError`
naming the key and the type — also in release builds, since the route could
not be written to a URL.

| Type       | Written as                                      |
|------------|-------------------------------------------------|
| `String`   | the string itself                               |
| `int`      | `toString()`                                    |
| `double`   | `toString()` (`42.0` becomes `42.0`)            |
| `bool`     | `true` / `false`                                |
| `DateTime` | converted to UTC, then `toIso8601String()`       |

A `DateTime` is always written in UTC, so the URL does not depend on the
machine's time zone. Equality and `hashCode` compare the *encoded* query, so
`{'id': 1}` and `{'id': '1'}` are the same route, and two `DateTime`s for the
same instant written with different time zones are equal.

A factory receives a `FoldableParams`:

```dart
'/users/detail': (params) => UserRoute(
  id: params.getInt('id'),
  showPosts: params.getBoolOrNull('posts') ?? false,
  since: params.getDateTimeOrNull('since'),
),
```

- `params[key]` returns the raw `String?` (so `params['id']!` keeps working),
  `params.contains(key)` tells whether it is present, and `params.values` is
  the unmodifiable raw `Map<String, String>`.
- `getString`, `getInt`, `getDouble`, `getBool`, `getDateTime` require the
  parameter and throw a `FormatException` naming the key and value when it is
  missing or malformed.
- The `…OrNull` variants return `null` only when the parameter is missing; a
  parameter that is present but malformed still throws, so a broken URL never
  silently becomes "no parameter".
- `getInt` rejects `"1.5"`, `getDouble` accepts `"42"`, `getBool` accepts only
  `"true"` / `"false"`, and `getDateTime` returns a `DateTime` in UTC.

A factory that throws (missing `id`, `"1.5"` for an int, ...) leads to
`notFoundBuilder`, exactly like an unknown path.

## Redirects and context

`redirect(BuildContext context, RouteState state)` receives the
`BuildContext` of the `Router` widget — the same one go_router hands to its
redirects (Flutter passes it to
`RouteInformationParser.parseRouteInformationWithDependencies`). It sits
*above* the `Navigator`, so it is not the context of any page:

- it can read an `InheritedWidget` placed above `MaterialApp.router`, and what
  `MaterialApp` provides (`Theme`, `MediaQuery`, `Localizations`);
- it cannot see a `Provider` or `Theme` that lives inside a page;
- it is the same context for every way in: launch, a deep link / platform
  URL, `open`, `openUri`, `push`, `refresh`, and the re-check done when a
  shell switches tabs.

Read what you need *before* an `await`: the tree may change while the redirect
is pending. If you use `context` after an `await`, check `context.mounted`
first. A redirect resumed after the router was removed is dropped, like a
navigation superseded by a newer one (the future completes normally and the
stack is unchanged).

Reads that register a dependency on this context — `MediaQuery.of` /
`MediaQuery.sizeOf`, `Theme.of`, `Localizations.of`,
`context.dependOnInheritedWidgetOfExactType` — couple the redirect to that
inherited widget. When it changes (a resize, a theme switch, a login
`InheritedWidget` flipping), the `Router` re-parses the location it is
showing, and the router runs a *silent re-check*: the redirects of the stack
run again bottom to top, and if one now returns a route the router navigates
there. A silent re-check never replaces a navigation already in flight
(`open`, `openUri`, `push`, an explicit `refresh`, a shell tab switch, or a
different platform URL): it waits for it to finish and then runs once on the
stack it left, so the navigation completes as if the dependency had not
changed; changes during that wait are coalesced into that single pass. It does
not report `isNavigating` (an explicit `refresh` does). If every redirect
returns `null` nothing changes — the stack, the shell branch stacks, the
pending `push` futures and the router's listeners are left untouched; on the
not-found page it does nothing. To read a value once without that coupling,
use the non-registering reads such as
`context.getInheritedWidgetOfExactType<MediaQuery>()` (or the matching
widget type) instead of `MediaQuery.of`.

Calling `open`, `openUri`, `push` or `refresh` before the router is attached
to the widget tree completes the future with a `StateError`.

## Two kinds of routes

`FoldableRoute` is sealed. Every route extends one of:

- `FoldableFlatRoute`: a page of the root navigator, outside any shell. Its
  `parent` is another `FoldableFlatRoute` (or `null`, the default).
- `FoldableShellChildRoute`: a page inside a `FoldableShellRoute`. Its
  `parent` is required and is a `FoldableShellParent`: the shell itself (for
  the root of a tab, which must be one of the shell's `branches`) or another
  `FoldableShellChildRoute` of the same shell.
- `FoldableShellRoute`, the shell itself (see [ShellRoute](#shellroute)). Its
  `parent` is a `FoldableFlatRoute` (or `null`) and its `branches` are
  `FoldableShellChildRoute`s, so a parent chain holds at most one shell.

The rule: if the parent chain of a route reaches a shell, extend
`FoldableShellChildRoute`; otherwise extend `FoldableFlatRoute`.

`push` only accepts a `FoldableFlatRoute`: a pushed page is always shown on
the root navigator (full screen, above the shell if one is on screen). Routes
inside a shell are reached with `open`, `openUri` or a tab switch. If the
redirect of a pushed route answers with a route inside a shell (or with the
shell), the navigation becomes an `open` of that route and the push completes
with `null`, as in go_router.

The same page sometimes belongs both in a tab and full screen. Declare two
thin routes with different paths that share their body through a mixin (a
mixin without `on`, so it applies to both kinds):

```dart
mixin SettingsBody {
  Widget build(BuildContext context) => const SettingsScreen();
}

// Inside the shell, as a tab: open(const SettingsTabRoute()).
class SettingsTabRoute extends FoldableShellChildRoute with SettingsBody {
  const SettingsTabRoute();

  @override
  String get segment => 'settings';

  @override
  FoldableShellParent get parent => const MainShellRoute();
}

// Full screen, above everything: push(const SettingsFullRoute()).
class SettingsFullRoute extends FoldableFlatRoute with SettingsBody {
  const SettingsFullRoute();

  @override
  String get segment => 'settings/full';
}
```

## ShellRoute

A `FoldableShellRoute` puts a persistent frame (a bottom navigation bar, a
side rail, ...) in the middle of a parent chain. The shell is a normal link of
the chain: every route whose `parent` chain runs through it is shown *inside*
it, and each branch gets its own nested navigator, so each tab keeps its own
stack and page state.

```dart
class MainShellRoute extends FoldableShellRoute {
  const MainShellRoute();

  // The root route of each tab, in order. A route belongs to the branch
  // whose root is the element right below the shell in its parent chain.
  @override
  List<FoldableShellChildRoute> get branches =>
      const [HomeRoute(), UsersRoute()];

  @override
  Widget buildShell(BuildContext context, FoldableShellState shell) =>
      Scaffold(
        body: shell.child, // the pages of the current branch
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: shell.goBranch,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.people), label: 'Users'),
          ],
        ),
      );
}

class UsersRoute extends FoldableShellChildRoute {
  const UsersRoute();

  @override
  String get segment => 'users';

  @override
  FoldableShellParent get parent => const MainShellRoute(); // the Users tab

  @override
  Widget build(BuildContext context) => const UsersPage();
}

class UserRoute extends FoldableShellChildRoute {
  // ...shown inside the Users tab: users -> detail.
  @override
  FoldableShellParent get parent => const UsersRoute();
}
```

Use the shell as `initial` (`FoldableRouter(initial: const MainShellRoute())`);
it needs no entry in `routes`, and `/` resolves to it (its first branch).

Rules:

- The shell has no path and never appears in the URL: `location` is always
  the URI of the top page of the current branch (or of the topmost
  full-screen page above the shell). The shell's `segment` is `''` and
  `build` is never called (it throws `UnsupportedError`): the frame comes
  from `buildShell`.
- The shell's `redirect` runs before the redirects of the branch routes,
  as for any ancestor. A route that reaches the shell without one of its
  `branches` in between is an error. A parent chain with two shells cannot
  be written: the parent of a shell is a `FoldableFlatRoute`.
- `open(route)` inside a branch replaces only that branch's stack (keeping
  its unchanged bottom) and switches to it; the other branches keep their
  stacks. `open(shell)` opens the first branch. `open(route)` outside the
  shell drops the shell and every branch stack.
- `push` only accepts a `FoldableFlatRoute`, so a route inside the shell is
  reached with `open`. Pushing a route outside the shell shows a
  full-screen page above it and returns its result through `pop`, as
  usual. If the redirect of a pushed route lands inside the shell (or on
  the shell), the navigation is committed like `open` and the push
  completes with `null`.
- `FoldableShellState.goBranch(index)` switches tabs, keeping the stack of
  the target. Branches are built lazily: the first visit runs the redirects
  (shell first, then the branch root) and opens the branch root; a later
  visit keeps the stack but re-checks the redirects. `goBranch` is a normal
  navigation: it sets `isNavigating` and can be superseded.
- Back (and `pop`) first removes a full-screen page above the shell, then
  goes one page back inside the current branch, and does nothing at the
  branch root (the system then leaves the app; it never jumps to the first
  tab). The router reports the predictive back state to the system, and
  `Hero` works between two pages of the same branch, through the nested
  navigator.
- A back in a shell handles exactly one thing, in this order: a pageless
  route on top of the root navigator (dialog opened with
  `useRootNavigator: true`), a full-screen page above the shell, a pageless
  route on top of the visible branch (bottom sheet, popup menu, dialog
  opened with `useRootNavigator: false`), then one page back inside the
  visible branch. `PopScope`s of the user (in a page or in a dialog) are
  respected; hidden tabs are never touched, and the state reported to the
  engine follows dialogs opening and closing.
- `router.stack` is `[shell, ...pages of the current branch, ...full-screen
  pages]`; `location` and the router's listeners follow the current tab.
- `refresh()` re-runs the redirects of the shell, the current branch and
  any full-screen page; the other branches are re-checked when shown again
  with `goBranch`.
- Deep links / `openUri` into a branch build only that branch.

## Two panes

A shell can show **two panes of the same tab** on wide layouts (tablet,
desktop, an unfolded foldable). Override `buildPanes` and return `null` for
one pane (the default) or a widget for two:

```dart
class MainShellRoute extends FoldableShellRoute {
  // ...

  @override
  Widget? buildPanes(BuildContext context, FoldablePanes panes) {
    if (panes.constraints.maxWidth < 840) return null; // one pane
    return Row(
      children: [
        Expanded(flex: 2, child: panes.primary),
        const VerticalDivider(width: 1),
        Expanded(
          flex: 3,
          child: panes.hasSecondary
              ? panes.secondary
              : const Center(child: Text('Nothing selected')),
        ),
      ],
    );
  }
}
```

Display rules, for the stack of the tab currently shown:

| Stack     | Left pane | Right pane        |
|-----------|-----------|-------------------|
| `[A]`     | A         | empty             |
| `[A, B]`  | A         | B                 |
| `[A, B, C]` | B       | C (A stays alive, hidden) |

- The URL, the stacks, redirects, `open`/`openUri`/`goBranch` do not change
  between one and two panes. Pages never leave their navigator: they only
  change place, so their state, focus, scroll offset and hero controller
  survive any re-slot and any one-pane <-> two-pane switch.
- When a page pops, the re-slot happens immediately, not after the
  transition: `[A, B, C]` popped gives `[A, B]` on the very next frame — B
  moves to the right pane and A appears on the left at once — while C
  animates away above the right pane.
- `panes.primary` and `panes.secondary` are **placeholder frames**: they
  take room in your layout and mark the rectangle where the pages are
  painted, but they paint nothing themselves. The pages are drawn *above*
  the widget `buildPanes` returns, so dividers, backgrounds and other chrome
  you draw around a frame stay visible; taps outside the frames go to your
  layout, taps inside a frame go to the page drawn in it.
- Frames need bounded constraints (`Expanded`, `SizedBox`,
  `Positioned.fill`, ...). A frame under a scale transform cannot be
  measured. A two-pane tab that never places `primary`, or never places
  `secondary` while `hasSecondary` is `true`, is reported with a
  `FlutterError` in debug builds.
- The rectangles are re-measured whenever the tab area rebuilds (a
  `MediaQuery` or size change, or a new layout returned by `buildPanes`):
  pages match their new frame on the same frame. A layout change that comes
  from *inside* the widget returned by `buildPanes` (say, an `AnimatedContainer`
  in your own tree) makes the pages catch up on the next frame.
- Limits of the frames: `Hero` flights are disabled in two-pane tabs (both
  pages stay on screen, so a flight would duplicate the widget; use
  `transitionOnUserGestures`-free heroes or skip heroes there). The pages
  of a tab are positioned by the router: do not wrap a frame in transforms
  that move its paint position without moving its layout.
- `FoldableRouter.paneOf(context)` tells which pane the calling page is in
  (`FoldablePane.single`, `primary` or `secondary`) and rebuilds the caller
  when it changes. The left pane is the page right below the top one; a lone
  page of a two-pane tab sits on the left; pages deeper than the second
  report `primary` (they are alive behind the left pane, out of the screen,
  of hits, of semantics and of focus, with their tickers stopped).
- Back in a two-pane tab:
  - the back arrow of the **right** page pops that page only;
  - the back arrow of the **left** page pops both visible pages in one
    router update (one listener notification); the root page of a tab has
    no arrow, since it cannot be removed;
  - the **system back** (gesture included) always pops exactly one page;
  - the arrow works this out from the last pointer-down, or, without a
    pointer, from the page that holds the focus. A back triggered while
    neither is inside a page (for example from an app-level shortcut while
    nothing is focused) falls back to popping one page.
  - `PopScope(canPop: false)` on the top page blocks every path — system
    back, both arrows and `close` — and nothing is removed.
- `FoldableRouter.close(context)` closes the calling page and every page
  above it in one stack update, in one-pane and two-pane tabs alike. The
  root page of a tab (and of the whole router) cannot be closed: calling it
  there does nothing, as does a top page that refuses to pop.
- Focus traversal (Tab key) only ever reaches pages that are visible: a
  hidden left-pane page (deeper than the second one) is excluded from focus,
  hits and semantics. In a settled one-pane tab, the page below the top is
  out of the screen and of the semantics, as with `MaterialPageRoute`.

## Using with `foldable_scaffold`

`foldable_router` decides the panes; `foldable_scaffold` draws them — with
chrome (app bar, navigation bar/rail, divider, fold). Put the scaffold inside
`buildPanes` of the shell, and let `buildShell` return only a thin frame
(`Material(child: shell.child)`):

```dart
class MailShellRoute extends FoldableShellRoute {
  const MailShellRoute();

  @override
  List<FoldableShellChildRoute> get branches =>
      const [InboxRoute(), SentRoute(), DraftsRoute()];

  @override
  Widget buildShell(BuildContext context, FoldableShellState shell) =>
      Material(child: shell.child);

  @override
  Widget? buildPanes(BuildContext context, FoldablePanes panes) =>
      FoldableScaffold(
        appBar: AppBar(title: Text('Tab ${panes.shell.currentIndex}')),
        navigationBuilder: (context, placement, constraints, padding) =>
            placement.isSide
                ? NavigationRail(
                    selectedIndex: panes.shell.currentIndex,
                    onDestinationSelected: panes.shell.goBranch,
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.mail_outline),
                        selectedIcon: Icon(Icons.mail),
                        label: Text('Inbox'),
                      ),
                    ],
                  )
                : NavigationBar(
                    selectedIndex: panes.shell.currentIndex,
                    onDestinationSelected: panes.shell.goBranch,
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.mail_outline),
                        selectedIcon: Icon(Icons.mail),
                        label: 'Inbox',
                      ),
                    ],
                  ),
        body: panes.primary,
        secondaryBody:
            panes.hasSecondary ? panes.secondary : const Center(child: Text('')),
      );
```

The router then reads `FoldablePaneLayout` and `FoldableScaffoldScope`
(provided by the scaffold through `foldable_core`) to know whether one or two
panes are on screen and to slot each page into its frame's rectangle — no code
in the pages themselves knows about panes.

The pages are drawn above the layout of `buildPanes`. A layout can paint some
of its own widgets above them by placing a `FoldablePagesAnchor` (from
`foldable_core`): the pages are painted and hit tested at the anchor, and
what the layout paints after it is on top. `FoldableScaffold` puts it above
its panes, so its floating action button, drawers, snack bars and bottom
navigation are above the pages.

The example of
[`foldable_dev_tools`](https://github.com/kunboy1608/foldable_scaffold/tree/main/packages/foldable_dev_tools/example)
is a complete, runnable sample (three tabs, one pane on a phone, two panes on
a tablet or at a fold, plus a full-screen page pushed above the shell), under
the dev tools overlay that simulates devices and hinges.

## `material_ui` vs `flutter/material.dart`

`package:material_ui/material_ui.dart` and the SDK's
`package:flutter/material.dart` are separate copies of Material with separate
`Theme` classes. By default the router reads page transitions from the
`material_ui` `Theme` (Cupertino slides on iOS and macOS, zoom elsewhere when
the theme sets none). If your app is built on `package:flutter/material.dart`,
point the router at that theme, otherwise your `pageTransitionsTheme` is
ignored and a light layer flashes during transitions in dark mode:

```dart
import 'package:flutter/material.dart' as m;

final router = FoldableRouter(
  // ...
  pageTransitions: (context) {
    final theme = m.Theme.of(context);
    return theme.pageTransitionsTheme.builders[theme.platform] ??
        const m.ZoomPageTransitionsBuilder();
  },
);
```

## Dialogs and the navigator key

Dialogs, bottom sheets and menus are opened the Flutter way, with the context
of a page:

```dart
final ok = await showDialog<bool>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: const Text('Delete?'),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(dialogContext).pop(true),
        child: const Text('Delete'),
      ),
    ],
  ),
);
if (!context.mounted) return;
```

- Close a dialog with `Navigator.of(dialogContext).pop(result)`.
  `router.pop()` removes a *page*: it would remove the page under the dialog.
- By default (`useRootNavigator: true`) the dialog covers the whole app, the
  shell frame and both panes included. With `useRootNavigator: false`, from
  a page of a tab, it stays inside the tab area and is hidden with its tab.
- The system back closes the dialog before it removes a page.

Where no page context is at hand (a service, an error handler),
`router.navigatorKey` gives a context below the root navigator:

```dart
final context = router.navigatorKey.currentContext;
if (context != null) {
  showDialog<void>(context: context, builder: (_) => const SessionExpired());
}
```

`currentContext` is `null` until the first navigation completes. Do not push
or pop pages through the key: the page stack belongs to the router.

## Behaviour

- **Redirects** run one after another from the root ancestor down to the
  target. The first one returning a route restarts the navigation with that
  route. More than `maxRedirects` (default 5) consecutive redirects, or a
  target visited twice, fail with a `FoldableRedirectException`. Each redirect
  receives the `Router`'s `BuildContext` (above the navigator, not a page's):
  read what you need before an `await` and check `context.mounted` afterwards.
  See [Redirects and context](#redirects-and-context).
- While redirects are pending the current page stays on screen and
  `router.isNavigating` is `true`. On first launch `pendingBuilder` is shown.
- **`ready`** holds the first navigation until the app says it is ready
  (restoring the session of the user, reading settings, a minimum splash time,
  any condition of the app), so `pendingBuilder` stays on screen until then.
  It is called once, with the `Router`'s context, when the first navigation
  starts; that navigation, a deep link and any navigation started meanwhile
  wait for it, then run their redirects, which see the state it waited for.
  An error it throws is reported to `FlutterError.reportError` and the launch
  goes on (handle failures inside it).
- **Latest navigation wins**: a navigation that is still pending when a newer
  one starts is discarded.
- If a `redirect` throws, the navigation is cancelled, the stack is unchanged
  and the future returned by `open` / `push` completes with the error.
- `pop` on the last page does nothing; the system back button then leaves
  the app.
- The URL reflects the top page only. A URL not found in `routes`, or whose
  factory throws (for example a missing required parameter), shows
  `notFoundBuilder`. A trailing slash is ignored, and the URI of `initial`
  always resolves to `initial`, which therefore needs no entry in `routes`.
- Listeners of the router are called only when `stack` / `location` actually
  change: not for a `refresh` without redirect, a `pop` on the last page, or a
  discarded or failed navigation.
- There is no automatic refresh; call `refresh()` when the state your
  redirects depend on changes.
