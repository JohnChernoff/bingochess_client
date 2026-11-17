import 'package:flutter/material.dart';
import 'bingo_game.dart'; // wherever BingoCard / BingoSquare live

extension BingoLines on BingoCard {
  /// Index lists of every fully-checked row, column and diagonal.
  List<List<int>> completedLines() {
    if (squares.length != dim * dim) return const [];
    final candidates = <List<int>>[
      for (int r = 0; r < dim; r++) [for (int c = 0; c < dim; c++) r * dim + c],
      for (int c = 0; c < dim; c++) [for (int r = 0; r < dim; r++) r * dim + c],
      [for (int i = 0; i < dim; i++) i * dim + i],
      [for (int i = 0; i < dim; i++) i * dim + (dim - 1 - i)],
    ];
    return candidates.where((line) => line.every((i) => squares[i].isChecked)).toList();
  }
}

class BingoBoardWidget extends StatelessWidget {
  final BingoCard card;
  final double size;
  final bool showHeader;
  final bool compact;

  const BingoBoardWidget(this.card,
      {super.key, this.size = 360, this.showHeader = true, this.compact = false});

  static const _gold = Color(0xFFFFC857);
  static const _goldDark = Color(0xFFE0A526);
  static const _cellDark = Color(0xFF2A2F3A);
  static const _panel = Color(0xFF1B1F27);

  @override
  Widget build(BuildContext context) {
    final lines = card.completedLines();
    final winning = lines.expand((l) => l).toSet();
    final checkedCount = card.getChecked().length;

    return Container(
      width: size,
      padding: EdgeInsets.all(compact ? 8 : 12),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(compact ? 12 : 16),
        // ...border and boxShadow unchanged
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showHeader) _header(checkedCount, lines.length),
          if (showHeader) SizedBox(height: compact ? 6 : 10),
          AspectRatio(
            aspectRatio: 1,
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              itemCount: card.squares.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: card.dim,
                mainAxisSpacing: compact ? 4 : 6,
                crossAxisSpacing: compact ? 4 : 6,
              ),
              itemBuilder: (_, i) => _BingoCell(
                card.squares[i],
                inWinningLine: winning.contains(i),
                compact: compact,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(int checked, int bingos) {
    return Row(
      children: [
        Expanded(
          child: Text(
            card.playerName.name,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.white, fontSize: compact ? 13 : 16, fontWeight: FontWeight.w600),
          ),
        ),
        _chip("$checked/${card.squares.length}", Colors.white24, Colors.white70),
        if (bingos > 0) ...[
          const SizedBox(width: 6),
          _chip(bingos == 1 ? "BINGO!" : "BINGO ×$bingos", _gold, Colors.black87),
        ],
      ],
    );
  }

  Widget _chip(String text, Color bg, Color fg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
    child: Text(text, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.bold)),
  );
}

class _BingoCell extends StatelessWidget {
  final BingoSquare square;
  final bool inWinningLine;
  final bool compact;
  const _BingoCell(this.square, {required this.inWinningLine, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final checked = square.isChecked;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(compact ? 6 : 10),
        gradient: checked
            ? const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [BingoBoardWidget._gold, BingoBoardWidget._goldDark],
        )
            : null,
        color: checked ? null : BingoBoardWidget._cellDark,
        border: Border.all(
          color: inWinningLine ? Colors.white : (checked ? BingoBoardWidget._goldDark : Colors.white12),
          width: inWinningLine ? 2.5 : 1,
        ),
        boxShadow: inWinningLine
            ? [BoxShadow(color: BingoBoardWidget._gold.withOpacity(0.6), blurRadius: 10)]
            : null,
      ),
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        return Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: EdgeInsets.all(w * 0.08),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  square.label,
                  style: TextStyle(
                    fontFamily: "Chess",
                    fontSize: w * 0.42,
                    color: checked ? Colors.black87 : Colors.white,
                  ),
                ),
              ),
            ),
            if (checked && !compact)
              Positioned(
                top: 2,
                right: 2,
                child: Icon(Icons.check_circle, size: w * 0.22, color: Colors.black54),
              ),
          ],
        );
      }),
    );
  }
}
