import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_chess_board/flutter_chess_board.dart' as cb;
import 'package:image/image.dart' as img;
import 'bingo_butt.dart';
import 'bingo_game.dart';
import 'bingo_model.dart';
import 'bingo_pgn.dart';
import 'bingo_widget.dart';
import 'save_bytes.dart';

/// Settings key for the GIF speed; also listed on the Settings page.
enum BingoOpt { gifMsPerMove }

/// Opens the export dialog for a replayed game. [bottomWhite] matches the viewer's orientation.
Future<void> showGifExport(BuildContext context, BingoModel model, BingoReplay replay, {bool bottomWhite = true}) {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => _GifExportDialog(model, replay, bottomWhite),
  );
}

class _GifExportDialog extends StatefulWidget {
  final BingoModel model;
  final BingoReplay replay;
  final bool bottomWhite;
  const _GifExportDialog(this.model, this.replay, this.bottomWhite);

  @override
  State<_GifExportDialog> createState() => _GifExportDialogState();
}

enum _Stage { setup, rendering, done }

class _GifExportDialogState extends State<_GifExportDialog> {
  static const double frameW = 640, frameH = 520;
  static const int startHoldMs = 2000, endHoldMs = 3500;
  static const double bonusHoldFactor = 2.5;   // linger on moves that earned a bonus piece

  final _shotKey = GlobalKey();
  final _board = cb.ChessBoardController();
  _Stage _stage = _Stage.setup;
  late double _msPerMove;
  int _frame = 0;
  bool _cancelled = false;
  String? _result;

  BingoReplay get r => widget.replay;

  @override
  void initState() {
    super.initState();
    _msPerMove = (widget.model.getOption(BingoOpt.gifMsPerMove)?.getNum() ?? 800).toDouble();
    _board.loadFen(r.frames.last.fen);
  }

  @override
  void dispose() {
    _board.dispose();
    super.dispose();
  }

  /// How long frame i stays up. Frame 0 is the start position; frame n is after ply n.
  int _delayMs(int i) {
    if (i == 0) return startHoldMs;
    if (i == r.frames.length - 1) return endHoldMs;
    final bonus = r.moves[i - 1].bonus != null;
    return (bonus ? _msPerMove * bonusHoldFactor : _msPerMove).round();
  }

  Future<void> _render() async {
    widget.model.editOption(BingoOpt.gifMsPerMove, _msPerMove.round());
    setState(() => _stage = _Stage.rendering);
    final enc = img.GifEncoder(repeat: 0, samplingFactor: 10, dither: img.DitherKernel.none);
    try {
      for (var i = 0; i < r.frames.length; i++) {
        if (_cancelled || !mounted) return;
        setState(() => _frame = i);
        _board.loadFen(r.frames[i].fen);
        await WidgetsBinding.instance.endOfFrame;                 // let it lay out and paint
        await Future.delayed(Duration(milliseconds: i == 0 ? 300 : 16)); // first frame: piece images load
        final boundary = _shotKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final ui.Image shot = await boundary.toImage(pixelRatio: 1.0);
        final bytes = await shot.toByteData(format: ui.ImageByteFormat.rawRgba);
        final frame = img.Image.fromBytes(
          width: shot.width, height: shot.height, bytes: bytes!.buffer,
          numChannels: 4, order: img.ChannelOrder.rgba,
        );
        shot.dispose();
        final ms = _delayMs(i);
        frame.frameDuration = ms;
        enc.addFrame(frame, duration: (ms / 10).round());           // GIF delays are in hundredths
        await Future.delayed(Duration.zero);                        // keep the UI (and Cancel) responsive
      }
      final gif = enc.finish();
      if (gif == null) throw StateError('No frames encoded');
      final msg = await saveBytes(gif, _fileName(), 'image/gif');
      if (mounted) setState(() { _stage = _Stage.done; _result = msg; });
    } catch (e) {
      if (mounted) setState(() { _stage = _Stage.done; _result = 'Export failed: $e'; });
    }
  }

  String _fileName() {
    String clean(String s) => s.split('@').first.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
    final date = (r.tags['Date'] ?? '').replaceAll('.', '-');
    return 'bingochess_${clean(r.white)}_vs_${clean(r.black)}${date.isEmpty ? '' : '_$date'}.gif';
  }

