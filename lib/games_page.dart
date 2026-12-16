import 'package:flutter/material.dart';
import 'package:zugclient/zug_app.dart';
import 'bingo_butt.dart';
import 'bingo_model.dart';

/// The logged-in user's archived games, newest first. Tap one to replay it.
class GamesPage extends StatelessWidget {
  final BingoModel model;
  const GamesPage(this.model, {super.key});

  @override
  Widget build(BuildContext context) {
    final games = model.archive;
    return Scaffold(
      backgroundColor: BingoTheme.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  BingoButton('Lobby', icon: Icons.arrow_back, width: 140, height: 40,
                      onTap: () => model.gotoPage(PageType.lobby)),
                  const Spacer(),
                  Text('MY GAMES', style: BingoTheme.slab(size: 24).copyWith(letterSpacing: 3)),
                  const Spacer(),
                  const SizedBox(width: 140),
                ]),
              ),
              Expanded(
                child: games.isEmpty
                    ? Center(
                        child: model.archiveLoading
                            ? const CircularProgressIndicator(color: BingoTheme.teal)
                            : Text(model.isGuest()
                                    ? 'Guest games aren\'t saved.\nLog in with lichess or Google to keep your games.'
                                    : 'No saved games yet.',
                                textAlign: TextAlign.center, style: const TextStyle(color: BingoTheme.textDim)),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: games.length + (model.archiveDone ? 0 : 1),
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          if (i == games.length) {
                            return Center(
                              child: BingoButton(model.archiveLoading ? 'Loading…' : 'Load more',
                                  width: 160, height: 40,
                                  onTap: () => model.requestArchive(more: true)),
                            );
                          }
                          return _GameRow(games[i], onTap: () => model.openGame((games[i]['id'] as num).toInt()));
                        },
                      ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _GameRow extends StatelessWidget {
  final Map<String, dynamic> g;
  final VoidCallback onTap;
  const _GameRow(this.g, {required this.onTap});

  @override
  Widget build(BuildContext context) {
    final iAmWhite = g['side'] == 'w';
    final opponent = (iAmWhite ? g['black'] : g['white']) as String? ?? '?';
    final result = g['result'] as String? ?? '*';
    final (label, color) = switch (result) {
      '1-0' => iAmWhite ? ('Won', BingoTheme.teal) : ('Lost', const Color(0xFFE0605A)),
      '0-1' => iAmWhite ? ('Lost', const Color(0xFFE0605A)) : ('Won', BingoTheme.teal),
      '1/2-1/2' => ('Draw', BingoTheme.textDim),
      _ => ('—', BingoTheme.textDim),
    };
    final ended = DateTime.tryParse(g['ended'] as String? ?? '')?.toLocal();
    final date = ended == null
        ? ''
        : '${ended.year}-${ended.month.toString().padLeft(2, '0')}-${ended.day.toString().padLeft(2, '0')}';
    final moves = (((g['plies'] as num?) ?? 0).toInt() + 1) ~/ 2;
    final myBingos = (g[iAmWhite ? 'whiteBingos' : 'blackBingos'] as num?)?.toInt() ?? 0;
    final theirBingos = (g[iAmWhite ? 'blackBingos' : 'whiteBingos'] as num?)?.toInt() ?? 0;
    final tc = (g['timeControl'] as String? ?? '').split('+');
    final clock = tc.length == 2 ? '${(int.tryParse(tc[0]) ?? 0) ~/ 60}+${tc[1]}' : '';
    final rated = g['rated'] == true;
    final oppRating = (g[iAmWhite ? 'blackRating' : 'whiteRating'] as num?)?.toInt();
    final myDiff = (g[iAmWhite ? 'whiteDiff' : 'blackDiff'] as num?)?.toInt();

    return InkWell(
      borderRadius: BorderRadius.circular(BingoTheme.radius),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: BingoTheme.surface,
          border: Border.all(color: BingoTheme.border),
          borderRadius: BorderRadius.circular(BingoTheme.radius),
        ),
        child: Row(children: [
          Container(
            width: 12, height: 12,
            decoration: BoxDecoration(
              color: iAmWhite ? BingoTheme.text : const Color(0xFF111111),
              shape: BoxShape.circle,
              border: Border.all(color: BingoTheme.textDim),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('vs $opponent${rated && oppRating != null ? ' ($oppRating)' : ''}', overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: BingoTheme.text, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(
                [date, clock, rated ? 'rated' : 'casual', '$moves moves', g['termination'] ?? '', g['style'] ?? '']
                    .where((s) => s.toString().isNotEmpty).join('  ·  '),
                style: const TextStyle(color: BingoTheme.textDim, fontSize: 12),
              ),
            ]),
          ),
          if (g['mode'] == 'modern' || g['mode'] == 'bonus')   // 'bonus' = games saved before the rename
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Text('★ $myBingos–$theirBingos', style: const TextStyle(color: BingoTheme.gold)),
            ),
          if (rated && myDiff != null)
            SizedBox(
              width: 44,
              child: Text(myDiff >= 0 ? '+$myDiff' : '$myDiff', textAlign: TextAlign.right,
                  style: TextStyle(color: myDiff >= 0 ? BingoTheme.teal : const Color(0xFFE0605A), fontSize: 12)),
            ),
          SizedBox(
            width: 44,
            child: Text(label, textAlign: TextAlign.right,
                style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          ),
        ]),
      ),
    );
  }
}
