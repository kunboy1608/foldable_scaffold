## 1.0.0

First stable release, for `foldable_core`, `foldable_router` and
`foldable_scaffold` 1.0.0.

Changed (breaking):

* Works with the `FoldableRouter` of `foldable_router` 1.0.0:
  `FoldableDevTools.router` is a `FoldableRouter`, which the overlay listens
  to. `FoldableDevToolsController` no longer implements a router observer:
  `events` / `clearEvents` / `onNavigation` are replaced by `navigations` /
  `clearNavigations` / `recordNavigation`, and each `FoldableNavigationRecord`
  has the `location` and `stack` of the router and a `kind` (initial, push,
  pop or replace) worked out from the stack before.
* A simulated viewport sits at the top left of the window instead of its
  center, as a device window does: a scaffold compares the hinge (in window
  coordinates) with where its panes are on the screen, so a horizontal hinge
  in an offset viewport left the panes side by side.
* Slow motion uses `timeDilation`, so the page transitions of the router slow
  down as well as the panes of the scaffold (5 times by default). It is put
  back when the overlay goes away.
* New viewport presets that match the breakpoints of `foldable_scaffold`
  (phone and phone in landscape, foldable closed, open and open in landscape,
  tablet, laptop, desktop). A handheld preset carries its platform
  (`FoldableViewport.platform`), and the overlay gives the app a `Theme` with
  it, so the handheld breakpoints, navigation placement and page transitions
  apply on a desktop too.

New:

* `FoldableDevToolsController.hingeAxis`: a horizontal hinge or fold (the
  tabletop posture), besides the vertical one.
* The pane report shows how the panes are laid out (side by side or
  stacked), the breakpoints of the scaffold and the fold it follows
  (`FoldablePaneInfo.axis`, `breakpoints`, `fold`).
* The example is the app built with `foldable_router` and `foldable_scaffold`
  (three tabs, list and detail in two panes), moved from the example of
  `foldable_router`, under the dev tools. A Showcase panel (the end drawer of
  the scaffold, above the pages) changes the
  options of the scaffold (navigation placement, `extendBody`, fold,
  breakpoints, divider theme, controller...) and the page transitions of the
  router while it runs; the Home tab demonstrates `openUri`, `navigatorKey`,
  `isNavigating` and `FoldableRouter.close` besides `open`, `push` and
  guards.

## 0.1.0-dev.1

* Experimental prerelease: the API may change and it is not ready for production.
* Initial release.
* `FoldableDevTools` overlay with viewport presets and sliders, hinge overlay that is also reported in `MediaQuery.displayFeatures` (a hinge, a flat fold or a half-open fold, see `FoldableHingeMode`), slow motion, pane inspector and navigation log.
* `FoldableDevToolsController` to drive the overlay from code or tests.
* `FoldablePaneLayoutObserver` reports the scaffold's panes to the overlay.
* No-op outside debug builds.
