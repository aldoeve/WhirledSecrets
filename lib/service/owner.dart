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
import 'package:whirled_secrets/enums/character_types.dart';

part 'vault.dart';
part 'byte_stream.dart';
part 'crypto_algo.dart';
part 'secure_vault.dart';

/// Manages the app owner's setup, master password check and password
/// generation.
///
/// Use the shared [owner] instance. The usual order is:
///
/// 1. If [isUserNew] returns `true`, call [setupUser].
/// 2. Call [validateAndCachePassword] to unlock. This is needed after
///    [setupUser] too, because setup does not cache the master key.
/// 3. Call [generateDeterministicPassword].
///
/// [generateRandomPassword] does not need the master key.
class OwnerService {
  final _sv = const _SecureVault();
  List<int>? _masterKey;
  int _counter = stdCounterStart;

  /// The counter used in deterministic password generation.
  ///
  /// Loaded from storage by [validateAndCachePassword].
  int get counter => _counter;

  /// Whether the vault fails its sanity check, meaning setup is needed.
  Future<bool> isUserNew() async => !(await _sv.vaultSanityCheck());

  /// Erases the vault.
  Future<void> wipeClean() => _sv.nuke();

  /// Stores the salts, master password hash and counter for a new user.
  ///
  /// A new app salt is always generated, and is used to hash
  /// [masterPassword] for later verification.
  ///
  /// The user salt is used to derive the master key. Pass [inputUserSalt] to
  /// reuse an existing one, for example when setting up another device. If it
  /// is `null` or does not match `saltRe`, a new salt is generated without
  /// any error.
  Future<void> setupUser(String masterPassword, String? inputUserSalt) async {
    final userSalt = inputUserSalt != null && saltRe.hasMatch(inputUserSalt)
        ? _sv.saltAppTextFormatToBytes(inputUserSalt)
        : _sv.generateSalt();
    final appSalt = _sv.generateSalt();
    final systemHash = await _sv.hashRawPswd(masterPassword, appSalt);

    await _sv.writeSalt(_sv.saltBytesToAppTextFormat(appSalt));
    await _sv.writeSalt(
      _sv.saltBytesToAppTextFormat(userSalt),
      writeAppSalt: false,
    );
    await _sv.writeAppHash(_sv.byteHashToString(systemHash));
    await _sv.writeCounter(_counter.toString());
  }

  /// Checks [masterPassword] against the stored hash.
  ///
  /// On success, caches the master key, loads [counter] and returns `true`.
  /// Otherwise returns `false` and leaves any cached state unchanged.
  Future<bool> validateAndCachePassword(String masterPassword) async {
    final appSalt = _sv.saltAppTextFormatToBytes(await _sv.getSalt());
    final storedHash = _sv.stringToBytes(await _sv.getUserHash());
    final computedHash = await _sv.hashRawPswd(masterPassword, appSalt);

    final isValidUser = _sv.compareByteHashes(storedHash, computedHash);
    if (isValidUser) {
      final userSalt = _sv.saltAppTextFormatToBytes(
        await _sv.getSalt(getAppSalt: false),
      );
      _masterKey = await _sv.hashRawPswd(masterPassword, userSalt);
      _counter = int.parse(await _sv.getCounter());
    }

    return isValidUser;
  }

  /// Saves [counter] to storage and then updates [OwnerService.counter].
  ///
  /// [counter] must be an integer string. The value is written before it is
  /// parsed, so an invalid string is saved and then throws a
  /// [FormatException].
  Future<void> updateCounter(String counter) async {
    await _sv.writeCounter(counter);
    _counter = int.parse(counter);
  }

  /// Whether a master key is cached.
  bool isMasterKeyPresent() => _masterKey != null;

  /// Returns the character sets not listed in [exclusion], always in the
  /// order lowercase, uppercase, digits, symbols.
  ///
  /// A new [CharacterTypes] value must also be added to this list.
  List<String> _allowedCharacters(List<CharacterTypes> exclusion) {
    final skip = exclusion.map((e) => e.chars).toSet();
    return [
      lower,
      upper,
      digits,
      symbols,
    ].where((s) => !skip.contains(s)).toList();
  }

  /// Generates a random password of [length] characters, leaving out the
  /// character types in [exclude].
  String generateRandomPassword({
    int length = stdGeneratedPasswordLength,
    List<CharacterTypes> exclude = const [],
  }) => _sv.generateRandomPassword(
    length: length,
    characterTypes: _allowedCharacters(exclude),
  );

  /// Derives a password for [site] from the cached master key and [counter],
  /// leaving out the character types in [exclude].
  ///
  /// Throws [CriticalInfoNotFound] if no master key is cached.
  Future<String> generateDeterministicPassword(
    String site, {
    int length = stdGeneratedPasswordLength,
    List<CharacterTypes> exclude = const [],
  }) async {
    if (!isMasterKeyPresent()) {
      throw CriticalInfoNotFound(name: 'Cached hash password');
    }

    return _sv.generateDeterministicPassword(
      _masterKey!,
      site,
      length: length,
      counter: _counter,
      characterTypes: _allowedCharacters(exclude),
    );
  }

  /// Returns the users salt in the proper text format.
  Future<String> getUserSalt() => _sv.getSalt(getAppSalt: false);
}

final owner = OwnerService();
