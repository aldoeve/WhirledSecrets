import 'dart:math';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:whirled_secrets/consts/app_consts.dart';
import 'package:whirled_secrets/consts/password_consts.dart';
import 'package:whirled_secrets/consts/vault_consts.dart';
import 'package:whirled_secrets/consts/secrets_consts.dart';
import 'package:whirled_secrets/exceptions/exceptions.dart';

part 'vault.dart';
part 'byte_stream.dart';
part 'crypto_algo.dart';
part 'secure_vault.dart';

//class OwnerService {
//  final Vault vault = Vault();
//  List<int>? _masterKey;
//  int _counter = stdCounterStart;
//
//  int get counter => _counter;
//  List<int>? get passwordBytes => _masterKey;
//
//  Future<bool> isUserNew() async => !(await vault.sanityCheck());
//
//  Future<void> setupUser(String masterPassword, String? userSalt) async {
//    final appSalt = vault.generateSalt();
//    final inputSalt = userSalt != null
//        ? vault.appTextFormatToBytes(userSalt)
//        : vault.generateSalt();
//
//    final systemHash = await vault.hashStrWithPBKDF2(masterPassword, appSalt);
//
//    await vault.writeSalt(vault.saltToAppTextFormat(appSalt));
//    await vault.writeSalt(
//      vault.saltToAppTextFormat(inputSalt),
//      writeAppSalt: false,
//    );
//    await vault.writeUserHash(vault.byteHashToString(systemHash));
//  }
//
//  Future<bool> isUserValid(String masterPassword) async {
//    final appSalt = await vault.getSalt();
//    final userHash = await vault.getUserHash();
//    if (appSalt == null || userHash == null) {
//      return false;
//    }
//
//    final enteredHash = await vault.hashStrWithPBKDF2(
//      masterPassword,
//      vault.appTextFormatToBytes(appSalt),
//    );
//    bool isEqual = vault.compareByteHashes(
//      enteredHash,
//      vault.stringHashToBytes(userHash),
//    );
//    return isEqual;
//  }
//
//  Future<void> saveMasterKey(String masterKey) async {
//    final userSalt = await vault.getSalt(getAppSalt: false);
//    if (userSalt != null) {
//      _masterKey = await vault.hashStrWithPBKDF2(
//        masterKey,
//        vault.appTextFormatToBytes(userSalt),
//      );
//    }
//    final counter = await vault.getCounter();
//    if (counter != null) _counter = int.parse(counter);
//  }
//
//  Future<void> updateCounter(String counter) {
//    _counter = int.parse(counter);
//    return vault.writeCounter(counter);
//  }
//
//  bool isMasterKeyPresent() => _masterKey != null;
//}
//
//final owner = OwnerService();
