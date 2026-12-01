/// The options of the "Showcase" panel: every setting of
/// `FoldableScaffold` and of `FoldableRouter` this example lets you change
/// while it runs.
library;

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:foldable_router/foldable_router.dart';
import 'package:foldable_scaffold/foldable_scaffold.dart';
import 'package:material_ui/material_ui.dart';

/// Where the navigation of the tabs goes (`FoldableScaffold.navigationPlacement`).
enum NavigationChoice {
  /// `defaultNavigationPlacement`: a rail from 600 wide, a bar below, beside
  /// the panes on the side a device asks for (iPhone Duo).
  automatic('Auto'),
  bottom('Bottom'),
  top('Top'),
  start('Start'),
  end('End'),
  hidden('None');

  const NavigationChoice(this.label);

  final String label;

  /// The resolver for `FoldableScaffold.navigationPlacement`, null for the
  /// default.
  FoldableNavigationPlacementResolver? get resolver => switch (this) {
    automatic => null,
    bottom => (_) => const FoldableNavigationPlacement.bottom(),
    top => (_) => const FoldableNavigationPlacement.top(),
    start => (_) => const FoldableNavigationPlacement.start(),
    end => (_) => const FoldableNavigationPlacement.end(),
    hidden => (_) => const FoldableNavigationPlacement.none(),
  };
}

/// Which edges the panes reach under (`FoldableScaffold.extendBody`).
enum ExtendBodyChoice {
  none('None', FoldableExtendBody.none),
  bottom('Bottom', FoldableExtendBody(bottom: true)),
  sides('Sides', FoldableExtendBody(left: true, right: true)),
  all('All', FoldableExtendBody.all());

  const ExtendBodyChoice(this.label, this.value);

  final String label;
  final FoldableExtendBody value;
}

/// The page transitions of the router (`FoldableRouter.pageTransitions`).
enum TransitionChoice {
  /// The `pageTransitionsTheme` of the app's `Theme`: Cupertino slides on iOS
  /// and macOS, zoom elsewhere.
  platform('Platform'),
  fade('Fade up'),
  none('None');

  const TransitionChoice(this.label);

  final String label;
}

/// The settings of the showcase, read by the shell of the app and by the
/// router. A plain [ChangeNotifier] so the shell rebuilds when one changes.
class ShowcaseOptions extends ChangeNotifier {
  NavigationChoice _navigation = NavigationChoice.automatic;
  ExtendBodyChoice _extendBody = ExtendBodyChoice.none;
  bool _extendBodyBehindAppBar = false;
  bool _followFold = true;
  bool _avoidCutouts = true;
  bool _focusOnPrimaryBody = false;
  bool _snap = false;
  bool _platformBreakpoints = false;
  bool _customDivider = false;
  TransitionChoice _transitions = TransitionChoice.platform;

  NavigationChoice get navigation => _navigation;
  set navigation(NavigationChoice value) => _set(() => _navigation = value);

  ExtendBodyChoice get extendBody => _extendBody;
  set extendBody(ExtendBodyChoice value) => _set(() => _extendBody = value);

  /// `FoldableScaffold.extendBodyBehindAppBar`, with a translucent app bar.
  bool get extendBodyBehindAppBar => _extendBodyBehindAppBar;
  set extendBodyBehindAppBar(bool value) =>
      _set(() => _extendBodyBehindAppBar = value);

  /// `FoldableScaffold.followFold` of the Users tab.
  bool get followFold => _followFold;
  set followFold(bool value) => _set(() => _followFold = value);

  /// `FoldableScaffold.avoidCutouts`.
  bool get avoidCutouts => _avoidCutouts;
  set avoidCutouts(bool value) => _set(() => _avoidCutouts = value);

  /// `FoldableScaffold.focusOnPrimaryBody`: in one pane, the list stays on
  /// screen even when a user is open.
  bool get focusOnPrimaryBody => _focusOnPrimaryBody;
  set focusOnPrimaryBody(bool value) => _set(() => _focusOnPrimaryBody = value);

  /// `FoldableScaffold.snapWidths`: the divider snaps to [snapWidths].
  bool get snap => _snap;
  set snap(bool value) => _set(() => _snap = value);

