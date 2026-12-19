import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:whirled_secrets/enums/navigation.dart';

import 'package:whirled_secrets/service/owner.dart';
import 'package:whirled_secrets/ui/utility/text.dart';
import 'package:whirled_secrets/consts/password_consts.dart';

class LoginLogic extends StatefulWidget {
  const LoginLogic({super.key});

  @override
  State<LoginLogic> createState() => _LoginLogicState();
}

class _LoginLogicState extends State<LoginLogic> {
  final _formKey = GlobalKey<FormState>();
  bool _showSetupScreen = false;
  final _passwordController = TextEditingController();
  final _saltController = TextEditingController();

  void _load() async {
    final isNew = await owner.isUserNew();
    setState(() {
      _showSetupScreen = isNew;
    });
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _saltController.dispose();
    super.dispose();
  }

  String? _passwordValidator(String? s) {
    if (s == null || s.isEmpty) {
      return 'Password is required';
    }
    if (s.length < stdUserPswdLength) {
      return 'Password must be at least $stdUserPswdLength characters';
    }
    if (!pswdRe.hasMatch(s)) {
      return r'Only letters, numbers, and !@#$%^&*-_=+? are allowed';
    }
    return null;
  }

  String? _saltValidator(String? s) {
    if (s == null || s.isEmpty) {
      return null;
    }
    if (!saltRe.hasMatch(s)) {
      return 'Use uppercase in groups of 4 separated by "-" (e.g. A1B2-C3D4)';
    }
    return null;
  }

  List<Widget> _setupFields() {
    return [
      FractionallySizedBox(
        widthFactor: 0.5,
        child: basicTextForm(
          'Password',
          'Master password',
          _passwordValidator,
          _passwordController,
        ),
      ),
      FractionallySizedBox(
        widthFactor: 0.5,
        child: basicTextForm(
          'Salt',
          'Leave empty to auto generate',
          _saltValidator,
          _saltController,
        ),
      ),
    ];
  }

  Widget _loginFields() {
    return FractionallySizedBox(
      widthFactor: 0.5,
      child: basicTextForm(
        'Password',
        'Master password',
        _passwordValidator,
        _passwordController,
      ),
    );
  }

  Widget _setupButton() {
    return ElevatedButton(
      onPressed: () {
        if (!_formKey.currentState!.validate()) return;

        final pswd = _passwordController.text.trim();
        String? salt = _saltController.text.trim();

        if (salt.isEmpty) salt = null;
        owner.setupUser(pswd, salt);
        _passwordController.clear();
        _saltController.clear();
        setState(() {
          _showSetupScreen = false;
        });
      },
      child: const Text('Save'),
    );
  }

  Widget _loginButton() {
    return ElevatedButton(
      onPressed: () async {
        if (!_formKey.currentState!.validate()) return;

        final isUserValid = await owner.isUserValid(
          _passwordController.text.trim(),
        );
        if (isUserValid) {
          await owner.saveMasterKey(_passwordController.text.trim());
          if (!mounted) return;
          context.go(AppRoutes.home.path);
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Incorrect password')));
        }
      },
      child: Text('Login'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_showSetupScreen) ...[
                ..._setupFields(),
                _setupButton(),
              ] else ...[
                _loginFields(),
                _loginButton(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
