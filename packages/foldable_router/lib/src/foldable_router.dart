import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'foldable_panes.dart';
import 'foldable_params.dart';
import 'foldable_route.dart';
import 'page_transitions.dart';
import 'redirect_resolver.dart';
import 'route_information_parser.dart';
import 'router_delegate.dart';

/// Creates a route from the query parameters of a URL.
///
/// Throw (for example with `params['id']!` or `params.getInt('id')`) when a
/// required parameter is missing or malformed; the router then shows its
/// not-found page.
typedef FoldableRouteFactory = FoldableRoute Function(FoldableParams params);

/// Builds the page shown for a location that matches no route.
typedef FoldableNotFoundBuilder =
    Widget Function(BuildContext context, Uri uri);

/// Completes when the app is ready for its first navigation; see
/// [FoldableRouter.ready].
typedef FoldableReadyCallback = FutureOr<void> Function(BuildContext context);

/// A Navigation 2.0 router whose destinations are [FoldableRoute] instances.
///
/// ```dart
/// final router = FoldableRouter(
///   initial: const HomeRoute(),
///   routes: {
///     '/users': (params) => const UsersRoute(),
///     '/users/detail': (params) => UserRoute(id: params['id']!),
///     '/login': (params) => const LoginRoute(),
///   },
///   notFoundBuilder: (context, uri) => NotFoundPage(uri: uri),
/// );
///
/// MaterialApp.router(routerConfig: router.routerConfig);
/// ```
///
/// Every navigation first runs [FoldableRoute.redirect] from the root
/// ancestor down to the target. While that is pending the current page stays
/// on screen and [isNavigating] is `true`. If a newer navigation starts in
/// the meantime, the older one is discarded.
///
/// The router is a [Listenable]: it notifies its listeners whenever [stack]
/// or [location] changes. [FoldableRouter.of] does not rebuild its dependants
/// on such a change, so a widget that shows the stack listens explicitly:
///
/// ```dart
/// ListenableBuilder(
///   listenable: router,
///   builder: (context, _) => Text('${router.location}'),
/// );
/// ```
class FoldableRouter implements Listenable {
  /// Creates a router.
  FoldableRouter({
    required this.initial,
    required this.routes,
    required this.notFoundBuilder,
    this.pendingBuilder,
    this.ready,
    this.pageTransitions,
    this.maxRedirects = 5,
  }) : assert(maxRedirects >= 0);

  /// The route opened on launch when the platform supplies no deep link.
  final FoldableRoute initial;

  /// Maps a [FoldableRoute.fullPath] to a factory creating the route from URL query
  /// parameters. Used for deep links and the web address bar.
  ///
  /// A path missing here, or a factory that throws (a missing parameter, a
  /// value that does not parse, ...), leads to [notFoundBuilder].
  final Map<String, FoldableRouteFactory> routes;

  /// Builds the page for a location that matches no entry of [routes].
  final FoldableNotFoundBuilder notFoundBuilder;

  /// Builds what is shown on first launch until the first navigation is
  /// committed: while [ready] has not completed, then while the redirects of
  /// the first route run. Defaults to an empty box.
  final WidgetBuilder? pendingBuilder;

  /// Holds the first navigation until the app says it is ready, so
  /// [pendingBuilder] stays on screen as long as the app needs: restoring the
  /// session of the user, reading the settings, a minimum time for a splash
  /// screen, or any other condition of the app.
  ///
  /// It is called once, when the first navigation starts (the launch route or
  /// the deep link), with the context of the `Router` widget, which sees the
  /// providers above the app. The first navigation and every navigation
  /// started before it completes wait for it; then their redirects run, so
  /// they see the state it waited for. The latest of them wins, as usual.
  /// Once it has completed it is never called again.
  ///
  /// ```dart
  /// FoldableRouter(
  ///   // ...
  ///   pendingBuilder: (context) => const SplashScreen(),
  ///   ready: (context) => context
  ///       .read<AuthBloc>()
  ///       .stream
  ///       .firstWhere((state) => state.status != AuthStatus.unknown),
  /// );
  /// ```
  ///
  /// An error it throws is reported to [FlutterError.reportError] and the
  /// navigation goes on, so the app does not stay on [pendingBuilder]: handle
  /// a failure inside it (and let a redirect send the user where it should).
  ///
  /// Null (the default) starts the first navigation at once.
  final FoldableReadyCallback? ready;