  /// The breakpoints of the Users tab: `FoldableBreakpoints.forPlatform`
  /// (two panes from 840 wide and 600 on the short side on Android and iOS,
  /// from 1200 elsewhere) instead of two panes from 840 everywhere.
  bool get platformBreakpoints => _platformBreakpoints;
  set platformBreakpoints(bool value) =>
      _set(() => _platformBreakpoints = value);

  /// A `FoldableScaffoldThemeData` with a coloured, larger divider handle.
  bool get customDivider => _customDivider;
  set customDivider(bool value) => _set(() => _customDivider = value);

  TransitionChoice get transitions => _transitions;
  set transitions(TransitionChoice value) => _set(() => _transitions = value);

  /// Where the divider snaps when [snap] is on.
  static const snapWidths = <double>[360, 412];

  /// The page transitions the router uses, read each time a page animates.
  PageTransitionsBuilder transitionsFor(BuildContext context) {
    switch (_transitions) {
      case TransitionChoice.platform:
        final ThemeData theme = Theme.of(context);
        return theme.pageTransitionsTheme.builders[theme.platform] ??
            switch (theme.platform) {
              TargetPlatform.iOS ||
              TargetPlatform.macOS => const CupertinoPageTransitionsBuilder(),
              _ => const ZoomPageTransitionsBuilder(),
            };
      case TransitionChoice.fade:
        return const FadeUpwardsPageTransitionsBuilder();
      case TransitionChoice.none:
        return const _NoTransitionsBuilder();
    }
  }

  /// Back to the defaults.
  void reset() => _set(() {
    _navigation = NavigationChoice.automatic;
    _extendBody = ExtendBodyChoice.none;
    _extendBodyBehindAppBar = false;
    _followFold = true;
    _avoidCutouts = true;
    _focusOnPrimaryBody = false;
    _snap = false;
    _platformBreakpoints = false;
    _customDivider = false;
    _transitions = TransitionChoice.platform;
  });

  void _set(VoidCallback change) {
    change();
    notifyListeners();
  }
}

/// The options of the running app.
final showcase = ShowcaseOptions();

/// One controller per tab (`FoldableScaffold.controller`): the panel shows
/// what the scaffold of the current tab reports, and the app bar resets its
/// divider.
final tabControllers = List<FoldableScaffoldController>.generate(
  3,
  (_) => FoldableScaffoldController(),
);

class _NoTransitionsBuilder extends PageTransitionsBuilder {
  const _NoTransitionsBuilder();

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => Duration.zero;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}

