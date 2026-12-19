import 'package:material_ui/material_ui.dart';

extension MirroredInRtl on Widget {
  /// Arrows and other pointing glyphs face the reading direction (technique §15.1).
  Widget mirrored(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? Transform.flip(flipX: true, child: this) : this;
}
