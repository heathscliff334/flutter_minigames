import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'pipe_game.dart';

class PipeWidget extends StatefulWidget {
  final Pipe pipe;
  final VoidCallback onTap;
  final Animation<double> waterAnimation;

  const PipeWidget({
    super.key,
    required this.pipe,
    required this.onTap,
    required this.waterAnimation,
  });

  @override
  State<PipeWidget> createState() => _PipeWidgetState();
}

class _PipeWidgetState extends State<PipeWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _tapAnimationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _tapAnimationController = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.9,
    ).animate(CurvedAnimation(
      parent: _tapAnimationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _tapAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        _tapAnimationController.forward();
      },
      onTapUp: (_) {
        _tapAnimationController.reverse();
        widget.onTap();
      },
      onTapCancel: () {
        _tapAnimationController.reverse();
      },
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: AnimatedBuilder(
          animation: widget.waterAnimation,
          builder: (context, child) {
            return Container(
              decoration: BoxDecoration(
                color: _getBackgroundColor(),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: widget.pipe.isConnected
                      ? const Color(0xFF2196F3).withOpacity(0.5)
                      : Colors.white.withOpacity(0.1),
                  width: widget.pipe.isConnected ? 2 : 1,
                ),
                boxShadow: widget.pipe.isConnected
                    ? [
                        BoxShadow(
                          color: const Color(0xFF2196F3).withOpacity(0.3),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: Transform.rotate(
                angle: widget.pipe.rotation * math.pi / 2,
                child: CustomPaint(
                  painter: PipePainter(
                    pipe: widget.pipe,
                    waterProgress: widget.waterAnimation.value,
                  ),
                  size: Size.infinite,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Color _getBackgroundColor() {
    if (widget.pipe.type == PipeType.empty) {
      return const Color(0xFF0A0A0A);
    } else if (widget.pipe.hasWater) {
      return const Color(0xFF1E3A5F);
    } else if (widget.pipe.isConnected) {
      return const Color(0xFF2A2A2A);
    } else {
      return const Color(0xFF1A1A1A);
    }
  }
}

class PipePainter extends CustomPainter {
  final Pipe pipe;
  final double waterProgress;

  const PipePainter({
    required this.pipe,
    required this.waterProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.8)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final waterPaint = Paint()
      ..color = const Color(0xFF2196F3)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.3;

    switch (pipe.type) {
      case PipeType.source:
        _drawSource(canvas, center, radius, paint, waterPaint);
        break;
      case PipeType.outlet:
        _drawOutlet(canvas, center, radius, paint, waterPaint);
        break;
      case PipeType.straight:
        _drawStraight(canvas, center, radius, paint, waterPaint);
        break;
      case PipeType.corner:
        _drawCorner(canvas, center, radius, paint, waterPaint);
        break;
      case PipeType.tJunction:
        _drawTJunction(canvas, center, radius, paint, waterPaint);
        break;
      case PipeType.cross:
        _drawCross(canvas, center, radius, paint, waterPaint);
        break;
      case PipeType.empty:
        // Draw nothing for empty pipes
        break;
    }
  }

  void _drawSource(Canvas canvas, Offset center, double radius, Paint paint,
      Paint waterPaint) {
    // Draw source tank
    final rect = Rect.fromCenter(
        center: center, width: radius * 1.5, height: radius * 1.5);
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)), paint);

    // Draw outlet pipe
    canvas.drawLine(
      Offset(center.dx + radius * 0.75, center.dy),
      Offset(center.dx + radius * 1.5, center.dy),
      paint,
    );

    // Draw water if connected
    if (pipe.hasWater && waterProgress > 0) {
      final waterRect = Rect.fromCenter(
          center: center,
          width: radius * 1.3 * waterProgress,
          height: radius * 1.3 * waterProgress);
      canvas.drawRRect(
        RRect.fromRectAndRadius(waterRect, const Radius.circular(2)),
        waterPaint..style = PaintingStyle.fill,
      );
    }
  }

  void _drawOutlet(Canvas canvas, Offset center, double radius, Paint paint,
      Paint waterPaint) {
    // Draw outlet tank
    final rect = Rect.fromCenter(
        center: center, width: radius * 1.5, height: radius * 1.5);
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)), paint);

    // Draw inlet pipe
    canvas.drawLine(
      Offset(center.dx - radius * 1.5, center.dy),
      Offset(center.dx - radius * 0.75, center.dy),
      paint,
    );

    // Draw water if connected
    if (pipe.hasWater && waterProgress > 0) {
      final waterRect = Rect.fromCenter(
          center: center,
          width: radius * 1.3 * waterProgress,
          height: radius * 1.3 * waterProgress);
      canvas.drawRRect(
        RRect.fromRectAndRadius(waterRect, const Radius.circular(2)),
        waterPaint..style = PaintingStyle.fill,
      );
    }
  }

  void _drawStraight(Canvas canvas, Offset center, double radius, Paint paint,
      Paint waterPaint) {
    // Draw straight pipe
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy + radius),
      paint,
    );

    // Draw water flow
    if (pipe.hasWater && waterProgress > 0) {
      final waterLength = radius * 2 * waterProgress;
      canvas.drawLine(
        Offset(center.dx, center.dy - waterLength / 2),
        Offset(center.dx, center.dy + waterLength / 2),
        waterPaint,
      );
    }
  }

  void _drawCorner(Canvas canvas, Offset center, double radius, Paint paint,
      Paint waterPaint) {
    // Draw corner pipe
    final path = Path();
    path.moveTo(center.dx, center.dy - radius);
    path.quadraticBezierTo(
      center.dx,
      center.dy,
      center.dx + radius,
      center.dy,
    );
    canvas.drawPath(path, paint);

    // Draw water flow
    if (pipe.hasWater && waterProgress > 0) {
      final waterPath = Path();
      final progress = waterProgress.clamp(0.0, 1.0);

      if (progress <= 0.5) {
        // Water flowing down
        final length = radius * progress * 2;
        waterPath.moveTo(center.dx, center.dy - radius);
        waterPath.lineTo(center.dx, center.dy - radius + length);
      } else {
        // Water turning corner
        final turnProgress = (progress - 0.5) * 2;
        waterPath.moveTo(center.dx, center.dy - radius);
        waterPath.quadraticBezierTo(
          center.dx,
          center.dy,
          center.dx + radius * turnProgress,
          center.dy,
        );
      }
      canvas.drawPath(waterPath, waterPaint);
    }
  }

  void _drawTJunction(Canvas canvas, Offset center, double radius, Paint paint,
      Paint waterPaint) {
    // Draw T-junction pipes
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy + radius),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(center.dx + radius, center.dy),
      paint,
    );

    // Draw water flow
    if (pipe.hasWater && waterProgress > 0) {
      // Main vertical line
      canvas.drawLine(
        Offset(center.dx, center.dy - radius * waterProgress),
        Offset(center.dx, center.dy + radius * waterProgress),
        waterPaint,
      );
      // Horizontal branch
      canvas.drawLine(
        Offset(center.dx, center.dy),
        Offset(center.dx + radius * waterProgress, center.dy),
        waterPaint,
      );
    }
  }

  void _drawCross(Canvas canvas, Offset center, double radius, Paint paint,
      Paint waterPaint) {
    // Draw cross pipes
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy + radius),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx - radius, center.dy),
      Offset(center.dx + radius, center.dy),
      paint,
    );

    // Draw water flow
    if (pipe.hasWater && waterProgress > 0) {
      canvas.drawLine(
        Offset(center.dx, center.dy - radius * waterProgress),
        Offset(center.dx, center.dy + radius * waterProgress),
        waterPaint,
      );
      canvas.drawLine(
        Offset(center.dx - radius * waterProgress, center.dy),
        Offset(center.dx + radius * waterProgress, center.dy),
        waterPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
