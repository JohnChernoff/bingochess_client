
import 'package:flutter/material.dart';
import 'bingo_game.dart';

class BingoStylePainter extends CustomPainter {
  final BingoStyle style;
  final bool selected;

  BingoStylePainter(this.style, {this.selected = false});

  static const Color background = Color(0xFF17191B);
  static const Color empty = Color(0xFF292D30);
  static const Color requiredColor = Color(0xFF00CDBB);
  static const Color king = Color(0xFF80D92C);
  static const Color grid = Color(0xFF44494C);

  bool isRequired(int x, int y) {
    switch (style) {
      case BingoStyle.simple:
        return false;

      case BingoStyle.all:
        return true;

      case BingoStyle.cross:
        return x == 2 || y == 2;

      case BingoStyle.freeEdge:
        return x > 0 && x < 4 && y > 0 && y < 4;

      case BingoStyle.rings:
        final outerCorner =
            (x == 0 || x == 4) && (y == 0 || y == 4);
        final innerCorner =
            (x == 1 || x == 3) && (y == 1 || y == 3);
        final center = x == 2 && y == 2;

        return outerCorner || innerCorner || center;

      case BingoStyle.blank:
        return false;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    const count = 5;
    const gap = 2.0;
    const padding = 4.0;

    final boardSize = size.width - padding * 2;
    final cellSize = (boardSize - gap * (count - 1)) / count;

    final bgPaint = Paint()..color = background;
    canvas.drawRect(
      Offset.zero & size,
      bgPaint,
    );

    final cellPaint = Paint();
    final gridPaint = Paint()
      ..color = grid
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;

    for (int x = 0; x < count; x++) {
      for (int y = 0; y < count; y++) {
        final rect = Rect.fromLTWH(
          padding + x * (cellSize + gap),
          padding + y * (cellSize + gap),
          cellSize,
          cellSize,
        );

        final isCenter = x == 2 && y == 2;
        final isKing = style == BingoStyle.rings && isCenter;

        cellPaint.color = isKing
            ? king
            : isRequired(x, y)
            ? requiredColor
            : empty;

        canvas.drawRect(rect, cellPaint);
        canvas.drawRect(rect, gridPaint);
      }
    }

    // Subtle outside border
    final borderPaint = Paint()
      ..color = selected ? requiredColor : grid
      ..style = PaintingStyle.stroke
      ..strokeWidth = selected ? 1.8 : 0.8;

    canvas.drawRect(
      Rect.fromLTWH(
        1,
        1,
        size.width - 2,
        size.height - 2,
      ),
      borderPaint,
    );
  }

  @override
  bool shouldRepaint(covariant BingoStylePainter oldDelegate) {
    return style != oldDelegate.style ||
        selected != oldDelegate.selected;
  }
}


class BingoStyleTile extends StatelessWidget {
  final BingoStyle style;
  final bool selected;
  final VoidCallback onTap;

  const BingoStyleTile({
    super.key,
    required this.style,
    required this.selected,
    required this.onTap,
  });

  String get label => switch (style) {
    BingoStyle.simple => 'Simple',
    BingoStyle.cross => 'Cross',
    BingoStyle.freeEdge => 'Free Edge',
    BingoStyle.rings => 'Tournament',
    BingoStyle.all => 'All Pieces',
    BingoStyle.blank => 'Blank',
  };

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? BingoStylePainter.requiredColor
        : Colors.white70;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF20292A)
              : const Color(0xFF151719),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected
                ? BingoStylePainter.requiredColor
                : Colors.white24,
            width: selected ? 1.5 : 0.7,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 76,
              height: 76,
              child: CustomPaint(
                painter: BingoStylePainter(
                  style,
                  selected: selected,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: selected
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget legendItem(Color color, String label) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 5),
      Text(label),
    ],
  );
}


