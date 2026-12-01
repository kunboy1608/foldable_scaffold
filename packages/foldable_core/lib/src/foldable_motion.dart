import 'package:flutter/widgets.dart';

/// Scales the duration of the animations of the widgets below it.
///
/// `FoldableScaffold` reads it with [FoldableMotion.of] for its pane
/// animations, so a test can make them instant or an app slow them down:
///
/// ```dart
/// FoldableMotion(
///   scale: (duration) => duration * 5,
///   child: MyApp(),
/// )
/// ```
///
/// It does not reach the page transitions of `foldable_router`; to slow every
/// animation down, use `timeDilation` (the slow motion of
/// `foldable_dev_tools` does).
class FoldableMotion extends InheritedWidget {
  const FoldableMotion({required this.scale, required super.child, super.key});

  /// Turns a configured duration into the one to run.
  final Duration Function(Duration duration) scale;

  /// [duration] scaled by the closest [FoldableMotion], or unchanged.
  static Duration of(BuildContext context, Duration duration) {
    final motion = context.dependOnInheritedWidgetOfExactType<FoldableMotion>();
    return motion == null ? duration : motion.scale(duration);
  }

  /// [duration] scaled by the closest [FoldableMotion], or unchanged, without
  /// subscribing [context] to it.
  ///
  /// For widgets that resolve the duration outside `build`.
  static Duration readOf(BuildContext context, Duration duration) {
    final motion = context.getInheritedWidgetOfExactType<FoldableMotion>();
    return motion == null ? duration : motion.scale(duration);
  }

  @override
  bool updateShouldNotify(FoldableMotion oldWidget) => scale != oldWidget.scale;
}
