// Printable bingo cards: asks the server for matched pairs dealt from the lobby's settings,
// lays out one game per page (White's card, a cut line, Black's card) and saves it as a PDF.
// Under modern rules each game can also get spare pairs (what a bingo deals), one page per pair.

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'bingo_butt.dart';
import 'bingo_fields.dart';
import 'bingo_game.dart';
import 'bingo_model.dart';
import 'save_bytes.dart';

/// [config] is the lobby's seek config; [summary] is a plain-ASCII line describing it (printed on each page).
Future<void> showPrintCards(BuildContext context, BingoModel model, Map<String, dynamic> config, String summary) {
  return showDialog(
    context: context,
    builder: (_) => _PrintCardsDialog(model, config, summary),
  );
}

class _PrintCardsDialog extends StatefulWidget {
  final BingoModel model;
  final Map<String, dynamic> config;
  final String summary;
  const _PrintCardsDialog(this.model, this.config, this.summary);

  @override
  State<_PrintCardsDialog> createState() => _PrintCardsDialogState();
}

class _PrintCardsDialogState extends State<_PrintCardsDialog> {
  static const int maxGames = 50;      // the server caps it here too
  static const int maxSpares = 4;      // likewise
  int _games = 4;
  int _spares = 2;                     // per side per game, modern rules only
  bool get _modern => widget.config[BingoFields.bingMate] == false;
  bool _busy = false;
  String? _result;

  Future<void> _make() async {
    setState(() { _busy = true; _result = null; });
    String result;
    try {
      final games = await widget.model.requestPrintCards(widget.config, _games, spares: _modern ? _spares : 0);
      if (games == null) {
        result = "The server didn't send any cards - try again in a moment.";
      } else {
        final bytes = await buildCardsPdf(games, widget.summary);
        result = await saveBytes(bytes, 'bingochess_cards.pdf', 'application/pdf');
      }
    } catch (e) {
      result = "Couldn't make the PDF: $e";
    }
    if (mounted) setState(() { _busy = false; _result = result; });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: BingoTheme.surface,
      title: const Text('Print cards', style: TextStyle(color: BingoTheme.text)),
      content: SizedBox(
        width: 340,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.summary, style: const TextStyle(color: BingoTheme.textDim, fontSize: 13)),
          const SizedBox(height: 16),
          Text('Games: $_games  (one page each, White and Black card)',
              style: const TextStyle(color: BingoTheme.text)),
          Slider(
            value: _games.toDouble(),
            min: 1, max: maxGames.toDouble(), divisions: maxGames - 1,
            label: '$_games',
            onChanged: _busy ? null : (v) => setState(() => _games = v.round()),
          ),
          if (_modern) ...[
            Text('Spare cards: $_spares per player per game',
                style: const TextStyle(color: BingoTheme.text)),
            const Text('A bingo earns a bonus piece and a fresh card; spares print as extra pages after each game.',
                style: TextStyle(color: BingoTheme.textDim, fontSize: 12)),
            Slider(
              value: _spares.toDouble(),
              min: 0, max: maxSpares.toDouble(), divisions: maxSpares,
              label: '$_spares',
              onChanged: _busy ? null : (v) => setState(() => _spares = v.round()),
            ),
          ],
          if (_busy) const LinearProgressIndicator(),
          if (_result != null)
            Text(_result!, style: const TextStyle(color: BingoTheme.textDim, fontSize: 13)),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
        FilledButton(onPressed: _busy ? null : _make, child: const Text('Make PDF')),
      ],
    );
  }
}

/// One page per game (header, White's card, a dashed cut line, Black's card), then one page per spare pair. US Letter.
Future<Uint8List> buildCardsPdf(List<PrintGame> games, String summary) async {
  final chess = pw.Font.ttf(await rootBundle.load('assets/fonts/ChessAlpha2.ttf'));
  final doc = pw.Document(title: 'Bingo Chess cards', author: 'bingochess.com');
  for (int i = 0; i < games.length; i++) {
    final g = games[i];
    final label = 'Game ${i + 1} of ${games.length}';
    _addPage(doc, chess, g.white, g.black, '$label   |   $summary');
    for (final (j, (white, black)) in g.spares.indexed) {
      _addPage(doc, chess, white, black, '$label   |   spare cards ${j + 1} of ${g.spares.length}');
    }
  }
  return doc.save();
}

void _addPage(pw.Document doc, pw.Font chess, BingoCard white, BingoCard black, String subtitle) {
  const cardSize = 290.0;    // points; two cards plus headers fit a Letter page with half-inch margins
  doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.letter,
      margin: const pw.EdgeInsets.all(36),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text('BINGO CHESS', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, letterSpacing: 2)),
          pw.SizedBox(height: 2),
          pw.Text(subtitle,
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
          pw.SizedBox(height: 10),
          _card(white, chess, cardSize),
          pw.SizedBox(height: 10),
          pw.Container(                        // cut line; needs a width, an empty container has none
            width: cardSize + 60,
            decoration: const pw.BoxDecoration(
                border: pw.Border(top: pw.BorderSide(color: PdfColors.grey500, width: 0.75, style: pw.BorderStyle.dashed))),
          ),
          pw.SizedBox(height: 10),
          _card(black, chess, cardSize),
        ],
      ),
  ));
}

pw.Widget _card(BingoCard card, pw.Font chess, double size) {
  final cell = size / card.dim;
  return pw.Column(children: [
    pw.Text(card.title ?? '', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
    pw.SizedBox(height: 4),
    pw.Container(
      decoration: pw.BoxDecoration(border: pw.Border.all(width: 2)),
      child: pw.Column(children: [
        for (int r = 0; r < card.dim; r++)
          pw.Row(mainAxisSize: pw.MainAxisSize.min, children: [
            for (int c = 0; c < card.dim; c++) _cell(card.squares[r * card.dim + c], chess, cell),
          ]),
      ]),
    ),
  ]);
}

pw.Widget _cell(BingoSquare sq, pw.Font chess, double cell) {
  return pw.Container(
    width: cell,
    height: cell,
    decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.75, color: PdfColors.grey700)),
    child: pw.Stack(alignment: pw.Alignment.center, children: [
      pw.Text(sq.label, style: pw.TextStyle(font: chess, fontSize: cell * 0.36)),
      if (sq.reward != null)                   // modern rules: the bonus piece this square can earn
        pw.Positioned(
          right: cell * 0.06,
          bottom: cell * 0.04,
          child: pw.Text(BingoSquare.glyph(sq.reward!),
              style: pw.TextStyle(font: chess, fontSize: cell * 0.2, color: PdfColors.grey600)),
        ),
    ]),
  );
}
