import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'game_tile_widget.dart';

// Game tile class
class GameTile {
  int value;
  bool isNew;
  bool isMerged;
  int? mergedFrom1;
  int? mergedFrom2;

  GameTile({
    required this.value,
    this.isNew = false,
    this.isMerged = false,
    this.mergedFrom1,
    this.mergedFrom2,
  });

  GameTile.empty() : this(value: 0);

  bool get isEmpty => value == 0;
  bool get isNotEmpty => value != 0;

  void reset() {
    isNew = false;
    isMerged = false;
    mergedFrom1 = null;
    mergedFrom2 = null;
  }
}

// Game direction enum
enum Direction { up, down, left, right }

class SlidingRushGameScreen extends StatefulWidget {
  const SlidingRushGameScreen({super.key});

  @override
  State<SlidingRushGameScreen> createState() => _SlidingRushGameScreenState();
}

class _SlidingRushGameScreenState extends State<SlidingRushGameScreen>
    with TickerProviderStateMixin {
  static const int gridSize = 4;
  late List<List<GameTile>> grid;
  late AnimationController _moveAnimationController;
  late AnimationController _scaleAnimationController;
  late Animation<double> _scaleAnimation;

  int score = 0;
  int bestScore = 0;
  bool gameOver = false;
  bool hasWon = false;
  bool hasReachedWinTile = false;

  @override
  void initState() {
    super.initState();
    _moveAnimationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scaleAnimationController,
      curve: Curves.elasticOut,
    ));

    _initializeGame();
  }

  @override
  void dispose() {
    _moveAnimationController.dispose();
    _scaleAnimationController.dispose();
    super.dispose();
  }

  void _initializeGame() {
    grid = List.generate(
      gridSize,
      (row) => List.generate(gridSize, (col) => GameTile.empty()),
    );

    score = 0;
    gameOver = false;
    hasWon = false;
    hasReachedWinTile = false;

    _addRandomTile();
    _addRandomTile();

    setState(() {});
  }

  void _addRandomTile() {
    List<int> emptyCells = [];
    for (int row = 0; row < gridSize; row++) {
      for (int col = 0; col < gridSize; col++) {
        if (grid[row][col].isEmpty) {
          emptyCells.add(row * gridSize + col);
        }
      }
    }

    if (emptyCells.isNotEmpty) {
      final random = math.Random();
      final randomIndex = emptyCells[random.nextInt(emptyCells.length)];
      final row = randomIndex ~/ gridSize;
      final col = randomIndex % gridSize;

      grid[row][col] = GameTile(
        value: random.nextInt(10) == 0 ? 4 : 2,
        isNew: true,
      );

      _scaleAnimationController.forward().then((_) {
        _scaleAnimationController.reset();
        grid[row][col].reset();
      });
    }
  }

  bool _canMove() {
    // Check for empty cells
    for (int row = 0; row < gridSize; row++) {
      for (int col = 0; col < gridSize; col++) {
        if (grid[row][col].isEmpty) return true;
      }
    }

    // Check for possible merges
    for (int row = 0; row < gridSize; row++) {
      for (int col = 0; col < gridSize; col++) {
        final currentTile = grid[row][col];

        // Check right
        if (col < gridSize - 1 &&
            grid[row][col + 1].value == currentTile.value) {
          return true;
        }

        // Check down
        if (row < gridSize - 1 &&
            grid[row + 1][col].value == currentTile.value) {
          return true;
        }
      }
    }

    return false;
  }

  bool _makeMove(Direction direction) {
    bool moved = false;

    // Reset all tile states
    for (int row = 0; row < gridSize; row++) {
      for (int col = 0; col < gridSize; col++) {
        grid[row][col].reset();
      }
    }

    switch (direction) {
      case Direction.left:
        moved = _moveLeft();
        break;
      case Direction.right:
        moved = _moveRight();
        break;
      case Direction.up:
        moved = _moveUp();
        break;
      case Direction.down:
        moved = _moveDown();
        break;
    }

    if (moved) {
      _addRandomTile();

      // Check for win condition (2048 tile)
      if (!hasReachedWinTile) {
        for (int row = 0; row < gridSize; row++) {
          for (int col = 0; col < gridSize; col++) {
            if (grid[row][col].value == 2048) {
              hasReachedWinTile = true;
              _showWinDialog();
              break;
            }
          }
        }
      }

      // Check for game over
      if (!_canMove()) {
        gameOver = true;
        _showGameOverDialog();
      }

      // Update best score
      if (score > bestScore) {
        bestScore = score;
      }
    }

    return moved;
  }

  bool _moveLeft() {
    bool moved = false;

    for (int row = 0; row < gridSize; row++) {
      List<GameTile> line = [];

      // Collect non-empty tiles
      for (int col = 0; col < gridSize; col++) {
        if (grid[row][col].isNotEmpty) {
          line.add(grid[row][col]);
        }
      }

      // Merge tiles
      List<GameTile> mergedLine = [];
      int i = 0;
      while (i < line.length) {
        if (i < line.length - 1 && line[i].value == line[i + 1].value) {
          // Merge
          int newValue = line[i].value * 2;
          mergedLine.add(GameTile(
            value: newValue,
            isMerged: true,
            mergedFrom1: line[i].value,
            mergedFrom2: line[i + 1].value,
          ));
          score += newValue;
          i += 2;
        } else {
          mergedLine.add(line[i]);
          i++;
        }
      }

      // Check if row changed
      for (int col = 0; col < gridSize; col++) {
        GameTile newTile =
            col < mergedLine.length ? mergedLine[col] : GameTile.empty();

        if (grid[row][col].value != newTile.value) {
          moved = true;
        }

        grid[row][col] = newTile;
      }
    }

    return moved;
  }

  bool _moveRight() {
    bool moved = false;

    for (int row = 0; row < gridSize; row++) {
      List<GameTile> line = [];

      // Collect non-empty tiles from right to left
      for (int col = gridSize - 1; col >= 0; col--) {
        if (grid[row][col].isNotEmpty) {
          line.add(grid[row][col]);
        }
      }

      // Merge tiles
      List<GameTile> mergedLine = [];
      int i = 0;
      while (i < line.length) {
        if (i < line.length - 1 && line[i].value == line[i + 1].value) {
          // Merge
          int newValue = line[i].value * 2;
          mergedLine.add(GameTile(
            value: newValue,
            isMerged: true,
            mergedFrom1: line[i].value,
            mergedFrom2: line[i + 1].value,
          ));
          score += newValue;
          i += 2;
        } else {
          mergedLine.add(line[i]);
          i++;
        }
      }

      // Fill from right to left
      for (int col = 0; col < gridSize; col++) {
        int rightIndex = gridSize - 1 - col;
        GameTile newTile =
            col < mergedLine.length ? mergedLine[col] : GameTile.empty();

        if (grid[row][rightIndex].value != newTile.value) {
          moved = true;
        }

        grid[row][rightIndex] = newTile;
      }
    }

    return moved;
  }

  bool _moveUp() {
    bool moved = false;

    for (int col = 0; col < gridSize; col++) {
      List<GameTile> line = [];

      // Collect non-empty tiles
      for (int row = 0; row < gridSize; row++) {
        if (grid[row][col].isNotEmpty) {
          line.add(grid[row][col]);
        }
      }

      // Merge tiles
      List<GameTile> mergedLine = [];
      int i = 0;
      while (i < line.length) {
        if (i < line.length - 1 && line[i].value == line[i + 1].value) {
          // Merge
          int newValue = line[i].value * 2;
          mergedLine.add(GameTile(
            value: newValue,
            isMerged: true,
            mergedFrom1: line[i].value,
            mergedFrom2: line[i + 1].value,
          ));
          score += newValue;
          i += 2;
        } else {
          mergedLine.add(line[i]);
          i++;
        }
      }

      // Check if column changed
      for (int row = 0; row < gridSize; row++) {
        GameTile newTile =
            row < mergedLine.length ? mergedLine[row] : GameTile.empty();

        if (grid[row][col].value != newTile.value) {
          moved = true;
        }

        grid[row][col] = newTile;
      }
    }

    return moved;
  }

  bool _moveDown() {
    bool moved = false;

    for (int col = 0; col < gridSize; col++) {
      List<GameTile> line = [];

      // Collect non-empty tiles from bottom to top
      for (int row = gridSize - 1; row >= 0; row--) {
        if (grid[row][col].isNotEmpty) {
          line.add(grid[row][col]);
        }
      }

      // Merge tiles
      List<GameTile> mergedLine = [];
      int i = 0;
      while (i < line.length) {
        if (i < line.length - 1 && line[i].value == line[i + 1].value) {
          // Merge
          int newValue = line[i].value * 2;
          mergedLine.add(GameTile(
            value: newValue,
            isMerged: true,
            mergedFrom1: line[i].value,
            mergedFrom2: line[i + 1].value,
          ));
          score += newValue;
          i += 2;
        } else {
          mergedLine.add(line[i]);
          i++;
        }
      }

      // Fill from bottom to top
      for (int row = 0; row < gridSize; row++) {
        int bottomIndex = gridSize - 1 - row;
        GameTile newTile =
            row < mergedLine.length ? mergedLine[row] : GameTile.empty();

        if (grid[bottomIndex][col].value != newTile.value) {
          moved = true;
        }

        grid[bottomIndex][col] = newTile;
      }
    }

    return moved;
  }

  void _handleSwipe(Direction direction) {
    if (gameOver) return;

    HapticFeedback.lightImpact();

    bool moved = _makeMove(direction);
    if (moved) {
      _moveAnimationController.forward().then((_) {
        _moveAnimationController.reset();
        setState(() {});
      });
    }
  }

  void _showWinDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text(
          '🎉 You Win!',
          style: TextStyle(color: Colors.white, fontSize: 24),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'You reached 2048!',
              style: TextStyle(color: Colors.white70, fontSize: 18),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Score: $score',
              style: const TextStyle(color: Colors.white70, fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    hasWon = true;
                    setState(() {});
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2196F3),
                  ),
                  child: const Text('Keep Going'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _initializeGame();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF666666),
                  ),
                  child: const Text('New Game'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showGameOverDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text(
          '💀 Game Over!',
          style: TextStyle(color: Colors.white, fontSize: 24),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'No more moves available',
              style: TextStyle(color: Colors.white70, fontSize: 18),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Final Score: $score',
              style: const TextStyle(color: Colors.white70, fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _initializeGame();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2196F3),
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Sliding Rush',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _initializeGame,
          ),
        ],
      ),
      body: GestureDetector(
        onPanEnd: (details) {
          final velocity = details.velocity.pixelsPerSecond;
          final dx = velocity.dx.abs();
          final dy = velocity.dy.abs();

          if (dx > dy && dx > 200) {
            // Horizontal swipe
            if (velocity.dx > 0) {
              _handleSwipe(Direction.right);
            } else {
              _handleSwipe(Direction.left);
            }
          } else if (dy > dx && dy > 200) {
            // Vertical swipe
            if (velocity.dy > 0) {
              _handleSwipe(Direction.down);
            } else {
              _handleSwipe(Direction.up);
            }
          }
        },
        child: Column(
          children: [
            // Score section
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildScoreCard('SCORE', score),
                  _buildScoreCard('BEST', bestScore),
                ],
              ),
            ),

            // Game grid
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1.0,
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A1A),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withOpacity(0.1)),
                    ),
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: gridSize,
                        childAspectRatio: 1.0,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: gridSize * gridSize,
                      itemBuilder: (context, index) {
                        final row = index ~/ gridSize;
                        final col = index % gridSize;
                        return GameTileWidget(
                          tile: grid[row][col],
                          scaleAnimation: _scaleAnimation,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),

            // Instructions
            Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  if (gameOver)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.withOpacity(0.3)),
                      ),
                      child: const Text(
                        'Game Over! No more moves available.',
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    )
                  else if (hasWon)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                        border:
                            Border.all(color: Colors.green.withOpacity(0.3)),
                      ),
                      child: const Text(
                        '🎉 You won! Keep going to reach higher scores!',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    const Text(
                      'Swipe to move tiles. When two tiles with the same number touch, they merge into one!',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    'Goal: Reach the 2048 tile to win!',
                    style: TextStyle(
                      color: Colors.blue,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreCard(String label, int value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value.toString(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
