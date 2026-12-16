import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

enum LivenessPose { lookLeft, lookRight, smile, nod, blink }

extension LivenessPoseX on LivenessPose {
  String get instruction => switch (this) {
    LivenessPose.lookLeft => 'Look to your left',
    LivenessPose.lookRight => 'Look to your right',
    LivenessPose.smile => 'Smile',
    LivenessPose.nod => 'Nod slowly',
    LivenessPose.blink => 'Blink slowly',
  };
  String get shortLabel => switch (this) {
    LivenessPose.lookLeft => 'Look left',
    LivenessPose.lookRight => 'Look right',
    LivenessPose.smile => 'Smile',
    LivenessPose.nod => 'Nod',
    LivenessPose.blink => 'Blink',
  };
}

enum LivenessOutcome { passed, failed, timedOut, cancelled }

/// Mock liveness engine.
///
/// No camera ML is claimed: on a real device a pose classifier would feed
/// the same state machine. Here poses auto-complete after [poseDelay]
/// (simulating detection), so the whole flow is evaluable on simulators
/// without a camera. Debug flags force failure / timeout deterministically.
class LivenessController extends ChangeNotifier {
  LivenessController({
    Random? random,
    this.poseCount = 3,
    this.poseDelay = const Duration(milliseconds: 1800),
    this.timeout = const Duration(seconds: 8),
  }) : _random = random ?? Random();

  final Random _random;
  final int poseCount;
  final Duration poseDelay;
  final Duration timeout;

  List<LivenessPose> poses = const [];
  int currentIndex = 0;
  bool running = false;
  LivenessOutcome? outcome;
  int _runId = 0;

  double get progress =>
      poses.isEmpty ? 0 : (currentIndex / poses.length).clamp(0.0, 1.0);
  LivenessPose? get currentPose =>
      (running && currentIndex < poses.length) ? poses[currentIndex] : null;

  /// Randomized guided pose sequence (no immediate repeats by construction).
  static List<LivenessPose> generatePoses(Random rng, {int count = 3}) {
    final pool = List<LivenessPose>.from(LivenessPose.values)..shuffle(rng);
    return pool.take(count.clamp(1, LivenessPose.values.length)).toList();
  }

  Future<LivenessOutcome> start({
    bool shouldFail = false,
    bool shouldTimeout = false,
  }) async {
    final runId = ++_runId;
    poses = generatePoses(_random, count: poseCount);
    currentIndex = 0;
    running = true;
    outcome = null;
    notifyListeners();

    for (var i = 0; i < poses.length; i++) {
      currentIndex = i;
      notifyListeners();
      // Race pose detection against the per-pose timeout. The debug
      // timeout flag forces the timeout branch deterministically.
      var timedOut = shouldTimeout;
      if (shouldTimeout) {
        await Future.delayed(timeout);
      } else {
        timedOut = await Future.any<bool>([
          Future.delayed(poseDelay, () => false),
          Future.delayed(timeout, () => true),
        ]);
      }
      if (runId != _runId) return LivenessOutcome.cancelled;
      if (timedOut) {
        running = false;
        outcome = LivenessOutcome.timedOut;
        notifyListeners();
        return outcome!;
      }
      if (shouldFail && i == poses.length - 1) {
        running = false;
        outcome = LivenessOutcome.failed;
        notifyListeners();
        return outcome!;
      }
      currentIndex = i + 1;
      notifyListeners();
    }

    if (runId != _runId) return LivenessOutcome.cancelled;
    running = false;
    outcome = LivenessOutcome.passed;
    notifyListeners();
    return outcome!;
  }

  void cancel() {
    _runId++;
    running = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _runId++;
    super.dispose();
  }
}
