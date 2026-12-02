## 1.0.0

First stable release: the API now follows semantic versioning.

Breaking:

* The slots take a widget, as `Scaffold` does (`body`, `secondaryBody`,
  `appBar`, `primaryNavigation`, `bottomNavigationBar`), each with an
  optional builder variant (`bodyBuilder`, `appBarBuilder`,
  `bottomNavigationBarBuilder`...). `hasSecondaryBody` defaults to true.
* `extendBody` is a `FoldableExtendBody` set per edge (`left`, `right`,
  `bottom`), all false by default. Use `FoldableExtendBody.all()` for the
  old `true`.
* On Android and iOS two panes are shown from 840 wide instead of 600
  (`FoldableBreakpoints.handheld(split: 600)` for the old rule).
* `FoldableBreakpoints` and `FoldableFold` moved to `foldable_core`
  (still re-exported). The package builds on `material_ui`.

New:

* Navigation anywhere: `navigationPlacement` (a resolver returning
  `FoldableNavigationPlacement.bottom/top/start/end/left/right/none`) and a
  single `navigationBuilder`. `defaultNavigationPlacement` keeps the usual
  bar / rail rule.
* `navigationKey`: share the navigation (and its state) between the
  scaffolds of several tabs.
* Horizontal folds and hinges stack the panes (body above, secondary below).
* Divider: `FoldableScaffoldThemeData`, `dividerBuilder`, keyboard and
  screen reader support, `snapWidths`.
* `FoldableScaffoldController` (`secondaryWidth`, `isSplit`, `axis`,
  `setSecondaryWidth`, `resetDivider`) and state restoration of the
  divider.
* Full RTL support, and the rest of `Scaffold`'s arguments are forwarded.
* iPhone Duo: `FoldablePlatformScope` (iOS plugin) reports the hinge, the
  cameras and the side of the system bars; `FoldableVerticalBarScope`;
  `avoidCutouts` keeps the app bar and the rail clear of the cameras; a side
  navigation stays out of (or, on iPhone Duo, inside) the system strip.
* With `foldable_router`, the scaffold places a `FoldablePagesAnchor`, so
  its floating action button, drawers, snack bars and bottom sheet are above
  the pages.

Fixed:

* A hidden pane keeps its state but takes no focus, semantics or pointers.
* A collapsing or closing pane slides out whole instead of squeezing its
  content; a removed `secondaryBody` stays until its pane has slid out.

## 0.1.0-dev.1

* Experimental prerelease: the API may change and it is not ready for production.
* Initial release.
* The usual `Scaffold` slots are forwarded: `floatingActionButton`, `floatingActionButtonLocation`, `drawer`, `endDrawer`, `bottomSheet`, `backgroundColor` and `resizeToAvoidBottomInset`.
* Fixed the `MediaQuery` of the panes. It now comes from the `Scaffold` body, so with `extendBody` the bottom padding is the height of the bottom navigation bar (it used to be only the system inset, which let lists run under the bar); without `extendBody` it is zero above the bar, and the system inset when no bar is shown (the rail replaces it, or there is no `bottomNavigationBuilder`). The keyboard is no longer counted twice: the body is resized, so the panes see no `viewInsets`.
* `snapWidths` (with `snapThreshold`): the divider snaps to set widths, such as 360 or 412, when it is released. Either pane can be the one that snaps. Off by default.
* `FoldableScaffold`: one pane on a phone, body and secondary body side by side on a foldable's inner screen, a tablet or a wide desktop window, draggable divider, collapsible panes, navigation rail and bottom navigation.
* The divider stops where either pane would get narrower than `minBodySize`, so dragging past an edge leaves no dead zone when dragging back.
* `FoldableBreakpoints` sets the widths of the layout: `rail`, `wideRail`, `split` and `splitMinShortestSide`. `FoldableScaffold.breakpoints` overrides the default, which depends on the platform: on Android and iOS (`FoldableBreakpoints.handheld`) two panes are shown from a width of 600 when the window is at least 600 on its short side, which covers the inner screen of a foldable and a tablet but never a phone, even sideways; elsewhere (`FoldableBreakpoints.desktop`) from a width of 1200, as before.
* Fold and hinge awareness: the scaffold reads the vertical fold or hinge from `MediaQuery.displayFeatures` (`FoldableFold`, also usable in your own widgets). A hinge or a half-open fold puts the body on one side and the secondary body on the other, whatever the width, and the hinge area is not a divider handle. A flat fold starts the divider on the crease, and folding or unfolding the device puts it back there. `FoldableScaffold.followFold` turns it off. Horizontal folds and cutouts are ignored.
* The side-by-side layout on desktop starts at a width of exactly 1200 (it used to start just above), as documented.
* The divider is hidden when a pane collapses into the other one.
* Removed the unused `NullableWidgetBuilder` typedef.
* `FoldablePaneLayout` and `FoldableScaffoldScope` expose the layout to the panes.
* `FoldableMotion` scales the animation durations below it.
* `FoldablePaneTransitionScope` lets a page transition snap pane switches.
