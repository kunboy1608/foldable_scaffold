import 'package:flutter/foundation.dart';

/// Which navigations of a `FoldableScaffold` the panes extend under, one
/// physical edge at a time: [left] and [right] for a rail beside the panes,
/// [bottom] for a bar below them.
///
/// The edges are physical, as the edge of the navigation is: [left] is the
/// left edge in `TextDirection.rtl` too.
///
/// ```dart
/// FoldableScaffold(
///   // The content scrolls under a translucent bottom bar, not under a rail.
///   extendBody: const FoldableExtendBody(bottom: true),
///   // ...
/// )
/// ```
///
/// Every edge defaults to false, as [FoldableExtendBody.none] does.
/// [FoldableExtendBody.all] extends under every navigation. A navigation above
/// the panes is never extended under.
@immutable
class FoldableExtendBody {
  /// Extends the panes under the navigation on each edge set to true.
  const FoldableExtendBody({
    this.left = false,
    this.right = false,
    this.bottom = false,
  });

  /// Extends the panes under the navigation on every edge it can be on.
  const FoldableExtendBody.all() : left = true, right = true, bottom = true;

  /// Extends the panes under no navigation (the default).
  static const FoldableExtendBody none = FoldableExtendBody();

  /// Whether the pane next to a rail on the left edge extends under it, to
  /// the left edge of the scaffold.
  final bool left;

  /// Whether the pane next to a rail on the right edge extends under it, to
  /// the right edge of the scaffold.
  final bool right;

  /// Whether the panes extend under the navigation below them: forwarded to
  /// `Scaffold.extendBody`.
  final bool bottom;

  /// Whether any edge is extended under.
  bool get any => left || right || bottom;

  /// A copy with the given edges replaced.
  FoldableExtendBody copyWith({bool? left, bool? right, bool? bottom}) {
    return FoldableExtendBody(
      left: left ?? this.left,
      right: right ?? this.right,
      bottom: bottom ?? this.bottom,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FoldableExtendBody &&
      other.left == left &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, right, bottom);

  @override
  String toString() =>
      'FoldableExtendBody(left: $left, right: $right, bottom: $bottom)';
}
