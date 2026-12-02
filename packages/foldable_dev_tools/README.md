# foldable_dev_tools

An in-app overlay for
[foldable_scaffold](https://pub.dev/packages/foldable_scaffold) and
[foldable_router](https://pub.dev/packages/foldable_router), for when you have
no foldable on the desk: simulate a phone, a foldable or a tablet, add a
hinge, slow animations down, and watch the panes and the router.

Outside debug builds it returns the app unchanged, so it can stay in your
code.

## Install

```sh
flutter pub add --dev foldable_dev_tools
```

## Usage

Put `FoldableDevTools` in `MaterialApp.builder`, and the app's
`FoldableBreakpointsScope` **below** it, so the breakpoints follow the
simulated device:

```dart
MaterialApp.router(
  routerConfig: router.routerConfig,
  builder: (context, child) => FoldableDevTools(
    router: router, // optional: logs the navigations
    child: Builder(
      builder: (context) => FoldableBreakpointsScope(
        breakpoints: FoldableBreakpoints.forPlatform(Theme.of(context).platform),
        child: child!,
      ),
    ),
  ),
)
```

A bug button in the corner opens the panel.

## The panel

* **Viewport**: presets and width / height sliders. The app is laid out at
  that size with a matching `MediaQuery`. Handheld presets also set the
  platform of the `Theme` (breakpoints, navigation, page transitions).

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

* **Hinge**: a hinge, a flat fold or a half-open fold, vertical or
  horizontal. It is drawn and reported in `MediaQuery.displayFeatures`, so the
  scaffold reacts like on a real device.
* **Motion**: everything 5 times slower (`timeDilation`), page transitions
  included.
* **Panes**: the scaffold's layout, breakpoints and fold. Needs a
  `FoldablePaneLayoutObserver` inside the scaffold:

  ```dart
  FoldableScaffold(
    body: Stack(children: [const FoldablePaneLayoutObserver(), panes.primary]),
    // ...
  )
  ```

* **Navigation**: the last stack changes of the router (location, size, and
  push / pop / replace).

## From code and tests

```dart
final controller = FoldableDevToolsController()
  ..viewport = FoldableViewport.foldableOpen
  ..showHinge = true
  ..hingeMode = FoldableHingeMode.foldHalfOpen
  ..slowMotion = true;

FoldableDevTools(controller: controller, router: router, child: app);
```

The controller also has `isOpen`, `setViewportSize`, `hingeAxis`,
`hingePosition`, `hingeThickness`, `pane`, `navigations` and
`clearNavigations`.

## Example

[`example/`](https://github.com/kunboy1608/foldable_scaffold/tree/main/packages/foldable_dev_tools/example)
is a three-tab app built with `foldable_router` and `foldable_scaffold` (list
and detail side by side from 840 wide or at a fold). Its **Showcase** panel
(tune button in the app bar) changes the scaffold options and the router's
page transitions live; the Home tab demonstrates `open`, `push` with a
result, guards, `refresh`, `openUri`, `navigatorKey` and
`FoldableRouter.close`.
