import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zugclient/zug_app.dart';
import 'package:zugclient/zug_model.dart';
import 'bingo_butt.dart'; // BingoTheme, BingoButton

/// "How to Play" page, styled to match the lobby.
class HelpPage extends StatelessWidget {
  final ZugModel model;
  const HelpPage(this.model, {super.key});

  /// Drop the infographic here (any size; it's scaled to the column width).
  static const infographic = 'assets/images/bingo_demo.gif';
  static final Uri discordUrl = Uri.parse('https://discord.gg/pePjSnnsb');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BingoTheme.bg,
      body: SafeArea(
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: BingoTheme.text, fontSize: 15, height: 1.5),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: BingoButton('Lobby', icon: Icons.arrow_back, width: 140, height: 40,
                        onTap: () => model.gotoPage(PageType.lobby)),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: Text('HOW TO PLAY',
                        style: BingoTheme.slab(size: 28).copyWith(letterSpacing: 3)),
                  ),
                  const SizedBox(height: 24),

                  const _Para('Bingo Chess is, simply put, the greatest thing to happen to chess players since the '
                      'invention of the hot pocket. The idea is simple - you have a bingo card with chess '
                      'squares on it. Move to a square on your card and you check that square off your card. '
                      'Get five in a row and you get a bingo.'),

                  const _Infographic(infographic),

                  const _Para.rich([
                    TextSpan(text: 'In '),
                    TextSpan(text: '"classic"', style: TextStyle(fontWeight: FontWeight.bold)),
                    TextSpan(text: ' bingochess, getting a bingo immediately wins the game. In '),
                    TextSpan(text: '"modern"', style: TextStyle(fontWeight: FontWeight.bold, color: BingoTheme.gold)),
                    TextSpan(text: ' bingochess, however, you instead gain a piece (indicated by the square you '
                        'moved to) that automatically appears on the vacated square of the piece you just moved.'),
                  ]),

                  const _Para('There are several different starting configurations currently - it is recommended '
                      'to start with the simplest and then try the fancy ones where you have to move a specific '
                      'piece to a square in order to check it off your card.'),

                  const _Para('Especially fun right now is trying to beat BingoBot (a close cousin of Stockfish), '
                      'who is blithefully unaware of the rules of bingo chess and simply makes the best pure chess '
                      'move it can, which, as it turns out, can be a surprisingly effective strategy.'),

                  const _Para('You can also seek for a game or challenge your friends.'),

                  Container(
                    margin: const EdgeInsets.only(top: 8, bottom: 20),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: BingoTheme.surface,
                      border: Border.all(color: BingoTheme.border),
                      borderRadius: BorderRadius.circular(BingoTheme.radius),
                    ),
                    child: Row(children: [
                      const Expanded(
                        child: Text('Note: this game is very new and under rapid development. Join the '
                            'BingoChess Discord for current news and events.'),
                      ),
                      const SizedBox(width: 14),
                      BingoButton('Discord', width: 120, height: 40,
                          onTap: () => launchUrl(discordUrl, mode: LaunchMode.externalApplication)),
                    ]),
                  ),

                  const _Para('Cheers,'),
                  const Text('- ZugAddict (on lichess.org)',
                      style: TextStyle(fontStyle: FontStyle.italic, color: BingoTheme.textDim)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Para extends StatelessWidget {
  final String? text;
  final List<InlineSpan>? spans;
  const _Para(this.text) : spans = null;
  const _Para.rich(this.spans) : text = null;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: spans == null ? Text(text!) : Text.rich(TextSpan(children: spans)),
      );
}

/// Shows the bingo demo GIF; until the file exists, a placeholder marks the spot.
class _Infographic extends StatelessWidget {
  final String asset;
  const _Infographic(this.asset);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(BingoTheme.radius),
          child: Image.asset(
            asset,
            fit: BoxFit.contain,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => Container(
              height: 160,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: BingoTheme.surface,
                border: Border.all(color: BingoTheme.border),
                borderRadius: BorderRadius.circular(BingoTheme.radius),
              ),
              child: const Text('(bingo infographic goes here)', style: TextStyle(color: BingoTheme.textDim)),
            ),
          ),
        ),
      );
}
