import 'dart:collection';

import 'package:flutter/widgets.dart';
import 'package:foldable_router/foldable_router.dart';

/// A screen [FoldableDevTools] can pretend the app runs on.
///
/// Besides its size, a viewport can stand for a [platform]: the overlay then
/// gives the app a `Theme` with that platform, so the breakpoints of the app
/// (`FoldableBreakpoints.forPlatform(Theme.of(context).platform)`), the
/// placement of the navigation and the page transitions are those of the
/// device and not of the computer the app runs on.
@immutable
class FoldableViewport {
  const FoldableViewport({
    required this.name,
    required this.size,
    this.platform,
  });

  /// Label shown in the dev tools panel.
  final String name;

  /// The simulated logical size.
  final Size size;

  /// The platform of the simulated device, or null to keep the platform of
  /// the app.
  final TargetPlatform? platform;

  /// A copy with the given values replaced.
  FoldableViewport copyWith({String? name, Size? size}) => FoldableViewport(
    name: name ?? this.name,
    size: size ?? this.size,
    platform: platform,
  );

  /// A phone, 412×915 (Android).
  static const phone = FoldableViewport(
    name: 'Phone',
    size: Size(412, 915),
    platform: TargetPlatform.android,
  );

  /// A phone held sideways, 915×412 (Android): wide, but never two panes with
  /// the handheld breakpoints.
  static const phoneLandscape = FoldableViewport(
    name: 'Phone, landscape',
    size: Size(915, 412),
    platform: TargetPlatform.android,
  );

  /// The outer screen of a book-style foldable, 360×800 (Android).
  static const foldableClosed = FoldableViewport(
    name: 'Foldable closed',
    size: Size(360, 800),
    platform: TargetPlatform.android,
  );

  /// The inner screen of a book-style foldable, open in portrait, 690×840
  /// (Android): one pane with the handheld breakpoints unless a separating
  /// fold splits it.
  static const foldableOpen = FoldableViewport(
    name: 'Foldable open',
    size: Size(690, 840),
    platform: TargetPlatform.android,
  );

  /// The inner screen of a book-style foldable held sideways, 884×690
  /// (Android): two panes.
  static const foldableOpenLandscape = FoldableViewport(
    name: 'Foldable open, landscape',
    size: Size(884, 690),
    platform: TargetPlatform.android,
  );

  /// A tablet in landscape, 1194×834 (iOS).
  static const tablet = FoldableViewport(
    name: 'Tablet',
    size: Size(1194, 834),
    platform: TargetPlatform.iOS,
  );

  /// A laptop window, 1000×700, with the platform of the app.
  static const laptop = FoldableViewport(name: 'Laptop', size: Size(1000, 700));

  /// A desktop window, 1280×800, with the platform of the app.
  static const desktop = FoldableViewport(
    name: 'Desktop',
    size: Size(1280, 800),
  );

  /// Every preset, smallest first.
  static const presets = <FoldableViewport>[
    phone,
    phoneLandscape,
    foldableClosed,
    foldableOpen,
    foldableOpenLandscape,
    tablet,
    laptop,
    desktop,
  ];

  @override
  bool operator ==(Object other) =>
      other is FoldableViewport &&
      other.name == name &&
      other.size == size &&
      other.platform == platform;

  @override
  int get hashCode => Object.hash(name, size, platform);
}

/// What the simulated hinge of [FoldableDevToolsController] is.
///
/// The app sees it in `MediaQuery.displayFeatures`, as Android reports it.
enum FoldableHingeMode {
  /// A hinge between two screens, like a dual-screen device. It hides the area
  /// under it, so a `FoldableScaffold` puts one pane on each screen.
  hinge('Hinge'),

  /// The crease of a foldable that is fully open. The content crosses it; a
  /// `FoldableScaffold` lines its divider up with a vertical one, and ignores
  /// a horizontal one.
  foldFlat('Fold, flat'),

  /// The crease of a foldable that is half open: the book posture for a
  /// vertical fold, the tabletop posture for a horizontal one. A
  /// `FoldableScaffold` puts one pane on each side.
  foldHalfOpen('Fold, half open');

  const FoldableHingeMode(this.label);

