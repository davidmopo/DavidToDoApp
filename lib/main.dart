import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/todo_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/todo_screen.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TodoProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, child) {
          return MaterialApp(
            title: 'David To Do App',
            theme: ThemeData.light().copyWith(),
            darkTheme: ThemeData.dark().copyWith(),
            themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            home: const TodoScreen(),
          );
        },
      ),
    );
  }
}
