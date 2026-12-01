# foldable_core

Small shared signals that let `foldable_scaffold` and `foldable_router` work
together without depending on each other.

| Widget | Carries | Provided by | Read by |
|---|---|---|---|
| `FoldableScaffoldScope` | `canSplit`: wide enough for two panes | scaffold | router |
| `FoldablePaneLayout` | which panes are visible | scaffold | router, dev tools |
| `FoldablePaneTransitionScope` | pages are sliding right now | router | scaffold |
| `FoldableMotion` | animation duration scaling | dev tools, tests | scaffold, router |

It also holds the layout rules both packages agree on:

| Class | What it is |
|---|---|
| `FoldableBreakpoints` | the widths at which a scaffold goes from one pane to two (handheld and desktop presets, `forPlatform`) |
| `FoldableBreakpointsScope` | provides the app's `FoldableBreakpoints` to every scaffold below it |
| `FoldableFold` | the fold or hinge of the device, read from `MediaQuery.displayFeaturesOf` |

You rarely need this package directly: `foldable_scaffold` and
`foldable_router` both re-export it.
