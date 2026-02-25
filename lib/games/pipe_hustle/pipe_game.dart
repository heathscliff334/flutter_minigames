import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'pipe_widget.dart';

// Pipe types enum
enum PipeType {
  straight,
  corner,
  tJunction,
  cross,
  source,
  outlet,
  empty,
}

// Direction enum for pipe connections
enum Direction { north, east, south, west }

// Pipe class representing each game piece
class Pipe {
  final PipeType type;
  final Set<Direction> connections;
  int rotation; // 0, 1, 2, 3 (90-degree increments)
  bool isConnected;
  bool hasWater;
  final bool isFixed; // Source and outlet pipes can't be rotated

  Pipe({
    required this.type,
    required this.connections,
    this.rotation = 0,
    this.isConnected = false,
    this.hasWater = false,
    this.isFixed = false,
  });

  // Get actual connections after rotation
  Set<Direction> get rotatedConnections {
    return connections.map((dir) {
      int dirIndex = Direction.values.indexOf(dir);
      int newIndex = (dirIndex + rotation) % 4;
      return Direction.values[newIndex];
    }).toSet();
  }

  // Check if pipe connects in a specific direction
  bool connectsTo(Direction direction) {
    return rotatedConnections.contains(direction);
  }

  // Rotate pipe clockwise
  void rotate() {
    if (!isFixed) {
      rotation = (rotation + 1) % 4;
    }
  }

  // Create different pipe types
  static Pipe straight() => Pipe(
        type: PipeType.straight,
        connections: {Direction.north, Direction.south},
      );

  static Pipe corner() => Pipe(
        type: PipeType.corner,
        connections: {Direction.north, Direction.east},
      );

  static Pipe tJunction() => Pipe(
        type: PipeType.tJunction,
        connections: {Direction.north, Direction.east, Direction.south},
      );

  static Pipe cross() => Pipe(
        type: PipeType.cross,
        connections: {
          Direction.north,
          Direction.east,
          Direction.south,
          Direction.west
        },
      );

  static Pipe source() => Pipe(
        type: PipeType.source,
        connections: {Direction.east},
        isFixed: true,
      );

  static Pipe outlet() => Pipe(
        type: PipeType.outlet,
        connections: {Direction.west},
        isFixed: true,
      );

  static Pipe empty() => Pipe(
        type: PipeType.empty,
        connections: {},
        isFixed: true,
      );
}

class PipeGameScreen extends StatefulWidget {
  const PipeGameScreen({super.key});

  @override
  State<PipeGameScreen> createState() => _PipeGameScreenState();
}

