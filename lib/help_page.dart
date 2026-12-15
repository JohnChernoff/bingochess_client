import 'package:flutter/material.dart';
import 'package:zugclient/zug_app.dart';
import 'package:zugclient/zug_model.dart';
import 'bingo_butt.dart'; // BingoTheme, BingoButton

/// "How to Play" page, styled to match the lobby.
class HelpPage extends StatelessWidget {
  final ZugModel model;
  const HelpPage(this.model, {super.key});

  @override
  Widget build(BuildContext context) {
    final backButton = BingoButton(
      'Lobby',
      icon: Icons.arrow_back,
      width: 140,
      height: 40,
      onTap: () => model.gotoPage(PageType.lobby),
    );

    return Scaffold(
      backgroundColor: BingoTheme.bg,
      body: SafeArea(
        child: DefaultTextStyle.merge(
          style: const TextStyle(
              color: BingoTheme.text, fontSize: 14, height: 1.4),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Align(alignment: Alignment.centerLeft, child: backButton),
                  const SizedBox(height: 16),
                  const _HelpHeader('How to Play'),
                  const SizedBox(height: 20),
                  const Text(
                    'Chess and Bingo, together at last. Play a game of chess '
                        'against either another player (via the seek button), '
                        'or stockfish (via the demo button). While doing so, you '
                        'can also race to complete a line on your bingo card.',
                    style: TextStyle(fontSize: 15, height: 1.5),
                  ),
                  const SizedBox(height: 20),
                  const _SectionCard(
                    icon: Icons.grid_on,
                    title: 'Your bingo card',
                    children: [
                      Text(
                        'Each game you get a bingo card. Every square shows a '
                            'chess coordinate and, sometimes, a piece.',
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
                      _Step('Play chess as usual.'),
                      _Step('When one of your moves lands on a bingo square '
                              '(with the right piece, if one is shown), that '
                              'square is checked.'),
                      _Step('Keep playing and check off more squares.'),
                      _InfoRow(
                        icon: _MiniBingoIcon(),
                        title: 'Bingo = bonus piece',
                        text: 'Check five squares in a line (across, down, or '
                            'diagonally) and you win the piece shown in the corner '
                            'of the square that finished it. It appears on the '
                            'square your piece just left, and you get a fresh card.',
                      ),
                    ],
                  ),
                  const _SectionCard(
                    icon: Icons.emoji_events,
                    title: 'How to win',
                    children: [
                      _InfoRow(
                        icon: Text('♚',
                            style: TextStyle(fontSize: 22, height: 1, color: BingoTheme.textDim)),
                        title: 'Checkmate',
                        text: 'Checkmate your opponent, just like regular chess.',
                      ),
                      _InfoRow(
                        icon: Icon(Icons.flag, size: 22, color: BingoTheme.textDim),
                        title: 'Resignation',
                        text: 'If your opponent resigns, you win.',
                      ),
                    ],
                  ),
                  const _SectionCard(
                    icon: Icons.lightbulb_outline,
                    title: 'Good to know',
                    children: [
                      _InfoRow(
                        icon: Icon(Icons.call_made, size: 22, color: BingoTheme.textDim),
                        title: 'Captures count',
                        text: 'Capturing a piece on a bingo square checks it, '
                            'just like a quiet move.',
                      ),
                      _InfoRow(
                        icon: Icon(Icons.lock_outline, size: 22, color: BingoTheme.textDim),
                        title: 'Checked stays checked',
                        text: 'Once you hit a square it stays checked, even '
                            'if your piece moves away later.',
                      ),
                      _InfoRow(
                        icon: Icon(Icons.filter_1, size: 22, color: BingoTheme.textDim),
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
                        'The middle row is complete: five checked squares in '
                            'a line. That is a bingo! Columns and diagonals work '
                            'too.',
                      ),
                      SizedBox(height: 12),
                      _DemoBoard(),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Center(child: backButton),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Building blocks
// ---------------------------------------------------------------------------

/// Slab-serif page title with the same diamond rule as the lobby wordmark.
class _HelpHeader extends StatelessWidget {
  final String title;
  const _HelpHeader(this.title);

  @override
  Widget build(BuildContext context) {
    final rule = Expanded(child: Container(height: 1, color: BingoTheme.border));
    return Column(
      children: [
        Text(
          title.toUpperCase(),
          style: BingoTheme.slab(size: 28).copyWith(letterSpacing: 3.4),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            rule,
            const SizedBox(width: 10),
            Transform.rotate(
              angle: 0.7854,
              child: Container(width: 7, height: 7, color: BingoTheme.teal),
            ),
            const SizedBox(width: 10),
            rule,
          ],
        ),
      ],
    );
  }
}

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
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BingoTheme.surface,
        border: Border.all(color: BingoTheme.border),
        borderRadius: BorderRadius.circular(BingoTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: BingoTheme.teal),
              const SizedBox(width: 10),
              Text(title.toUpperCase(),
                  style: BingoTheme.slab(size: 15)
                      .copyWith(letterSpacing: 1.8)),
            ],
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: BingoTheme.border),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final String text;
  const _Step(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            height: 20, // roughly one line of body text
            child: Center(
              child: Transform.rotate(
                angle: 0.7854,
                child: Container(
                    width: 7, height: 7, color: BingoTheme.teal),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final Widget icon;
  final String title;
  final String text;
  const _InfoRow({required this.icon, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 22, height: 22, child: Center(child: icon)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(text, style: const TextStyle(color: BingoTheme.textDim)),
              ],
            ),
          ),
        ],
      ),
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
    return Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: checked
            ? BingoTheme.teal.withValues(alpha: 0.15)
            : BingoTheme.bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: checked ? BingoTheme.teal : BingoTheme.border,
          width: checked ? 1.5 : 1,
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
                    Text(piece!,
                        style: const TextStyle(
                            fontSize: 22, color: BingoTheme.text)),
                  Text(
                    coord,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: checked ? BingoTheme.text : BingoTheme.textDim,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (checked)
            const Positioned(
              top: 2,
              right: 2,
              child: Icon(Icons.check_circle, size: 14, color: BingoTheme.teal),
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

class _MiniBingoIcon extends StatelessWidget {
  const _MiniBingoIcon();

  @override
  Widget build(BuildContext context) {
    Widget cell(bool on) => Container(
      width: 5,
      height: 5,
      margin: const EdgeInsets.all(1),
      decoration: BoxDecoration(
        color: on ? BingoTheme.teal : BingoTheme.border,
        borderRadius: BorderRadius.circular(1),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final r in [false, true, false])
          Row(mainAxisSize: MainAxisSize.min,
              children: [cell(r), cell(r), cell(r)]),
      ],
    );
  }
}
