import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whirled_secrets/consts/app_consts.dart';
import 'package:whirled_secrets/consts/password_consts.dart';
import 'package:whirled_secrets/consts/secrets_consts.dart';
import 'package:whirled_secrets/consts/vault_consts.dart';
import 'package:whirled_secrets/exceptions/exceptions.dart';
import 'package:whirled_secrets/service/owner.dart';

final secureVault = TestSecureVault();

/// Contents of the in-memory secure storage, replaced before every test.
late Map<String, String> stored;

final saltBytes = List.generate(saltLength, (i) => i);
const saltText = '0001-0203-0405-0607-0809-0A0B-0C0D-0E0F';
final hash = 'a' * hashStrLength;

final isMissing = isA<CriticalInfoNotFound>();
final isOutOfRange = isA<ParameterRangeExceeded>();

void main() {
  setUp(() => fillStorage({}));

  group('SecureVault read tests', () {
    test('Read each stored value', readStoredValues);
    test('Throw and name the value that is missing', throwOnMissingValues);
  });

  group('SecureVault write tests', () {
    test('Write a valid app or user salt', writeValidSalts);
    test('Reject a badly formatted salt', rejectBadSalts);
    test('Write counters across the allowed range', writeValidCounters);
    test('Reject a counter that is not an integer', rejectNonIntegerCounters);
    test('Reject a counter out of range', rejectOutOfRangeCounters);
    test('Write a hash of the right length', writeValidHash);
    test('Reject a hash of the wrong length', rejectBadHashes);
  });

  group('SecureVault storage tests', () {
    test('Sanity check needs every entry', sanityCheckNeedsEveryEntry);
    test('Nuke deletes every entry', nukeDeletesEverything);
  });

  group('SecureVault conversion tests', () {
    test('Generated salt can be formatted and stored', generatedSaltIsUsable);
    test('Convert between a hash and its bytes', convertHash);
    test('Convert between a salt and its text', convertSalt);
    test('Reject salt bytes of the wrong length', rejectBadSaltBytes);
    test('Reject salt text of the wrong length', rejectBadSaltText);
  });

  group('SecureVault hashing tests', () {
    test('Hash the shortest allowed password', hashShortestPassword);
    test('Reject a password that is too short or long', rejectBadPasswordLengths);
    test('Reject a salt of the wrong length', rejectBadHashSalts);
    test('Compare hashes', compareHashes);
  });

  group('SecureVault password tests', () {
    test('Random password uses the defaults', randomPasswordDefaults);
    test('Random password passes on its options', randomPasswordOptions);
    test('Deterministic password matches CryptoAlgo', deterministicPassword);
  });
}

void fillStorage(Map<String, String> values) {
  stored = {...values};
  FlutterSecureStorage.setMockInitialValues(stored);
}

Map<String, String> fullVault() => {
  appSaltKeyName: saltText,
  userSaltKeyName: saltText.replaceAll('0', 'F'),
  pswdCounterName: '7',
  userPwdHashKeyName: hash,
};

// ---- Read ----

Future<void> readStoredValues() async {
  fillStorage(fullVault());
  expect(await secureVault.getSalt(), stored[appSaltKeyName]);
  expect(await secureVault.getSalt(getAppSalt: false), stored[userSaltKeyName]);
  expect(await secureVault.getCounter(), '7');
  expect(await secureVault.getUserHash(), hash);
}

Future<void> throwOnMissingValues() async {
  final reads = {
    appSaltKeyName: () => secureVault.getSalt(),
    userSaltKeyName: () => secureVault.getSalt(getAppSalt: false),
    pswdCounterName: secureVault.getCounter,
    userPwdHashKeyName: secureVault.getUserHash,
  };
  for (final MapEntry(key: name, value: read) in reads.entries) {
    // Everything else is present, so only the missing value can be to blame.
    fillStorage(fullVault()..remove(name));
    await expectLater(read, throwsA(isMissing.having((e) => e.name, 'name', name)));
  }
}

// ---- Write ----

Future<void> writeValidSalts() async {
  await secureVault.writeSalt(saltText);
  expect(stored, {appSaltKeyName: saltText});

  fillStorage({});
  await secureVault.writeSalt(saltText, writeAppSalt: false);
  expect(stored, {userSaltKeyName: saltText});
}

void rejectBadSalts() {
  final badSalts = [
    '',
    'not a salt',
    saltText.toLowerCase(),
    saltText.replaceAll('-', ''),
    saltText.replaceAll('F', 'G'),
    '$saltText-',
    ' $saltText',
  ];
  for (final salt in badSalts) {
    expect(
      () => secureVault.writeSalt(salt),
      throwsArgumentError,
      reason: 'salt: "$salt"',
    );
  }
  expect(stored, isEmpty);
}

Future<void> writeValidCounters() async {
  for (final counter in ['0', '1', '$maxInt']) {
    await secureVault.writeCounter(counter);
    expect(stored, {pswdCounterName: counter});
  }
}

void rejectNonIntegerCounters() {
  for (final counter in ['', 'abc', '1.5', '1 2']) {
    expect(
      () => secureVault.writeCounter(counter),
      throwsArgumentError,
      reason: 'counter: "$counter"',
    );
  }
  expect(stored, isEmpty);
}

