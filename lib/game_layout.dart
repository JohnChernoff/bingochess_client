import 'dart:math';
import 'package:flutter/material.dart';
import 'package:zugclient/zug_chat.dart';
import 'bingo_butt.dart';

/// Lays out a board, two bingo cards, a move list and a row of controls to fit the space available.
/// Used by the live game and the replay viewer.
///
///   wide   (>= 1050 px): primary card | board + controls | secondary card over the move list
///   medium (>=  700 px): board + controls | scrolling column of cards and moves
///   narrow (<   700 px): one scrolling column: board, controls, primary card, then a
///                        Opponent / Moves toggle for the rest
///
/// Every part is built at the size it's given, so nothing has a hard-coded width.
class GameLayout extends StatefulWidget {
  final Widget Function(double size) board;               // board [size] wide, plus up to [clockH] of bars
  final Widget Function(double width)? primaryCard;       // your card (or the bottom player's, in a replay)
  final Widget Function(double width)? secondaryCard;     // the other card(s); null hides that slot
  final Widget Function(double width, double height) moves;
  final Widget Function(double width) controls;           // buttons under the board
  final String secondaryLabel;
  final ZugChat? chat;

  const GameLayout({
    super.key,
    required this.board,
    required this.moves,
    required this.controls,
    this.primaryCard,
    this.secondaryCard,
    this.secondaryLabel = 'Opponent',
    this.chat
  });

  static const double wideBreak = 1050, mediumBreak = 700;

  @override
  State<GameLayout> createState() => _GameLayoutState();
}

class _GameLayoutState extends State<GameLayout> {
  bool _showMoves = false;          // narrow layout: which of opponent card / moves is showing

  static const double pad = 16, gap = 20;
  static const double controlsH = 96; // room kept under the board for the control rows
  static const double clockH = 72;     // player bars above and below the board

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      final h = c.maxHeight.isFinite ? c.maxHeight : double.infinity;
      if (w >= GameLayout.wideBreak) return _wide(w, h);
      if (w >= GameLayout.mediumBreak) return _medium(w, h);
      return _narrow(w, h);
    });
  }

  /// Largest board that leaves room for the controls, never below a usable minimum.
  double _boardFor(double maxW, double h) {
    final byHeight = h.isFinite ? h - 2 * pad - controlsH - clockH : maxW;
    return max(320, min(maxW, byHeight));
  }

  Widget _boardColumn(double size) => SizedBox(
        width: size,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          widget.board(size),
          const SizedBox(height: 10),
          widget.controls(size),
        ]),
      );

  Widget _wide(double w, double h) {
    final side = (w * 0.22).clamp(260.0, 400.0);
    final size = _boardFor(w - 2 * side - 2 * gap - 2 * pad, h);
    final colH = h.isFinite ? max(h - 2 * pad, size + clockH) : size + clockH + controlsH;

    final left = SizedBox(
      width: side,
      height: colH,
      child: Column(children: [
        if (widget.primaryCard != null) ...[
          widget.primaryCard!(side),
          const SizedBox(height: gap),
        ],
        Expanded(child: widget.chat ?? const SizedBox.shrink()),
      ]),
    );

    final right = SizedBox(
      width: side,
      height: colH,
      child: Column(children: [
        if (widget.secondaryCard != null) ...[
          widget.secondaryCard!(side * 0.8),
          const SizedBox(height: gap),
        ],
        Expanded(
          child: LayoutBuilder(builder: (context, cc) => widget.moves(side, max(120, cc.maxHeight))),
        ),
      ]),
    );

    return _scrollable(Padding(
      padding: const EdgeInsets.all(pad),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          left,
          const SizedBox(width: gap),
          _boardColumn(size),
          const SizedBox(width: gap),
          right,
        ],
      ),
    ));
  }

  Widget _medium(double w, double h) {
    const minSide = 260.0;
    final size = _boardFor(min(w * 0.62, w - minSide - gap - 2 * pad), h);
    final side = w - size - gap - 2 * pad;
    return _scrollable(Padding(
      padding: const EdgeInsets.all(pad),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _boardColumn(size),
          const SizedBox(width: gap),
          SizedBox(
            width: side,
            height: h.isFinite ? h - 2 * pad : null,
            child: SingleChildScrollView(
              child: Column(children: [
                if (widget.primaryCard != null) widget.primaryCard!(side),
                if (widget.secondaryCard != null) ...[
                  const SizedBox(height: gap),
                  widget.secondaryCard!(side * 0.75),
                ],
                const SizedBox(height: gap),
                widget.moves(side, 200),
              ]),
            ),
          ),
        ],
      ),
    ));
  }

  /// Lets a cramped window scroll instead of overflowing (e.g. if the controls wrap onto an extra line).
  Widget _scrollable(Widget child) => SingleChildScrollView(child: child);

  Widget _narrow(double w, double h) {
    final inner = w - 16;
    final size = h.isFinite ? min(inner, max(300.0, h * 0.66 - clockH)) : inner;
    final cardW = min(inner, 480.0);
    final hasSecondary = widget.secondaryCard != null;
    final showMoves = _showMoves || !hasSecondary;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          widget.board(size),
          const SizedBox(height: 8),
          widget.controls(inner),
          const SizedBox(height: 12),
          if (widget.primaryCard != null) widget.primaryCard!(cardW),
          const SizedBox(height: 12),
          if (hasSecondary)
            SegmentedButton<bool>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                backgroundColor: BingoTheme.surface,
                foregroundColor: BingoTheme.textDim,
                selectedBackgroundColor: BingoTheme.teal.withValues(alpha: 0.15),
                selectedForegroundColor: BingoTheme.teal,
                side: const BorderSide(color: BingoTheme.border),
              ),
              segments: [
                ButtonSegment(value: false, label: Text(widget.secondaryLabel)),
                const ButtonSegment(value: true, label: Text('Moves')),
              ],
              selected: {showMoves},
              onSelectionChanged: (s) => setState(() => _showMoves = s.first),
            ),
          const SizedBox(height: 10),
          showMoves ? widget.moves(cardW, 220) : widget.secondaryCard!(cardW),
          const SizedBox(height: 16),
        ]),
      ),
    );
  }
}
