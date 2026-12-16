import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_practical_t_masendeke/features/identity/liveness_controller.dart';

void main() {
  group('LivenessController.generatePoses', () {
    test('produces requested count with no repeats', () {
      for (var seed = 0; seed < 20; seed++) {
        final poses = LivenessController.generatePoses(Random(seed), count: 3);
        expect(poses.length, 3);
        expect(poses.toSet().length, 3, reason: 'seed $seed poses $poses');
      }
    });
  });

  group('LivenessController outcomes', () {
    LivenessController controller() => LivenessController(
      random: Random(7),
      poseCount: 2,
      poseDelay: const Duration(milliseconds: 10),
      timeout: const Duration(milliseconds: 120),
    );

    test('passes when poses complete', () async {
      final c = controller();
      final outcome = await c.start();
      expect(outcome, LivenessOutcome.passed);
      expect(c.progress, 1.0);
      c.dispose();
    });

    test('fails when shouldFail is set', () async {
      final c = controller();
      final outcome = await c.start(shouldFail: true);
      expect(outcome, LivenessOutcome.failed);
      c.dispose();
    });

    test('times out when shouldTimeout is set', () async {
      final c = controller();
      final outcome = await c.start(shouldTimeout: true);
      expect(outcome, LivenessOutcome.timedOut);
      c.dispose();
    });

    test('times out when poseDelay exceeds timeout', () async {
      final c = LivenessController(
        random: Random(1),
        poseCount: 1,
        poseDelay: const Duration(milliseconds: 500),
        timeout: const Duration(milliseconds: 30),
      );
      expect(await c.start(), LivenessOutcome.timedOut);
      c.dispose();
    });

    test('cancel stops a running check', () async {
      final c = controller();
      // Start without awaiting, then cancel.
      final future = c.start();
      c.cancel();
      expect(await future, LivenessOutcome.cancelled);
      c.dispose();
    });
  });
}
