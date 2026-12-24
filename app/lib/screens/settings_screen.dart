import 'package:material_ui/material_ui.dart';

import '../state/bowling_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final BowlingController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final tr = controller.tr;
        return Scaffold(
          appBar: AppBar(title: Text(tr('Pengaturan', 'Settings'))),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                tr('Bahasa aplikasi', 'App language'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              RadioGroup<String>(
                groupValue: controller.language,
                onChanged: (value) {
                  if (value != null) controller.setLanguage(value);
                },
                child: const Column(
                  children: [
                    RadioListTile<String>(
                      value: 'id',
                      title: Text('Bahasa Indonesia'),
                    ),
                    RadioListTile<String>(
                      value: 'en',
                      title: Text('English'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 30),
              SwitchListTile(
                value: controller.dark,
                title: Text(tr('Mode gelap', 'Dark mode')),
                secondary: Icon(
                  controller.dark ? Icons.dark_mode : Icons.light_mode,
                ),
                onChanged: controller.setDarkMode,
              ),
            ],
          ),
        );
      },
    );
  }
}
