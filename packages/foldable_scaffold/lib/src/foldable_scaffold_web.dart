import 'package:flutter_web_plugins/flutter_web_plugins.dart';

/// The web plugin of `foldable_scaffold`.
///
/// Only iOS has native code (it reads the fold of iPhone Duo). The web is
/// declared in `pubspec.yaml` with this class so that the package is listed
/// for it; there is nothing to set up, and `FoldablePlatformScope` stays idle
/// there.
class FoldableScaffoldWeb {
  FoldableScaffoldWeb._();

  /// Called by the generated web plugin registrant at startup. Does nothing.
  static void registerWith(Registrar registrar) {}
}
