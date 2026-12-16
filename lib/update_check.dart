import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:universal_html/html.dart' as html;
import 'bingo_butt.dart';

/// The version this client was built as, e.g. "0.3.4+2". Set by the build scripts:
///   flutter build web --dart-define=APP_VERSION=<pubspec version>
/// Empty in a plain `flutter run`, which turns the check off.
/// (PackageInfo can't be used here: on the web it reads the *deployed* version.json, not the running code.)
const String builtVersion = String.fromEnvironment('APP_VERSION');

/// Polls the deployed version.json (written by `flutter build web`) and notices when it no longer matches.
class UpdateChecker {
  static const interval = Duration(minutes: 10);

  final Uri versionUrl;
  final ValueNotifier<String?> deployedVersion = ValueNotifier(null);   // set once a newer build is live
  Timer? _timer;

  UpdateChecker(this.versionUrl);

  /// On the web, version.json sits next to index.html; elsewhere, ask the live site.
  factory UpdateChecker.forSite(String fallbackBase) {
    final base = kIsWeb ? Uri.base : Uri.parse(fallbackBase.endsWith('/') ? fallbackBase : '$fallbackBase/');
    return UpdateChecker(base.resolve('version.json'));
  }

  bool get outdated => deployedVersion.value != null;

  void start() {
    if (builtVersion.isEmpty) return;           // dev build: nothing to compare against
    check();
    _timer ??= Timer.periodic(interval, (_) => check());
  }

  Future<void> check() async {
    if (builtVersion.isEmpty || outdated) return;
    try {
      final url = versionUrl.replace(queryParameters: {'t': '${DateTime.now().millisecondsSinceEpoch}'});
      final res = await http.get(url, headers: {'Cache-Control': 'no-cache'});
      if (res.statusCode != 200) return;
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      final v = j['version'] as String?;
      if (v == null) return;
      final b = j['build_number']?.toString();
      final live = (b == null || b.isEmpty) ? v : '$v+$b';
      if (live != builtVersion) deployedVersion.value = live;
    } catch (_) {}                              // offline or no version.json: say nothing
  }

  void dispose() => _timer?.cancel();
}

/// "A new version is available" strip. On the web, Reload usually suffices; Ctrl+F5 if a cache holds on.
class UpdateBanner extends StatelessWidget {
  final UpdateChecker checker;
  final bool compact;                           // mid-game: one quiet line, no button
  const UpdateBanner(this.checker, {super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: checker.deployedVersion,
      builder: (context, live, _) {
        if (live == null) return const SizedBox.shrink();
        final how = kIsWeb
            ? 'Reload the page (Ctrl+F5, or Cmd+Shift+R on a Mac) to update.'
            : 'Download the latest version from bingochess.com.';
        if (compact) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text('Update available ($live) — finish this game, then reload.',
                style: const TextStyle(color: BingoTheme.gold, fontSize: 12)),
          );
        }
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: BingoTheme.gold.withValues(alpha: 0.12),
            border: Border.all(color: BingoTheme.gold.withValues(alpha: 0.6)),
            borderRadius: BorderRadius.circular(BingoTheme.radius),
          ),
          child: Row(children: [
            const Icon(Icons.system_update_alt, color: BingoTheme.gold, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text('A new version of Bingo Chess is out ($builtVersion → $live). $how',
                  style: const TextStyle(color: BingoTheme.text)),
            ),
            if (kIsWeb) ...[
              const SizedBox(width: 12),
              TextButton(
                onPressed: () => html.window.location.reload(),
                child: const Text('Reload', style: TextStyle(color: BingoTheme.gold, fontWeight: FontWeight.bold)),
              ),
            ],
          ]),
        );
      },
    );
  }
}
