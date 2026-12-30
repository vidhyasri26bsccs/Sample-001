import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'repositories/auth_repository.dart';
import 'repositories/storage_repository.dart';
import 'screens/main_shell.dart';
import 'screens/welcome_auth_screen.dart';
import 'services/notification_service.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'widgets/common_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState(
    authRepository: AuthRepository(),
    storageRepository: StorageRepository(),
    notificationService: NotificationService(),
  )..initialize();

  runApp(CaregiverCareApp(appState: appState));
}

class CaregiverCareApp extends StatelessWidget {
  final AppState appState;
  const CaregiverCareApp({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: Consumer<AppState>(
        builder: (context, state, _) {
          return MaterialApp(
            title: 'CaregiverCare',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme(),
            darkTheme: AppTheme.darkTheme(),
            themeMode: state.preferences.themeMode,
            home: _buildHome(state),
          );
        },
      ),
    );
  }

  Widget _buildHome(AppState state) {
    if (state.isLoading) {
      return const Scaffold(body: LoadingView());
    }
    if (state.errorMessage != null) {
      return Scaffold(
        body: EmptyStateView(
          icon: Icons.error_outline_rounded,
          title: 'Unable to start',
          message: state.errorMessage!,
          actionLabel: 'Retry',
          onAction: state.initialize,
        ),
      );
    }
    if (state.currentUser == null) {
      return const WelcomeAuthScreen();
    }
    return const MainShell();
  }
}
