import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_core/foldable_core.dart';

void main() {
  group('FoldableBreakpointsScope', () {
    testWidgets('of reads the closest scope', (tester) async {
      FoldableBreakpoints? seen;
      await tester.pumpWidget(
        FoldableBreakpointsScope(
          breakpoints: const FoldableBreakpoints(split: 900),
          child: FoldableBreakpointsScope(
            breakpoints: const FoldableBreakpoints(split: 700),
            child: Builder(
              builder: (context) {
                seen = FoldableBreakpointsScope.of(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      expect(seen, const FoldableBreakpoints(split: 700));
    });

    testWidgets('maybeOf is null without a scope', (tester) async {
      FoldableBreakpoints? seen = const FoldableBreakpoints();
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            seen = FoldableBreakpointsScope.maybeOf(context);
            return const SizedBox();
          },
        ),
      );
      expect(seen, isNull);
    });

    testWidgets('of asserts without a scope', (tester) async {
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            FoldableBreakpointsScope.of(context);
            return const SizedBox();
          },
        ),
      );
      final error = tester.takeException();
      expect(error, isA<FlutterError>());
      expect(error.toString(), contains('FoldableBreakpointsScope'));
    });

    testWidgets('rebuilds the readers when the breakpoints change', (
      tester,
    ) async {
      var builds = 0;
      FoldableBreakpoints? seen;
      // A const child, so only the scope can make it rebuild.
      final reader = Builder(
        builder: (context) {
          builds++;
          seen = FoldableBreakpointsScope.of(context);
          return const SizedBox();
        },
      );
      Widget app(FoldableBreakpoints breakpoints) =>
          FoldableBreakpointsScope(breakpoints: breakpoints, child: reader);

      await tester.pumpWidget(app(const FoldableBreakpoints(split: 900)));
      await tester.pumpWidget(app(const FoldableBreakpoints(split: 900)));
      expect(builds, 1, reason: 'equal breakpoints do not notify');

      await tester.pumpWidget(app(const FoldableBreakpoints(split: 700)));
      expect(builds, 2);
      expect(seen, const FoldableBreakpoints(split: 700));
    });
  });
}
