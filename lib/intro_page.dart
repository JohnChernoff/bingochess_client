// intro_page.dart — plays the BingoChess music video before the lobby.
//
// pubspec.yaml:
//   dependencies:
//     video_player: ^2.9.0
//     shared_preferences: ^2.3.0
//
// Usage (e.g. in main.dart):
//   home: IntroPage(next: () => const LobbyPage()),

import 'package:bingochess_client/bingo_model.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:zugclient/zug_model.dart';
import 'main.dart';

const introUrl = 'https://bingochess.com/media/bingochess_intro.mp4';
const _seenKey = 'introSeen_v1'; // bump to v2 if you release a new video

class IntroPage extends StatefulWidget {
  final ZugModel model;
  final bool force; // true = show even if already seen (e.g. from a menu)
  const IntroPage(this.model,{super.key, this.force = false});

  @override
  State<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends State<IntroPage> {
  late final VideoPlayerController _ctl;
  bool _ready = false;
  bool _started = false;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    print("IntroPage initState ${identityHashCode(this)}");
    _ctl = VideoPlayerController.networkUrl(Uri.parse(introUrl));
    _init();
  }

  Future<void> _init() async {
    if (!widget.force) {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_seenKey) ?? false) return _leave();
    }
    try {
      await _ctl.initialize();
      _ctl.addListener(_onTick);
      if (mounted) setState(() => _ready = true);
    } catch (e) { print(e);
      _leave(); // video unreachable: don't block the game
    }
  }

  void _onTick() {
    final v = _ctl.value;
    if (v.isInitialized && !v.isPlaying &&
        v.position >= v.duration - const Duration(milliseconds: 200)) {
      _leave();
    }
    if (mounted) setState(() {});
  }

  // Browsers block autoplay with sound, so playback starts on a tap.
  void _play() {
    setState(() => _started = true);
    _ctl.play();
  }

  Future<void> _leave() async {
    if (_left) return;
    _left = true;
    //print("Leaving...");
    showIntro = false;
    _ctl.pause();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_seenKey, true);
    widget.model.update(); // rebuilds ZugHome -> createSplashPage -> real SplashPage
  }

  @override
  void dispose() {
    print("IntroPage dispose ${identityHashCode(this)}");
    _ctl.removeListener(_onTick);
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Center(
          child: _ready
              ? IgnorePointer(
            child: AspectRatio(
                aspectRatio: _ctl.value.aspectRatio,
                child: VideoPlayer(_ctl)),
          )
              : const CircularProgressIndicator(),
        ),
        if (_ready && !_started)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _play,
              child: const Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.play_circle_fill, size: 96, color: Colors.white),
                  Text('Play intro',
                      style: TextStyle(color: Colors.white70, fontSize: 18)),
                ]),
              ),
            ),
          ),
        if (_started)
          Positioned(
            left: 16, right: 16, bottom: 8,
            child: VideoProgressIndicator(_ctl, allowScrubbing: true),
          ),
        Positioned(
          top: 16, right: 16,
          child: TextButton(
            onPressed: _leave,
            child: const Text('Skip ›',
                style: TextStyle(color: Colors.white, fontSize: 18)),
          ),
        ),
      ]),
    );
  }
}
