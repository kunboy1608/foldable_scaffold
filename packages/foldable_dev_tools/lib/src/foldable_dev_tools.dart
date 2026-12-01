import 'dart:math' as math;
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:foldable_router/foldable_router.dart';
import 'package:material_ui/material_ui.dart';

import 'foldable_dev_tools_controller.dart';

/// Exposes a [FoldableDevToolsController] to the widgets below, like
/// [FoldablePaneLayoutObserver].
class FoldableDevToolsScope
    extends InheritedNotifier<FoldableDevToolsController> {
  const FoldableDevToolsScope({
    required FoldableDevToolsController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  /// The controller of the closest [FoldableDevTools], if any.
  static FoldableDevToolsController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<FoldableDevToolsScope>()
        ?.notifier;
  }
}

/// An in-app overlay for developing foldable layouts.
///
/// Put it in `MaterialApp.builder`, so it can use the app's theme, and put
/// the `FoldableBreakpointsScope` of the app *below* it, so the breakpoints
/// follow the platform of the simulated device:
///
/// ```dart
/// MaterialApp.router(
///   routerConfig: router.routerConfig,
///   builder: (context, child) => FoldableDevTools(
///     router: router, // optional: logs the navigations
///     child: Builder(
///       builder: (context) => FoldableBreakpointsScope(
///         breakpoints: FoldableBreakpoints.forPlatform(
///           Theme.of(context).platform,
///         ),
///         child: child!,
///       ),
///     ),
///   ),
/// )
/// ```
///
/// The overlay adds a small button in the corner of the screen that opens a
/// panel where you can:
///
/// * pretend the window is a phone, a closed or open foldable, a tablet or a
///   desktop window (with the platform of that device), or drag a custom
///   width and height;
/// * simulate a hinge or a fold, vertical or horizontal, that the app sees in
///   `MediaQuery.displayFeatures`;
/// * slow every animation down;
/// * read the current pane layout (with [FoldablePaneLayoutObserver]) and the
///   navigation log of the [router].
///
/// It does nothing in release and profile builds: only the [child] is shown.
class FoldableDevTools extends StatefulWidget {
  const FoldableDevTools({
    required this.child,
    super.key,
    this.controller,
    this.router,
    this.enabled = true,
    this.showButton = true,
  });

  /// The app.
  final Widget child;

  /// State of the overlay. One is created (and disposed) when omitted.
  final FoldableDevToolsController? controller;

  /// The router whose navigations are logged. Optional.
  final FoldableRouter? router;

  /// Whether the overlay is available at all. Defaults to true; it is always
  /// off outside debug builds.
  final bool enabled;

  /// Whether the small button that opens the panel is shown.
  final bool showButton;

  @override
  State<FoldableDevTools> createState() => _FoldableDevToolsState();
}

class _FoldableDevToolsState extends State<FoldableDevTools> {
  FoldableDevToolsController? _ownController;

  FoldableDevToolsController get _controller =>
      widget.controller ?? (_ownController ??= FoldableDevToolsController());

  bool get _active => kDebugMode && widget.enabled;

  /// Whether this overlay changed [timeDilation], and so must put it back.
  bool _dilated = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncTimeDilation);
    _listenTo(widget.router);
  }

  @override
  void didUpdateWidget(FoldableDevTools oldWidget) {
    super.didUpdateWidget(oldWidget);
    final FoldableDevToolsController old =
        oldWidget.controller ?? _ownController!;
    if (old != _controller) {
      old.removeListener(_syncTimeDilation);
      _controller.addListener(_syncTimeDilation);
    }
    if (oldWidget.router != widget.router) {
      oldWidget.router?.removeListener(_onNavigation);
      _listenTo(widget.router);
    }
    _syncTimeDilation();
  }

  @override
  void dispose() {
    widget.router?.removeListener(_onNavigation);
    _controller.removeListener(_syncTimeDilation);
    _ownController?.dispose();
    if (_dilated) timeDilation = 1;
    super.dispose();
  }

  void _listenTo(FoldableRouter? router) {
    if (router == null) return;
    router.addListener(_onNavigation);
    // The router may already show a stack: log it as the starting point.
    if (router.stack.isNotEmpty || router.location != null) _onNavigation();
  }

  void _onNavigation() {
    final router = widget.router;
    if (router == null || !_active) return;
    _controller.recordNavigation(
      location: router.location,
      stack: router.stack,
    );
  }

  void _syncTimeDilation() {
    final bool slow = _active && _controller.slowMotion;
    if (slow) {
      final double factor = _controller.slowMotionFactor;
      if (timeDilation != factor) timeDilation = factor;
      _dilated = true;
    } else if (_dilated) {
      timeDilation = 1;
      _dilated = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Release safe: the overlay is a development tool.
    if (!_active) return widget.child;

    return FoldableDevToolsScope(
      controller: _controller,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return Stack(
            children: [
              Positioned.fill(
                child: _SimulatedViewport(
                  controller: _controller,
                  child: widget.child,
                ),
              ),
              Positioned.fill(
                child: _DevToolsChrome(
                  controller: _controller,
                  showButton: widget.showButton,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Reports the pane layout of the `FoldableScaffold` it is placed in to the
/// closest [FoldableDevTools].
///
/// Put it anywhere inside the scaffold, for example as the first child of the
/// body. It draws nothing. With `foldable_router`, every page already sits in
/// the environment of its pane, so the observer can also go in a page.
class FoldablePaneLayoutObserver extends StatelessWidget {
  const FoldablePaneLayoutObserver({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = FoldableDevToolsScope.maybeOf(context);
    final layout = FoldablePaneLayout.maybeOf(context);
    if (controller == null || layout == null) return const SizedBox.shrink();

    final size = MediaQuery.sizeOf(context);
    final info = FoldablePaneInfo(
      primaryVisible: layout.primaryVisible,
      secondaryVisible: layout.secondaryVisible,
      axis: layout.axis,
      canSplit: FoldableScaffoldScope.maybeOf(context)?.canSplit ?? false,
      breakpoints: FoldableBreakpointsScope.maybeOf(context),
      fold: FoldableFold.maybeOf(context),
      width: size.width,
      height: size.height,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) controller.reportPane(info);
    });
    return const SizedBox.shrink();
  }
}

/// The dev tools button and panel, in their own [Overlay].
///
/// `MaterialApp.builder` is outside the navigator's overlay, but Material
/// widgets like [Slider] and [Tooltip] need one. Keeping the overlay to the
/// chrome leaves the app's popups in the navigator's overlay, and inside the
/// simulated viewport.
class _DevToolsChrome extends StatefulWidget {
  const _DevToolsChrome({required this.controller, required this.showButton});

  final FoldableDevToolsController controller;
  final bool showButton;

  @override
  State<_DevToolsChrome> createState() => _DevToolsChromeState();
}

class _DevToolsChromeState extends State<_DevToolsChrome> {
  late final OverlayEntry _entry = OverlayEntry(builder: _buildChrome);

  @override
  void didUpdateWidget(_DevToolsChrome oldWidget) {
    super.didUpdateWidget(oldWidget);
    _entry.markNeedsBuild();
  }

  @override
  void dispose() {
    _entry
      ..remove()
      ..dispose();
    super.dispose();
  }

  Widget _buildChrome(BuildContext context) {
    final controller = widget.controller;
    return Stack(
      children: [
        if (widget.showButton)
          Positioned(
            right: 12,
            bottom: 12,
            child: _OpenButton(controller: controller),
          ),
        if (controller.isOpen)
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            child: _Panel(controller: controller),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Overlay(initialEntries: [_entry]);
  }
}

class _SimulatedViewport extends StatelessWidget {
  const _SimulatedViewport({required this.controller, required this.child});

  final FoldableDevToolsController controller;
  final Widget child;

  /// The hinge as the platform would report it, in the coordinates of [size].
  DisplayFeature _feature(Size size) {
    final mode = controller.hingeMode;
    final thickness = mode == FoldableHingeMode.hinge
        ? controller.hingeThickness
        : 0.0;
    final Rect bounds = controller.hingeAxis == Axis.vertical
        ? Rect.fromLTWH(
            size.width * controller.hingePosition - thickness / 2,
            0,
            thickness,
            size.height,
          )
        : Rect.fromLTWH(
            0,
            size.height * controller.hingePosition - thickness / 2,
            size.width,
            thickness,
          );
    return DisplayFeature(
      bounds: bounds,
      type: mode == FoldableHingeMode.hinge
          ? DisplayFeatureType.hinge
          : DisplayFeatureType.fold,
      state: mode == FoldableHingeMode.foldHalfOpen
          ? DisplayFeatureState.postureHalfOpened
          : DisplayFeatureState.postureFlat,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewport = controller.viewport;
    if (viewport == null && !controller.showHinge) return child;

    final TargetPlatform? platform = viewport?.platform;
    final ThemeData theme = Theme.of(context);
    // The app sees the platform of the simulated device: its breakpoints,
    // navigation placement and page transitions follow it.
    final Widget app = platform == null || platform == theme.platform
        ? child
        : Theme(
            data: theme.copyWith(platform: platform),
            child: child,
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = viewport == null
            ? constraints.biggest
            : Size(
                math.min(viewport.size.width, constraints.maxWidth),
                math.min(viewport.size.height, constraints.maxHeight),
              );
        final hinge = controller.showHinge ? _feature(size) : null;
        final bool vertical = controller.hingeAxis == Axis.vertical;
        final content = SizedBox(
          width: size.width,
          height: size.height,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: size,
              // The app sees the simulated hinge, as on a real device.
              displayFeatures: hinge == null ? null : [hinge],
            ),
            child: Stack(
              children: [
                Positioned.fill(child: app),
                if (hinge != null)
                  Positioned(
                    left: vertical ? hinge.bounds.left : 0,
                    top: vertical ? 0 : hinge.bounds.top,
                    // A fold has no thickness: draw a crease.
                    width: vertical ? math.max(hinge.bounds.width, 2) : null,
                    height: vertical ? null : math.max(hinge.bounds.height, 2),
                    right: vertical ? null : 0,
                    bottom: vertical ? 0 : null,
                    child: IgnorePointer(
                      child: ColoredBox(
                        color: Colors.black.withValues(
                          alpha: hinge.type == DisplayFeatureType.hinge
                              ? 0.35
                              : 0.2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
        if (viewport == null) return content;
        // Top left, not centered: on a device the window starts at the origin,
        // and a scaffold measures where its panes are on the screen to place
        // them around a horizontal hinge, whose bounds are in window
        // coordinates. An offset window would put the panes beside the hinge.
        return Align(
          alignment: Alignment.topLeft,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.outline),
            ),
            child: ClipRect(child: content),
          ),
        );
      },
    );
  }
}

class _OpenButton extends StatelessWidget {
  const _OpenButton({required this.controller});

  final FoldableDevToolsController controller;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.small(
      heroTag: null,
      tooltip: 'Foldable dev tools',
      onPressed: () => controller.isOpen = !controller.isOpen,
      child: const Icon(Icons.bug_report),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.controller});

  final FoldableDevToolsController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      elevation: 8,
      color: theme.colorScheme.surfaceContainerLowest,
      child: SafeArea(
        left: false,
        child: SizedBox(
          width: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Foldable dev tools',
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close),
                      onPressed: () => controller.isOpen = false,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _Section(
                      title: 'Viewport',
                      child: _ViewportControls(controller: controller),
                    ),
                    _Section(
                      title: 'Hinge',
                      child: _HingeControls(controller: controller),
                    ),
                    _Section(
                      title: 'Motion',
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Slow motion'),
                        subtitle: Text(
                          '${controller.slowMotionFactor.round()}× slower',
                        ),
                        value: controller.slowMotion,
                        onChanged: (value) => controller.slowMotion = value,
                      ),
                    ),
                    _Section(
                      title: 'Panes',
                      child: _PaneReport(controller: controller),
                    ),
                    _Section(
                      title: 'Navigation',
                      trailing: TextButton(
                        onPressed: controller.clearNavigations,
                        child: const Text('Clear'),
                      ),
                      child: _NavigationLog(controller: controller),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 4),
          child,
        ],
      ),
    );
  }
}

class _ViewportControls extends StatelessWidget {
  const _ViewportControls({required this.controller});

  final FoldableDevToolsController controller;

  @override
  Widget build(BuildContext context) {
    final viewport = controller.viewport;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final preset in FoldableViewport.presets)
              ChoiceChip(
                label: Text(preset.name),
                selected: viewport?.name == preset.name,
                onSelected: (_) => controller.viewport =
                    viewport?.name == preset.name ? null : preset,
              ),
            ChoiceChip(
              label: const Text('Fit window'),
              selected: viewport == null,
              onSelected: (_) => controller.viewport = null,
            ),
          ],
        ),
        if (viewport != null) ...[
          const SizedBox(height: 12),
          Text(
            '${viewport.size.width.round()} × '
            '${viewport.size.height.round()}'
            '${viewport.platform == null ? '' : ', ${viewport.platform!.name}'}',
          ),
          _NumberSlider(
            label: 'Width',
            value: viewport.size.width,
            min: 280,
            max: 1600,
            onChanged: (value) =>
                controller.setViewportSize(Size(value, viewport.size.height)),
          ),
          _NumberSlider(
            label: 'Height',
            value: viewport.size.height,
            min: 280,
            max: 1400,
            onChanged: (value) =>
                controller.setViewportSize(Size(viewport.size.width, value)),
          ),
        ],
      ],
    );
  }
}

class _HingeControls extends StatelessWidget {
  const _HingeControls({required this.controller});

  final FoldableDevToolsController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show hinge'),
          subtitle: const Text(
            'The app sees it in MediaQuery.displayFeatures.',
          ),
          value: controller.showHinge,
          onChanged: (value) => controller.showHinge = value,
        ),
        if (controller.showHinge) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final mode in FoldableHingeMode.values)
                ChoiceChip(
                  label: Text(mode.label),
                  selected: controller.hingeMode == mode,
                  onSelected: (_) => controller.hingeMode = mode,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Vertical'),
                selected: controller.hingeAxis == Axis.vertical,
                onSelected: (_) => controller.hingeAxis = Axis.vertical,
              ),
              ChoiceChip(
                label: const Text('Horizontal'),
                selected: controller.hingeAxis == Axis.horizontal,
                onSelected: (_) => controller.hingeAxis = Axis.horizontal,
              ),
            ],
          ),
          _NumberSlider(
            label: 'Position',
            value: controller.hingePosition * 100,
            min: 0,
            max: 100,
            suffix: '%',
            onChanged: (value) => controller.hingePosition = value / 100,
          ),
          if (controller.hingeMode == FoldableHingeMode.hinge)
            _NumberSlider(
              label: 'Size',
              value: controller.hingeThickness,
              min: 8,
              max: 80,
              suffix: ' px',
              onChanged: (value) => controller.hingeThickness = value,
            ),
        ],
      ],
    );
  }
}

