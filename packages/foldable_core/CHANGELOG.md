## 1.0.0

First stable release: the API now follows semantic versioning. It contains
every change of the prereleases below (`0.1.0-dev.2` was never published).

* New: `FoldablePagesLayer`, `FoldablePagesLayerScope` and
  `FoldablePagesAnchor`. Something that draws pages above a layout
  (`foldable_router`) provides the layer; a layout that places the anchor
  gets the pages painted and hit tested there, so what it paints after the
  anchor is above them.
* Docs: `FoldablePaneTransitionScope` and `FoldableMotion` name
  `FoldableRouter` instead of the old `FoldableNavigator`, and say that
  `FoldableMotion` only scales the pane animations of `FoldableScaffold`.

## 0.1.0-dev.2

Changed:

* `FoldableBreakpoints.handheld` splits from 840 wide instead of 600 (the
  short side of the window must still be 600). Pass `split: 600` for the old
  rule.

New:

* `FoldableBreakpoints`: the widths at which a scaffold changes its layout
  (handheld vs desktop presets, `forPlatform`, `copyWith`, `canSplit`).
* `FoldableFold`: a fold or hinge from `MediaQuery.displayFeaturesOf`
  (`fromFeatures`, `maybeOf`, `bounds`, `isSeparating`, `axis`, `center`),
  plus `DisplayFeature`-based detection of separating vs flat folds.

Both were split out of `foldable_scaffold` and are re-exported by both
packages, so existing imports keep working.

## 0.1.0-dev.1

* Experimental prerelease: the API may change and it is not ready for production.
* Initial release, split out of `foldable_scaffold`.
* `FoldablePaneLayout` and `FoldableScaffoldScope` expose the layout to the panes.
* `FoldablePaneTransitionScope` tells the scaffold that pages are sliding.
* `FoldableMotion` scales animation durations.
