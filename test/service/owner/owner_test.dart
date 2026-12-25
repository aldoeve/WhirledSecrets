// Hashing a master password takes seconds, so allow more than the default 30.
@Timeout(Duration(minutes: 3))
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whirled_secrets/consts/app_consts.dart';
import 'package:whirled_secrets/consts/password_consts.dart';
import 'package:whirled_secrets/consts/secrets_consts.dart';
import 'package:whirled_secrets/consts/vault_consts.dart';
import 'package:whirled_secrets/enums/character_types.dart';
import 'package:whirled_secrets/exceptions/exceptions.dart';
import 'package:whirled_secrets/service/owner.dart';

/// Contents of the in-memory secure storage, replaced before every test.
late Map<String, String> stored;

const masterPassword = 'correct horse battery';
const wrongPassword = 'incorrect horse battery';
const site = 'example.com';

const appSalt = '0001-0203-0405-0607-0809-0A0B-0C0D-0E0F';
const userSalt = '1011-1213-1415-1617-1819-1A1B-1C1D-1E1F';

/// An existing user's vault. The hash is [masterPassword] with [appSalt],
/// computed with Python's hashlib.pbkdf2_hmac.
const existingUser = {
  appSaltKeyName: appSalt,
  userSaltKeyName: userSalt,
  pswdCounterName: '7',
  userPwdHashKeyName:
      'bb06c8c0b1dd5bfd4e40f4e297a2d0e64da7ef94b4b8ec20989021c8b41536ad',
};

void main() {
  setUp(() => fillStorage({}));

  group('Owner locked tests', () {
    test('Start locked with the standard counter', startLocked);
    test('User is new until every entry is stored', isNewUntilVaultIsFull);
    test('Wipe clean makes the user new again', wipeCleanErasesVault);
    test('Return the user salt', returnUserSalt);
    test('Throw when there is no user salt', throwOnMissingUserSalt);
    test('Update the counter in storage and memory', updateValidCounter);
    test('A bad counter changes nothing', rejectBadCounters);
    test('Deterministic password needs the master key', deterministicNeedsKey);
    test('Validating without a vault throws', validateWithoutVault);
    test('Setup with a short password stores nothing', setupWithShortPassword);
    test('Random password uses the defaults', randomPasswordDefaults);
    test('Random password leaves out excluded types', randomPasswordExcludes);
  });

  group('Owner setup tests', () {
    test('Reuse a valid user salt', setupReusesSalt);
    test('Replace an invalid user salt', setupReplacesBadSalt);
    test('A new user can unlock after setup', setupThenUnlock);
  });

  group('Owner unlock tests', () {
    // Unlocking is slow, so these tests share one unlocked owner.
    late OwnerService unlocked;

    setUpAll(() async {
      fillStorage(existingUser);
      unlocked = OwnerService();
      expect(await unlocked.validateAndCachePassword(masterPassword), isTrue);
    });

    test('Cache the key and load the counter', () => unlockCachesState(unlocked));
    test('Match known passwords', () => matchKnownPasswords(unlocked));
    test('Counter changes the password', () => counterChangesPassword(unlocked));
    test('Wrong password keeps the cached state', () => keepCachedState(unlocked));
    test('Wrong password does not unlock', wrongPasswordStaysLocked);
  });
}

void fillStorage(Map<String, String> values) {
  stored = {...values};
  FlutterSecureStorage.setMockInitialValues(stored);
}

// ---- Locked ----

void startLocked() {
  final owner = OwnerService();
  expect(owner.isMasterKeyPresent(), isFalse);
  expect(owner.counter, stdCounterStart);
}

Future<void> isNewUntilVaultIsFull() async {
  final owner = OwnerService();
  expect(await owner.isUserNew(), isTrue);

  for (final missing in existingUser.keys) {
    fillStorage({...existingUser}..remove(missing));
    expect(await owner.isUserNew(), isTrue, reason: 'missing: $missing');
  }

  fillStorage(existingUser);
  expect(await owner.isUserNew(), isFalse);
}

Future<void> wipeCleanErasesVault() async {
  fillStorage(existingUser);
  final owner = OwnerService();
  await owner.wipeClean();
  expect(stored, isEmpty);
  expect(await owner.isUserNew(), isTrue);
}

Future<void> returnUserSalt() async {
  fillStorage(existingUser);
  expect(await OwnerService().getUserSalt(), userSalt);
}

Future<void> throwOnMissingUserSalt() async {
  await expectLater(
    OwnerService().getUserSalt(),
    throwsA(
      isA<CriticalInfoNotFound>().having((e) => e.name, 'name', userSaltKeyName),
    ),
  );
}

Future<void> updateValidCounter() async {
  final owner = OwnerService();
  await owner.updateCounter('42');
  expect(owner.counter, 42);
  expect(stored, {pswdCounterName: '42'});
}

Future<void> rejectBadCounters() async {
  fillStorage(existingUser);
  final owner = OwnerService();

  await expectLater(owner.updateCounter('abc'), throwsArgumentError);
  for (final counter in [-1, maxInt + 1]) {
    await expectLater(
      owner.updateCounter('$counter'),
      throwsA(isA<ParameterRangeExceeded>()),
    );
  }

  expect(owner.counter, stdCounterStart);
  expect(stored, existingUser);
}

