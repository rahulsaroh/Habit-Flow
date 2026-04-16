import 'package:get_it/get_it.dart';
import '../data/local/database/app_database.dart';
import '../data/repository/habit_repository.dart';
import '../data/repository/mood_repository.dart';
import '../data/repository/preferences_repository.dart';
import '../core/services/notification_service.dart';
import '../core/services/notification_helper.dart';
import '../core/services/background_task_service.dart';
import '../core/services/haptic_service.dart';

final getIt = GetIt.instance;

Future<void> setupDependencies() async {
  getIt.registerLazySingleton<AppDatabase>(() => AppDatabase.instance);
  getIt.registerLazySingleton<PreferencesRepository>(() => PreferencesRepository());
  getIt.registerLazySingleton<HabitRepository>(
    () => HabitRepository(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<MoodRepository>(
    () => MoodRepository(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<NotificationService>(() => NotificationService());
  getIt.registerLazySingleton<NotificationHelper>(() => NotificationHelper());
  getIt.registerLazySingleton<BackgroundTaskService>(() => BackgroundTaskService());
  getIt.registerLazySingleton<HapticService>(() => HapticService());
}