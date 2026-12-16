import 'package:flutter/material.dart';

import '../tokens.dart';

/// Which guide shape to draw over the camera area.
enum McfCameraFrameShape { document, faceOval }

/// Camera framing guide: document rectangle with corner marks, or a face
/// oval for liveness. The child (preview / captured image / placeholder)
/// sits underneath the guide. Guide is decorative for screen readers.
class McfCameraFrame extends StatelessWidget {
  const McfCameraFrame({
    super.key,
    required this.child,
    this.shape = McfCameraFrameShape.document,
    this.guideLabel,
    this.aspectRatio,
  });

  /// What's “seen through the camera”: live preview on a real device,
  /// or a placeholder panel on simulators without a camera.
  final Widget child;

  /// Document rectangle (ID capture) or face oval (liveness check).
  final McfCameraFrameShape shape;

  /// Optional instruction pill drawn at the bottom, e.g.
  /// "Align all four corners inside the frame" / "Look to your left".
  /// Also becomes the screen-reader label when set.
  final String? guideLabel;

  /// Optional width:height ratio (e.g. 4/3) so the camera area has a
  /// stable shape regardless of the child's intrinsic size.
  final double? aspectRatio;

  @override
  Widget build(BuildContext context) {
    // Tokens: guide colour = primary; dim colour = scrim (near-black).
    final c = AppColors.of(context);

    // Layer stack: [child at back] → [guide painter] → [label pill].
    Widget frame = Stack(
      fit: StackFit.expand,
      children: [
        child,
        // The painters draw the dimmed surround + bright guide shape.
        if (shape == McfCameraFrameShape.document)
          CustomPaint(painter: _DocumentGuidePainter(c.primary, c.onPrimary))
        else
          CustomPaint(painter: _OvalGuidePainter(c.primary)),
        // Optional instruction pill pinned to the bottom centre.
        if (guideLabel != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: 12,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: c.scrim.withValues(alpha: 0.75),
                  borderRadius: AppRadii.pillShape,
                ),
                child: Text(
                  guideLabel!,
                  // White on 75% scrim: readable on any camera background.
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
      ],
    );

    // Apply the requested aspect ratio around the whole stack.
    if (aspectRatio != null) {
      frame = AspectRatio(aspectRatio: aspectRatio!, child: frame);
    }

    // Semantics: ONE instruction label for the whole guide. The painted
    // guide itself is excluded — shapes mean nothing to a screen reader.
    return Semantics(
      label: guideLabel ??
          (shape == McfCameraFrameShape.faceOval
              ? 'Face oval guide. Centre your face inside the oval.'
              : 'Document guide. Align your document inside the frame.'),
      child: ExcludeSemantics(child: frame),
    );
  }
}

/// Paints the document guide: dims everything OUTSIDE a centred rectangle,
/// then draws bright corner brackets on the rectangle (like passport-scan UX).
class _DocumentGuidePainter extends CustomPainter {
  _DocumentGuidePainter(this.color, this.scrim);
  final Color color; // corner bracket colour (primary token)
  final Color scrim; // dim colour base (scrim token)

  @override
  void paint(Canvas canvas, Size size) {
    // The guide rectangle: 7% side insets, 18% top, 64% of height.
    final inset = size.width * 0.07;
    final rect = Rect.fromLTWH(
      inset,
      size.height * 0.18,
      size.width - inset * 2,
      size.height * 0.64,
    );
    // Dim the four strips outside the rectangle (top/bottom/left/right).
    final dim = Paint()..color = scrim.withValues(alpha: 0.45);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, rect.top), dim);
    canvas.drawRect(Rect.fromLTWH(0, rect.bottom, size.width, size.height - rect.bottom), dim);
    canvas.drawRect(Rect.fromLTWH(0, rect.top, rect.left, rect.height), dim);
    canvas.drawRect(Rect.fromLTWH(rect.right, rect.top, size.width - rect.right, rect.height), dim);

    // Corner brackets: thick, rounded-cap strokes, 28px along each edge.
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const len = 28.0;
    // Each corner: origin + the two edge directions away from the origin.
    final corners = [
      (rect.topLeft, Offset(len, 0), Offset(0, len)),
      (rect.topRight, Offset(-len, 0), Offset(0, len)),
      (rect.bottomLeft, Offset(len, 0), Offset(0, -len)),
      (rect.bottomRight, Offset(-len, 0), Offset(0, -len)),
    ];
    for (final (origin, dx, dy) in corners) {
      final path = Path()
        ..moveTo(origin.dx + dx.dx, origin.dy + dx.dy)
        ..lineTo(origin.dx, origin.dy)
        ..lineTo(origin.dx + dy.dx, origin.dy + dy.dy);
      canvas.drawPath(path, stroke);
    }
  }

  @override
  bool shouldRepaint(_DocumentGuidePainter old) =>
      old.color != color || old.scrim != scrim;
}

/// Paints the face-oval guide: dims everything outside a centred oval
/// (even-odd fill excludes the oval), then strokes the oval outline.
class _OvalGuidePainter extends CustomPainter {
  _OvalGuidePainter(this.color);
  final Color color; // oval outline colour (primary token)

  @override
  void paint(Canvas canvas, Size size) {
    // Dim paint at 45% black.
    final dim = Paint()..color = Colors.black.withValues(alpha: 0.45);
    // Oval occupies 62% width × 78% height, centred.
    final w = size.width * 0.62;
    final h = size.height * 0.78;
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: w,
      height: h,
    );
    // Even-odd path = full-screen rect MINUS the oval → dims only outside.
    final path = Path()
      ..addRect(Offset.zero & size)
      ..addOval(rect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, dim);
    // Bright oval outline on top.
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawOval(rect, stroke);
  }

  @override
  bool shouldRepaint(_OvalGuidePainter old) => old.color != color;
}