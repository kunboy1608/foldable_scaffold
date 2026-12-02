import 'package:flutter/widgets.dart';

import 'foldable_breakpoints.dart';

/// Provides the [FoldableBreakpoints] of the app to everything below it, so
/// that a `FoldableScaffold` and the code around it (to decide whether the
/// body extends under the rail, say) read the same widths from one place.
///
/// There is no default: a `FoldableScaffold` without a scope above it fails an
/// assertion. Put one near the root, usually with the defaults of the platform:
///
/// ```dart
/// FoldableBreakpointsScope(
///   breakpoints: FoldableBreakpoints.forPlatform(Theme.of(context).platform),
///   child: child,
/// )
/// ```
///
/// Read them with [FoldableBreakpointsScope.of] (or [maybeOf]).
class FoldableBreakpointsScope extends InheritedWidget {
  /// Provides [breakpoints] to [child] and everything below it.
  const FoldableBreakpointsScope({
    required this.breakpoints,
    required super.child,
    super.key,
  });

  /// The breakpoints below this scope.
  final FoldableBreakpoints breakpoints;

  /// The breakpoints of the closest scope, or null when there is none. Rebuilds
  /// the caller when they change.
  static FoldableBreakpoints? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<FoldableBreakpointsScope>()
        ?.breakpoints;
  }

  /// The breakpoints of the closest scope. Asserts when there is none.
  static FoldableBreakpoints of(BuildContext context) {
    final breakpoints = maybeOf(context);
    assert(() {
      if (breakpoints == null) {
        throw FlutterError.fromParts([
          ErrorSummary('No FoldableBreakpointsScope found in the context.'),
          ErrorDescription(
            'A FoldableScaffold reads its breakpoints from the closest '
            'FoldableBreakpointsScope, and there is none above '
            '${context.widget.runtimeType}.',
          ),
          ErrorHint(
            'Wrap the app (or the part of it that uses a FoldableScaffold) in '
            'a FoldableBreakpointsScope, for example with '
            'FoldableBreakpoints.forPlatform(Theme.of(context).platform).',
          ),
        ]);
      }
      return true;
    }());
    return breakpoints!;
  }

  @override
  bool updateShouldNotify(FoldableBreakpointsScope oldWidget) =>
      breakpoints != oldWidget.breakpoints;
}
