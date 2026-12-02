import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Pages drawn above a layout by someone else, that the layout can paint at a
/// point of its own paint order instead.
///
/// `foldable_router` lays the pages of a tab out on the frames of the layout
/// that `FoldableShellRoute.buildPanes` returns, in a layer above that
/// layout. Everything the layout paints would then be under the pages,
/// including what must be above them: the floating action button of a
/// `Scaffold`, its drawers and their scrim, its snack bars. A layout that
/// places a [FoldablePagesAnchor] gets the pages painted (and hit tested)
/// where the anchor is instead: a `FoldableScaffold` puts it in its body,
/// above the panes and below everything the `Scaffold` draws over its body.
///
/// The router provides it with a [FoldablePagesLayerScope] around the layout.
/// Only the painting and the hit testing of the pages move: they keep their
/// place in the render tree, their layout, their semantics and their
/// coordinates.
abstract interface class FoldablePagesLayer {
  /// Called when [anchor] is attached: from now on, the pages are painted and
  /// hit tested by [anchor] through [paintPages] and [hitTestPages].
  ///
  /// Only one anchor is used at a time; a second one is ignored while the
  /// first is attached.
  void attachAnchor(RenderBox anchor);

  /// Called when [anchor] is detached: the pages are painted where they were
  /// before.
  void detachAnchor(RenderBox anchor);

  /// Paints the pages for [anchor], whose paint origin is [offset] in
  /// [context].
  void paintPages(PaintingContext context, RenderBox anchor, Offset offset);

  /// Hit tests the pages at [position], in the coordinates of [anchor].
  bool hitTestPages(BoxHitTestResult result, RenderBox anchor, Offset position);
}

/// Provides a [FoldablePagesLayer] to the layout below it.
///
/// `foldable_router` puts one around the layout of each tab.
class FoldablePagesLayerScope extends InheritedWidget {
  const FoldablePagesLayerScope({
    required this.layer,
    required super.child,
    super.key,
  });

  /// The pages to paint.
  final FoldablePagesLayer layer;

  /// The layer of the closest scope, or null when nothing draws pages above
  /// [context].
  static FoldablePagesLayer? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<FoldablePagesLayerScope>()
      ?.layer;

  @override
  bool updateShouldNotify(FoldablePagesLayerScope oldWidget) =>
      !identical(layer, oldWidget.layer);
}

/// Where the pages of the closest [FoldablePagesLayerScope] are painted and
/// hit tested, in the paint order of the layout around it.
///
/// It fills the space its parent gives it and paints nothing of its own;
/// widgets painted after it are above the pages, widgets painted before it
/// are below them. Without a [FoldablePagesLayerScope] above it, it does
/// nothing.
///
/// The pages are painted where their frames are, wherever the anchor is. They
/// are hit tested through it, though, and a hit test only reaches the anchor
/// inside the bounds of its ancestors: place it where it covers the frames,
/// for example filling the [Stack] that holds them.
class FoldablePagesAnchor extends LeafRenderObjectWidget {
  const FoldablePagesAnchor({super.key});

  @override
  RenderFoldablePagesAnchor createRenderObject(BuildContext context) =>
      RenderFoldablePagesAnchor(FoldablePagesLayerScope.maybeOf(context));

  @override
  void updateRenderObject(
    BuildContext context,
    RenderFoldablePagesAnchor renderObject,
  ) {
    renderObject.pagesLayer = FoldablePagesLayerScope.maybeOf(context);
  }
}

/// The render object of [FoldablePagesAnchor].
class RenderFoldablePagesAnchor extends RenderBox {
  RenderFoldablePagesAnchor(this._pagesLayer);

  FoldablePagesLayer? _pagesLayer;

  /// The pages this anchor paints.
  FoldablePagesLayer? get pagesLayer => _pagesLayer;
  set pagesLayer(FoldablePagesLayer? value) {
    if (identical(value, _pagesLayer)) return;
    if (attached) _pagesLayer?.detachAnchor(this);
    _pagesLayer = value;
    if (attached) value?.attachAnchor(this);
    markNeedsPaint();
  }

  // Not a repaint boundary: whenever what is around it repaints (it moved,
  // a transform above it changed), it paints again and places the pages
  // anew. The pages have their own layer, which it appends.
  @override
  bool get alwaysNeedsCompositing => true;

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      constraints.biggest.isFinite ? constraints.biggest : constraints.smallest;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _pagesLayer?.attachAnchor(this);
  }

  @override
  void detach() {
    _pagesLayer?.detachAnchor(this);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _pagesLayer?.paintPages(context, this, offset);
  }

  // The pages are wherever their frames are, not only inside this box.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    return _pagesLayer?.hitTestPages(result, this, position) ?? false;
  }
}
