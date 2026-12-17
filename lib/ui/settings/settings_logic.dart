import 'package:material_ui/material_ui.dart';
import 'package:whirled_secrets/service/owner.dart';
import 'package:whirled_secrets/ui/utility/text.dart';

class SettingsLogic extends StatefulWidget {
  const SettingsLogic({super.key});

  @override
  State<SettingsLogic> createState() => _SettingsLogicState();
}

class _SettingsLogicState extends State<SettingsLogic> {
  String _salt = '';
  int _counter = 0;

  Widget showSalt() {
    return FractionallySizedBox(
      widthFactor: 0.5,
      child: basicCopyableText(_salt, context),
    );
  }

  Widget showCounter() {
    return FractionallySizedBox(
      widthFactor: 0.5,
      child: basicCopyableText(_counter.toString(), context),
    );
  }

  void _incrementCounter() {
    final newCount = _counter + 1;
    if (newCount < 100) {
      owner.updateCounter(newCount.toString());
      setState(() {
        _counter = newCount;
      });
    }
  }

  Widget incrementCounterButton() {
    return ElevatedButton(
      onPressed: _incrementCounter,
      child: Text('Increment count'),
    );
  }

  void _decrementCounter() {
    final newCount = _counter - 1;
    if (newCount > 0) {
      owner.updateCounter(newCount.toString());
      setState(() {
        _counter = newCount;
      });
    }
  }

  Widget decrementCounterButton() {
    return ElevatedButton(
      onPressed: _decrementCounter,
      child: Text('Decriment count'),
    );
  }

  void _load() async {
    final counter = owner.counter;
    final salt = await owner.vault.getSalt(getAppSalt: false) ?? '';

    setState(() {
      _salt = salt;
      _counter = counter;
    });
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            showSalt(),
            showCounter(),
            incrementCounterButton(),
            decrementCounterButton(),
          ],
        ),
      ),
    );
  }
}
