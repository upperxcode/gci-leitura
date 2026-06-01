import 'package:flutter/material.dart';

class DashedRectPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashSpace;

  DashedRectPainter({
    this.color = Colors.white,
    this.strokeWidth = 3.0,
    this.dashWidth = 10.0,
    this.dashSpace = 5.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final Path path = Path();
    double currentX = 0;
    double currentY = 0;

    // Top horizontal line
    while (currentX < size.width) {
      path.moveTo(currentX, 0);
      path.lineTo(currentX + dashWidth, 0);
      currentX += dashWidth + dashSpace;
    }

    currentX = 0;
    // Bottom horizontal line
    while (currentX < size.width) {
      path.moveTo(currentX, size.height);
      path.lineTo(currentX + dashWidth, size.height);
      currentX += dashWidth + dashSpace;
    }

    currentY = 0;
    // Left vertical line
    while (currentY < size.height) {
      path.moveTo(0, currentY);
      path.lineTo(0, currentY + dashWidth);
      currentY += dashWidth + dashSpace;
    }

    currentY = 0;
    // Right vertical line
    while (currentY < size.height) {
      path.moveTo(size.width, currentY);
      path.lineTo(size.width, currentY + dashWidth);
      currentY += dashWidth + dashSpace;
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
