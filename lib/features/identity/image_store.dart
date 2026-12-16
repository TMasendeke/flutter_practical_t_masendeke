import 'dart:io';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

/// Encrypted staging for captured/uploaded document images.
///
/// Captured bytes are AES-CBC encrypted (random IV per file, key held in
/// secure storage) *before* anything touches disk, and staged files are
/// deleted on submission or abandonment. Image contents are never logged.
abstract class SecureImageStore {
  /// Encrypts [bytes] and stages them; returns an opaque staging id.
  Future<String> stageBytes(List<int> bytes);

  /// Deletes the staged copy (no-op if unknown/already deleted).
  Future<void> deleteStaged(String? id);

  int get stagedCount;
}

/// In-memory variant for tests and for environments without plugins
/// (widget tests, unsupported platforms). Encryption is still real AES.
class InMemoryImageStore implements SecureImageStore {
  InMemoryImageStore({enc.Key? key})
    : _key = key ?? enc.Key.fromSecureRandom(32);

  final enc.Key _key;
  final Map<String, Uint8List> _store = {};
  int _seq = 0;
  int deleteCount = 0;

  @override
  int get stagedCount => _store.length;

  @override
  Future<String> stageBytes(List<int> bytes) async {
    final iv = enc.IV.fromSecureRandom(16);
    final encrypted = enc.Encrypter(
      enc.AES(_key, mode: enc.AESMode.cbc),
    ).encryptBytes(bytes, iv: iv);
    final id = 'mem-${_seq++}';
    _store[id] = Uint8List.fromList([...iv.bytes, ...encrypted.bytes]);
    return id;
  }

  @override
  Future<void> deleteStaged(String? id) async {
    if (id != null && _store.remove(id) != null) deleteCount++;
  }

  // Test introspection (ciphertext only — never plaintext).
  bool contains(String id) => _store.containsKey(id);
}

/// Disk-backed store: encrypted bytes in the app-documents staging folder.
class EncryptingFileImageStore implements SecureImageStore {
  EncryptingFileImageStore({FlutterSecureStorage? secureStorage})
    : _secure = secureStorage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secure;
  static const _keyStorageKey = 'doc_encryption_key_v1';
  enc.Key? _cachedKey;
  final Set<String> _staged = {};

  @override
  int get stagedCount => _staged.length;

  Future<enc.Key> _key() async {
    if (_cachedKey != null) return _cachedKey!;
    String? stored;
    try {
      stored = await _secure.read(key: _keyStorageKey);
    } catch (_) {
      stored = null; // plugin unavailable (e.g. tests) — ephemeral key.
    }
    if (stored != null && stored.length == 32) {
      _cachedKey = enc.Key(Uint8List.fromList(stored.codeUnits));
    } else {
      final fresh = enc.Key.fromSecureRandom(32);
      _cachedKey = fresh;
      try {
        await _secure.write(
          key: _keyStorageKey,
          value: String.fromCharCodes(fresh.bytes),
        );
      } catch (_) {
        // Ephemeral key still encrypts at rest for this session.
      }
    }
    return _cachedKey!;
  }

  Future<Directory> _stagingDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/identity_staging');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<String> stageBytes(List<int> bytes) async {
    final key = await _key();
    final iv = enc.IV.fromSecureRandom(16);
    final encrypted = enc.Encrypter(
      enc.AES(key, mode: enc.AESMode.cbc),
    ).encryptBytes(bytes, iv: iv);
    final id = 'doc-${DateTime.now().microsecondsSinceEpoch}';
    final dir = await _stagingDir();
    await File(
      '${dir.path}/$id.enc',
    ).writeAsBytes([...iv.bytes, ...encrypted.bytes], flush: true);
    _staged.add(id);
    return id;
  }

  @override
  Future<void> deleteStaged(String? id) async {
    if (id == null) return;
    _staged.remove(id);
    try {
      final dir = await _stagingDir();
      final file = File('${dir.path}/$id.enc');
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Best-effort delete; nothing sensitive is logged either way.
    }
  }
}
