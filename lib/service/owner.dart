import 'vault.dart';

class OwnerService {
  final Vault vault = Vault();
  List<int>? _masterKey;

  Future<bool> isUserValid(String masterPassword) async {
    final appSalt = await vault.getSalt();
    final userHash = await vault.getUserHash();
    if (appSalt == null || userHash == null) {
      return false;
    }

    final enteredHash = await vault.deriveHash(
      masterPassword, 
      vault.humanreadableSaltToBytes(appSalt)
    );
    bool isEqual = vault.compareHashes(
      enteredHash,
      vault.hexToBytes(userHash)
    );
    if (isEqual) {
      _masterKey = enteredHash;
    }
    return isEqual;
  }
  Future<bool> isUserNew() async {
    return !(await vault.sanityCheck());
  }
  Future<void> setupUser(String masterPassword, String? userEnteredSalt) async {
    final appSalt = userEnteredSalt != null ?
      vault.humanreadableSaltToBytes(userEnteredSalt) :
      vault.generateSalt()
    ;
    final derivedHash = await vault.deriveHash(masterPassword, appSalt);

    await vault.writeSalt(vault.saltToText(appSalt));
    await vault.writeUserHash(vault.bytesToHex(derivedHash));
  }
}

final owner = OwnerService();
