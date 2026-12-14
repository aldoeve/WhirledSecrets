import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:whirled_secrets/consts/secrets_consts.dart';

class Vault {
  final _storage = FlutterSecureStorage();

  Future<bool> keyExists(String keyName) async {
    return await _storage.containsKey(key: keyName);
  }

  List<int> generateSalt() {
    final ranGenerator = Random.secure();
    return List.generate(saltLength, (_) => ranGenerator.nextInt(keyLength));
  }
  String saltToText(List<int> salt) {
    String text = salt
      .map((b) => b.toRadixString(radix).padLeft(2, '0'))
      .join()
      .toUpperCase();
    text = text.replaceAllMapped(RegExp(r'.{4}(?=.)'), (m) => '${m[0]}-');
    return text;
  }
  List<int> humanreadableSaltToBytes(String salt) {
    final clean = salt.replaceAll('-', '');
    return [
      for (var i = 0; i < clean.length; i += 2)
        int.parse(clean.substring(i, i + 2), radix: radix)
    ];
  }
}