class _PipeGameScreenState extends State<PipeGameScreen>
    with TickerProviderStateMixin {
  static const int gridSize = 6;
  late List<List<Pipe>> grid;
  late AnimationController _waterAnimationController;
  late AnimationController _rotationController;
  late Animation<double> _waterAnimation;

  int sourceRow = 2;
  int sourceCol = 0;
  int outletRow = 2;
  int outletCol = 5;

  bool gameWon = false;
  int moves = 0;
  int level = 1;

  @override
  void initState() {
    super.initState();
    _waterAnimationController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    _rotationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _waterAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _waterAnimationController, curve: Curves.easeInOut),
    );

    initializeLevel();
  }

  @override
  void dispose() {
    _waterAnimationController.dispose();
    _rotationController.dispose();
    super.dispose();
  }

  void initializeLevel() {
    grid = List.generate(
      gridSize,
      (row) => List.generate(gridSize, (col) {
        if (row == sourceRow && col == sourceCol) {
          return Pipe.source();
        } else if (row == outletRow && col == outletCol) {
          return Pipe.outlet();
        } else {
          return _generateRandomPipe();
        }
      }),
    );

    // Randomize initial rotations
    for (int row = 0; row < gridSize; row++) {
      for (int col = 0; col < gridSize; col++) {
        if (!grid[row][col].isFixed) {
          grid[row][col].rotation = math.Random().nextInt(4);
        }
      }
    }

    gameWon = false;
    moves = 0;
    _updateConnections();
  }

  Pipe _generateRandomPipe() {
    final random = math.Random();
    final pipeTypes = [
      PipeType.straight,
      PipeType.corner,
      PipeType.tJunction,
      PipeType.cross,
      PipeType.empty,
    ];

    final type = pipeTypes[random.nextInt(pipeTypes.length)];

    switch (type) {
      case PipeType.straight:
        return Pipe.straight();
      case PipeType.corner:
        return Pipe.corner();
      case PipeType.tJunction:
        return Pipe.tJunction();
      case PipeType.cross:
        return Pipe.cross();
      case PipeType.empty:
        return Pipe.empty();
      default:
        return Pipe.straight();
    }
  }

  void _rotatePipe(int row, int col) {
    if (grid[row][col].isFixed) return;

    setState(() {
      grid[row][col].rotate();
      moves++;
    });

    HapticFeedback.lightImpact();
    _rotationController.forward().then((_) => _rotationController.reset());

    _updateConnections();
  }

  void _updateConnections() {
    // Reset all connections and water
    for (int row = 0; row < gridSize; row++) {
      for (int col = 0; col < gridSize; col++) {
        grid[row][col].isConnected = false;
        grid[row][col].hasWater = false;
      }
    }

    // Find all connected pipes using flood fill from source
    Set<String> visited = {};
    _floodFill(sourceRow, sourceCol, visited);

    // Check if outlet is connected
    if (grid[outletRow][outletCol].isConnected) {
      _animateWater();
      if (!gameWon) {
        setState(() {
          gameWon = true;
        });
        _showWinDialog();
      }
    }
  }

  void _floodFill(int row, int col, Set<String> visited) {
    String key = '$row,$col';
    if (visited.contains(key) ||
        row < 0 ||
        row >= gridSize ||
        col < 0 ||
        col >= gridSize) {
      return;
    }

    visited.add(key);
    grid[row][col].isConnected = true;

    final currentPipe = grid[row][col];
    final directions = [
      Direction.north,
      Direction.east,
      Direction.south,
      Direction.west,
    ];

    final offsets = [
      [-1, 0], // north
      [0, 1], // east
      [1, 0], // south
      [0, -1], // west
    ];

    for (int i = 0; i < directions.length; i++) {
      final direction = directions[i];
      final oppositeDirection = Direction.values[(i + 2) % 4];

      if (currentPipe.connectsTo(direction)) {
        final newRow = row + offsets[i][0];
        final newCol = col + offsets[i][1];

        if (newRow >= 0 &&
            newRow < gridSize &&
            newCol >= 0 &&
            newCol < gridSize) {
          final neighborPipe = grid[newRow][newCol];

          if (neighborPipe.connectsTo(oppositeDirection)) {
            _floodFill(newRow, newCol, visited);
          }
        }
      }
    }
  }

  void _animateWater() {
    _waterAnimationController.forward().then((_) {
      // Set water flags for connected pipes
      for (int row = 0; row < gridSize; row++) {
        for (int col = 0; col < gridSize; col++) {
          if (grid[row][col].isConnected) {
            grid[row][col].hasWater = true;
          }
        }
      }
      setState(() {});
    });
  }

  void _showWinDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text(
          '🎉 Level Complete!',
          style: TextStyle(color: Colors.white, fontSize: 24),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Moves: $moves',
              style: const TextStyle(color: Colors.white70, fontSize: 18),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _nextLevel();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2196F3),
                  ),
                  child: const Text('Next Level'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _restartLevel();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF666666),
                  ),
                  child: const Text('Restart'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _nextLevel() {
    setState(() {
      level++;
      _waterAnimationController.reset();
    });
    initializeLevel();
  }

  void _restartLevel() {
    setState(() {
      _waterAnimationController.reset();
    });
    initializeLevel();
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
          'Pipe Hustle',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _restartLevel,
          ),
        ],
      ),
      body: Column(
        children: [
          // Game stats
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatCard('Level', level.toString()),
                _buildStatCard('Moves', moves.toString()),
                _buildStatCard('Status', gameWon ? 'Won!' : 'Playing'),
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
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A1A),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: GridView.builder(
                    padding: const EdgeInsets.all(8),
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: gridSize,
                      childAspectRatio: 1.0,
                      crossAxisSpacing: 4,
                      mainAxisSpacing: 4,
                    ),
                    itemCount: gridSize * gridSize,
                    itemBuilder: (context, index) {
                      final row = index ~/ gridSize;
                      final col = index % gridSize;
                      return PipeWidget(
                        pipe: grid[row][col],
                        onTap: () => _rotatePipe(row, col),
                        waterAnimation: _waterAnimation,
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
            child: Text(
              'Tap pipes to rotate them and connect the source to the outlet!',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
