import 'dart:convert';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart';

class YandexCrypto {
  static const List<int> _magic = <int>[0x59, 0x44, 0x53, 0x45]; // "YDSE"

  static bool isEncrypted(List<int> bytes) {
    if (bytes.length < _magic.length + 16) return false;
    for (var i = 0; i < _magic.length; i++) {
      if (bytes[i] != _magic[i]) return false;
    }
    return true;
  }

  static Uint8List encrypt(Uint8List plain, String passphrase) {
    final keyBytes = _keyBytes(passphrase);
    final iv = IV.fromSecureRandom(16);
    final encrypter = Encrypter(AES(Key(Uint8List.fromList(keyBytes))));
    final encrypted = encrypter.encryptBytes(plain, iv: iv);
    final out = BytesBuilder();
    out.add(_magic);
    out.add(iv.bytes);
    out.add(encrypted.bytes);
    return out.toBytes();
  }

  static Uint8List decrypt(Uint8List input, String passphrase) {
    if (!isEncrypted(input)) return input;
    final keyBytes = _keyBytes(passphrase);
    final iv = IV(input.sublist(_magic.length, _magic.length + 16));
    final cipher = input.sublist(_magic.length + 16);
    final encrypter = Encrypter(AES(Key(Uint8List.fromList(keyBytes))));
    return Uint8List.fromList(
      encrypter.decryptBytes(Encrypted(cipher), iv: iv),
    );
  }

  static List<int> _keyBytes(String passphrase) {
    final source = utf8.encode(passphrase);
    final out = List<int>.filled(32, 0);
    for (var i = 0; i < source.length && i < 32; i++) {
      out[i] = source[i];
    }
    // Mix short passphrases deterministically so the key is not all zeros.
    if (source.length < 32) {
      for (var i = source.length; i < 32; i++) {
        out[i] = (source[i % source.length] + i) & 0xff;
      }
    }
    return out;
  }
}