  /// Chooses the [PageTransitionsBuilder] that animates pages, given the
  /// context of the route.
  ///
  /// By default the transitions come from the `pageTransitionsTheme` of
  /// `package:flutter/material.dart`'s `Theme`. An app built on
  /// `package:material_ui` has no such theme in its tree (the two libraries
  /// have separate `Theme` classes), so the default would ignore the app's
  /// `pageTransitionsTheme` and paint a light background behind the
  /// transition (a white flash in dark mode). Read the app's own theme
  /// instead:
  ///
  /// ```dart
  /// import 'package:material_ui/material_ui.dart' as ui;
  ///
  /// FoldableRouter(
  ///   // ...
  ///   pageTransitions: (context) {
  ///     final theme = ui.Theme.of(context);
  ///     return theme.pageTransitionsTheme.builders[theme.platform] ??
  ///         const ui.ZoomPageTransitionsBuilder();
  ///   },
  /// );
  /// ```
  ///
  /// A constant builder works too: `(_) => const MyTransitionsBuilder()`.
  final FoldablePageTransitionsResolver? pageTransitions;

  /// How many consecutive redirects one navigation may take before it fails
  /// with a [RedirectLimitException].
  final int maxRedirects;

  late final FoldableRouterDelegate _delegate = FoldableRouterDelegate(this);

  /// The configuration to pass to `MaterialApp.router`.
  late final RouterConfig<Object> routerConfig = _createConfig();

  RouterConfig<Uri> _createConfig() {
    final launch = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
    return RouterConfig<Uri>(
      routeInformationProvider: PlatformRouteInformationProvider(
        initialRouteInformation: RouteInformation(
          uri: launch == Navigator.defaultRouteName
              ? initial.uri
              : Uri.parse(launch),
        ),
      ),
      routeInformationParser: FoldableRouteInformationParser(
        onRouterContext: _delegate.setRouterContext,
      ),
      routerDelegate: _delegate,
      backButtonDispatcher: RootBackButtonDispatcher(),
    );
  }

  /// The routes currently on the stack, bottom first. Read-only.
  ///
  /// With a shell on screen this is `[shell, ...pages of the current
  /// branch, ...full-screen pages above the shell]` (preceded by the
  /// ancestors of the shell, if any).
  ///
  /// Empty before the first navigation completes and while the not-found
  /// page is shown.
  ///
  /// Listen to the router ([addListener]) to be told when this changes.
  List<FoldableRoute> get stack => _delegate.stack;

  /// The location currently reported to the platform (the web address bar).
  ///
  /// This is the [FoldableRoute.uri] of the top of the [stack], or the
  /// unknown URI while the not-found page is shown, or `null` before the
  /// first navigation completes.
  ///
  /// Listen to the router ([addListener]) to be told when this changes.
  Uri? get location => _delegate.currentConfiguration;

  /// Registers [listener] to be called whenever [stack] or [location]
  /// changes: after [open], [push], [pop], a system back, a [refresh] that
  /// redirects, a URL from the platform or [openUri], and when the not-found
  /// page is entered or left.
  ///
  /// It is not called when nothing changes (a [refresh] whose redirects all
  /// return `null`, [pop] on the last page, a discarded or failed
  /// navigation, [open] of the route that is already shown), nor for
  /// [isNavigating], which is a listenable of its own.
  ///
  /// Must not be called after [dispose].
  @override
  void addListener(VoidCallback listener) =>
      _delegate.stackChanges.addListener(listener);

  /// Removes a listener registered with [addListener].
  @override
  void removeListener(VoidCallback listener) =>
      _delegate.stackChanges.removeListener(listener);

