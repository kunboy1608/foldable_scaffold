import 'package:foldable_scaffold/foldable_scaffold.dart';
import 'package:material_ui/material_ui.dart';

/// Provides the breakpoints a `FoldableScaffold` needs: [breakpoints], or the
/// defaults of the platform of the closest [Theme] when null.
class TestBreakpoints extends StatelessWidget {
  const TestBreakpoints({this.breakpoints, required this.child, super.key});

  final FoldableBreakpoints? breakpoints;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FoldableBreakpointsScope(
      breakpoints:
          breakpoints ??
          FoldableBreakpoints.forPlatform(Theme.of(context).platform),
      child: child,
    );
  }
}
