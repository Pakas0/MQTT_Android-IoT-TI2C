import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/database_service.dart';
import 'services/mqtt_service.dart';
import 'services/suggestion_service.dart';
import 'viewmodels/login_viewmodel.dart';
import 'viewmodels/dashboard_viewmodel.dart';
import 'screens/login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<DatabaseService>(create: (_) => DatabaseService()),
        Provider<MqttService>(create: (_) => MqttService()),
        Provider<SuggestionService>(create: (_) => SuggestionService()),
        
        ChangeNotifierProxyProvider2<MqttService, DatabaseService, LoginViewModel>(
          create: (context) => LoginViewModel(
            context.read<MqttService>(),
            context.read<DatabaseService>(),
          ),
          update: (context, mqtt, db, previous) => previous ?? LoginViewModel(mqtt, db),
        ),
        
        ChangeNotifierProxyProvider3<MqttService, DatabaseService, SuggestionService, DashboardViewModel>(
          create: (context) => DashboardViewModel(
            context.read<MqttService>(),
            context.read<DatabaseService>(),
            context.read<SuggestionService>(),
          ),
          update: (context, mqtt, db, sugg, previous) => 
            previous ?? DashboardViewModel(mqtt, db, sugg),
        ),
      ],
      child: MaterialApp(
        title: 'MQTT Monitor',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.deepPurple,
          primaryColor: const Color(0xFF6200EA), // Deep purple A700
          primaryColorDark: const Color(0xFF311B92),
          scaffoldBackgroundColor: Colors.grey.shade50,
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6200EA),
              foregroundColor: Colors.white,
            ),
          ),
        ),
        home: const LoginScreen(),
      ),
    );
  }
}
