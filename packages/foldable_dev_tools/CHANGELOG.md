## 1.0.0

First stable release, for `foldable_core`, `foldable_router` and
`foldable_scaffold` 1.0.0.

* **Breaking:** `FoldableDevTools.router` is a `FoldableRouter`. The
  navigation log is `navigations` / `clearNavigations` /
  `recordNavigation`; each `FoldableNavigationRecord` has the `location`,
  the `stack` and a `kind` (initial, push, pop or replace).
* A simulated viewport sits at the top left of the window, as a device window
  does, so a hinge lines up with the panes.
* Slow motion uses `timeDilation`, so page transitions slow down too.
* New viewport presets matching the breakpoints of `foldable_scaffold`. A
  handheld preset also sets the platform of the app's `Theme`.
* New: horizontal hinge (`hingeAxis`, tabletop posture).
* The pane report shows the axis, the breakpoints and the fold.
* The example is a full app built with `foldable_router` and
  `foldable_scaffold`, with a Showcase panel to change their options live.

## 0.1.0-dev.1

* Experimental prerelease: the API may change and it is not ready for production.
* Initial release.
* `FoldableDevTools` overlay with viewport presets and sliders, hinge overlay that is also reported in `MediaQuery.displayFeatures` (a hinge, a flat fold or a half-open fold, see `FoldableHingeMode`), slow motion, pane inspector and navigation log.
* `FoldableDevToolsController` to drive the overlay from code or tests.
* `FoldablePaneLayoutObserver` reports the scaffold's panes to the overlay.
* No-op outside debug builds.
