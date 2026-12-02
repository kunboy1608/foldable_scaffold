# foldable_core

The small shared pieces that let `foldable_scaffold` and `foldable_router`
work together without depending on each other. You rarely need it directly:
both packages re-export it.

| Class | What it does |
|---|---|
| `FoldableBreakpoints`, `FoldableBreakpointsScope` | the widths at which a scaffold goes from one pane to two (`handheld`, `desktop`, `forPlatform`) |
| `FoldableFold` | the fold or hinge of the device, from `MediaQuery.displayFeaturesOf` |
| `FoldablePaneLayout`, `FoldableScaffoldScope` | which panes the scaffold shows, and whether it can split (read by the router) |
| `FoldablePaneTransitionScope` | a page transition is running (set by the router, read by the scaffold) |
| `FoldablePagesAnchor`, `FoldablePagesLayer` | where a layout wants the router's pages painted |
| `FoldableMotion` | scales the pane animations of the scaffold |
