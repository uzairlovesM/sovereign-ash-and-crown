import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/models/game_state.dart';

class SaveSlotMeta {
  const SaveSlotMeta({
    required this.slotId,
    required this.kingdomName,
    required this.year,
    required this.provinces,
    required this.updatedAt,
    required this.verified,
    required this.filePath,
  });

  final String slotId;
  final String kingdomName;
  final int year;
  final int provinces;
  final DateTime updatedAt;
  final bool verified;
  final String filePath;
}

class VerifiedLoadResult {
  const VerifiedLoadResult({
    this.state,
    this.error,
    required this.signatureValid,
  });

  final GameState? state;
  final String? error;
  final bool signatureValid;
}

/// Saves campaigns to Android/data/com.sovereign.ashandcrown/files/saves/
/// using getExternalStorageDirectory(), wrapped in a SHA-256 signed envelope
/// so corrupted or tampered saves are detected cleanly on load.
class VerifiedSaveStore {
  VerifiedSaveStore._();

  static final VerifiedSaveStore instance = VerifiedSaveStore._();
  static const int _schemaVersion = 12;
  static const String _appSalt = 'SOVEREIGN_ASH_AND_CROWN_SIG_V12';

  Future<Directory> resolveSavesDirectory() async {
    Directory base;
    try {
      final external = await getExternalStorageDirectory();
      base = external ?? await getApplicationDocumentsDirectory();
    } catch (_) {
      base = await getApplicationDocumentsDirectory();
    }
    final savesDir = Directory(p.join(base.path, 'saves'));
    if (!await savesDir.exists()) {
      await savesDir.create(recursive: true);
    }
    return savesDir;
  }

  Future<File> _slotFile(String slotId) async {
    final dir = await resolveSavesDirectory();
    final safe = slotId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return File(p.join(dir.path, '$safe.sov'));
  }

  Future<String> saveVerified(GameState state, {required String slotId}) async {
    final file = await _slotFile(slotId);
    final payload = jsonEncode(state.toJson());
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final signature = computeSignature(payload, timestamp, _schemaVersion);
    final envelope = jsonEncode({
      'version': _schemaVersion,
      'slotId': slotId,
      'timestamp': timestamp,
      'kingdom': state.playerKingdom.name,
      'year': state.year,
      'provinces': state.provincesOwnedBy(state.playerKingdomId).length,
      'sha256': signature,
      'payload': payload,
    });
    // Atomic write via temporary file
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(envelope, flush: true);
    await tmp.rename(file.path);
    return file.path;
  }

  Future<VerifiedLoadResult> loadVerified({required String slotId}) async {
    final file = await _slotFile(slotId);
    if (!await file.exists()) {
      return const VerifiedLoadResult(
        error: 'Save file does not exist.',
        signatureValid: false,
      );
    }
    try {
      final raw = await file.readAsString();
      final env = jsonDecode(raw) as Map<String, dynamic>;
      final version = env['version'] as int;
      final timestamp = env['timestamp'] as int;
      final payload = env['payload'] as String;
      final storedSig = env['sha256'] as String;
      final expectedSig = computeSignature(payload, timestamp, version);

      if (storedSig != expectedSig) {
        return const VerifiedLoadResult(
          error: 'SHA-256 signature mismatch! Save file appears tampered or corrupted.',
          signatureValid: false,
        );
      }
      final state =
          GameState.fromJson(jsonDecode(payload) as Map<String, dynamic>);
      return VerifiedLoadResult(state: state, signatureValid: true);
    } catch (e) {
      return VerifiedLoadResult(
        error: 'Failed to parse verified save: $e',
        signatureValid: false,
      );
    }
  }

  Future<List<SaveSlotMeta>> listSlots() async {
    final dir = await resolveSavesDirectory();
    final metas = <SaveSlotMeta>[];
    await for (final entity in dir.list()) {
      if (entity is! File || !entity.path.endsWith('.sov')) continue;
      try {
        final env = jsonDecode(await entity.readAsString()) as Map<String, dynamic>;
        final payload = env['payload'] as String;
        final ts = env['timestamp'] as int;
        final ver = env['version'] as int;
        final sigOk =
            (env['sha256'] as String) == computeSignature(payload, ts, ver);
        metas.add(
          SaveSlotMeta(
            slotId: (env['slotId'] as String?) ?? p.basenameWithoutExtension(entity.path),
            kingdomName: (env['kingdom'] as String?) ?? 'Unknown Realm',
            year: (env['year'] as int?) ?? 1142,
            provinces: (env['provinces'] as int?) ?? 0,
            updatedAt: DateTime.fromMillisecondsSinceEpoch(ts),
            verified: sigOk,
            filePath: entity.path,
          ),
        );
      } catch (_) {
        // Ignore broken leftover files safely.
      }
    }
    metas.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return metas;
  }

  /// Pure-Dart SHA-256 signature (zero external dependencies).
  static String computeSignature(String payload, int timestamp, int version) {
    final bytes = utf8.encode('$version|$timestamp|$_appSalt|$payload');
    return sha256Hex(bytes);
  }

  static String sha256Hex(List<int> input) {
    const k = <int>[
      0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
      0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
      0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
      0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
      0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
      0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
      0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
      0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
    ];
    int rotr(int x, int n) => ((x & 0xffffffff) >> n) | ((x << (32 - n)) & 0xffffffff);

    final bitLen = input.length * 8;
    final msg = List<int>.from(input)..add(0x80);
    while ((msg.length % 64) != 56) {
      msg.add(0);
    }
    for (var i = 7; i >= 0; i--) {
      msg.add((bitLen >> (i * 8)) & 0xff);
    }

    var h0 = 0x6a09e667;
    var h1 = 0xbb67ae85;
    var h2 = 0x3c6ef372;
    var h3 = 0xa54ff53a;
    var h4 = 0x510e527f;
    var h5 = 0x9b05688c;
    var h6 = 0x1f83d9ab;
    var h7 = 0x5be0cd19;

    final w = List<int>.filled(64, 0);
    for (var chunk = 0; chunk < msg.length; chunk += 64) {
      for (var i = 0; i < 16; i++) {
        w[i] = (msg[chunk + i * 4] << 24) |
            (msg[chunk + i * 4 + 1] << 16) |
            (msg[chunk + i * 4 + 2] << 8) |
            msg[chunk + i * 4 + 3];
      }
      for (var i = 16; i < 64; i++) {
        final s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ ((w[i - 15] & 0xffffffff) >> 3);
        final s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ ((w[i - 2] & 0xffffffff) >> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
      }

      var a = h0, b = h1, c = h2, d = h3, e = h4, f = h5, g = h6, h = h7;
      for (var i = 0; i < 64; i++) {
        final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
        final ch = (e & f) ^ ((~e & 0xffffffff) & g);
        final temp1 = (h + s1 + ch + k[i] + w[i]) & 0xffffffff;
        final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xffffffff;
        h = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xffffffff;
      }
      h0 = (h0 + a) & 0xffffffff;
      h1 = (h1 + b) & 0xffffffff;
      h2 = (h2 + c) & 0xffffffff;
      h3 = (h3 + d) & 0xffffffff;
      h4 = (h4 + e) & 0xffffffff;
      h5 = (h5 + f) & 0xffffffff;
      h6 = (h6 + g) & 0xffffffff;
      h7 = (h7 + h) & 0xffffffff;
    }

    return [h0, h1, h2, h3, h4, h5, h6, h7]
        .map((x) => (x & 0xffffffff).toRadixString(16).padLeft(8, '0'))
        .join();
  }
}
