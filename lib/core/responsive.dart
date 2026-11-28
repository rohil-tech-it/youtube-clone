import 'package:flutter/material.dart';
import 'app_theme.dart';

class Responsive {
  /// Width at which the YouTube-style web layout is used.
  static const double wideBreakpoint = 900;

  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= wideBreakpoint;
}

/// Lets any screen switch the visible section,
/// for example the Shorts shelf opening the Shorts tab.
class ShellNav {
  static final ValueNotifier<int> tab = ValueNotifier<int>(0);
}

extension UiColors on BuildContext {
  Color get line => muted.withValues(alpha: 0.20);
  Color get hover => muted.withValues(alpha: 0.10);
}