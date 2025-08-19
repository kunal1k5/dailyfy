import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

// State + Models
import 'package:dailyfy/models/task_model.dart';
import 'package:dailyfy/models/chat_models.dart';

// UI
import 'package:dailyfy/screens/auth/login_screen.dart';
import 'package:dailyfy/screens/main_screen.dart';
import 'package:dailyfy/theme/app_theme.dart';

// Notifications (correct package path)
import 'package:dailyfy/screens/notifications/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // Init local notifications
  await NotificationService.instance.init();

  runApp(const DailyfyApp());
}

class DailyfyApp extends StatelessWidget {
  const DailyfyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppState()),
        ChangeNotifierProvider(create: (_) => TaskProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()..seedDemo()),
      ],
      child: Consumer<AppState>(
        builder: (context, app, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Dailyfy',
            themeMode: app.themeMode,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            home: app.isLoggedIn ? const MainScreen() : const LoginScreen(),
          );
        },
      ),
    );
  }
}