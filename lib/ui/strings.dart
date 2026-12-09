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
  static String get tasksIntro => _t('tasksIntro');
  static String get repositoryOwnerName => _t('repositoryOwnerName');
  static String get loadTasks => _t('loadTasks');
  static String get enterRepository => _t('enterRepository');
  static String get cached => _t('cached');
  static String get live => _t('live');
  static String get refreshFailedUsingCache => _t('refreshFailedUsingCache');
  static String get tasksCountLabel => _t('tasksCount');
  static String tasksCount(int count) => _t('tasksCount').replaceAll('{count}', count.toString());
  static String get noTasksLoaded => _t('noTasksLoaded');
  static String get statusReady => _t('statusReady');
  static String get statusInProgress => _t('statusInProgress');
  static String get statusWaiting => _t('statusWaiting');
  static String get statusBlocked => _t('statusBlocked');
  static String get statusDone => _t('statusDone');
  static String get statusNeedsReview => _t('statusNeedsReview');
  static String get statusUnknown => _t('statusUnknown');
  static String get inferred => _t('inferred');
  static String get phase => _t('phase');
  static String get seat => _t('seat');
  static String get dependencies => _t('dependencies');
  static String get lane => _t('lane');
  static String get frozenPaths => _t('frozenPaths');
  static String get pullRequest => _t('pullRequest');
  static String get commit => _t('commit');
  static String get ciEvidence => _t('ciEvidence');
  static String get evidence => _t('evidence');
  static String get resumeHint => _t('resumeHint');
  static String get updated => _t('updated');
  static String get taskDescription => _t('taskDescription');

  // honest hints for the pages that arrive in later cards
  static String get hintInbox => _t('hintInbox');
  static String get hintTasks => _t('hintTasks');
  static String get hintSeats => _t('hintSeats');
  static String get hintRepositories => _t('hintRepositories');
  static String get hintCi => _t('hintCi');
  static String get hintActivity => _t('hintActivity');
  static String get hintSettings => _t('hintSettings');

  // GitHub settings
  static String get githubAccess => _t('githubAccess');
  static String get githubTokenExplanation => _t('githubTokenExplanation');
  static String get githubTokenLabel => _t('githubTokenLabel');
  static String get saveToken => _t('saveToken');
  static String get testConnection => _t('testConnection');
  static String get deleteToken => _t('deleteToken');
  static String get showToken => _t('showToken');
  static String get hideToken => _t('hideToken');
  static String get tokenStoredSecurely => _t('tokenStoredSecurely');
  static String get tokenSaved => _t('tokenSaved');
  static String get tokenSaveFailed => _t('tokenSaveFailed');
  static String get tokenDeleted => _t('tokenDeleted');
  static String get tokenDeleteFailed => _t('tokenDeleteFailed');
  static String get secureStorageUnavailable => _t('secureStorageUnavailable');
  static String get connectionSucceeded => _t('connectionSucceeded');
  static String get connectionFailed => _t('connectionFailed');
  static String get githubUnauthorized => _t('githubUnauthorized');
  static String get githubForbidden => _t('githubForbidden');
  static String get githubNotFound => _t('githubNotFound');
  static String get githubRateLimited => _t('githubRateLimited');
  static String get githubNetworkError => _t('githubNetworkError');
  static String get connectedAccount => _t('connectedAccount');
  static String get rateLimitRemaining => _t('rateLimitRemaining');
  static String get rateLimitLimit => _t('rateLimitLimit');
  static String get rateLimitReset => _t('rateLimitReset');
  static String get notAvailable => _t('notAvailable');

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
    'tasksIntro': ['أدخل المستودع بصيغة owner/name لقراءة بطاقات .ops. اسحب لأسفل للتحديث.', 'Enter a repository as owner/name to read its .ops task cards. Pull down to refresh.'],
    'repositoryOwnerName': ['المستودع (المالك/الاسم)', 'Repository (owner/name)'],
    'loadTasks': ['تحميل المهام', 'Load tasks'],
    'enterRepository': ['أدخل اسم المستودع بصيغة owner/name.', 'Enter a repository as owner/name.'],
    'cached': ['نسخة محفوظة', 'Cached'],
    'live': ['مباشر', 'Live'],
    'refreshFailedUsingCache': ['تعذر التحديث؛ المعروض آخر محتوى محفوظ دون اتصال.', 'Refresh failed; showing the last cached snapshot.'],
    'tasksCount': ['عدد المهام: {count}', 'Tasks: {count}'],
    'noTasksLoaded': ['لا توجد بطاقات مهام محمّلة بعد.', 'No task cards loaded yet.'],
    'statusReady': ['جاهزة', 'READY'],
    'statusInProgress': ['قيد التنفيذ', 'IN PROGRESS'],
    'statusWaiting': ['بانتظار متطلب', 'WAITING'],
    'statusBlocked': ['متوقفة', 'BLOCKED'],
    'statusDone': ['منجزة', 'DONE'],
    'statusNeedsReview': ['تحتاج مراجعة', 'NEEDS REVIEW'],
    'statusUnknown': ['غير معروفة', 'UNKNOWN'],
    'inferred': ['مستنتجة', 'Inferred'],
    'phase': ['المرحلة', 'Phase'],
    'seat': ['المقعد', 'Seat'],
    'dependencies': ['المتطلبات السابقة', 'Dependencies'],
    'lane': ['نطاق الملفات', 'File lane'],
    'frozenPaths': ['المسارات المجمّدة', 'Frozen paths'],
    'pullRequest': ['طلب الدمج', 'Pull request'],
    'commit': ['الالتزام', 'Commit'],
    'ciEvidence': ['حالة CI', 'CI status'],
    'evidence': ['الدليل', 'Evidence'],
    'resumeHint': ['نقطة الاستكمال', 'Resume hint'],
    'updated': ['آخر تحديث', 'Updated'],
    'taskDescription': ['وصف المهمة ومعايير القبول', 'Task description and acceptance criteria'],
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
      'توكن GitHub والاتصال الآمن. أُضيف في المهمة T-02.',
      'GitHub token and secure connection. Added in task T-02.',
    ],
    'githubAccess': ['الوصول إلى GitHub', 'GitHub access'],
    'githubTokenExplanation': [
      'أدخل Fine-grained Personal Access Token. يُحفظ في التخزين الآمن على الجهاز ولا يُرسل إلا إلى api.github.com.',
      'Enter a fine-grained personal access token. It is stored securely on this device and sent only to api.github.com.',
    ],
    'githubTokenLabel': ['توكن GitHub', 'GitHub token'],
    'saveToken': ['حفظ التوكن بأمان', 'Save token securely'],
    'testConnection': ['اختبر الاتصال', 'Test connection'],
    'deleteToken': ['مسح التوكن المحفوظ', 'Delete saved token'],
    'showToken': ['إظهار التوكن', 'Show token'],
    'hideToken': ['إخفاء التوكن', 'Hide token'],
    'tokenStoredSecurely': ['يوجد توكن محفوظ في التخزين الآمن على هذا الجهاز.', 'A token is stored securely on this device.'],
    'tokenSaved': ['تم حفظ التوكن في التخزين الآمن.', 'Token saved to secure storage.'],
    'tokenSaveFailed': ['تعذر حفظ التوكن. تحقق من أمان الجهاز وحاول مجددًا.', 'Could not save the token. Check device security and try again.'],
    'tokenDeleted': ['تم مسح التوكن المحفوظ.', 'Saved token deleted.'],
    'tokenDeleteFailed': ['تعذر مسح التوكن. حاول مجددًا.', 'Could not delete the token. Try again.'],
    'secureStorageUnavailable': ['التخزين الآمن غير متاح حاليًا على هذا الجهاز.', 'Secure storage is currently unavailable on this device.'],
    'connectionSucceeded': ['تم الاتصال بنجاح بحساب GitHub.', 'Successfully connected to GitHub.'],
    'connectionFailed': ['فشل الاتصال بـGitHub. حاول مجددًا.', 'GitHub connection failed. Try again.'],
    'githubUnauthorized': ['التوكن غير صحيح أو انتهت صلاحيته (401).', 'The token is invalid or expired (401).'],
    'githubForbidden': ['GitHub رفض الوصول (403). راجع صلاحيات التوكن.', 'GitHub denied access (403). Check token permissions.'],
    'githubNotFound': ['المورد غير متاح أو لا يملك التوكن صلاحية الوصول إليه (404).', 'The resource is unavailable or the token cannot access it (404).'],
    'githubRateLimited': ['تم بلوغ حد طلبات GitHub. انتظر حتى إعادة ضبط الحد.', 'GitHub API rate limit reached. Wait for the reset.'],
    'githubNetworkError': ['تعذر الوصول إلى GitHub. تحقق من اتصال الإنترنت.', 'Could not reach GitHub. Check your internet connection.'],
    'connectedAccount': ['الحساب المتصل', 'Connected account'],
    'rateLimitRemaining': ['الطلبات المتبقية', 'Requests remaining'],
    'rateLimitLimit': ['الحد الأقصى', 'Rate limit'],
    'rateLimitReset': ['إعادة الضبط', 'Reset at'],
    'notAvailable': ['غير متاح', 'Not available'],
  };
}