class _PaneReport extends StatelessWidget {
  const _PaneReport({required this.controller});

  final FoldableDevToolsController controller;

  @override
  Widget build(BuildContext context) {
    final pane = controller.pane;
    if (pane == null) {
      return const Text(
        'Add a FoldablePaneLayoutObserver inside a FoldableScaffold to see '
        'its panes.',
      );
    }
    final mode = switch ((pane.primaryVisible, pane.secondaryVisible)) {
      (true, true) =>
        pane.axis == Axis.horizontal ? 'Split, side by side' : 'Split, stacked',
      (true, false) => 'Single, body',
      (false, true) => 'Single, secondary',
      (false, false) => 'None',
    };
    final breakpoints = pane.breakpoints;
    final fold = pane.fold;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Mode: $mode'),
        Text('Can split: ${pane.canSplit ? 'yes' : 'no'}'),
        Text('Window: ${pane.width.round()} × ${pane.height.round()}'),
        if (breakpoints != null)
          Text(
            'Split from: ${_number(breakpoints.split)} wide'
            '${breakpoints.splitMinShortestSide > 0 ? ', ${_number(breakpoints.splitMinShortestSide)} short side' : ''}',
          ),
        Text(
          fold == null
              ? 'Fold: none'
              : 'Fold: ${fold.isVertical ? 'vertical' : 'horizontal'} at '
                    '${fold.center.round()}, '
                    '${fold.isSeparating ? 'separating' : 'flat'}',
        ),
      ],
    );
  }

  static String _number(double value) =>
      value.isFinite ? value.round().toString() : 'never';
}

class _NavigationLog extends StatelessWidget {
  const _NavigationLog({required this.controller});

  final FoldableDevToolsController controller;

  @override
  Widget build(BuildContext context) {
    final navigations = controller.navigations.reversed.take(8).toList();
    if (navigations.isEmpty) {
      return const Text(
        'No navigation yet. Give FoldableDevTools the router to log them.',
      );
    }
    final style = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final record in navigations)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '${record.kind.name} ${record.location ?? '(none)'} '
              '(${record.stack.length} '
              '${record.stack.length == 1 ? 'route' : 'routes'})',
              style: style,
            ),
          ),
      ],
    );
  }
}

class _NumberSlider extends StatelessWidget {
  const _NumberSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.suffix = '',
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final String suffix;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 64, child: Text(label)),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 48,
          child: Text('${value.round()}$suffix', textAlign: TextAlign.end),
        ),
      ],
    );
  }
}
