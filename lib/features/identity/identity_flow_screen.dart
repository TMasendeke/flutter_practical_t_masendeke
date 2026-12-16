import 'dart:async';
import 'dart:io' as io;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mcf_ui/mcf_ui.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import '../../core/debug_config.dart';
import '../../core/validators.dart';
import '../../state/app_state.dart';
import 'image_store.dart';
import 'liveness_controller.dart';

enum _Step {
  document,
  capture,
  review,
  liveness,
  submitting,
  success,
  livenessProblem,
}

enum _PermissionPhase { rationale, denied, permanentlyDenied, granted }

/// Identity verification:
/// document type → capture (framing guide) or upload (JPG/PNG/PDF ≤ 5 MB)
/// → review/retake → mock liveness (face oval, randomised poses) → done.
///
/// Captured/uploaded bytes are AES-encrypted before storage and deleted on
/// submission or abandonment. Camera permission is requested just-in-time
/// with denied / permanently-denied handling and an Open-settings path.
/// On simulators without a camera the platform picker failure falls back
/// to choosing an image, so the full flow stays demoable.
class IdentityFlowScreen extends StatefulWidget {
  const IdentityFlowScreen({
    super.key,
    required this.state,
    required this.debug,
    this.imageStore,
    this.liveness,
  });

  final AppState state;
  final DebugConfig debug;
  final SecureImageStore? imageStore;
  final LivenessController? liveness;

  @override
  State<IdentityFlowScreen> createState() => _IdentityFlowScreenState();
}

class _IdentityFlowScreenState extends State<IdentityFlowScreen> {
  static const _docTypes = ['National ID card', 'Passport', "Driver's licence"];
  static const _stepLabels = ['Document', 'Capture', 'Selfie check', 'Done'];

  SecureImageStore? _store;
  SecureImageStore get _imageStore =>
      _store ??= widget.imageStore ?? EncryptingFileImageStore();

  late final LivenessController _liveness;
  late final bool _ownsLiveness;
  _Step _step = _Step.document;
  String _docType = _docTypes.first;
  _PermissionPhase _permission = _PermissionPhase.rationale;
  String? _fileError;
  String? _stagedId;
  String? _fileName;
  Uint8List? _previewBytes;
  bool _busy = false;
  bool _submitted = false;
  LivenessOutcome? _livenessOutcome;
  int _lastPoseIndex = -1;

  SecureImageStore get _storeResolved => _imageStore;

