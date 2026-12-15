/// Route paths. Keep every path here so navigation never uses string
/// literals scattered through features.
abstract final class Routes {
  static const splash = '/splash';

  // First launch
  static const language = '/welcome/language';
  static const intro = '/welcome/intro';
  static const goal = '/welcome/goal';

  // Auth
  static const authHub = '/auth';
  static const signUp = '/auth/sign-up';
  static const login = '/auth/login';
  static const verify = '/auth/verify';
  static const forgot = '/auth/forgot';

  // Tabs
  static const home = '/home';
  static const practice = '/practice';
  static const exam = '/exam';
  static const progress = '/progress';
  static const profile = '/profile';

  // Practice
  static String topic(String slug) => '/practice/topic/$slug';
  static const saved = '/practice/saved';
  static const practiceSession = '/session/practice';

  // Exam
  static const examSession = '/session/exam';
  static String examResult(int id) => '/exam/result/$id';
  static String examReview(int id) => '/exam/review/$id';

  // Premium
  static const paywall = '/premium';
  static const purchaseSuccess = '/purchase-success';

  // Profile & settings
  static const editProfile = '/profile/edit';
  static const invite = '/profile/invite';
  static const settings = '/settings';
  static const appLanguage = '/settings/language';
  static const translationLanguage = '/settings/translation';
}
