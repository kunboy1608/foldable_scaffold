# foldable_dev_tools

An in-app development overlay for
[foldable_scaffold](https://pub.dev/packages/foldable_scaffold) and
[foldable_router](https://pub.dev/packages/foldable_router).

Use it when you do not have a foldable on the desk: pretend the window is a
phone, an open foldable or a tablet, add a hinge, slow the animations down,
and watch the panes and what the router does.

## Install

```sh
flutter pub add --dev foldable_dev_tools
```

It is safe to keep in a regular dependency too: outside debug builds the
overlay returns the app unchanged.

## Usage

Put `FoldableDevTools` in `MaterialApp.builder`, so it can use the app's
theme, and put the `FoldableBreakpointsScope` of the app **below** it, so the
breakpoints follow the platform of the simulated device:

```dart
MaterialApp.router(
  routerConfig: router.routerConfig,
  builder: (context, child) => FoldableDevTools(
    router: router, // optional: logs the navigations
    child: Builder(
      builder: (context) => FoldableBreakpointsScope(
        breakpoints: FoldableBreakpoints.forPlatform(
          Theme.of(context).platform,
        ),
        child: child!,
      ),
    ),
  ),
)
```

A small bug button appears in the corner of the screen and opens the panel.

## What the panel does

* **Viewport**: device presets and width/height sliders. The app is laid out
  in a box of that size with a matching `MediaQuery`, so `LayoutBuilder`s
  (and `FoldableScaffold`) react exactly like a window resize. A preset of a
  handheld device (phone, foldable, tablet) also gives the app a `Theme` with
  the platform of that device: on a desktop, "Foldable open, landscape"
  gets the handheld breakpoints of Android (`FoldableBreakpoints.handheld`),
  its navigation placement and its page transitions.

  | Preset | Size | Platform |
  |---|---|---|
  | Phone | 412 × 915 | Android |
  | Phone, landscape | 915 × 412 | Android |
  | Foldable closed | 360 × 800 | Android |
  | Foldable open | 690 × 840 | Android |
  | Foldable open, landscape | 884 × 690 | Android |
  | Tablet | 1194 × 834 | iOS |
  | Laptop | 1000 × 700 | the app's |
  | Desktop | 1280 × 800 | the app's |

* **Hinge**: a hinge between two screens, a flat fold or a half-open fold,
  vertical (the book posture) or horizontal (the tabletop posture), at any
  position. It is drawn over the screen **and** reported to the app in
  `MediaQuery.displayFeatures`, as Android does, so `FoldableFold` and
  `FoldableScaffold` see it like a real one.
* **Motion**: slow every animation down 5 times (`timeDilation`), the pages of
  the router included.
* **Panes**: the mode of the scaffold (one pane, two side by side or
  stacked), whether it can split, its breakpoints and the fold it follows.
  Add a `FoldablePaneLayoutObserver` inside the scaffold to feed it:

  ```dart
  FoldableScaffold(
    body: Stack(
      children: [const FoldablePaneLayoutObserver(), panes.primary],
    ),
    // ...
  )
  ```

* **Navigation**: the last changes of the stack of the router, with their
  location, the number of routes and whether it was a push, a pop or a
  replace (an `open`, a tab switch, a redirect).

## From code and tests

```dart
final controller = FoldableDevToolsController()
  ..viewport = FoldableViewport.foldableOpen
  ..showHinge = true
  ..hingeMode = FoldableHingeMode.foldHalfOpen
  ..slowMotion = true;

FoldableDevTools(controller: controller, router: router, child: app);
```

The controller has `isOpen`, `viewport`, `setViewportSize`, `showHinge`,
`hingeMode`, `hingeAxis`, `hingePosition`, `hingeThickness`, `slowMotion`,
`pane`, `navigations` and `clearNavigations`.

## Release safe

`FoldableDevTools` only shows the overlay in debug builds; in profile and
release builds it returns its child unchanged, so it is safe to leave in
`MaterialApp.builder`.

## Example

See [`example/`](https://github.com/kunboy1608/foldable_scaffold/tree/main/packages/foldable_dev_tools/example):
`foldable_router` and `foldable_scaffold` together (three tabs; the Users tab
shows the list and the detail side by side from 840 wide or at a fold), with
the dev tools on top.

The tune button of the app bar opens a **Showcase** panel (the end drawer of
the scaffold) that changes the app while it runs: a floating action button, `navigationPlacement`, `extendBody`,
`extendBodyBehindAppBar`, `followFold`, platform breakpoints,
`focusOnPrimaryBody`, `snapWidths`, a `FoldableScaffoldThemeData` divider,
`avoidCutouts`, the `FoldableScaffoldController` (layout, divider width,
`setSecondaryWidth`, `resetDivider`) and the `pageTransitions` of the router.
The Home tab shows the router: `open`, `push` with a result, async guards
(with `isNavigating` as a progress bar under the app bar), `refresh`,
`openUri`, a dialog through `navigatorKey`, and the detail page closes itself
with `FoldableRouter.close`.
