import 'package:flutter/services.dart';

/// One place for haptics (BUILD-PLAN §6.1), so each moment feels the same everywhere.
abstract final class Haptics {
  /// A threshold crossed (pull to refresh armed, a facet lands, a chip picked).
  static void selection() => HapticFeedback.selectionClick();

  /// Something added (cart, wishlist).
  static void added() => HapticFeedback.lightImpact();

  /// A step confirmed (order placed, a driver step).
  static void confirmed() => HapticFeedback.mediumImpact();

  /// Something the person must not miss (a cancelled order for a driver).
  static void alarm() => HapticFeedback.heavyImpact();
}
