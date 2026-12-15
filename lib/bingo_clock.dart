import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_chess_board/flutter_chess_board.dart' show PlayerColor;
import 'bingo_butt.dart';
import 'bingo_game.dart';

class PlayerClock extends StatefulWidget {
  final BingoGame game;
  final PlayerColor side;
  final double height;
  const PlayerClock(this.game, this.side, {super.key, this.height = 36});

  @override
  State<PlayerClock> createState() => _PlayerClockState();
}

class _PlayerClockState extends State<PlayerClock> {
  static const _onMoveColor = BingoTheme.teal;
  static const _panelColor = BingoTheme.surface;
  static const _lowTimeColor = Color(0xFFC73E3E); //Color(0xFFE5484D);

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _fmt(int ms) {
    if (ms < 10000) return (ms / 1000).toStringAsFixed(1);
    final s = (ms / 1000).ceil();
    final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = (s % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$sec' : '$m:$sec';
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.game.getPlayerBySide(widget.side);
    if (p == null) return SizedBox(height: widget.height);   // pregame: nobody seated yet

    final ms = widget.game.remainingMillis(p);
    final active = widget.game.isTicking(p);
    final low = active && ms < 20000;
    final bg = !active ? _panelColor : (low ? _lowTimeColor : _onMoveColor);
    final fg = !active
        ? BingoTheme.textDim
        : (low ? Colors.white : const Color(0xFF0B1F1C));
    final isWhite = widget.side == PlayerColor.white;
    final h = widget.height;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: h,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      color: bg,
      child: Row(
        children: [
          Container(
            width: h * 0.33,
            height: h * 0.33,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isWhite ? Colors.white : Colors.black,
              border: Border.all(color: active ? Colors.black54 : Colors.white54),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: p.user.uName.name),
                if (p.user.ratingLabel.isNotEmpty)
                  TextSpan(text: '  ${p.user.ratingLabel}',
                      style: TextStyle(fontWeight: FontWeight.normal, fontSize: h * 0.36)),
              ]),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontSize: h * 0.42, fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            _fmt(ms),
            style: TextStyle(
              color: fg,
              fontSize: h * 0.55,
              fontWeight: FontWeight.bold,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
