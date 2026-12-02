# foldable_router

A small Navigation 2.0 router for Flutter. Routes are plain Dart classes,
their fields are the parameters, and guards are (optionally async) `redirect`
methods. No code generation.

It supports deep links and web URLs, tabs with one stack each, and two panes
of the same tab side by side on wide screens (with or without
[`foldable_scaffold`](https://pub.dev/packages/foldable_scaffold)).

## Install

```sh
flutter pub add foldable_router
```

## Routes

A route declares its own `segment` and its `parent`. The URL path is the
segments of the parent chain joined with `/`; parameters go in the query
string.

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

  final int id;

  @override
  String get segment => 'detail'; // URL: /users/detail?id=7

  @override
  Map<String, Object?> get params => {'id': id};

  @override
  FoldableFlatRoute? get parent => const UsersRoute();

  @override
  FutureOr<FoldableRoute?> redirect(BuildContext context, RouteState state) async =>
      await auth.isSignedIn() ? null : const LoginRoute();

  @override
  Widget build(BuildContext context) => UserPage(id: id);
}
```

## Router

The `routes` table turns a URL (deep link, address bar) back into a route:

```dart
final router = FoldableRouter(
  initial: const HomeRoute(),
  routes: {
    '/users': (params) => const UsersRoute(),
    '/users/detail': (params) => UserRoute(id: params.getInt('id')),
    '/login': (params) => const LoginRoute(),
  },
  notFoundBuilder: (context, uri) => NotFoundPage(uri: uri),
  pendingBuilder: (context) => const SplashPage(), // optional
  ready: (context) => session.restore(), // optional: hold the first navigation
);

void main() => runApp(MaterialApp.router(routerConfig: router.routerConfig));
```

In a page, `FoldableRouter.of(context)` returns the router.

## How navigation works

The router keeps a **stack** of routes; the top one is on screen and its URI
is `router.location`. Every method below changes that stack.

Given `HomeRoute` (`/`), `UsersRoute` (`/users`, no parent) and `UserRoute`
(`/users/detail`, parent `UsersRoute`):

| Call | Stack before | Stack after |
|---|---|---|
| `open(UserRoute(id: 7))` | `[Home]` | `[Users, User 7]` |
| `push(UserRoute(id: 8))` | `[Users, User 7]` | `[Users, User 7, User 8]` |
| `pop()` | `[Users, User 7, User 8]` | `[Users, User 7]` |
| `open(HomeRoute())` | `[Users, User 7]` | `[Home]` |
| `openUri(Uri.parse('/users/detail?id=3'))` | `[Home]` | `[Users, User 3]` |

### `open(route)`

Replaces the stack with the **parent chain** of the route: its ancestors,
then the route. Use it to go somewhere, like following a link. Back from
`User 7` then goes to `Users`, even if you came from `Home`.

```dart
await router.open(const UserRoute(id: 7)); // [Users, User 7]
```

### `push(route)` and `pop(result)`

`push` adds **exactly one page** on top, whatever its parent, and returns a
future that completes with the result given to `pop`:

```dart
// [Users, User 7] -> [Users, User 7, ColorPicker]
final color = await router.push<Color>(const ColorPickerRoute());

// In ColorPickerRoute's page: [.., ColorPicker] -> [..], color = Colors.red
FoldableRouter.of(context).pop(Colors.red);
```

`pop` on the last page does nothing (the system back then leaves the app).

### `openUri(uri)`

Opens a URI exactly like a deep link: looks it up in `routes`, then `open`s
it. An unknown URI (or a factory that throws) shows `notFoundBuilder`.
`routeFor(uri)` does the lookup only and returns the route or `null`.

```dart
await router.openUri(Uri.parse('/users/detail?id=3')); // [Users, User 3]
```

### `refresh()`

Runs the redirects of the current stack again. Call it when the state they
read changes, for example after sign-out:

```dart
await auth.signOut();
await router.refresh(); // [Users, User 7] -> [Login] if User redirects there
```

### `close(context)`

Closes the calling page **and every page above it**, in one update. The root
page cannot be closed.

```dart
// Called from User 7: [Users, User 7, User 8] -> [Users]
FoldableRouter.close(context);
```

### Redirects

Before any of these navigations commits, the redirects of the new stack run
from the root down. The first one that returns a route restarts the
navigation with that route:

```dart
// Signed out: open(UserRoute(id: 7)) -> UserRoute.redirect returns LoginRoute
// -> stack is [Login]
```

* While redirects run, the old page stays on screen and `router.isNavigating`
  is true. On launch, `pendingBuilder` is shown.
* The latest navigation wins: a pending one is dropped when a newer starts.
* A redirect that throws cancels the navigation; the future completes with the
  error and the stack is unchanged. More than `maxRedirects` (5) redirects or a
  loop throw a `FoldableRedirectException`.
* `context` is the `Router`'s context, above the `Navigator`: it sees what is
  above `MaterialApp.router` (and `Theme`, `MediaQuery`), not what is inside a
  page. Read it before an `await`. If a redirect depends on an inherited widget
  (`MediaQuery.sizeOf(context)`), the router re-checks the stack when it
  changes.

### Listening

The router is a `Listenable` that notifies when `stack` or `location`
changes:

```dart
ListenableBuilder(
  listenable: router,
  builder: (context, _) => Text('${router.location} (${router.stack.length})'),
);
```

## Parameters

`params` values may be `String`, `int`, `double`, `bool` or `DateTime` (UTC,
ISO 8601); `null` entries are left out. The factory in `routes` gets a
`FoldableParams`:

```dart
'/users/detail': (params) => UserRoute(
  id: params.getInt('id'), // throws if missing or malformed
  since: params.getDateTimeOrNull('since'), // null if missing
),
```

A factory that throws shows `notFoundBuilder`, like an unknown path.

## Tabs: `FoldableShellRoute`

A shell puts a persistent frame (navigation bar, rail) around its routes and
gives **each tab its own stack**. Routes inside it extend
`FoldableShellChildRoute`; the root of each tab has the shell as parent.

```dart
class MainShellRoute extends FoldableShellRoute {
  const MainShellRoute();

  @override
  List<FoldableShellChildRoute> get branches => const [HomeRoute(), UsersRoute()];

  @override
  Widget buildShell(BuildContext context, FoldableShellState shell) => Scaffold(
    body: shell.child,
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
  FoldableShellParent get parent => const MainShellRoute();

  @override
  Widget build(BuildContext context) => const UsersPage();
}
```

Use the shell as `initial`; it has no path and `/` opens its first tab.

How the methods behave with a shell (tabs Home and Users, `UserRoute` inside
Users, `ColorPickerRoute` a `FoldableFlatRoute`):

| Call | Home tab | Users tab | Above the shell |
|---|---|---|---|
| start | `[Home]` | (not built) | |
| `open(UserRoute(id: 7))` | `[Home]` | `[Users, User 7]` (shown) | |
| `goBranch(0)` | `[Home]` (shown) | `[Users, User 7]` (kept) | |
| `push(ColorPickerRoute())` | `[Home]` | `[Users, User 7]` | `[ColorPicker]` full screen |
| `pop()` | `[Home]` (shown) | `[Users, User 7]` | |
| `open(LoginRoute())` (outside the shell) | gone | gone | `[Login]` |

* `open` of a route inside the shell replaces only the stack of its tab and
  switches to it; the other tabs keep their stacks.
* `push` only takes a `FoldableFlatRoute`: it is shown full screen above the
  shell. Routes inside a tab are reached with `open`. If the redirect of a
  pushed route lands inside the shell, it becomes an `open` and the push
  completes with `null`.
* `goBranch(index)` switches tabs, keeping their stacks (and re-checking their
  redirects).
* Back closes, in order: a dialog, a full-screen page above the shell, a sheet
  or menu in the tab, then one page of the current tab. At the root of a tab
  it leaves the app. Predictive back and `Hero` work inside a tab.

The same page can be both a tab and a full-screen page: declare two routes
that share their `build` through a mixin.

## Two panes

Override `buildPanes` to show the last two pages of the current tab side by
side. Return `null` for one pane:

```dart
@override
Widget? buildPanes(BuildContext context, FoldablePanes panes) {
  if (panes.constraints.maxWidth < 840) return null;
  return Row(
    children: [
      Expanded(child: panes.primary),
      const VerticalDivider(width: 1),
      Expanded(child: panes.hasSecondary ? panes.secondary : const SizedBox()),
    ],
  );
}
```

| Tab stack | Left pane | Right pane |
|---|---|---|
| `[A]` | A | empty |
| `[A, B]` | A | B |
| `[A, B, C]` | B | C (A stays alive, hidden) |

* URLs, stacks and the navigation methods are the same as with one pane. Pages
  never leave their navigator, so their state survives every switch.
* `panes.primary` and `panes.secondary` are placeholders: they mark where the
  pages are painted (above your layout). They need bounded constraints.
* `FoldableRouter.paneOf(context)` tells a page whether it is `single`,
  `primary` or `secondary`.
* The back arrow of the right page pops it; the one of the left page pops both
  visible pages. The system back always pops one page.

### With `foldable_scaffold`

Return a `FoldableScaffold` from `buildPanes` and keep `buildShell` thin. The
scaffold tells the router how many panes it shows, and draws its navigation,
floating action button, drawers and snack bars above the pages:

```dart
@override
Widget buildShell(BuildContext context, FoldableShellState shell) =>
    Material(child: shell.child);

@override
Widget? buildPanes(BuildContext context, FoldablePanes panes) => FoldableScaffold(
  appBar: AppBar(title: const Text('Mail')),
  navigationBuilder: (context, placement, constraints, padding) => placement.isSide
      ? NavigationRail(
          selectedIndex: panes.shell.currentIndex,
          onDestinationSelected: panes.shell.goBranch,
          destinations: const [/* ... */],
        )
      : NavigationBar(
          selectedIndex: panes.shell.currentIndex,
          onDestinationSelected: panes.shell.goBranch,
          destinations: const [/* ... */],
        ),
  body: panes.primary,
  secondaryBody: panes.hasSecondary ? panes.secondary : const SizedBox(),
);
```

A custom layout can do the same by placing a `FoldablePagesAnchor` (from
`foldable_core`): pages are painted there, and what comes after it is above
them.

## Dialogs

Open dialogs and sheets the Flutter way, with a page context, and close them
with `Navigator.of(dialogContext).pop()` (`router.pop()` removes a page). Where
no page context is at hand, use `router.navigatorKey.currentContext` (null
until the first navigation). Do not push pages through that key.

## Page transitions

Transitions come from the `Theme` of `package:material_ui`. If your app uses
`package:flutter/material.dart`, point the router at that theme:

```dart
import 'package:flutter/material.dart' as m;

FoldableRouter(
  // ...
  pageTransitions: (context) {
    final theme = m.Theme.of(context);
    return theme.pageTransitionsTheme.builders[theme.platform] ??
        const m.ZoomPageTransitionsBuilder();
  },
);
```

## Example

[`example/`](example/) is a three-tab app with guards, deep links and push
with a result. The example of
[`foldable_dev_tools`](https://github.com/kunboy1608/foldable_scaffold/tree/main/packages/foldable_dev_tools/example)
combines the router with `foldable_scaffold` in two panes.
