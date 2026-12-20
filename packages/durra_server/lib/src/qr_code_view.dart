import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

/// [data] as a QR code. Black on white in both themes: cameras need the contrast.
class QrCodeView extends StatelessWidget {
  const QrCodeView({super.key, required this.data, this.size = 220, this.semanticLabel});

  final String data;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: semanticLabel ?? data,
      child: Container(
        width: size,
        height: size,
        color: Colors.white,
        child: CustomPaint(painter: _QrPainter(data)),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.data) : _image = QrImage(QrCode.fromData(data: data, errorCorrectLevel: QrErrorCorrectLevel.M));

  final String data;
  final QrImage _image;

  /// The standard's empty margin, in modules.
  static const _quiet = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final count = _image.moduleCount;
    final module = size.shortestSide / (count + _quiet * 2);
    final ink = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    for (var row = 0; row < count; row++) {
      for (var col = 0; col < count; col++) {
        if (!_image.isDark(row, col)) continue;
        canvas.drawRect(
          Rect.fromLTRB(
            (col + _quiet) * module,
            (row + _quiet) * module,
            (col + _quiet + 1) * module,
            (row + _quiet + 1) * module,
          ),
          ink,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.data != data;
}
