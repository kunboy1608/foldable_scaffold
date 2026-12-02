/// The shell of the app: the three tabs drawn by a `FoldableScaffold`.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:foldable_router/foldable_router.dart';
import 'package:foldable_dev_tools/foldable_dev_tools.dart';
import 'package:foldable_scaffold/foldable_scaffold.dart';

import 'routes.dart';
import 'showcase.dart';

final _tabLabels = <String>['Home', 'Users', 'Profile'];

/// From this width the Users tab shows the list and the detail side by side.
const double _split = 840;

/// The navigation of every tab's scaffold: the same key for all of them, so
/// the `NavigationBar` (or `NavigationRail`) is moved, with its state, from the
/// scaffold of the old tab to the one of the new tab, and its indicator slides
/// to the new tab instead of the bar being built again.
final GlobalKey _navigationKey = GlobalKey(debugLabel: 'tab navigation');

/// The shell keeps the three branch stacks alive while `FoldableScaffold`
/// supplies the app bar, navigation chrome, fold handling and pane layout.
class ScaffoldShellRoute extends FoldableShellRoute {
  const ScaffoldShellRoute();

  @override
  List<FoldableShellChildRoute> get branches => const [
    HomeRoute(),
    UsersRoute(),
    ProfileRoute(),
  ];

  @override
  Widget buildShell(BuildContext context, FoldableShellState shell) =>
      Material(child: shell.child);

  @override
  Widget? buildPanes(BuildContext context, FoldablePanes panes) {
    // The options of the Showcase panel apply as they change.
    return ListenableBuilder(
      listenable: showcase,
      builder: (context, _) => _buildScaffold(context, panes),
    );
  }

