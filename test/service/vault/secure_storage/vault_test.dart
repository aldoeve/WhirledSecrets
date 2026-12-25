import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whirled_secrets/consts/vault_consts.dart';
import 'package:whirled_secrets/service/owner.dart';

/// Contents of the in-memory secure storage, replaced before every test.
late Map<String, String> stored;

const fullVault = {
  appSaltKeyName: 'app salt',
  userSaltKeyName: 'user salt',
  pswdCounterName: '7',
  userPwdHashKeyName: 'hash',
};

void main() {
  setUp(() => fillStorage({}));

  group('Vault tests', () {
    test('Return null for values that are not stored', returnNullWhenEmpty);
    test('Read each value from its own key', readFromCorrectKeys);
    test('Write the app salt by default', writeAppSaltByDefault);
    test('Write the user salt when asked', writeUserSalt);
    test('Write the counter', writeCounter);
    test('Write the user hash', writeUserHash);
    test('Read back every written value', readBackWrittenValues);
    test('Replace existing values', replaceExistingValues);
    test('Share storage between instances', shareStorage);
    test('Sanity check passes with all entries', sanityCheckPassesWhenFull);
    test('Sanity check fails when empty', sanityCheckFailsWhenEmpty);
    test('Sanity check fails if any entry is missing', sanityCheckFailsWhenPartial);
    test('Sanity check does not validate contents', sanityCheckIgnoresContents);
    test('Nuke deletes every entry', nukeDeletesEverything);
    test('Nuke works on an empty vault', nukeEmptyVault);
  });
}

void fillStorage(Map<String, String> values) {
  stored = {...values};
  FlutterSecureStorage.setMockInitialValues(stored);
}

Future<void> returnNullWhenEmpty() async {
  final vault = TestVault();
  expect(await vault.getSalt(), isNull);
  expect(await vault.getSalt(getAppSalt: false), isNull);
  expect(await vault.getCounter(), isNull);
  expect(await vault.getUserHash(), isNull);
}

Future<void> readFromCorrectKeys() async {
  fillStorage(fullVault);
  final vault = TestVault();
  expect(await vault.getSalt(), 'app salt');
  expect(await vault.getSalt(getAppSalt: false), 'user salt');
  expect(await vault.getCounter(), '7');
  expect(await vault.getUserHash(), 'hash');
}

// The write tests compare the whole storage, so writing to a wrong or extra key
// also fails.
Future<void> writeAppSaltByDefault() async {
  await TestVault().writeSalt('salt');
  expect(stored, {appSaltKeyName: 'salt'});
}

Future<void> writeUserSalt() async {
  await TestVault().writeSalt('salt', writeAppSalt: false);
  expect(stored, {userSaltKeyName: 'salt'});
}

Future<void> writeCounter() async {
  await TestVault().writeCounter('3');
  expect(stored, {pswdCounterName: '3'});
}

Future<void> writeUserHash() async {
  await TestVault().writeAppHash('hash');
  expect(stored, {userPwdHashKeyName: 'hash'});
}

Future<void> readBackWrittenValues() async {
  final vault = TestVault();
  await vault.writeSalt('app salt');
  await vault.writeSalt('user salt', writeAppSalt: false);
  await vault.writeCounter('7');
  await vault.writeAppHash('hash');

  expect(await vault.getSalt(), 'app salt');
  expect(await vault.getSalt(getAppSalt: false), 'user salt');
  expect(await vault.getCounter(), '7');
  expect(await vault.getUserHash(), 'hash');
}

Future<void> replaceExistingValues() async {
  fillStorage(fullVault);
  final vault = TestVault();
  await vault.writeSalt('new app salt');
  await vault.writeSalt('new user salt', writeAppSalt: false);
  await vault.writeCounter('8');
  await vault.writeAppHash('new hash');

  expect(stored, {
    appSaltKeyName: 'new app salt',
    userSaltKeyName: 'new user salt',
    pswdCounterName: '8',
    userPwdHashKeyName: 'new hash',
  });
}

Future<void> shareStorage() async {
  await TestVault().writeCounter('3');
  expect(await TestVault().getCounter(), '3');
}

Future<void> sanityCheckPassesWhenFull() async {
  fillStorage(fullVault);
  expect(await TestVault().vaultSanityCheck(), isTrue);
}

Future<void> sanityCheckFailsWhenEmpty() async {
  expect(await TestVault().vaultSanityCheck(), isFalse);
}

Future<void> sanityCheckFailsWhenPartial() async {
  for (final missing in fullVault.keys) {
    fillStorage({...fullVault}..remove(missing));
    expect(
      await TestVault().vaultSanityCheck(),
      isFalse,
      reason: 'missing: $missing',
    );
  }
}

Future<void> sanityCheckIgnoresContents() async {
  fillStorage({for (final key in fullVault.keys) key: ''});
  expect(await TestVault().vaultSanityCheck(), isTrue);
}

Future<void> nukeDeletesEverything() async {
  // Entries the vault doesn't own are deleted too.
  fillStorage({...fullVault, 'OTHER': 'value'});
  final vault = TestVault();
  await vault.nuke();

  expect(stored, isEmpty);
  expect(await vault.vaultSanityCheck(), isFalse);
}

Future<void> nukeEmptyVault() async {
  await TestVault().nuke();
  expect(stored, isEmpty);
}
