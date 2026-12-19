import 'package:material_ui/material_ui.dart';

import 'package:mostly_fatal/menus/menu_style.dart';

class PiPlaceholderPage extends StatelessWidget {
  const PiPlaceholderPage({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: menuFillDark,
        foregroundColor: menuTextLight,
      ),
      body: const Padding(
        padding: EdgeInsets.all(16),
        child: Text('Coming soon.'),
      ),
    );
  }
}
