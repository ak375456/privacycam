import 'dart:ui';

/// Geometry shared by the live editor and the flattened image exporter.
///
/// Keeping the heart outline here prevents the saved sticker from drifting
/// away from the shape shown on the editing canvas.
List<Offset> heartStickerPoints(
  Offset center,
  double size, {
  int samplesPerCurve = 16,
}) {
  final top = center.dy - size * .35;
  final start = Offset(center.dx, center.dy + size * .42);
  final points = <Offset>[start];

  void addCurve(Offset control1, Offset control2, Offset end) {
    final curveStart = points.last;
    for (var step = 1; step <= samplesPerCurve; step++) {
      final t = step / samplesPerCurve;
      final inverse = 1 - t;
      points.add(
        curveStart * (inverse * inverse * inverse) +
            control1 * (3 * inverse * inverse * t) +
            control2 * (3 * inverse * t * t) +
            end * (t * t * t),
      );
    }
  }

  addCurve(
    Offset(center.dx - size * .58, center.dy + size * .08),
    Offset(center.dx - size * .48, top),
    Offset(center.dx - size * .22, top),
  );
  addCurve(
    Offset(center.dx - size * .07, top),
    Offset(center.dx, top + size * .13),
    Offset(center.dx, top + size * .13),
  );
  addCurve(
    Offset(center.dx, top + size * .13),
    Offset(center.dx + size * .07, top),
    Offset(center.dx + size * .22, top),
  );
  addCurve(
    Offset(center.dx + size * .48, top),
    Offset(center.dx + size * .58, center.dy + size * .08),
    start,
  );
  return points;
}
