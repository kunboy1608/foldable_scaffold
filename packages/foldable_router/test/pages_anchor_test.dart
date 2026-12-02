// A layout returned by buildPanes can place a FoldablePagesAnchor: the pages
// of the tab are then painted and hit tested there, so what the layout paints
// after the anchor is above them.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_router/foldable_router.dart';

import 'pixel_utils.dart';

enum AnchorMode { none, plain, scaled, inBoundary }

AnchorMode anchorMode = AnchorMode.none;

/// How far the layout moves the anchor of [AnchorMode.inBoundary].
double anchorShift = 0;
int chromeTaps = 0;
int pageTaps = 0;

const Color chromeColor = Color(0xFFFF0000);
const Color pageColor = Color(0xFF0000FF);

class _Shell extends FoldableShellRoute {
  const _Shell();

  @override
  List<FoldableShellChildRoute> get branches => const [_PageRoute()];

  @override
  Widget buildShell(BuildContext context, FoldableShellState shell) =>
      shell.child;

  @override
  Widget? buildPanes(BuildContext context, FoldablePanes panes) {
    return Stack(
      children: [
        Positioned.fill(child: panes.primary),
        switch (anchorMode) {
          AnchorMode.none => const SizedBox.shrink(),
          AnchorMode.plain => const Positioned.fill(
            child: FoldablePagesAnchor(),
          ),
          // Under a transform that is not a translation: the pages must still
          // be drawn and hit where their frame is.
          // In a repaint boundary that the layout moves: the boundary is only
          // moved, not repainted, and the pages must not move with it.
          AnchorMode.inBoundary => Positioned(
            left: anchorShift,
            top: 0,
            right: 0,
            bottom: 0,
            child: const RepaintBoundary(child: FoldablePagesAnchor()),
          ),
          AnchorMode.scaled => Positioned.fill(
            child: Transform.scale(
              scale: 0.5,
              child: const FoldablePagesAnchor(),
            ),
          ),
        },
        // Chrome of the layout: above the pages only with an anchor.
        Positioned(
          left: 0,
          top: 0,
          width: 100,
          height: 100,
          child: GestureDetector(
            key: const Key('chrome'),
            onTap: () => chromeTaps++,
            child: const ColoredBox(color: chromeColor),
          ),
        ),
      ],
    );
  }
}

class _PageRoute extends FoldableShellChildRoute {
  const _PageRoute();

  @override
  String get segment => '';

  @override
  FoldableShellParent get parent => const _Shell();

  @override
  Widget build(BuildContext context) => GestureDetector(
    key: const Key('page'),
    behavior: HitTestBehavior.opaque,
    onTap: () => pageTaps++,
    child: const ColoredBox(color: pageColor),
  );
}

late FoldableRouter router;

Future<void> pumpApp(WidgetTester tester, AnchorMode mode) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  anchorMode = mode;
  chromeTaps = 0;
  pageTaps = 0;
  router = FoldableRouter(
    initial: const _Shell(),
    routes: const {},
    notFoundBuilder: (context, uri) => const SizedBox(),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(routerConfig: router.routerConfig),
  );
  await tester.pumpAndSettle();
}

Future<void> rebuild(WidgetTester tester, AnchorMode mode) async {
  anchorMode = mode;
  // A size change makes the tab area ask buildPanes again.
  tester.view.physicalSize = const Size(801, 600);
  await tester.pump();
  tester.view.physicalSize = const Size(800, 600);
  await tester.pumpAndSettle();
}

Color colorAt(Screenshot shot, Offset point) {
  final int i = (point.dy.round() * shot.width + point.dx.round()) * 4;
  return Color.fromARGB(
    shot.bytes[i + 3],
    shot.bytes[i],
    shot.bytes[i + 1],
    shot.bytes[i + 2],
  );
}

void main() {
  testWidgets('without an anchor the pages are above the whole layout', (
    tester,
  ) async {
    await pumpApp(tester, AnchorMode.none);

    final Screenshot shot = await capture(tester);
    expect(colorAt(shot, const Offset(50, 50)), pageColor);
    await tester.tapAt(const Offset(50, 50));
    expect(chromeTaps, 0);
    expect(pageTaps, 1);
  });

  for (final mode in [AnchorMode.plain, AnchorMode.scaled]) {
    testWidgets('${mode.name} anchor: the chrome after it is above the pages', (
      tester,
    ) async {
      await pumpApp(tester, mode);

      final Screenshot shot = await capture(tester);
      expect(colorAt(shot, const Offset(50, 50)), chromeColor);
      // The page is drawn where its frame is, the whole area, not where the
      // anchor is.
      expect(colorAt(shot, const Offset(400, 300)), pageColor);
      expect(colorAt(shot, const Offset(790, 590)), pageColor);
      expect(
        tester.getRect(find.byKey(const Key('page'))),
        const Rect.fromLTWH(0, 0, 800, 600),
      );

      await tester.tapAt(const Offset(50, 50));
      expect(chromeTaps, 1);
      expect(pageTaps, 0);
      await tester.tapAt(const Offset(790, 590));
      expect(pageTaps, 1);
    });
  }

  testWidgets('removing the anchor puts the pages back above the layout', (
    tester,
  ) async {
    await pumpApp(tester, AnchorMode.plain);
    expect(colorAt(await capture(tester), const Offset(50, 50)), chromeColor);

    await rebuild(tester, AnchorMode.none);
    expect(colorAt(await capture(tester), const Offset(50, 50)), pageColor);
    await tester.tapAt(const Offset(50, 50));
    expect(pageTaps, 1);
    expect(chromeTaps, 0);

    await rebuild(tester, AnchorMode.plain);
    expect(colorAt(await capture(tester), const Offset(50, 50)), chromeColor);
    await tester.tapAt(const Offset(50, 50));
    expect(chromeTaps, 1);
  });

  testWidgets('an anchor moved inside a repaint boundary keeps the pages', (
    tester,
  ) async {
    anchorShift = 0;
    addTearDown(() => anchorShift = 0);
    await pumpApp(tester, AnchorMode.inBoundary);

    anchorShift = 200;
    await rebuild(tester, AnchorMode.inBoundary);

    final Screenshot shot = await capture(tester);
    // Still the whole area: not shifted 200 to the right with the anchor.
    expect(colorAt(shot, const Offset(150, 300)), pageColor);
    expect(colorAt(shot, const Offset(790, 590)), pageColor);
    // Hit testing reaches the anchor only inside its ancestors.
    await tester.tapAt(const Offset(400, 300));
    expect(pageTaps, 1);
  });

  testWidgets('a page that repaints is still drawn at the anchor', (
    tester,
  ) async {
    await pumpApp(tester, AnchorMode.plain);
    // Repaint only the pages (a new page pushed in the root navigator would
    // cover everything, so repaint the navigator's subtree instead).
    tester
        .renderObject<RenderBox>(find.byKey(const Key('page')))
        .markNeedsPaint();
    await tester.pump();

    final Screenshot shot = await capture(tester);
    expect(colorAt(shot, const Offset(50, 50)), chromeColor);
    expect(colorAt(shot, const Offset(400, 300)), pageColor);
  });
}