  Widget _buildScaffold(BuildContext context, FoldablePanes panes) {
    final shell = panes.shell;
    // Every tab gets the scaffold, so every tab has the navigation. Only Users
    // is a list-detail tab: two panes from 840 (and on a fold). The other tabs
    // never split, so they keep one pane showing the top page of their stack.
    final bool isUsers = panes.branchIndex == 1;
    final FoldableBreakpoints breakpoints = !isUsers
        ? const FoldableBreakpoints(split: double.infinity)
        : showcase.platformBreakpoints
        ? FoldableBreakpoints.forPlatform(Theme.of(context).platform)
        : const FoldableBreakpoints(split: _split);
    final bool showEmptyState =
        isUsers &&
        !panes.hasSecondary &&
        breakpoints.canSplit(
          panes.constraints.maxWidth,
          MediaQuery.sizeOf(context),
        );
    final ColorScheme colors = Theme.of(context).colorScheme;
    // With extendBody, the navigation lets the pages under it show through.
    final Color? navigationColor = showcase.extendBody.value.any
        ? colors.surfaceContainer.withValues(alpha: 0.75)
        : null;
    final FoldableRouter router = FoldableRouter.of(context);
    final FoldableScaffoldController controller =
        tabControllers[panes.branchIndex];

    return FoldableBreakpointsScope(
      breakpoints: breakpoints,
      child: FoldableScaffold(
        // One scaffold per tab: its pane layout and animations belong to that
        // tab, and are not carried over to the next tab.
        key: ValueKey<int>(panes.branchIndex),
        // ...but one navigation for all of them (see [_navigationKey]).
        navigationKey: _navigationKey,
        controller: controller,
        followFold: isUsers && showcase.followFold,
        navigationPlacement: showcase.navigation.resolver,
        extendBody: showcase.extendBody.value,
        extendBodyBehindAppBar: showcase.extendBodyBehindAppBar,
        avoidCutouts: showcase.avoidCutouts,
        focusOnPrimaryBody: showcase.focusOnPrimaryBody,
        snapWidths: showcase.snap ? ShowcaseOptions.snapWidths : const [],
        theme: showcase.customDivider
            ? FoldableScaffoldThemeData(
                dividerColor: colors.tertiary,
                dividerActiveColor: colors.primary,
                dividerBackgroundColor: colors.tertiaryContainer,
                handleSize: const Size(6, 80),
                handleActiveWidth: 14,
              )
            : null,
        appBar: AppBar(
          title: Text(_tabLabels[shell.currentIndex]),
          backgroundColor: showcase.extendBodyBehindAppBar
              ? colors.surface.withValues(alpha: 0.75)
              : null,
          actions: [
            if (isUsers)
              IconButton(
                tooltip: 'Reset the divider',
                icon: const Icon(Icons.vertical_split_outlined),
                onPressed: controller.resetDivider,
              ),
            IconButton(
              tooltip: 'Pick a colour',
              icon: const Icon(Icons.palette_outlined),
              onPressed: () =>
                  FoldableRouter.of(context).push(const ColorPickerRoute()),
            ),
            Builder(
              builder: (context) => IconButton(
                key: const Key('open-showcase'),
                tooltip: 'Showcase options',
                icon: const Icon(Icons.tune),
                onPressed: () => Scaffold.of(context).openEndDrawer(),
              ),
            ),
          ],
          // FoldableRouter.isNavigating: the redirects of a navigation are
          // still running (the guard of Profile waits for the "server").
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(2),
            child: ValueListenableBuilder<bool>(
              valueListenable: router.isNavigating,
              builder: (context, navigating, _) => SizedBox(
                height: 2,
                child: navigating
                    ? const LinearProgressIndicator(key: Key('navigating'))
                    : null,
              ),
            ),
          ),
        ),
        // The Showcase panel. The drawer and the floating action button are
        // drawn above the pages of the router (FoldablePagesAnchor).
        endDrawer: ShowcasePanel(controller: controller),
        floatingActionButton: isUsers && showcase.floatingActionButton
            ? FloatingActionButton.extended(
                key: const Key('users-fab'),
                onPressed: () => router.open(const UserRoute(id: '42')),
                icon: const Icon(Icons.person_search),
                label: const Text('User 42'),
              )
            : null,
        // Centered: the dev tools button sits in the bottom right corner.
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        navigationBuilder: (context, placement, constraints, padding) {
          final destinations = [
            for (final label in _tabLabels)
              NavigationDestination(
                icon: const Icon(Icons.circle_outlined),
                selectedIcon: const Icon(Icons.circle),
                label: label,
              ),
          ];
          if (placement.isSide) {
            return NavigationRail(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: shell.goBranch,
              labelType: NavigationRailLabelType.all,
              backgroundColor: navigationColor,
              // At the bottom of its edge when the platform wants it (iPhone
              // Duo), and never wider than the slot: inside the system strip
              // that is narrower than the rail's 72.
              groupAlignment: switch (placement.alignment) {
                FoldableNavigationAlignment.start => -1.0,
                FoldableNavigationAlignment.center => 0.0,
                FoldableNavigationAlignment.end => 1.0,
              },
              minWidth: math.min(72, constraints.maxWidth),
              destinations: [
                for (final destination in destinations)
                  NavigationRailDestination(
                    icon: destination.icon,
                    selectedIcon: destination.selectedIcon,
                    label: Text(destination.label),
                  ),
              ],
            );
          }
          return NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: shell.goBranch,
            backgroundColor: navigationColor,
            destinations: destinations,
          );
        },
        // The observer reports the panes of this scaffold to the dev tools.
        body: Stack(
          fit: StackFit.expand,
          children: [const FoldablePaneLayoutObserver(), panes.primary],
        ),
        // The router requires `secondary` to be placed whenever the stack has two
        // pages. With no selection, the right pane of a wide Users tab shows a
        // hint; in one pane it is hidden so the list stays on screen.
        secondaryBody: panes.hasSecondary
            ? panes.secondary
            : showEmptyState
            ? const Center(
                key: Key('no-user-selected'),
                child: Text('Select a user'),
              )
            : null,
        hasSecondaryBody: panes.hasSecondary || showEmptyState,
      ),
    );
  }
}
