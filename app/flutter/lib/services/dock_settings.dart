import 'package:flutter/foundation.dart';

/// Small, user-facing preferences. Kept separate from the connection so the
/// lock screen and navigation can follow accessibility settings.
class DockSettings extends ChangeNotifier {
  bool _reducedMotion = false;

  bool get reducedMotion => _reducedMotion;

  void setReducedMotion(bool value) {
    if (_reducedMotion == value) return;
    _reducedMotion = value;
    notifyListeners();
  }
}
