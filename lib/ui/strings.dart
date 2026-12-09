/// All user-visible text, Arabic and English side by side: one table, one getter per key.
/// Getters are NOT const, so a widget that uses them cannot be const either (write `Text(S.tasks)`, not `const Text(...)`).
/// Add a key in `table` and a getter; test/strings_test.dart fails if a language is missing or in the wrong script.
library;

import '../domain/language.dart';

class S {
  const S._();

  static String _t(String key) => table[key]![AppLanguage.isArabic ? 0 : 1];

  static String get appName => _t('appName');
  static String get drawerSubtitle => _t('drawerSubtitle');

  // destinations
  static String get inbox => _t('inbox');
  static String get tasks => _t('tasks');
  static String get seats => _t('seats');
  static String get repositories => _t('repositories');
  static String get ci => _t('ci');
  static String get activity => _t('activity');
  static String get settings => _t('settings');

  // shell
  static String get language => _t('language');
  static String get arabic => _t('arabic');
  static String get english => _t('english');
  static String get planned => _t('planned');

  // honest hints for the pages that arrive in later cards
  static String get hintInbox => _t('hintInbox');
  static String get hintTasks => _t('hintTasks');
  static String get hintSeats => _t('hintSeats');
  static String get hintRepositories => _t('hintRepositories');
  static String get hintCi => _t('hintCi');
  static String get hintActivity => _t('hintActivity');
  static String get hintSettings => _t('hintSettings');

  /// key -> [Arabic, English]
  static const Map<String, List<String>> table = {
    'appName': ['غرفة العمليات', 'Control Room'],
    'drawerSubtitle': ['مهام، مقاعد، وبناء واحد', 'Tasks, seats, one build'],
    'inbox': ['الصندوق', 'Inbox'],
    'tasks': ['المهام', 'Tasks'],
    'seats': ['المقاعد', 'Seats'],
    'repositories': ['المستودعات', 'Repositories'],
    'ci': ['البناء والتشغيل', 'CI & Builds'],
    'activity': ['النشاط', 'Activity'],
    'settings': ['الإعدادات', 'Settings'],
    'language': ['اللغة', 'Language'],
    'arabic': ['العربية', 'Arabic'],
    'english': ['الإنجليزية', 'English'],
    'planned': ['قيد التنفيذ', 'Planned'],
    'hintInbox': [
      'هنا يظهر ما يحتاج قرارك: تسليم مطلوب، بناء فاشل، أو مهمة بلا مقعد.',
      'Whatever needs your decision lands here: a handoff, a failed build, a card without a seat.',
    ],
    'hintTasks': [
      'بطاقات .ops وحالتها الحقيقية. القراءة من GitHub في المهمة T-03.',
      'The .ops cards and their real state. Reads from GitHub in task T-03.',
    ],
    'hintSeats': [
      'المقاعد المجهولة وما يفتحه كل مقعد. يُضاف في المهمة T-04.',
      'The anonymous seats and what each one opens. Added in task T-04.',
    ],
    'hintRepositories': [
      'المستودعات والفروع والـPRs. تُضاف في المهمة T-07.',
      'Repositories, branches and pull requests. Added in task T-07.',
    ],
    'hintCi': [
      'تشغيلات الـworkflow والـAPK. تُضاف في المهمة T-05.',
      'Workflow runs and the APK artifact. Added in task T-05.',
    ],
    'hintActivity': [
      'الدفتر وسجل التسليمات. يُضاف في المهمة T-07.',
      'The ledger and the handoff history. Added in task T-07.',
    ],
    'hintSettings': [
      'التوكن والمستودع المختار. يُضاف في المهمة T-02.',
      'The token and the selected repository. Added in task T-02.',
    ],
  };
}
