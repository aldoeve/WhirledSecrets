import 'package:material_ui/material_ui.dart';
import 'package:whirled_secrets/service/owner.dart';
import 'package:whirled_secrets/ui/utility/text.dart';

class DeterministicLogic extends StatefulWidget {
  const DeterministicLogic({super.key});

  @override
  State<DeterministicLogic> createState() => _DeterministicLogicState();
}

class _DeterministicLogicState extends State<DeterministicLogic> {
  String _password = '';
  final _siteNameController = TextEditingController();

  void _setPassword() async {
    if (owner.isMasterKeyPresent()) {
      final password = await owner.vault.generatePassword(
        owner.passwordBytes!,
        _siteNameController.text,
        deterministic: true,
        counter: owner.counter,
      );
      setState(() {
        _password = password;
      });
    }
  }

  Widget siteNameIput() {
    return FractionallySizedBox(
      widthFactor: 0.5,
      child: basicTextForm(
        'Site',
        'Name of site',
        (_) => null,
        _siteNameController,
      ),
    );
  }

  Widget passwordField() {
    return FractionallySizedBox(
      widthFactor: 0.5,
      child: basicCopyableText(_password, context),
    );
  }

  Widget generatePasswordButton() {
    return ElevatedButton(
      onPressed: _password.isEmpty
          ? _setPassword
          : () {
              _siteNameController.clear();
              setState(() {
                _password = '';
              });
            },
      child: _password.isEmpty
          ? Text('Generate password')
          : Text('Another site'),
    );
  }

  @override
  void dispose() {
    _siteNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _password.isEmpty ? siteNameIput() : passwordField(),
            generatePasswordButton(),
          ],
        ),
      ),
    );
  }
}