  @override
  Widget build(BuildContext context) {
    final total = r.frames.length;
    final shown = _stage == _Stage.setup ? total - 1 : _frame;   // setup previews the final position
    final seconds = (startHoldMs + endHoldMs + (total - 2).clamp(0, 9999) * _msPerMove) / 1000;
    return AlertDialog(
      backgroundColor: BingoTheme.bg,
      title: const Text('Export GIF', style: TextStyle(color: BingoTheme.text)),
      content: SizedBox(
        width: frameW,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          FittedBox(                                                // preview, shrunk to fit small windows
            child: RepaintBoundary(
              key: _shotKey,
              child: _GifFrame(r, r.frames[shown], shown, _board, widget.bottomWhite, frameW, frameH),
            ),
          ),
          const SizedBox(height: 14),
          if (_stage == _Stage.setup) ...[
            Row(children: [
              const Text('Speed', style: TextStyle(color: BingoTheme.textDim)),
              Expanded(
                child: Slider(
                  value: _msPerMove, min: 200, max: 3000, divisions: 28,
                  activeColor: BingoTheme.teal,
                  label: '${(_msPerMove / 1000).toStringAsFixed(1)} s',
                  onChanged: (v) => setState(() => _msPerMove = v),
                ),
              ),
              SizedBox(
                width: 140,
                child: Text('${(_msPerMove / 1000).toStringAsFixed(1)} s per move',
                    style: const TextStyle(color: BingoTheme.text)),
              ),
            ]),
            Text('$total frames, about ${seconds.round()} s long. Bonus moves stay up a little longer.',
                style: const TextStyle(color: BingoTheme.textDim, fontSize: 12)),
          ],
          if (_stage == _Stage.rendering) ...[
            LinearProgressIndicator(value: (_frame + 1) / total, color: BingoTheme.teal),
            const SizedBox(height: 6),
            Text('Rendering frame ${_frame + 1} of $total…', style: const TextStyle(color: BingoTheme.textDim)),
          ],
          if (_stage == _Stage.done)
            Text(_result ?? '', style: const TextStyle(color: BingoTheme.text)),
        ]),
      ),
      actions: [
        if (_stage == _Stage.setup)
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        if (_stage == _Stage.setup)
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: BingoTheme.teal),
            onPressed: _render,
            child: const Text('Create GIF'),
          ),
        if (_stage == _Stage.rendering)
          TextButton(
            onPressed: () { _cancelled = true; Navigator.pop(context); },
            child: const Text('Cancel'),
          ),
        if (_stage == _Stage.done)
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: BingoTheme.teal),
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
      ],
    );
  }
}

/// One GIF frame: board with names, both cards, and a caption for the move just played.
class _GifFrame extends StatelessWidget {
  final BingoReplay r;
  final ReplayFrame frame;
  final int index;                      // frame number (0 = start)
  final cb.ChessBoardController board;
  final bool bottomWhite;
  final double w, h;
  const _GifFrame(this.r, this.frame, this.index, this.board, this.bottomWhite, this.w, this.h);

  static const double boardPx = 400, cardPx = 196;

  @override
  Widget build(BuildContext context) {
    Widget nameBar(bool white) => SizedBox(
          height: 24,
          child: Row(children: [
            Text(white ? '○ ${_short(r.white)}' : '● ${_short(r.black)}',
                style: const TextStyle(color: BingoTheme.text, fontSize: 14, fontWeight: FontWeight.w600)),
            const Spacer(),
            Text(frame.clocks[white ? 'w' : 'b'] ?? '', style: const TextStyle(color: BingoTheme.textDim, fontSize: 13)),
          ]),
        );

    Widget card(String side, String name) {
      final squares = frame.cards[side];
      if (squares == null || squares.isEmpty) return const SizedBox();
      return BingoBoardWidget(BingoCard(null, squares, BingoReplay.dimOf(squares), title: _short(name)), size: cardPx);
    }

    final move = index == 0 ? null : r.moves[index - 1];
    final caption = move == null
        ? '${_short(r.white)} vs ${_short(r.black)}'
        : '${(index + 1) ~/ 2}${move.white ? '.' : '...'} ${move.san}';
    final isLast = index == r.frames.length - 1;

    return Material(
      color: BingoTheme.bg,
      child: SizedBox(
        width: w,
        height: h,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: boardPx,
                child: Column(children: [
                  nameBar(!bottomWhite),
                  cb.ChessBoard(
                    controller: board,
                    size: boardPx,
                    boardOrientation: bottomWhite ? cb.PlayerColor.white : cb.PlayerColor.black,
                    lightSquare: BingoTheme.boardLight,
                    darkSquare: BingoTheme.boardDark,
                    boardColor: cb.BoardColor.green,
                    blackPieceColor: Colors.white,
                    onMove: (a, b, c) {},
                    onSquareSelect: (a, b) {},
                  ),
                  nameBar(bottomWhite),
                ]),
              ),
              const Spacer(),
              Column(children: [
                card(bottomWhite ? 'b' : 'w', bottomWhite ? r.black : r.white),
                const SizedBox(height: 10),
                card(bottomWhite ? 'w' : 'b', bottomWhite ? r.white : r.black),
              ]),
            ]),
            const Spacer(),
            Row(children: [
              Text(caption, style: const TextStyle(color: BingoTheme.text, fontSize: 18, fontWeight: FontWeight.bold)),
              if (move?.bonus != null) ...[
                const SizedBox(width: 12),
                Text('★ BINGO! +${move!.bonus}', style: const TextStyle(color: BingoTheme.gold, fontSize: 18, fontWeight: FontWeight.bold)),
              ],
              if (isLast && index > 0) ...[
                const SizedBox(width: 12),
                Text('${r.result}  ${r.tags['Termination'] ?? ''}', style: const TextStyle(color: BingoTheme.teal, fontSize: 16)),
              ],
              const Spacer(),
              const Text('bingochess.com', style: TextStyle(color: BingoTheme.textDim, fontSize: 12)),
            ]),
          ]),
        ),
      ),
    );
  }

  static String _short(String name) => name.split('@').first;
}
