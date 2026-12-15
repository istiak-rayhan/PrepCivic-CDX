import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/billing/billing_client.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/practice_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/quiz_repository.dart';
import '../data/repositories/session_repository.dart';
import '../data/repositories/stats_repository.dart';

/// Overridden in bootstrap with the loaded instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override in bootstrap'),
);

// Repositories are plain providers so tests can override them with the
// in-memory fakes in test/support.
final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => const FirebaseSessionRepository(),
);
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => const AuthRepository(),
);
final practiceRepositoryProvider = Provider<PracticeRepository>(
  (ref) => const LocalPracticeRepository(),
);
final quizRepositoryProvider = Provider<QuizRepository>(
  (ref) => const LocalQuizRepository(),
);
final billingClientProvider = Provider<BillingClient>(
  (ref) => const RevenueCatBillingClient(),
);
final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => const FirestoreProfileRepository(),
);
final statsRepositoryProvider = Provider<StatsRepository>(
  (ref) => const LocalStatsRepository(),
);
