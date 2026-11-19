import 'package:flutter/material.dart';
import 'package:zugclient/zug_app.dart';
import 'package:zugclient/zug_model.dart';

/// A self-contained "How to Play" page for BingoChess.
class HelpPage extends StatelessWidget {
  final ZugModel model;
  const HelpPage(this.model,{super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData( //Theme.of(context);
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.greenAccent, brightness: Brightness.dark),
      useMaterial3: true,
    );
    return Theme(data: theme, child: Scaffold(
      appBar: AppBar(title: Row(children: [
        const Text('How to Play'),
        const SizedBox(width: 12),
        ElevatedButton(
          onPressed: () => model.gotoPage(PageType.lobby),
          child: const Text("Return to Lobby")),
      ])),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'BingoChess',
                  style: theme.textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Chess and Bingo, together at last. Play a game of chess against either another player (via the seek button), '
                      'or stockfish (via the demo button).  While doing so, you can also race to complete a line on your bingo card.',
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                const _SectionCard(
                  icon: Icons.grid_on,
                  title: 'Your bingo card',
                  children: [
                    Text(
                      'Each game you get a bingo card. Every square shows a chess '
                          'coordinate and, sometimes, a piece.',
                    ),
                    SizedBox(height: 12),
                    _LegendRow(
                      sample: _BingoCell(coord: 'e4'),
                      text: 'Coordinate only: move any piece to this square.',
                    ),
                    SizedBox(height: 8),
                    _LegendRow(
                      sample: _BingoCell(coord: 'f3', piece: '♞'),
                      text: 'Coordinate + piece: you must move that kind of '
                          'piece to this square.',
                    ),
                    SizedBox(height: 8),
                    _LegendRow(
                      sample: _BingoCell(coord: 'd4', checked: true),
                      text: 'Checked: you have already hit this square.',
                    ),
                  ],
                ),
                const _SectionCard(
                  icon: Icons.checklist,
                  title: 'How to play',
                  children: [
                    _Step(1, 'Play chess as usual.'),
                    _Step(2,
                        'When one of your moves lands on a bingo square (with '
                            'the right piece, if one is shown), that square is checked.'),
                    _Step(3, 'Keep playing and check off more squares.'),
                  ],
                ),
                const _SectionCard(
                  icon: Icons.emoji_events,
                  title: 'How to win',
                  children: [
                    _WinRow(
                      icon: Icons.view_week,
                      title: 'Bingo',
                      text: 'Check five squares in a line: across, down, or '
                          'diagonally.',
                    ),
                    _WinRow(
                      icon: Icons.sports_score,
                      title: 'Checkmate',
                      text: 'Checkmate your opponent, just like regular chess.',
                    ),
                    _WinRow(
                      icon: Icons.flag,
                      title: 'Resignation',
                      text: 'If your opponent resigns, you win.',
                    ),
                  ],
                ),
                const _SectionCard(
                  icon: Icons.lightbulb_outline,
                  title: 'Good to know',
                  children: [
                    _WinRow(
                      icon: Icons.call_made,
                      title: 'Captures count',
                      text: 'Capturing a piece on a bingo square checks it, '
                          'just like a quiet move.',
                    ),
                    _WinRow(
                      icon: Icons.lock_outline,
                      title: 'Checked stays checked',
                      text: 'Once you hit a square it stays checked, even if '
                          'your piece moves away later.',
                    ),
                    _WinRow(
                      icon: Icons.filter_1,
                      title: 'One hit is enough',
                      text: 'Each square only needs to be hit once.',
                    ),
                  ],
                ),
                const _SectionCard(
                  icon: Icons.visibility,
                  title: 'Example',
                  children: [
                    Text(
                      'The middle row is complete: five checked squares in a '
                          'line. That is a bingo! Columns and diagonals work too.',
                    ),
                    SizedBox(height: 12),
                    _DemoBoard(),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ));
  }
}

// ---------------------------------------------------------------------------
// Building blocks
// ---------------------------------------------------------------------------

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> children;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(title, style: theme.textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final int number;
  final String text;
  const _Step(this.number, this.text);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: scheme.primary,
            child: Text(
              '$number',
              style: TextStyle(fontSize: 12, color: scheme.onPrimary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _WinRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  const _WinRow({required this.icon, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(text),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final Widget sample;
  final String text;
  const _LegendRow({required this.sample, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 56, height: 56, child: sample),
        const SizedBox(width: 12),
        Expanded(child: Text(text)),
      ],
    );
  }
}

/// A single bingo square: coordinate, optional piece glyph, optional check.
class _BingoCell extends StatelessWidget {
  final String coord;
  final String? piece;
  final bool checked;

  const _BingoCell({required this.coord, this.piece, this.checked = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = checked ? scheme.primaryContainer : scheme.surfaceContainerHighest;
    final fg = checked ? scheme.onPrimaryContainer : scheme.onSurface;
    return Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: checked ? scheme.primary : scheme.outlineVariant,
        ),
      ),
      child: Stack(
        children: [
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (piece != null)
                    Text(piece!, style: TextStyle(fontSize: 22, color: fg)),
                  Text(
                    coord,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (checked)
            Positioned(
              top: 2,
              right: 2,
              child: Icon(Icons.check_circle, size: 14, color: scheme.primary),
            ),
        ],
      ),
    );
  }
}

/// A 5x5 sample board with the middle row completed.
class _DemoBoard extends StatelessWidget {
  const _DemoBoard();

  static const List<_BingoCell> _cells = [
    // Row 1
    _BingoCell(coord: 'c4'),
    _BingoCell(coord: 'f3', piece: '♞'),
    _BingoCell(coord: 'e5'),
    _BingoCell(coord: 'b5', piece: '♝'),
    _BingoCell(coord: 'h4'),
    // Row 2
    _BingoCell(coord: 'd2'),
    _BingoCell(coord: 'g5', piece: '♝'),
    _BingoCell(coord: 'c6'),
    _BingoCell(coord: 'a3', piece: '♜'),
    _BingoCell(coord: 'f6'),
    // Row 3 (complete)
    _BingoCell(coord: 'e4', checked: true),
    _BingoCell(coord: 'f3', piece: '♞', checked: true),
    _BingoCell(coord: 'd4', checked: true),
    _BingoCell(coord: 'c3', piece: '♟', checked: true),
    _BingoCell(coord: 'g2', checked: true),
    // Row 4
    _BingoCell(coord: 'b1', piece: '♞'),
    _BingoCell(coord: 'h5'),
    _BingoCell(coord: 'd3'),
    _BingoCell(coord: 'e2', piece: '♛'),
    _BingoCell(coord: 'a5'),
    // Row 5
    _BingoCell(coord: 'c5'),
    _BingoCell(coord: 'g4', piece: '♟'),
    _BingoCell(coord: 'f1'),
    _BingoCell(coord: 'h3', piece: '♜'),
    _BingoCell(coord: 'b4'),
  ];

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: GridView.count(
        crossAxisCount: 5,
        physics: const NeverScrollableScrollPhysics(),
        children: _cells,
      ),
    );
  }
}
