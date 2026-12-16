import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:whirled_secrets/enums/navigation.dart';

class HomeLogic extends StatefulWidget {
  const HomeLogic({super.key});

  @override
  State<HomeLogic> createState() => _HomeLogicState();
}

class _HomeLogicState extends State<HomeLogic>{

  void _swapToRandomView() => context.push(AppRoutes.random.path);

  void _swapTOdeterministicView() => context.push(AppRoutes.deterministic.path);

  void _swapToSettings() => context.push(AppRoutes.settings.path);

  List<Widget> homeButtons() {
    return [
      ElevatedButton(onPressed: _swapToRandomView, child: Text('Fully Random Password')),
      ElevatedButton(onPressed: _swapTOdeterministicView, child: Text('Deterministic Password')),
      ElevatedButton(onPressed: _swapToSettings, child: Text('Settings')),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [...homeButtons()],
      ),
    ));
  }
}