void rejectOutOfRangeCounters() {
  for (final counter in [-1, maxInt + 1]) {
    expect(
      () => secureVault.writeCounter('$counter'),
      throwsA(
        isOutOfRange
            .having((e) => e.lower, 'lower', 0)
            .having((e) => e.upper, 'upper', maxInt)
            .having((e) => e.got, 'got', counter),
      ),
    );
  }
  expect(stored, isEmpty);
}

Future<void> writeValidHash() async {
  await secureVault.writeAppHash(hash);
  expect(stored, {userPwdHashKeyName: hash});
}

void rejectBadHashes() {
  for (final bad in ['', hash.substring(1), '${hash}a']) {
    expect(() => secureVault.writeAppHash(bad), throwsArgumentError);
  }
  expect(stored, isEmpty);
}

// ---- Storage ----

Future<void> sanityCheckNeedsEveryEntry() async {
  fillStorage(fullVault());
  expect(await secureVault.vaultSanityCheck(), isTrue);

  for (final missing in fullVault().keys) {
    fillStorage(fullVault()..remove(missing));
    expect(
      await secureVault.vaultSanityCheck(),
      isFalse,
      reason: 'missing: $missing',
    );
  }
}

Future<void> nukeDeletesEverything() async {
  fillStorage(fullVault());
  await secureVault.nuke();
  expect(stored, isEmpty);
}

// ---- Conversion ----

Future<void> generatedSaltIsUsable() async {
  final salt = secureVault.generateSalt();
  expect(salt, hasLength(saltLength));

  final text = secureVault.saltBytesToAppTextFormat(salt);
  await secureVault.writeSalt(text);
  expect(secureVault.saltAppTextFormatToBytes(await secureVault.getSalt()), salt);
}

void convertHash() {
  expect(secureVault.byteHashToString([0, 171, 255]), '00abff');
  expect(secureVault.stringToBytes('00abff'), [0, 171, 255]);
}

void convertSalt() {
  expect(secureVault.saltBytesToAppTextFormat(saltBytes), saltText);
  expect(secureVault.saltAppTextFormatToBytes(saltText), saltBytes);
}

void rejectBadSaltBytes() {
  for (final bad in [<int>[], saltBytes.sublist(1), [...saltBytes, 0]]) {
    expect(() => secureVault.saltBytesToAppTextFormat(bad), throwsArgumentError);
  }
}

void rejectBadSaltText() {
  for (final bad in ['', 'ABCD', saltText.substring(1), '${saltText}0']) {
    expect(() => secureVault.saltAppTextFormatToBytes(bad), throwsArgumentError);
  }
}

// ---- Hashing ----

Future<void> hashShortestPassword() async {
  const password = 'twelve chars';
  expect(password, hasLength(stdUserPswdLength));

  // Expected hash was computed with Python's hashlib.pbkdf2_hmac.
  final result = await secureVault.hashRawPswd(password, saltBytes);
  expect(secureVault.byteHashToString(result), 'c5839f2c782eb5942851e4ca3dcdd4be37253a8b57b09a180338fd1c8e42a055');
}

void rejectBadPasswordLengths() {
  for (final length in [0, stdUserPswdLength - 1, maxInt + 1]) {
    expect(
      () => secureVault.hashRawPswd('a' * length, saltBytes),
      throwsA(
        isOutOfRange
            .having((e) => e.lower, 'lower', stdUserPswdLength)
            .having((e) => e.upper, 'upper', maxInt)
            .having((e) => e.got, 'got', length),
      ),
    );
  }
}

void rejectBadHashSalts() {
  for (final bad in [<int>[], saltBytes.sublist(1), [...saltBytes, 0]]) {
    expect(
      () => secureVault.hashRawPswd('a' * stdUserPswdLength, bad),
      throwsArgumentError,
    );
  }
}

void compareHashes() {
  expect(secureVault.compareByteHashes([1, 2], [1, 2]), isTrue);
  expect(secureVault.compareByteHashes([1, 2], [1, 3]), isFalse);
  expect(secureVault.compareByteHashes([1, 2], [1]), isFalse);
}

// ---- Passwords ----

void randomPasswordDefaults() {
  final pswd = secureVault.generateRandomPassword();
  expect(pswd, hasLength(stdGeneratedPasswordLength));
  for (final type in [lower, upper, digits, symbols]) {
    expect(pswd.split('').any(type.contains), isTrue, reason: 'type: $type');
  }
}

void randomPasswordOptions() {
  final pswd = secureVault.generateRandomPassword(
    length: 30,
    characterTypes: [digits],
  );
  expect(pswd, matches(RegExp(r'^[0-9]{30}$')));
}

Future<void> deterministicPassword() async {
  // The passwords themselves are covered by the CryptoAlgo known answers.
  final algos = TestCryptoAlgos();
  final key = List.generate(32, (i) => i);

  expect(
    await secureVault.generateDeterministicPassword(key, 'example.com', counter: 2),
    await algos.generateDeterministicPassword(key, 'example.com', counter: 2),
  );
  expect(
    await secureVault.generateDeterministicPassword(
      key,
      'example.com',
      counter: 2,
      length: 30,
      characterTypes: [upper, digits],
    ),
    await algos.generateDeterministicPassword(
      key,
      'example.com',
      counter: 2,
      length: 30,
      characterTypes: [upper, digits],
    ),
  );
}
