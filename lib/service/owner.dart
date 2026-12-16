import 'vault.dart';

class OwnerService {
  final Vault vault = Vault();
  List<int>? _masterKey;

  Future<bool> isUserNew() async => !(await vault.sanityCheck());

  Future<void> setupUser(String masterPassword, String? userSalt) async {
    final appSalt = vault.generateSalt();
    final inputSalt = userSalt != null
        ? vault.appTextFormatToBytes(userSalt)
        : vault.generateSalt();

    final systemHash = await vault.hashStrWithPBKDF2(masterPassword, appSalt);

    await vault.writeSalt(vault.saltToAppTextFormat(appSalt));
    await vault.writeSalt(vault.saltToAppTextFormat(inputSalt), writeAppSalt: false);
    await vault.writeUserHash(vault.byteHashToString(systemHash));
  }

  Future<bool> isUserValid(String masterPassword) async {
    final appSalt = await vault.getSalt();
    final userHash = await vault.getUserHash();
    if (appSalt == null || userHash == null) {
      return false;
    }

    final enteredHash = await vault.hashStrWithPBKDF2(
      masterPassword,
      vault.appTextFormatToBytes(appSalt),
    );
    bool isEqual = vault.compareByteHashes(
      enteredHash,
      vault.stringHashToBytes(userHash),
    );
      return isEqual;
  }

  Future<void> saveMasterKey(String masterKey) async {
    final userSalt = await vault.getSalt(getAppSalt: false);
    if (userSalt != null) {
      _masterKey = await vault.hashStrWithPBKDF2(
        masterKey,
        vault.appTextFormatToBytes(userSalt),
      );
    }
  }

  bool isMasterKeyPresent() => _masterKey != null;
}

final owner = OwnerService();
