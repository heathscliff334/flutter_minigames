import 'package:flutter/material.dart';
import 'sliding_rush_game.dart';

class GameTileWidget extends StatefulWidget {
  final GameTile tile;
  final Animation<double> scaleAnimation;

  const GameTileWidget({
    super.key,
    required this.tile,
    required this.scaleAnimation,
  });

  @override
  State<GameTileWidget> createState() => _GameTileWidgetState();
}

class _GameTileWidgetState extends State<GameTileWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _mergeAnimationController;
  late Animation<double> _mergeScaleAnimation;

  @override
  void initState() {
    super.initState();
    _mergeAnimationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _mergeScaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _mergeAnimationController,
      curve: Curves.elasticOut,
    ));
  }

  @override
  void didUpdateWidget(GameTileWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Trigger merge animation if tile was merged
    if (widget.tile.isMerged && !oldWidget.tile.isMerged) {
      _mergeAnimationController.forward().then((_) {
        _mergeAnimationController.reverse();
      });
    }
  }

  @override
  void dispose() {
    _mergeAnimationController.dispose();
    super.dispose();
  }

  Color _getTileColor(int value) {
    switch (value) {
      case 2:
        return const Color(0xFFEEE4DA);
      case 4:
        return const Color(0xFFEDE0C8);
      case 8:
        return const Color(0xFFF2B179);
      case 16:
        return const Color(0xFFF59563);
      case 32:
        return const Color(0xFFF67C5F);
      case 64:
        return const Color(0xFFF65E3B);
      case 128:
        return const Color(0xFFEDCF72);
      case 256:
        return const Color(0xFFEDCC61);
      case 512:
        return const Color(0xFFEDC850);
      case 1024:
        return const Color(0xFFEDC53F);
      case 2048:
        return const Color(0xFFEDC22E);
      default:
        if (value > 2048) {
          return const Color(0xFF3C3A32);
        }
        return const Color(0xFFCDC1B4);
    }
  }

  Color _getTextColor(int value) {
    if (value <= 4) {
      return const Color(0xFF776E65);
    }
    return Colors.white;
  }

  double _getFontSize(int value) {
    if (value < 100) {
      return 32.0;
    } else if (value < 1000) {
      return 28.0;
    } else if (value < 10000) {
      return 24.0;
    } else {
      return 20.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tile.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFF205A3D).withOpacity(0.3),
          borderRadius: BorderRadius.circular(8),
        ),
      );
    }

    Widget tileContent = AnimatedBuilder(
      animation:
          Listenable.merge([_mergeScaleAnimation, widget.scaleAnimation]),
      builder: (context, child) {
        double scale = 1.0;

        if (widget.tile.isNew) {
          scale = widget.scaleAnimation.value;
        } else if (widget.tile.isMerged) {
          scale = _mergeScaleAnimation.value;
        }

        return Transform.scale(
          scale: scale,
          child: Container(
            decoration: BoxDecoration(
              color: _getTileColor(widget.tile.value),
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: Text(
                widget.tile.value.toString(),
                style: TextStyle(
                  fontSize: _getFontSize(widget.tile.value),
                  fontWeight: FontWeight.bold,
                  color: _getTextColor(widget.tile.value),
                ),
              ),
            ),
          ),
        );
      },
    );

    // Add special glow effect for 2048 tile
    if (widget.tile.value == 2048) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFEDC22E).withOpacity(0.6),
              blurRadius: 12,
              spreadRadius: 2,
            ),
          ],
        ),
        child: tileContent,
      );
    }

    // Add special effects for high value tiles
    if (widget.tile.value >= 512) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: _getTileColor(widget.tile.value).withOpacity(0.4),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
        child: tileContent,
      );
    }

    return tileContent;
  }
}

// Helper widget for showing merge animations
class MergeTileWidget extends StatefulWidget {
  final int fromValue1;
  final int fromValue2;
  final int toValue;
  final VoidCallback onComplete;

  const MergeTileWidget({
    super.key,
    required this.fromValue1,
    required this.fromValue2,
    required this.toValue,
    required this.onComplete,
  });

  @override
  State<MergeTileWidget> createState() => _MergeTileWidgetState();
}

class _MergeTileWidgetState extends State<MergeTileWidget>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.3,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
    ));

    _opacityAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.5, 1.0, curve: Curves.easeIn),
    ));

    _controller.forward().then((_) => widget.onComplete());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Opacity(
            opacity: _opacityAnimation.value,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFEDC22E),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  '+${widget.toValue - widget.fromValue1}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