  /// Label shown in the dev tools panel.
  final String label;
}

/// The pane layout of a `FoldableScaffold`, as reported by
/// `FoldablePaneLayoutObserver`.
@immutable
class FoldablePaneInfo {
  const FoldablePaneInfo({
    required this.primaryVisible,
    required this.secondaryVisible,
    required this.canSplit,
    required this.width,
    required this.height,
    this.axis = Axis.horizontal,
    this.breakpoints,
    this.fold,
  });

  /// Whether the body pane is visible.
  final bool primaryVisible;

  /// Whether the secondary body pane is visible.
  final bool secondaryVisible;

  /// Whether the scaffold has room for two panes.
  final bool canSplit;

  /// The axis the two panes are laid out along (see
  /// `FoldablePaneLayout.axis`).
  final Axis axis;

  /// The breakpoints the scaffold uses, if a `FoldableBreakpointsScope` is
  /// above it.
  final FoldableBreakpoints? breakpoints;

  /// The fold the scaffold can follow, if the window has one.
  final FoldableFold? fold;

  /// Width of the window when the report was made.
  final double width;

  /// Height of the window when the report was made.
  final double height;

  @override
  bool operator ==(Object other) =>
      other is FoldablePaneInfo &&
      other.primaryVisible == primaryVisible &&
      other.secondaryVisible == secondaryVisible &&
      other.canSplit == canSplit &&
      other.axis == axis &&
      other.breakpoints == breakpoints &&
      other.fold == fold &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(
    primaryVisible,
    secondaryVisible,
    canSplit,
    axis,
    breakpoints,
    fold,
    width,
    height,
  );
}

/// How the stack changed in a [FoldableNavigationRecord], worked out by
/// comparing it with the stack before.
enum FoldableNavigationKind {
  /// The first stack the router showed.
  initial,

  /// Pages were added on top of the previous stack.
  push,

  /// Pages were removed from the top of the previous stack.
  pop,

  /// Anything else: an `open`, a tab switch, a redirect, a URL from the
  /// platform.
  replace,
}

/// One change of the stack of a `FoldableRouter`, as logged by
/// [FoldableDevToolsController].
@immutable
class FoldableNavigationRecord {
  const FoldableNavigationRecord({
    required this.kind,
    required this.location,
    required this.stack,
    required this.time,
  });

  /// How the stack changed.
  final FoldableNavigationKind kind;

  /// `FoldableRouter.location` after the change: the URI of the top page,
  /// the unknown URI on the not-found page.
  final Uri? location;

  /// `FoldableRouter.stack` after the change.
  final List<FoldableRoute> stack;

  /// When the change was seen.
  final DateTime time;
}

/// State of a [FoldableDevTools] overlay, and the navigation log it collects.
///
/// Create one to change the simulated screen from code or a test:
///
/// ```dart
/// final controller = FoldableDevToolsController()
///   ..viewport = FoldableViewport.foldableOpen
///   ..slowMotion = true;
/// FoldableDevTools(controller: controller, router: router, child: app);
/// ```
class FoldableDevToolsController extends ChangeNotifier {
  /// How many navigations [navigations] keeps.
  static const int maxNavigations = 100;

  bool _open = false;
  FoldableViewport? _viewport;
  bool _slowMotion = false;
  bool _showHinge = false;
  FoldableHingeMode _hingeMode = FoldableHingeMode.hinge;
  Axis _hingeAxis = Axis.vertical;
  double _hingePosition = 0.5;
  double _hingeThickness = 24;
  FoldablePaneInfo? _pane;
  final List<FoldableNavigationRecord> _navigations = [];

  /// Whether the panel is open.
  bool get isOpen => _open;
  set isOpen(bool value) {
    if (_open == value) return;
    _open = value;
    notifyListeners();
  }

  /// The simulated screen, or null to use the real window.
  FoldableViewport? get viewport => _viewport;
  set viewport(FoldableViewport? value) {
    if (_viewport == value) return;
    _viewport = value;
    notifyListeners();
  }

  /// Changes the simulated size, keeping the label and the platform of the
  /// current viewport (a custom one when there is none).
  void setViewportSize(Size size) {
    viewport = (_viewport ?? FoldableViewport(name: 'Custom', size: size))
        .copyWith(size: size);
  }

