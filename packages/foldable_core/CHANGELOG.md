## 1.0.0

First stable release: the API now follows semantic versioning.

* New: `FoldableBreakpoints` (the widths at which a scaffold changes layout;
  `handheld`, `desktop`, `forPlatform`) and `FoldableBreakpointsScope`.
  `handheld` splits from 840 wide (the short side must still be 600).
* New: `FoldableFold`, the fold or hinge read from
  `MediaQuery.displayFeaturesOf`, vertical or horizontal.
* New: `FoldablePagesLayer`, `FoldablePagesLayerScope` and
  `FoldablePagesAnchor`, so a layout can choose where the pages of
  `foldable_router` are painted (what it paints after the anchor is above
  them).
* `FoldablePaneLayout` has an `axis` (side by side or stacked).

## 0.1.0-dev.1

* Experimental prerelease: the API may change and it is not ready for production.
* Initial release, split out of `foldable_scaffold`.
* `FoldablePaneLayout` and `FoldableScaffoldScope` expose the layout to the panes.
* `FoldablePaneTransitionScope` tells the scaffold that pages are sliding.
* `FoldableMotion` scales animation durations.
