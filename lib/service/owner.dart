import 'dart:typed_data';

import 'package:whirled_secrets/consts/app_consts.dart';

import 'vault.dart';

class OwnerService {
  final Vault vault = Vault();
  Uint8List? _password;

  Uint8List? get password => _password;

  bool isUserValid() {
    return !(_password == null);
  }
  void clear() {
    _password?.fillRange(0, _password!.length, 0);
    _password = null;
  }
  Future<bool> isUserNew(){
    return vault.keyExists(appSaltName);
  }
  bool savePassword(String _){
    return false;
  }
}

final owner = OwnerService();
