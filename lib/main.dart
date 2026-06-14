import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'controllers/auth_controller.dart';
import 'controllers/landmark_controller.dart';
import 'services/api_client.dart';
import 'theme/app_theme.dart';
import 'views/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Global error logging to capture full stack traces during debugging
  FlutterError.onError = (details) {
    FlutterError.dumpErrorToConsole(details);
    // ensure stack is printed
    if (details.stack != null) print(details.stack);
  };

  final authController = AuthController();
  final apiClient = ApiClient(tokenProvider: () => authController.token);
  authController.attachClient(apiClient);
  await authController.restoreSession();

  runZonedGuarded(
    () {
      runApp(
        SacMauVietNam(authController: authController, apiClient: apiClient),
      );
    },
    (error, stack) {
      print('UNCAUGHT ZONE ERROR: $error');
      print(stack);
    },
  );
}

class SacMauVietNam extends StatelessWidget {
  const SacMauVietNam({super.key, this.authController, this.apiClient});

  final AuthController? authController;
  final ApiClient? apiClient;

  @override
  Widget build(BuildContext context) {
    final authController = this.authController ?? AuthController();
    final apiClient =
        this.apiClient ?? ApiClient(tokenProvider: () => authController.token);
    authController.attachClient(apiClient);

    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: apiClient),
        ChangeNotifierProvider<AuthController>.value(value: authController),
        ChangeNotifierProvider(
          create: (_) => LandmarkController(apiClient: apiClient),
        ),
      ],
      child: Consumer<LandmarkController>(
        builder: (context, controller, _) {
          return MaterialApp(
            title: 'Sắc màu Việt',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark(controller.palette),
            home: const HomePage(),
          );
        },
      ),
    );
  }
}
