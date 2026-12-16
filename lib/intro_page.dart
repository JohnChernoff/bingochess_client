// intro_page.dart — plays the BingoChess music video before the splash page.
// Whether it shows is decided by BingoModel.showIntro (see main.dart's createSplashPage).

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'bingo_model.dart';

const introUrl = 'https://bingochess.com/media/bingochess_intro_short.mp4';

class IntroPage extends StatefulWidget {
  final BingoModel model;
  const IntroPage(this.model, {super.key});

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
    _ctl = VideoPlayerController.networkUrl(Uri.parse(introUrl));
    _init();
  }

  Future<void> _init() async {
    try {
      await _ctl.initialize();
      _ctl.addListener(_onTick);
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      print("Intro video failed: $e");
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

  void _leave() {
    if (_left) return;
    _left = true;
    _ctl.pause();
    widget.model.finishIntro(); // flips showIntro, saves the pref, rebuilds ZugHome
  }

  @override
  void dispose() {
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
              ? IgnorePointer( // the HTML <video> element would otherwise eat taps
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
        Positioned( // last, so it stays on top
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