Future<void> deterministicNeedsKey() async {
  await expectLater(
    OwnerService().generateDeterministicPassword(site),
    throwsA(isA<CriticalInfoNotFound>()),
  );
}

Future<void> validateWithoutVault() async {
  final owner = OwnerService();
  await expectLater(
    owner.validateAndCachePassword(masterPassword),
    throwsA(
      isA<CriticalInfoNotFound>().having((e) => e.name, 'name', appSaltKeyName),
    ),
  );
  expect(owner.isMasterKeyPresent(), isFalse);
}

Future<void> setupWithShortPassword() async {
  await expectLater(
    OwnerService().setupUser('a' * (stdUserPswdLength - 1), null),
    throwsA(isA<ParameterRangeExceeded>()),
  );
  expect(stored, isEmpty);
}

void randomPasswordDefaults() {
  final pswd = OwnerService().generateRandomPassword();
  expect(pswd, hasLength(stdGeneratedPasswordLength));
  for (final type in CharacterTypes.values) {
    expect(hasType(pswd, type), isTrue, reason: 'type: $type');
  }
}

void randomPasswordExcludes() {
  final owner = OwnerService();
  for (final excluded in CharacterTypes.values) {
    final pswd = owner.generateRandomPassword(length: 40, exclude: [excluded]);
    expect(pswd, hasLength(40));
    // Every other type must still be there.
    for (final type in CharacterTypes.values) {
      expect(
        hasType(pswd, type),
        type != excluded,
        reason: 'excluded: $excluded, type: $type',
      );
    }
  }
}

bool hasType(String pswd, CharacterTypes type) =>
    pswd.split('').any(type.chars.contains);

// ---- Setup ----

/// Checks that setup stored a complete vault in the right formats.
void expectNewVault() {
  expect(stored.keys, unorderedEquals(existingUser.keys));
  for (final name in [appSaltKeyName, userSaltKeyName]) {
    expect(stored[name], hasLength(formatedSaltStrLength));
    expect(stored[name], matches(saltRe));
  }
  expect(stored[appSaltKeyName], isNot(stored[userSaltKeyName]));
  expect(stored[userPwdHashKeyName], matches(RegExp(r'^[0-9a-f]{64}$')));
  expect(stored[pswdCounterName], '$stdCounterStart');
}

Future<void> setupReusesSalt() async {
  final owner = OwnerService();
  await owner.setupUser(masterPassword, userSalt);
  expectNewVault();
  expect(stored[userSaltKeyName], userSalt);
  // Setup alone does not unlock.
  expect(owner.isMasterKeyPresent(), isFalse);
}

Future<void> setupReplacesBadSalt() async {
  await OwnerService().setupUser(masterPassword, 'not a salt');
  expectNewVault();
}

Future<void> setupThenUnlock() async {
  final owner = OwnerService();
  await owner.setupUser(masterPassword, null);
  expectNewVault();
  expect(await owner.isUserNew(), isFalse);

  expect(await owner.validateAndCachePassword(masterPassword), isTrue);
  expect(owner.isMasterKeyPresent(), isTrue);
  expect(owner.counter, stdCounterStart);
}

// ---- Unlock ----

void unlockCachesState(OwnerService unlocked) {
  expect(unlocked.isMasterKeyPresent(), isTrue);
  expect(unlocked.counter, 7);
}

// Expected passwords were computed with a separate Python implementation. If
// one of these fails, every password users have already generated will change.
Future<void> matchKnownPasswords(OwnerService unlocked) async {
  expect(
    await unlocked.generateDeterministicPassword(site),
    'FJk-q2nCMKy?v-GG8Z67',
  );
  expect(
    await unlocked.generateDeterministicPassword(
      site,
      length: 12,
      exclude: [CharacterTypes.symbolChars],
    ),
    'K8JaAfxIIq7T',
  );
}

Future<void> counterChangesPassword(OwnerService unlocked) async {
  addTearDown(() => unlocked.updateCounter('7'));
  await unlocked.updateCounter('8');
  expect(
    await unlocked.generateDeterministicPassword(site),
    'WS2L59*GLab%ug9?BiiT',
  );
}

Future<void> keepCachedState(OwnerService unlocked) async {
  // A different stored counter shows that it is not loaded on failure.
  fillStorage({...existingUser, pswdCounterName: '99'});
  expect(await unlocked.validateAndCachePassword(wrongPassword), isFalse);
  expect(unlocked.counter, 7);
  expect(
    await unlocked.generateDeterministicPassword(site),
    'FJk-q2nCMKy?v-GG8Z67',
  );
}

Future<void> wrongPasswordStaysLocked() async {
  fillStorage(existingUser);
  final owner = OwnerService();
  expect(await owner.validateAndCachePassword(wrongPassword), isFalse);
  expect(owner.isMasterKeyPresent(), isFalse);
  expect(owner.counter, stdCounterStart);
}
