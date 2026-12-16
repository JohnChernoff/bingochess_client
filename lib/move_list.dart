import 'package:flutter/material.dart';
import 'bingo_butt.dart';
import 'bingo_game.dart';

/// Numbered move list; a move that earned a bonus piece gets a gold ★ and the piece it dropped.
class MoveListWidget extends StatefulWidget {
  final List<MoveEntry> moves;
  final double width, height;
  final int? selected;                 // ply index to highlight (replay)
  final ValueChanged<int>? onTap;      // tap a move to jump there (replay)
  const MoveListWidget(this.moves,
      {super.key, this.width = 500, this.height = 150, this.selected, this.onTap});

  @override
  State<MoveListWidget> createState() => _MoveListWidgetState();
}

class _MoveListWidgetState extends State<MoveListWidget> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(MoveListWidget old) {
    super.didUpdateWidget(old);
    if (widget.moves.length != old.moves.length && widget.selected == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);   // follow the game
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final moves = widget.moves;
    final blackFirst = moves.isNotEmpty && !moves.first.white;
    final rows = <(int, int?, int?)>[];            // move number, white ply index, black ply index
    var i = 0;
    if (blackFirst) rows.add((1, null, i++));
    while (i < moves.length) {
      rows.add((rows.length + 1, i, i + 1 < moves.length ? i + 1 : null));
      i += 2;
    }
    Widget cell(int? ply) {
      if (ply == null) return const Text('…', style: TextStyle(color: BingoTheme.textDim));
      final text = _MoveText(moves[ply], selected: widget.selected == ply);
      if (widget.onTap == null) return text;
      return InkWell(onTap: () => widget.onTap!(ply), child: text);
    }

    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: BingoTheme.surface,
        border: Border.all(color: BingoTheme.border),
        borderRadius: BorderRadius.circular(BingoTheme.radius),
      ),
      child: moves.isEmpty
          ? const Center(child: Text('No moves yet', style: TextStyle(color: BingoTheme.textDim)))
          : ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.symmetric(vertical: 6),
              itemCount: rows.length,
              itemBuilder: (_, r) {
                final (n, w, b) = rows[r];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  child: Row(children: [
                    SizedBox(width: 36, child: Text('$n.', style: const TextStyle(color: BingoTheme.textDim))),
                    Expanded(child: cell(w)),
                    Expanded(child: b == null ? const SizedBox() : cell(b)),
                  ]),
                );
              },
            ),
    );
  }
}

class _MoveText extends StatelessWidget {
  final MoveEntry move;
  final bool selected;
  const _MoveText(this.move, {this.selected = false});

  @override
  Widget build(BuildContext context) {
    final bonus = move.bonus;
    final text = Text.rich(
      TextSpan(
        style: TextStyle(color: selected ? BingoTheme.teal : BingoTheme.text, fontSize: 14,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal),
        children: [
          TextSpan(text: move.san),
          if (bonus != null && bonus.contains('@')) ...[
            const TextSpan(text: '  ★', style: TextStyle(color: BingoTheme.gold)),
            TextSpan(
                text: BingoSquare.glyph(bonus.split('@').first),
                style: const TextStyle(fontFamily: 'Chess', color: BingoTheme.gold)),
            TextSpan(text: bonus.split('@').last, style: const TextStyle(color: BingoTheme.gold, fontSize: 12)),
          ],
        ],
      ),
      overflow: TextOverflow.ellipsis,
    );
    return selected
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
                color: BingoTheme.teal.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)),
            child: text)
        : text;
  }
}