  @override
  void initState() {
    super.initState();
    _ownsLiveness = widget.liveness == null;
    _liveness = widget.liveness ?? LivenessController();
    // Defer: notifying during initState (route build) would mark the
    // dashboard's ListenableBuilder dirty mid-build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.state.setIdentityStatus(IdentityStatus.inProgress);
    });
    _liveness.addListener(_onLivenessChanged);
  }

  @override
  void dispose() {
    _liveness.removeListener(_onLivenessChanged);
    _liveness.cancel();
    if (_ownsLiveness) _liveness.dispose();
    final id = _stagedId;
    if (id != null && !_submitted) {
      unawaited(_storeResolved.deleteStaged(id));
    }
    super.dispose();
  }

  void _onLivenessChanged() {
    if (!mounted) return;
    if (_liveness.currentIndex != _lastPoseIndex && _liveness.running) {
      _lastPoseIndex = _liveness.currentIndex;
      HapticFeedback.lightImpact();
    }
    setState(() {});
  }

  int get _indicatorIndex => switch (_step) {
    _Step.document => 0,
    _Step.capture || _Step.review => 1,
    _Step.liveness || _Step.livenessProblem || _Step.submitting => 2,
    _Step.success => 3,
  };

  Future<bool> _confirmAbandon() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Abandon verification?'),
        content: const Text(
          'Your verification won’t be submitted. Any document copy '
          'stored on this device will be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep going'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Abandon'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _deleteStaged();
      await widget.state.setIdentityStatus(IdentityStatus.notStarted);
    }
    return ok ?? false;
  }

  Future<void> _deleteStaged() async {
    await _storeResolved.deleteStaged(_stagedId);
    _stagedId = null;
    _previewBytes = null;
  }

  Future<void> _requestCameraPermission() async {
    if (widget.debug.simulateCameraDenied) {
      setState(() => _permission = _PermissionPhase.permanentlyDenied);
      return;
    }
    setState(() => _busy = true);
    try {
      final status = await ph.Permission.camera.request();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _permission = switch (status) {
          ph.PermissionStatus.granted ||
          ph.PermissionStatus.limited => _PermissionPhase.granted,
          ph.PermissionStatus.permanentlyDenied =>
            _PermissionPhase.permanentlyDenied,
          ph.PermissionStatus.denied => _PermissionPhase.denied,
          _ => _PermissionPhase.denied,
        };
      });
    } catch (_) {
      // Plugin unavailable (tests/preview): treat as granted so the
      // simulated capture guide + picker fallback remain usable.
      if (mounted) {
        setState(() {
          _busy = false;
          _permission = _PermissionPhase.granted;
        });
      }
    }
  }

  Future<void> _stageAndReview(List<int> bytes, String fileName) async {
    final error = DocumentFileValidator.validate(
      fileName: fileName,
      sizeBytes: bytes.length,
    );
    if (error != null) {
      setState(() => _fileError = error);
      return;
    }
    setState(() {
      _busy = true;
      _fileError = null;
    });
    try {
      final id = await _storeResolved.stageBytes(bytes);
      if (!mounted) return;
      setState(() {
        _stagedId = id;
        _fileName = fileName;
        _previewBytes = Uint8List.fromList(bytes);
        _busy = false;
        _step = _Step.review;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _fileError = 'We couldn’t store that securely. Please try again.';
        });
      }
    }
  }

  Future<void> _takePhoto() async {
    setState(() {
      _busy = true;
      _fileError = null;
    });
    try {
      final picker = ImagePicker();
      XFile? photo;
      try {
        photo = await picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 85,
        );
      } catch (_) {
        // No camera (simulator) — fall back to picking an image so the
        // flow can still be completed/demoed end-to-end.
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'No camera available here — choose an image to continue the demo.',
              ),
            ),
          );
        }
        photo = await picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 85,
        );
      }
      if (!mounted || photo == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final bytes = await photo.readAsBytes();
      await _stageAndReview(bytes, photo.name);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _fileError = 'Photo capture failed. Try again or upload a file.';
        });
      }
    }
  }

  Future<void> _uploadFile() async {
    setState(() {
      _busy = true;
      _fileError = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
        withData: true,
      );
      if (!mounted || result == null || result.files.isEmpty) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final file = result.files.single;
      final bytes =
          file.bytes ??
          (file.path != null ? await _readPathBytes(file.path!) : null);
      if (bytes == null) {
        if (mounted) {
          setState(() {
            _busy = false;
            _fileError = 'We couldn’t read that file. Please try another.';
          });
        }
        return;
      }
      await _stageAndReview(bytes, file.name);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _fileError = 'Upload failed. Try again or take a photo.';
        });
      }
    }
  }

  Future<List<int>> _readPathBytes(String path) async {
    // Mobile/desktop only path (bytes are normally supplied via withData).
    return io.File(path).readAsBytes();
  }

  Future<void> _startLiveness() async {
    setState(() {
      _step = _Step.liveness;
      _livenessOutcome = null;
      _lastPoseIndex = -1;
    });
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    final outcome = await _liveness.start(
      shouldFail: widget.debug.livenessShouldFail,
      shouldTimeout: widget.debug.livenessShouldTimeout,
    );
    if (!mounted) return;
    setState(() => _livenessOutcome = outcome);
    if (outcome == LivenessOutcome.passed) {
      unawaited(HapticFeedback.heavyImpact());
      await _submit();
    } else if (outcome == LivenessOutcome.failed ||
        outcome == LivenessOutcome.timedOut) {
      setState(() => _step = _Step.livenessProblem);
    }
  }

  Future<void> _submit() async {
    setState(() => _step = _Step.submitting);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    await _deleteStaged(); // deleted after submission, per brief
    _submitted = true;
    await widget.state.setIdentityStatus(IdentityStatus.verified);
    if (mounted) setState(() => _step = _Step.success);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final tt = Theme.of(context).textTheme;
    final canPopFreely = _step == _Step.document || _step == _Step.success;
    return PopScope(
      canPop: canPopFreely,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        final abandon = await _confirmAbandon();
        if (abandon) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Verify your identity'),
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_outlined),
            onPressed: () async {
              if (canPopFreely) {
                Navigator.of(context).pop();
              } else {
                final navigator = Navigator.of(context);
                final abandon = await _confirmAbandon();
                if (abandon) navigator.pop();
              }
            },
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            McfStepIndicator(
              labels: _stepLabels,
              currentIndex: _indicatorIndex,
            ),
            const SizedBox(height: AppSpacing.xl),
            _buildStep(c, tt),
          ],
        ),
      ),
    );
  }

  Widget _buildStep(AppColors c, TextTheme tt) {
    switch (_step) {
      case _Step.document:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Choose a document', style: tt.headlineSmall),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'We’ll check it’s genuine and matches you. Your document is encrypted '
              'on this device and deleted after submission.',
              style: tt.bodyMedium?.copyWith(color: c.muted),
            ),
            const SizedBox(height: AppSpacing.lg),
            RadioGroup<String>(
              groupValue: _docType,
              onChanged: (v) => setState(() => _docType = v ?? _docType),
              child: Column(
                children: [
                  for (final doc in _docTypes)
                    RadioListTile<String>(
                      title: Text(doc),
                      secondary: const Icon(Icons.badge_outlined),
                      value: doc,
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _tipsCard(c, tt),
            const SizedBox(height: AppSpacing.xl),
            McfButton(
              label: 'Continue',
              onPressed: () => setState(() => _step = _Step.capture),
            ),
          ],
        );
      case _Step.capture:
        return _captureStep(c, tt);
      case _Step.review:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Review your document', style: tt.headlineSmall),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Check all four corners are visible and the text is sharp. '
              'This copy is encrypted on-device.',
              style: tt.bodyMedium?.copyWith(color: c.muted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              constraints: const BoxConstraints(minHeight: 180),
              width: double.infinity,
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: AppRadii.large,
              ),
              child: _previewForReview(c),
            ),
            const SizedBox(height: AppSpacing.md),
            Semantics(
              label: 'Selected file $_fileName',
              child: Row(
                children: [
                  Icon(Icons.description_outlined, color: c.muted),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(_fileName ?? 'Document', style: tt.bodyMedium),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            McfButton(
              label: 'Continue to selfie check',
              onPressed: _startLiveness,
            ),
            const SizedBox(height: AppSpacing.sm),
            McfButton(
              label: 'Retake',
              variant: McfButtonVariant.outlined,
              icon: Icons.restart_alt_outlined,
              onPressed: () async {
                await _deleteStaged();
                if (mounted) {
                  setState(() {
                    _step = _Step.capture;
                    _fileName = null;
                  });
                }
              },
            ),
          ],
        );
      case _Step.liveness:
        return _livenessStep(c, tt);
      case _Step.livenessProblem:
        return _livenessProblemStep(c, tt);
      case _Step.submitting:
        return Column(
          children: [
            const SizedBox(height: AppSpacing.xxl),
            const CircularProgressIndicator(),
            const SizedBox(height: AppSpacing.xl),
            Text('Submitting securely…', style: tt.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Sending your encrypted document for checking.',
              style: tt.bodyMedium?.copyWith(color: c.muted),
              textAlign: TextAlign.center,
            ),
          ],
        );
      case _Step.success:
        return Column(
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: c.successContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle_outline,
                size: 44,
                color: c.onSuccessContainer,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Identity verified',
              style: tt.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Thanks — your $_docType passed our checks. Your dashboard now shows “Identity verified”. '
              'The document copy on this device has been deleted.',
              style: tt.bodyMedium?.copyWith(color: c.muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            McfButton(
              label: 'Done',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
    }
  }

  Widget _previewForReview(AppColors c) {
    final bytes = _previewBytes;
    final ext = DocumentFileValidator.extensionOf(_fileName ?? '');
    if (bytes != null && (ext == 'jpg' || ext == 'jpeg' || ext == 'png')) {
      return ClipRRect(
        borderRadius: AppRadii.large,
        child: Image.memory(bytes, fit: BoxFit.contain),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.description_outlined, size: 56, color: c.muted),
            const SizedBox(height: AppSpacing.sm),
            const Text('PDF document ready', textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _tipsCard(AppColors c, TextTheme tt) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.infoContainer,
        borderRadius: AppRadii.large,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline, color: c.onInfoContainer),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Tips for a good photo',
                style: tt.titleSmall?.copyWith(color: c.onInfoContainer),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final tip in const [
            'Use the original document, not a photocopy or screenshot.',
            'Place it on a dark, flat surface in good light — avoid glare.',
            'Keep all four corners inside the guide.',
            'Hold the phone steady so text stays sharp.',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '•  ',
                    style: tt.bodyMedium?.copyWith(color: c.onInfoContainer),
                  ),
                  Expanded(
                    child: Text(
                      tip,
                      style: tt.bodyMedium?.copyWith(color: c.onInfoContainer),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _captureStep(AppColors c, TextTheme tt) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Capture your $_docType', style: tt.headlineSmall),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Align the document inside the frame. You can also upload a JPG, PNG or PDF up to 5 MB.',
          style: tt.bodyMedium?.copyWith(color: c.muted),
        ),
        const SizedBox(height: AppSpacing.lg),
        _permissionContent(c, tt),
      ],
    );
  }

  Widget _permissionContent(AppColors c, TextTheme tt) {
    switch (_permission) {
      case _PermissionPhase.rationale:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            McfCameraFrame(
              aspectRatio: 4 / 3,
              guideLabel: 'Document guide',
              child: _guidePlaceholder(c, Icons.photo_camera_outlined),
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: AppRadii.large,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.photo_camera_outlined, color: c.primary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Why we ask: WireMit uses your camera only to photograph your '
                      'document for verification. Photos never leave this device '
                      'unencrypted, and you can upload a file instead.',
                      style: tt.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            McfButton(
              label: _busy ? 'Checking permission…' : 'Continue to camera',
              icon: Icons.photo_camera_outlined,
              isLoading: _busy,
              onPressed: _busy ? null : _requestCameraPermission,
            ),
            const SizedBox(height: AppSpacing.sm),
            McfButton(
              label: 'Upload a file instead',
              variant: McfButtonVariant.outlined,
              icon: Icons.upload_outlined,
              onPressed: _busy ? null : _uploadFile,
            ),
          ],
        );
      case _PermissionPhase.denied:
      case _PermissionPhase.permanentlyDenied:
        final permanent = _permission == _PermissionPhase.permanentlyDenied;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: permanent ? c.errorContainer : c.warningContainer,
                borderRadius: AppRadii.large,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    permanent
                        ? Icons.block_outlined
                        : Icons.camera_alt_outlined,
                    color: permanent
                        ? c.onErrorContainer
                        : c.onWarningContainer,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      permanent
                          ? 'Camera access is permanently denied. Open Settings to allow '
                                'camera access, or upload a JPG/PNG/PDF instead.'
                          : 'Camera access was denied. You can try again, open Settings, '
                                'or upload a JPG/PNG/PDF instead.',
                      style: tt.bodyMedium?.copyWith(
                        color: permanent
                            ? c.onErrorContainer
                            : c.onWarningContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (!permanent)
              McfButton(
                label: 'Try camera again',
                icon: Icons.photo_camera_outlined,
                onPressed: _busy ? null : _requestCameraPermission,
              ),
            if (!permanent) const SizedBox(height: AppSpacing.sm),
            McfButton(
              label: 'Open settings',
              variant: McfButtonVariant.outlined,
              icon: Icons.settings_outlined,
              onPressed: () => ph.openAppSettings(),
            ),
            const SizedBox(height: AppSpacing.sm),
            McfButton(
              label: 'Upload a file instead',
              variant: McfButtonVariant.outlined,
              icon: Icons.upload_outlined,
              onPressed: _busy ? null : _uploadFile,
            ),
          ],
        );
      case _PermissionPhase.granted:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            McfCameraFrame(
              aspectRatio: 4 / 3,
              guideLabel: 'Align all four corners inside the frame',
              child: _guidePlaceholder(c, Icons.badge_outlined),
            ),
            if (_fileError != null) ...[
              const SizedBox(height: AppSpacing.md),
              Semantics(
                liveRegion: true,
                label: _fileError!,
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: c.errorContainer,
                    borderRadius: AppRadii.medium,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: c.onErrorContainer),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          _fileError!,
                          style: tt.bodyMedium?.copyWith(
                            color: c.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            McfButton(
              label: _busy ? 'Opening camera…' : 'Take photo',
              icon: Icons.photo_camera_outlined,
              isLoading: _busy,
              onPressed: _busy ? null : _takePhoto,
            ),
            const SizedBox(height: AppSpacing.sm),
            McfButton(
              label: 'Upload JPG / PNG / PDF (max 5 MB)',
              variant: McfButtonVariant.outlined,
              icon: Icons.upload_outlined,
              onPressed: _busy ? null : _uploadFile,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Simulator note: without a camera, “Take photo” falls back to choosing an image.',
              style: tt.bodySmall?.copyWith(color: c.muted),
            ),
          ],
        );
    }
  }

  Widget _guidePlaceholder(AppColors c, IconData icon) {
    return Container(
      color: c.surfaceAlt,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: c.muted),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(
              'Camera preview area',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _livenessStep(AppColors c, TextTheme tt) {
    final pose = _liveness.currentPose;
    final prompt = pose?.instruction ?? 'Get ready…';
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Selfie check', style: tt.headlineSmall),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Follow the prompts. This simulated check${reduceMotion ? ' (reduced motion on)' : ''} '
          'announces each step for screen readers.',
          style: tt.bodyMedium?.copyWith(color: c.muted),
        ),
        const SizedBox(height: AppSpacing.lg),
        McfCameraFrame(
          shape: McfCameraFrameShape.faceOval,
          aspectRatio: 4 / 3,
          guideLabel: prompt,
          child: Container(
            color: c.surfaceAlt,
            alignment: Alignment.center,
            child: Icon(Icons.face_outlined, size: 72, color: c.muted),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          liveRegion: true,
          label:
              'Liveness prompt: $prompt. Step ${_liveness.currentIndex + 1} of ${_liveness.poses.length}.',
          child: Text(prompt, style: tt.titleMedium),
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: AppRadii.pillShape,
          child: LinearProgressIndicator(
            value: _liveness.progress == 0 ? 0.02 : _liveness.progress,
            minHeight: 6,
            backgroundColor: c.surfaceAlt,
            color: c.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (var i = 0; i < _liveness.poses.length; i++)
              McfStatusChip(
                label: _liveness.poses[i].shortLabel,
                tone: i < _liveness.currentIndex
                    ? McfChipTone.success
                    : (i == _liveness.currentIndex
                          ? McfChipTone.info
                          : McfChipTone.neutral),
                icon: i < _liveness.currentIndex
                    ? Icons.check_outlined
                    : Icons.face_outlined,
              ),
          ],
        ),
        if (kDebugMode) ...[
          const SizedBox(height: AppSpacing.xl),
          Text('Debug (liveness)', style: tt.titleSmall),
          SwitchListTile(
            title: const Text('Fail this check'),
            value: widget.debug.livenessShouldFail,
            onChanged: (v) =>
                widget.debug.update((d) => d.livenessShouldFail = v),
            contentPadding: EdgeInsets.zero,
          ),
          SwitchListTile(
            title: const Text('Time out this check'),
            value: widget.debug.livenessShouldTimeout,
            onChanged: (v) =>
                widget.debug.update((d) => d.livenessShouldTimeout = v),
            contentPadding: EdgeInsets.zero,
          ),
          McfButton(
            label: 'Restart check',
            variant: McfButtonVariant.outlined,
            icon: Icons.refresh_outlined,
            onPressed: _startLiveness,
          ),
        ],
      ],
    );
  }

  Widget _livenessProblemStep(AppColors c, TextTheme tt) {
    final timedOut = _livenessOutcome == LivenessOutcome.timedOut;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            color: c.errorContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.face_retouching_off_outlined,
            size: 44,
            color: c.onErrorContainer,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          timedOut ? 'Selfie check timed out' : 'Selfie check didn’t pass',
          style: tt.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          timedOut
              ? 'We didn’t detect the poses in time.'
              : 'We couldn’t confirm those poses matched.',
          style: tt.bodyMedium?.copyWith(color: c.muted),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Try again:', style: tt.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        for (final tip in const [
          'Centre your face in the oval and look at the camera.',
          'Move to brighter, even light and remove glare/sunglasses.',
          'Follow each prompt slowly — wait for the next one.',
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('•  ', style: tt.bodyMedium),
                Expanded(child: Text(tip, style: tt.bodyMedium)),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.xl),
        McfButton(
          label: 'Retry selfie check',
          icon: Icons.refresh_outlined,
          onPressed: _startLiveness,
        ),
        const SizedBox(height: AppSpacing.sm),
        McfButton(
          label: 'Retake document',
          variant: McfButtonVariant.outlined,
          onPressed: () async {
            await _deleteStaged();
            await widget.state.setIdentityStatus(IdentityStatus.failed);
            if (mounted) setState(() => _step = _Step.capture);
          },
        ),
      ],
    );
  }
}