  /// The route [uri] stands for, or `null` when there is none.
  ///
  /// This is the lookup used for deep links and the web address bar: the
  /// path of [uri] (a trailing slash is ignored, an empty path means `/`)
  /// selects a factory of [routes], which receives the query parameters as a
  /// [FoldableParams]. A URI equal to the one of [initial] resolves to
  /// [initial] itself, so [initial] needs no entry in [routes]; when [initial]
  /// is a [FoldableShellRoute] (which has no path), `/` resolves to it. The
  /// result is `null` when the path is not in [routes] or the factory
  /// throws.
  ///
  /// It only creates the route: no redirect runs and nothing is navigated.
  /// Pass the result to [open] (or to [push] when it is a
  /// [FoldableFlatRoute]), or use [openUri].
  FoldableRoute? routeFor(Uri uri) {
    var path = uri.path.isEmpty ? '/' : uri.path;
    if (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    final normalized = uri.replace(path: path);
    // A shell has no path of its own, so when it is the initial route `/`
    // resolves to it (opening it opens its first branch).
    final initialPath = initial.fullPath;
    if (path == initialPath &&
        mapEquals(normalized.queryParameters, initial.uri.queryParameters)) {
      return initial;
    }
    final factory = routes[path];
    if (factory == null) return null;
    final FoldableRoute route;
    try {
      route = factory(FoldableParams(normalized.queryParameters));
    } catch (_) {
      // Typically a missing or malformed parameter.
      return null;
    }
    assert(
      route.fullPath == path,
      'The factory registered for "$path" returned $route, whose full path is '
      '"${route.fullPath}".',
    );
    return route;
  }

  /// Whether a navigation is currently waiting for its redirects.
  ValueListenable<bool> get isNavigating => _delegate.isNavigating;

  /// The key of the root [Navigator] of this router.
  ///
  /// Use it where no [BuildContext] of a page is at hand (a service, an
  /// error handler, ...): `navigatorKey.currentContext` is a context below
  /// the root navigator, so it can be given to `showDialog`,
  /// `showModalBottomSheet`, `Theme.of`, `FoldableRouter.of`, ...
  ///
  /// ```dart
  /// final context = router.navigatorKey.currentContext;
  /// if (context != null) {
  ///   showDialog<void>(context: context, builder: (_) => const MyDialog());
  /// }
  /// ```
  ///
  /// A route shown this way is on the root navigator: it covers the whole
  /// app (the frame of a [FoldableShellRoute] and both panes included) and
  /// the system back closes it first.
  ///
  /// The key is the same for the whole life of the router. Its
  /// `currentState` and `currentContext` are `null` while no navigator is
  /// built: before the router is attached to the widget tree and until the
  /// first navigation completes (while `pendingBuilder` is shown).
  ///
  /// Do not push or pop *pages* through it: the page stack belongs to the
  /// router ([open], [push], [pop]). Close a dialog with
  /// `Navigator.of(dialogContext).pop()`, not with [pop], which removes a
  /// page.
  GlobalKey<NavigatorState> get navigatorKey => _delegate.navigatorKey;

  /// Replaces the whole stack with [route] and its [FoldableRoute.parent]
  /// chain, after running redirects.
  ///
  /// When the chain contains a [FoldableShellRoute] only the stack of
  /// [route]'s branch is replaced (other branches keep their stacks);
  /// opening a shell itself opens its first branch. Opening a route outside
  /// the shell removes the shell and the stacks of all its branches.
  ///
  /// The future completes when the navigation is committed or discarded
  /// because a newer one started. It completes with an error when a redirect
  /// throws or when redirects loop or exceed [maxRedirects]
  /// ([FoldableRedirectException]); the stack is then unchanged.
  Future<void> open(FoldableRoute route) => _delegate.open(route);

  /// Opens the location [uri] the way a URL arriving from the platform is
  /// opened: [routeFor] turns it into a route, which is then opened as with
  /// [open] (redirects included).
  ///
  /// When [uri] matches no route the not-found page is shown ([stack]
  /// becomes empty, [location] is [uri]) and the future completes normally.
  ///
  /// Errors are as for [open] and are delivered through the returned future
  /// (for a platform URL they go to [FlutterError.reportError] instead). As
  /// for a platform URL, if such an error happens while nothing is on
  /// screen yet (before the first navigation completed), the not-found page
  /// is shown for [uri].
  Future<void> openUri(Uri uri) => _delegate.openUri(uri);

  /// Puts [route] alone (without its parents) on top of the stack, after
  /// running the redirects of its parent chain. If a redirect answers with
  /// another [FoldableFlatRoute], that one is pushed instead.
  ///
  /// Only a [FoldableFlatRoute] can be pushed: a [FoldableShellChildRoute]
  /// or a [FoldableShellRoute] is reached with [open]. With a shell on
  /// screen, the pushed page is shown full screen above it.
  ///
  /// If a redirect lands inside a [FoldableShellRoute] (on a
  /// [FoldableShellChildRoute], or on the shell itself), the navigation is
  /// committed as [open] would commit that route (the shell is shown on the
  /// right branch, a redirect to the shell opens its first branch) and the
  /// returned future completes with `null`, like go_router does.
  ///
  /// The future completes with the value given to [pop], or `null` when the
  /// page is removed any other way (system back, [open]) or the navigation
  /// is discarded because a newer one started. Errors are as for [open].
  Future<T?> push<T extends Object?>(FoldableFlatRoute route) =>
      _delegate.push<T>(route);

  /// Removes the top page and completes its [push] future with [result].
  ///
  /// With a shell on screen this first removes a full-screen page pushed
  /// above it, then goes one page back inside the current branch. Does
  /// nothing at the root of a branch or when only one page is left.
  void pop<T extends Object?>([T? result]) => _delegate.pop<T>(result);

  /// Re-runs [FoldableRoute.redirect] for every route on the stack, bottom
  /// to top. The first non-null answer is opened as with [open]; if all
  /// return `null` nothing changes. With a shell on screen this covers the
  /// shell, the current branch and any full-screen page above; the other
  /// branches are re-checked when they are shown again.
  ///
  /// Call this after the state your redirects depend on has changed (for
  /// example on sign-out). Like any navigation it supersedes pending ones.
  Future<void> refresh() => _delegate.refresh();

  /// Releases the resources of this router. Pending navigations are
  /// discarded.
  void dispose() => _delegate.dispose();

  /// The router that built the subtree containing [context].
  ///
  /// The calling widget is not rebuilt when [stack] or [location] changes.
  /// To rebuild on such a change, listen to the router, for example with a
  /// `ListenableBuilder(listenable: FoldableRouter.of(context), ...)`.
  static FoldableRouter of(BuildContext context) {
    final router = maybeOf(context);
    assert(router != null, 'No FoldableRouter found in context.');
    return router!;
  }

  /// Like [of], but returns `null` when there is no router above [context].
  static FoldableRouter? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FoldableRouterScope>()?.router;

  /// The pane the page that built [context] is shown in, in a shell that
  /// returns two panes for its tab (see [FoldableShellRoute.buildPanes]).
  ///
  /// The calling widget is rebuilt when the answer changes (a push or a pop
  /// that moves the page to another pane, or a one-pane <-> two-pane
  /// switch).
  ///
  /// Returns [FoldablePane.single] for pages of the root navigator (full
  /// screen pages, dialogs) and for every page of a one-pane tab. Pages
  /// deeper than the second appear as [FoldablePane.primary]: they are kept
  /// alive behind the left pane, out of the screen.
  static FoldablePane paneOf(BuildContext context) {
    final PaneScope? scope = PaneScope.maybeOf(context);
    return scope?.notifier?.value ?? FoldablePane.single;
  }

  /// Removes the page that built [context], and every page above it in the
  /// stack of its tab, in one update of the stack.
  ///
  /// This is the reliable "close" for a button the app writes itself (and for
  /// accessibility actions): it works the same in one-pane and two-pane tabs.
  /// The root page of a tab (and of the whole router) cannot be closed:
  /// calling [close] from it does nothing.
  ///
  /// A page on top of the stack that refuses to pop
  /// (`PopScope(canPop: false)`) blocks the whole close, exactly like the
  /// system back and the back button do.
  ///
  /// With pageless routes (sheets, menus) above the pages: they stay; only
  /// pages are closed.
  static void close(BuildContext context) {
    final PaneScope? scope = PaneScope.read(context);
    if (scope == null) return;
    final FoldableRouter? router = context
        .getInheritedWidgetOfExactType<FoldableRouterScope>()
        ?.router;
    router?._delegate.closeEntry(scope.entry);
  }
}
