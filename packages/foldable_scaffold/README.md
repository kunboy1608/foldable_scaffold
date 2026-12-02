# foldable_scaffold

A [Scaffold](https://pub.dev/documentation/material_ui/latest/material_ui/Scaffold-class.html)
with two panes, for foldables, tablets and desktop windows: one pane on a
phone, body and secondary body side by side on a wide screen or at a fold,
with a draggable divider and a navigation bar or rail.

The scaffold only does the layout; you fill the panes.
[`foldable_router`](https://pub.dev/packages/foldable_router) can put a page
stack in them, but the scaffold works on its own.

## Install

```sh
flutter pub add foldable_scaffold
```

## Usage

```dart
class _MailScreenState extends State<MailScreen> {
  String? _message;

  @override
  Widget build(BuildContext context) => FoldableScaffold(
    appBar: AppBar(title: const Text('Mail')),
    primaryNavigation: NavigationRail(/* ... */), // wide: a rail
    bottomNavigationBar: NavigationBar(/* ... */), // narrow: a bar
    body: ListView(
      children: [
        ListTile(
          title: const Text('Hello'),
          onTap: () => setState(() => _message = 'Hello'),
        ),
      ],
    ),
    hasSecondaryBody: _message != null,
    secondaryBody: Center(child: Text(_message ?? '')),
    onSecondBodyClose: (didPop, _) => setState(() => _message = null),
  );
}
```

* Each slot takes a widget or a builder that gets the slot's constraints
  (`bodyBuilder`, `secondaryBodyBuilder`, `appBarBuilder`,
  `primaryNavigationBuilder`, `bottomNavigationBarBuilder`), not both.
* The second pane exists when `secondaryBody` is passed and
  `hasSecondaryBody` is true (the default).
* In one pane, the secondary body replaces the body (`focusOnPrimaryBody`
  keeps the body).
* A hidden pane stays mounted (its state is kept) but takes no focus,
  semantics, pointers or ticks.
* The other `Scaffold` arguments (`floatingActionButton`, `drawer`,
  `endDrawer`, `bottomSheet`, `persistentFooterButtons`,
  `resizeToAvoidBottomInset`, ...) are forwarded with the same names.

## Layout rules

Android and iOS are *handheld*, other platforms are *desktop*:

| Scaffold width | Handheld | Desktop |
|---|---|---|
| < 600 | one pane, bottom bar | one pane, bottom bar |
| ≥ 600 | rail on the start side | rail on the start side |
| two panes | from 840, if the short side is ≥ 600 | from 1200 |

A phone always has one pane; an open foldable or a tablet gets two when held
sideways (or at a fold). Override with `breakpoints`:

```dart
FoldableScaffold(
  breakpoints: const FoldableBreakpoints(split: 840), // any platform
  // or: const FoldableBreakpoints.handheld(split: 700)
)
```

`FoldableBreakpointsScope` sets them for every scaffold below it. A pane
narrower than `minBodySize` collapses into the other one.

## Navigation placement

One `navigationBuilder` builds the navigation wherever it goes, and
`navigationPlacement` decides where:

```dart
FoldableScaffold(
  navigationPlacement: (info) => info.scaffoldHeight < 400
      ? const FoldableNavigationPlacement.end()
      : defaultNavigationPlacement(info),
  navigationBuilder: (context, placement, constraints, padding) =>
      placement.isSide ? NavigationRail(/* ... */) : NavigationBar(/* ... */),
)
```

| Placement | Where |
|---|---|
| `.bottom()` | below the panes (`Scaffold.bottomNavigationBar`) |
| `.top()` | above the panes, under the app bar |
| `.start()`, `.end()` | beside the panes, following the text direction |
| `.left()`, `.right()` | beside the panes, physical side |
| `.none()` | no navigation |

`defaultNavigationPlacement` is the table above. `FoldableLayoutInfo` gives
the resolver the sizes, platform, text direction, insets, breakpoints, fold
and the side where the platform wants vertical bars.

To share one navigation (and its animated indicator) between the scaffolds
of several tabs, pass the same `navigationKey` to each.

## Insets and `extendBody`

The panes get the `MediaQuery` of the `Scaffold` body, so `SafeArea` and
lists pad correctly. The keyboard resizes the body; panes see no
`viewInsets`.

`extendBody` is set per edge:

```dart
extendBody: const FoldableExtendBody(bottom: true), // under the bottom bar
extendBody: const FoldableExtendBody(left: true), // under a rail on the left
extendBody: const FoldableExtendBody.all(), // under every navigation
```

The extended pane's `MediaQuery.padding` on that side is the size of the
navigation, so pad the end of your content.

## Divider

* Drag it. `snapWidths: [360, 412]` snaps a pane to those widths on release.
* Keyboard: arrows move it by `dividerKeyboardStep` (Shift: ×4), Home / End
  go to the ends. Screen readers see a slider (`dividerSemanticLabel`).
* Theme with `FoldableScaffoldThemeData` in `ThemeData.extensions` (or
  `FoldableScaffold.theme` for one scaffold): colors, handle size, animation.
* Replace the handle with `dividerBuilder: (context, state) => ...`
  (`state.isHovering`, `isDragging`, `isFocused`).
* `restorationId` restores its position.

### Controller

```dart
final controller = FoldableScaffoldController();

FoldableScaffold(controller: controller, /* ... */);

controller.secondaryWidth; // null with one pane
controller.isSplit;
controller.setSecondaryWidth(400);
controller.resetDivider(); // middle, or the crease of a flat fold
```

It is a `Listenable`. `FoldableScaffold.of(context)` finds the controller of
the closest scaffold. It does not open or close the secondary body.

## Folds and hinges

The scaffold reads the fold from `MediaQuery.displayFeatures` (as
`FoldableFold`):

| Device reports | Layout |
|---|---|
| vertical hinge or half-open fold (book) | one pane on each side, whatever the width |
| horizontal hinge or half-open fold (tabletop) | panes stacked: body above, secondary below |
| flat vertical fold | normal rules; the divider starts on the crease |
| flat horizontal fold, or none | normal rules |

Around a hinge the divider is not draggable. The scaffold must cover the
window for the fold to apply. `followFold: false` ignores folds.

To adapt your own content:

```dart
final fold = FoldableFold.maybeOf(context);
if (fold != null && fold.isSeparating) {
  // keep content off fold.bounds
}
```

`FoldablePaneLayout.maybeOf(context)` tells the widgets in a pane which panes
are visible and how they are laid out.

## iPhone Duo

Flutter does not report the hinge, the cameras or the side of the system
bars of iPhone Duo. The package's iOS plugin reads them (iOS 27.1+);
`FoldablePlatformScope` puts them in `MediaQuery.displayFeatures` and
`FoldableVerticalBarScope`:

```dart
MaterialApp(
  builder: (context, child) => FoldablePlatformScope(child: child!),
  home: const MyHome(),
)
```

Put it in `MaterialApp.builder`, below the `WidgetsApp`. On other platforms it
does nothing.

* The default placement then puts the navigation on the side the system
  wants, inside its system strip, aligned to the bottom
  (`placement.alignment`, `insideInset`).
* `avoidCutouts` (default true) keeps the app bar and a rail clear of the
  cameras.
* The plugin supports iOS 15+, with CocoaPods or Swift Package Manager, but
  must be built with an Xcode that has the iOS 27.1 SDK.

## Motion

`FoldableMotion` scales the pane animations below it:

```dart
FoldableMotion(scale: (d) => d * 6, child: FoldableScaffold(/* ... */))
```

When a page transition runs (announced by `foldable_router` through
`FoldablePaneTransitionScope`), pane switches are instant.

## Example

[`example/`](example/lib/main.dart) is a two-pane mail app with a fold
simulator and every option in its end drawer.