  /// Whether animations run [slowMotionFactor] times slower.
  ///
  /// Every animation slows down, those of the overlay too, as with the
  /// "Slow animations" switch of Flutter DevTools.
  bool get slowMotion => _slowMotion;
  set slowMotion(bool value) {
    if (_slowMotion == value) return;
    _slowMotion = value;
    notifyListeners();
  }

  /// How much [slowMotion] slows animations down.
  double get slowMotionFactor => 5;

  /// Whether a hinge is simulated: drawn over the screen and reported to the
  /// app in `MediaQuery.displayFeatures`.
  bool get showHinge => _showHinge;
  set showHinge(bool value) {
    if (_showHinge == value) return;
    _showHinge = value;
    notifyListeners();
  }

  /// What the hinge is: a hinge between two screens, or a flat or half-open
  /// fold. See [FoldableHingeMode].
  FoldableHingeMode get hingeMode => _hingeMode;
  set hingeMode(FoldableHingeMode value) {
    if (_hingeMode == value) return;
    _hingeMode = value;
    notifyListeners();
  }

  /// The direction the hinge runs in, as `FoldableFold.axis`:
  /// [Axis.vertical] from the top to the bottom of the screen (the default),
  /// [Axis.horizontal] across it.
  Axis get hingeAxis => _hingeAxis;
  set hingeAxis(Axis value) {
    if (_hingeAxis == value) return;
    _hingeAxis = value;
    notifyListeners();
  }

  /// Where the hinge sits across its direction, from 0 (left, or top) to 1
  /// (right, or bottom).
  double get hingePosition => _hingePosition;
  set hingePosition(double value) {
    if (_hingePosition == value) return;
    _hingePosition = value;
    notifyListeners();
  }

  /// How thick the hinge is, for [FoldableHingeMode.hinge]. A fold has no
  /// thickness.
  double get hingeThickness => _hingeThickness;
  set hingeThickness(double value) {
    if (_hingeThickness == value) return;
    _hingeThickness = value;
    notifyListeners();
  }

  /// The last pane layout reported by `FoldablePaneLayoutObserver`, if one is
  /// in the tree.
  FoldablePaneInfo? get pane => _pane;

  /// Records [pane] as the current layout.
  void reportPane(FoldablePaneInfo pane) {
    if (_pane == pane) return;
    _pane = pane;
    notifyListeners();
  }

  /// The navigations seen so far, oldest first, at most [maxNavigations].
  List<FoldableNavigationRecord> get navigations =>
      UnmodifiableListView(_navigations);

  /// Records a new state of a router: its [location] and [stack].
  ///
  /// `FoldableDevTools` calls it each time the router it was given notifies.
  /// The kind of the change is worked out from the stack recorded last.
  void recordNavigation({
    required Uri? location,
    required List<FoldableRoute> stack,
  }) {
    final List<FoldableRoute>? before = _navigations.isEmpty
        ? null
        : _navigations.last.stack;
    _navigations.add(
      FoldableNavigationRecord(
        kind: _kindOf(before, stack),
        location: location,
        stack: List.unmodifiable(stack),
        time: DateTime.now(),
      ),
    );
    if (_navigations.length > maxNavigations) _navigations.removeAt(0);
    notifyListeners();
  }

  /// Empties the navigation log.
  void clearNavigations() {
    if (_navigations.isEmpty) return;
    _navigations.clear();
    notifyListeners();
  }

  static FoldableNavigationKind _kindOf(
    List<FoldableRoute>? before,
    List<FoldableRoute> after,
  ) {
    if (before == null) return FoldableNavigationKind.initial;
    bool startsWith(List<FoldableRoute> list, List<FoldableRoute> prefix) {
      for (var i = 0; i < prefix.length; i++) {
        if (list[i] != prefix[i]) return false;
      }
      return true;
    }

    if (after.length > before.length && startsWith(after, before)) {
      return FoldableNavigationKind.push;
    }
    if (after.length < before.length && startsWith(before, after)) {
      return FoldableNavigationKind.pop;
    }
    return FoldableNavigationKind.replace;
  }
}
