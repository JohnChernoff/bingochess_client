import 'package:flutter/material.dart';
import 'bingo_butt.dart';
import 'bingo_game.dart';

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
  final int? scored;             // bingos scored this game (reward mode); null hides the chip
  final bool onTurn;

  const BingoBoardWidget(this.card,
      {super.key, this.size = 360, this.showHeader = true, this.compact = false, this.scored, this.onTurn = false});

  @override
  Widget build(BuildContext context) {
    final lines = card.completedLines();
    final winning = lines.expand((l) => l).toSet();
    final checkedCount = card.getChecked().length;
    final basePad = compact ? 8.0 : 12.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      width: size,
      padding: EdgeInsets.all(onTurn ? basePad - 1 : basePad),   // offsets the thicker border so the grid doesn't shift
      decoration: BoxDecoration(
        color: BingoTheme.surface,
        border: Border.all(
          color: onTurn ? BingoTheme.teal : BingoTheme.border,
          width: onTurn ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(BingoTheme.radius),
        boxShadow: [
          BoxShadow(
            color: onTurn ? BingoTheme.teal.withValues(alpha: 0.45) : Colors.transparent,
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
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
            card.title ?? card.playerName?.name ?? '?',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: BingoTheme.text,
                fontSize: compact ? 13 : 16,
                fontWeight: FontWeight.w600),
          ),
        ),
        if (scored != null && scored! > 0) ...[
          _chip("★ $scored", BingoTheme.gold, const Color(0xFF1F1A0B)),
          const SizedBox(width: 6),
        ],
        _chip("$checked/${card.squares.length}", BingoTheme.border, BingoTheme.textDim),
        if (bingos > 0) ...[
          const SizedBox(width: 6),
          _chip(bingos == 1 ? "BINGO!" : "BINGO ×$bingos",
              BingoTheme.teal, const Color(0xFF0B1F1C)),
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
        borderRadius: BorderRadius.circular(compact ? 6 : BingoTheme.radius),
        color: checked
            ? BingoTheme.teal.withValues(alpha: inWinningLine ? 0.30 : 0.15)
            : BingoTheme.surfaceHover,
        border: Border.all(
          color: checked ? BingoTheme.teal : BingoTheme.border,
          width: inWinningLine ? 2.5 : (checked ? 1.5 : 1),
        ),
        boxShadow: inWinningLine
            ? [BoxShadow(color: BingoTheme.teal.withValues(alpha: 0.4), blurRadius: 8)]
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
                    color: checked ? BingoTheme.text : BingoTheme.text, //BingoTheme.textDim,
                  ),
                ),
              ),
            ),
            if (checked && !compact)
              Positioned(
                top: 2,
                right: 2,
                child: Icon(Icons.check_circle, size: w * 0.22, color: BingoTheme.teal),
              ),
            if (!checked && square.reward != null)          // what completing a line through here earns
              Positioned(
                bottom: w * 0.03,
                right: w * 0.06,
                child: Text(
                  BingoSquare.glyph(square.reward!),
                  style: TextStyle(
                    fontFamily: "Chess",
                    fontSize: w * (compact ? 0.24 : 0.2),
                    color: BingoTheme.gold.withValues(alpha: 0.85),
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }
}
