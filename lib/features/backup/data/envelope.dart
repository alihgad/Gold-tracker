import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

enum BackupIssue {
  invalid,
  authentication,
  version,
  tooLarge,
  passphrase,
  changed,
}

const maxBackupBytes = 32 * 1024 * 1024;
const _headerSize = 37;
const _tagSize = 16;
const _iterations = 600000;
const _magic = 0x474c4454;
const _version = 1;

/// The header is public but authenticated along with the encrypted payload.
/// Call from the backup worker isolate, never the UI isolate.
abstract final class Envelope {
  static final _cipher = AesGcm.with256bits();

  static Future<SecretKey> _key(String password, Uint8List header) {
    final bytes = utf8.encode(password);
    if (bytes.isEmpty || bytes.length > 1024) {
      throw BackupIssue.passphrase;
    }
    return Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: _iterations,
      bits: 256,
    ).deriveKey(secretKey: SecretKey(bytes), nonce: header.sublist(9, 25));
  }

  static Future<Uint8List> seal(Uint8List clear, String password) async {
    final random = Random.secure();
    final salt = Uint8List.fromList(
      List.generate(16, (_) => random.nextInt(256)),
    );
    final nonce = Uint8List.fromList(
      List.generate(12, (_) => random.nextInt(256)),
    );
    return _seal(clear, password, salt, nonce);
  }

  /// Deterministic hook for independent format vectors. Never use for exports.
  static Future<Uint8List> sealWithParameters(
    Uint8List clear,
    String password, {
    required Uint8List salt,
    required Uint8List nonce,
  }) {
    if (salt.length != 16 || nonce.length != 12) throw BackupIssue.invalid;
    return _seal(clear, password, salt, nonce);
  }

  static Future<Uint8List> _seal(
    Uint8List clear,
    String password,
    Uint8List salt,
    Uint8List nonce,
  ) async {
    if (clear.length > maxBackupBytes - _headerSize - _tagSize) {
      throw BackupIssue.tooLarge;
    }
    if (clear.length < 2) throw BackupIssue.invalid;
    final header = Uint8List(_headerSize);
    ByteData.sublistView(header)
      ..setUint32(0, _magic)
      ..setUint8(4, _version)
      ..setUint32(5, _iterations);
    header.setRange(9, 25, salt);
    header.setRange(25, 37, nonce);
    final box = await _cipher.encrypt(
      clear,
      secretKey: await _key(password, header),
      nonce: header.sublist(25),
      aad: header,
    );
    return (BytesBuilder(copy: false)
          ..add(header)
          ..add(box.cipherText)
          ..add(box.mac.bytes))
        .takeBytes();
  }

  static Future<List<int>> open(Uint8List bytes, String password) async {
    if (bytes.length > maxBackupBytes) throw BackupIssue.tooLarge;
    if (bytes.length < _headerSize + _tagSize + 2) throw BackupIssue.invalid;
    final fields = ByteData.sublistView(bytes);
    if (fields.getUint32(0) != _magic) throw BackupIssue.invalid;
    if (fields.getUint8(4) != _version) throw BackupIssue.version;
    if (fields.getUint32(5) != _iterations) throw BackupIssue.invalid;
    final header = bytes.sublist(0, _headerSize);
    final tagOffset = bytes.length - _tagSize;
    final box = SecretBox(
      Uint8List.sublistView(bytes, _headerSize, tagOffset),
      nonce: header.sublist(25),
      mac: Mac(bytes.sublist(tagOffset)),
    );
    try {
      return await _cipher.decrypt(
        box,
        secretKey: await _key(password, header),
        aad: header,
      );
    } on SecretBoxAuthenticationError {
      throw BackupIssue.authentication;
    }
  }
}
