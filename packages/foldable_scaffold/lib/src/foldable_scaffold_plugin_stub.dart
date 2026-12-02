/// The Dart-only plugin of `foldable_scaffold` on Android, macOS, Windows and
/// Linux.
///
/// Only iOS has native code (it reads the fold of iPhone Duo). The other
/// platforms are declared in `pubspec.yaml` with this class so that the
/// package is listed for all of them; there is nothing to set up, and
/// `FoldablePlatformScope` stays idle there.
class FoldableScaffoldPluginStub {
  FoldableScaffoldPluginStub._();

  /// Called by the generated plugin registrant at startup. Does nothing.
  static void registerWith() {}
}