/// Opens the Showcase panel on the right, above the whole app.
///
/// It is a dialog of the root navigator ([FoldableRouter.navigatorKey]), not
/// the end drawer of the scaffold: the router draws the pages of a tab above
/// the layout of `buildPanes`, so a drawer of the scaffold would sit under
/// them. The barrier is light, so the app shows each change behind it.
Future<void> showShowcasePanel(
  FoldableRouter router,
  FoldableScaffoldController controller,
) {
  return showGeneralDialog<void>(
    context: router.navigatorKey.currentContext!,
    barrierDismissible: true,
    barrierLabel: 'Close the showcase',
    barrierColor: Colors.black12,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (context, animation, secondaryAnimation) => Align(
      alignment: AlignmentDirectional.centerEnd,
      child: ShowcasePanel(controller: controller),
    ),
    transitionBuilder: (context, animation, secondaryAnimation, child) =>
        SlideTransition(
          position: Tween(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
          child: child,
        ),
  );
}

/// The Showcase panel: the options above, applied as they change, and what
/// the scaffold of the current tab reports through its controller.
class ShowcasePanel extends StatelessWidget {
  const ShowcasePanel({super.key, required this.controller});

  /// The controller of the scaffold of the current tab.
  final FoldableScaffoldController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Drawer(
      key: const Key('showcase-panel'),
      width: 340,
      child: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([showcase, controller]),
          builder: (context, _) => ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              ListTile(
                title: Text('Showcase', style: theme.textTheme.titleLarge),
                subtitle: const Text('Applied while the app runs'),
                trailing: TextButton(
                  onPressed: showcase.reset,
                  child: const Text('Reset'),
                ),
              ),
              const _Header('FoldableScaffold'),
              _Segments<NavigationChoice>(
                title: 'navigationPlacement',
                values: NavigationChoice.values,
                selected: showcase.navigation,
                label: (value) => value.label,
                onChanged: (value) => showcase.navigation = value,
              ),
              _Segments<ExtendBodyChoice>(
                title: 'extendBody',
                subtitle:
                    'The panes reach under the navigation, which turns '
                    'translucent to show it.',
                values: ExtendBodyChoice.values,
                selected: showcase.extendBody,
                label: (value) => value.label,
                onChanged: (value) => showcase.extendBody = value,
              ),
              _Switch(
                title: 'extendBodyBehindAppBar',
                subtitle: 'The panes go under a translucent app bar.',
                value: showcase.extendBodyBehindAppBar,
                onChanged: (value) => showcase.extendBodyBehindAppBar = value,
              ),
              _Switch(
                title: 'followFold (Users)',
                subtitle: 'Split at a hinge or a half-open fold.',
                value: showcase.followFold,
                onChanged: (value) => showcase.followFold = value,
              ),
              _Switch(
                title: 'Platform breakpoints (Users)',
                subtitle:
                    'FoldableBreakpoints.forPlatform instead of two panes from '
                    '840 everywhere.',
                value: showcase.platformBreakpoints,
                onChanged: (value) => showcase.platformBreakpoints = value,
              ),
              _Switch(
                title: 'focusOnPrimaryBody',
                subtitle: 'In one pane, keep the list on screen.',
                value: showcase.focusOnPrimaryBody,
                onChanged: (value) => showcase.focusOnPrimaryBody = value,
              ),
              _Switch(
                title: 'snapWidths: 360, 412',
                subtitle: 'The divider snaps when released nearby.',
                value: showcase.snap,
                onChanged: (value) => showcase.snap = value,
              ),
              _Switch(
                title: 'Custom divider theme',
                subtitle: 'FoldableScaffoldThemeData',
                value: showcase.customDivider,
                onChanged: (value) => showcase.customDivider = value,
              ),
              _Switch(
                title: 'avoidCutouts',
                subtitle: 'Keep the chrome away from cameras.',
                value: showcase.avoidCutouts,
                onChanged: (value) => showcase.avoidCutouts = value,
              ),
              const _Header('FoldableScaffoldController'),
              _ControllerReport(controller: controller),
              const _Header('FoldableRouter'),
              _Segments<TransitionChoice>(
                title: 'pageTransitions',
                values: TransitionChoice.values,
                selected: showcase.transitions,
                label: (value) => value.label,
                onChanged: (value) => showcase.transitions = value,
              ),
              const ListTile(
                dense: true,
                subtitle: Text(
                  'Open the dev tools (the bug button) to simulate a device '
                  'or a hinge and to see the navigation log.',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ControllerReport extends StatelessWidget {
  const _ControllerReport({required this.controller});

  final FoldableScaffoldController controller;

  @override
  Widget build(BuildContext context) {
    final width = controller.secondaryWidth;
    final String layout = !controller.isSplit
        ? 'one pane'
        : controller.isStacked
        ? 'two panes, stacked'
        : 'two panes, side by side';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Layout: $layout', key: const Key('controller-layout')),
          Text(
            'Secondary width: ${width == null ? '-' : width.round()}'
            '${controller.isDraggingDivider ? ' (dragging)' : ''}',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: controller.isSplit && !controller.isStacked
                    ? () => controller.setSecondaryWidth(360, snap: true)
                    : null,
                child: const Text('setSecondaryWidth(360)'),
              ),
              OutlinedButton(
                onPressed: controller.isSplit ? controller.resetDivider : null,
                child: const Text('resetDivider()'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      dense: true,
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      value: value,
      onChanged: onChanged,
    );
  }
}

class _Segments<T> extends StatelessWidget {
  const _Segments({
    required this.title,
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final List<T> values;
  final T selected;
  final String Function(T value) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.bodyMedium),
          if (subtitle != null)
            Text(subtitle!, style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final value in values)
                ChoiceChip(
                  label: Text(label(value)),
                  selected: value == selected,
                  onSelected: (_) => onChanged(value),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
