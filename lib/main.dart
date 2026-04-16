import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/designsystem/theme/app_theme.dart';
import '../core/designsystem/theme/app_colors.dart';
import '../core/services/notification_service.dart';
import '../core/services/notification_helper.dart';
import '../core/services/background_task_service.dart';
import '../core/services/habit_seeder.dart';
import '../di/service_locator.dart';
import '../data/local/database/app_database.dart';
import '../ui/screens/splash/splash_screen.dart';
import '../ui/screens/onboarding/onboarding_screen.dart';
import '../ui/screens/onboarding/get_started_screen.dart';
import '../ui/screens/auth/sign_in_screen.dart';
import '../ui/screens/auth/sign_up_screen.dart';
import '../ui/screens/auth/forgot_password_screen.dart';
import '../ui/screens/auth/account_setup_screen.dart';
import '../ui/screens/home/home_screen.dart';
import '../ui/screens/habits/habits_screen.dart';
import '../ui/screens/progress/progress_screen.dart';
import '../ui/screens/profile/profile_screen.dart';
import '../ui/screens/profile/achievement_list_screen.dart';
import '../ui/screens/profile/settings_screen.dart';
import '../ui/screens/profile/subscription_screen.dart';
import '../ui/screens/progress/report_detail_screen.dart';
import '../ui/screens/mood/mood_journal_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await setupDependencies();
  
  await getIt<NotificationService>().initialize();
  await getIt<NotificationHelper>().initialize();
  
  final db = AppDatabase.instance;
  await HabitSeeder.seedHabits(db);
  
  await getIt<BackgroundTaskService>().initialize();
  await getIt<BackgroundTaskService>().schedulePeriodicSync();
  
  runApp(
    const ProviderScope(
      child: HabitFlowApp(),
    ),
  );
}

class HabitFlowApp extends ConsumerWidget {
  const HabitFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'HabitFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}

class AppRoutes {
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String signIn = '/auth/sign_in';
  static const String signUp = '/auth/sign_up';
  static const String forgotPassword = '/auth/forgot_password';
  static const String accountSetup = '/auth/account_setup';
  static const String main = '/main';
  static const String home = '/home';
  static const String habits = '/habits';
  static const String progress = '/progress';
  static const String profile = '/profile';
  static const String achievementList = '/achievement_list';
  static const String settings = '/settings';
  static const String subscription = '/subscription';
  static const String reportDetail = '/report_detail';
  static const String addHabit = '/add_habit';
  static const String moodJournal = '/mood_journal';
}

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: true,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/get_started',
        name: 'getStarted',
        builder: (context, state) => const GetStartedScreen(),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        name: 'signIn',
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        name: 'signUp',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: 'forgotPassword',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.accountSetup,
        name: 'accountSetup',
        builder: (context, state) => const AccountSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.main,
        name: 'main',
        builder: (context, state) => const MainScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        builder: (context, state) => const HomeTabScreen(),
      ),
      GoRoute(
        path: AppRoutes.habits,
        name: 'habits',
        builder: (context, state) => const HabitsTabScreen(),
      ),
      GoRoute(
        path: AppRoutes.progress,
        name: 'progress',
        builder: (context, state) => const ProgressTabScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        name: 'profile',
        builder: (context, state) => const ProfileTabScreen(),
      ),
      GoRoute(
        path: AppRoutes.achievementList,
        name: 'achievementList',
        builder: (context, state) => const AchievementListScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.subscription,
        name: 'subscription',
        builder: (context, state) => const SubscriptionScreen(),
      ),
      GoRoute(
        path: AppRoutes.reportDetail,
        name: 'reportDetail',
        builder: (context, state) => const ReportDetailScreen(),
      ),
      GoRoute(
        path: AppRoutes.moodJournal,
        name: 'moodJournal',
        builder: (context, state) => const MoodJournalScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: AppColors.error,
            ),
            const SizedBox(height: 16),
            const Text('Page not found'),
            const SizedBox(height: 8),
            Text(state.uri.path),
          ],
        ),
      ),
    ),
  );
});

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  
  final List<Widget> _screens = [
    const HomeTabScreen(),
    const HabitsTabScreen(),
    const ProgressTabScreen(),
    const ProfileTabScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              offset: const Offset(0, -1),
              blurRadius: 8,
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(0, Icons.home_rounded, Icons.home_outlined, 'Home'),
                _buildNavItem(1, Icons.check_circle, Icons.check_circle_outline, 'Habits'),
                _buildNavItem(2, Icons.bar_chart_rounded, Icons.bar_chart_outlined, 'Progress'),
                _buildNavItem(3, Icons.person_rounded, Icons.person_outline, 'Profile'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData activeIcon, IconData inactiveIcon, String label) {
    final isActive = _currentIndex == index;
    
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primaryLight : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : inactiveIcon,
              color: isActive ? AppColors.primary : AppColors.textSecondary,
              size: 24,
            ),
            if (isActive) ...[
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}