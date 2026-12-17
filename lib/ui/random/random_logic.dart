import 'package:material_ui/material_ui.dart';
import 'package:whirled_secrets/service/owner.dart';
import 'package:whirled_secrets/ui/utility/text.dart';

class RandomLogic extends StatefulWidget {
  const RandomLogic({super.key});

  @override
  State<RandomLogic> createState() => _RandomLogicState();
}

class _RandomLogicState extends State<RandomLogic> {
  String _password = '';

  void _setNewPswd() async {
    if (owner.isMasterKeyPresent()) {
      final randomPassword = await owner.vault.generatePassword(
        owner.passwordBytes!,
        '',
      );
      setState(() {
        _password = randomPassword;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _setNewPswd();
  }

  Widget passwordField() {
    return FractionallySizedBox(
      widthFactor: 0.5,
      child: basicCopyableText(_password, context),
    );
  }

  Widget newPswdButton() {
    return ElevatedButton(
      onPressed: _setNewPswd,
      child: Text('Another Password'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [passwordField(), newPswdButton()],
        ),
      ),
    );
  }
}
