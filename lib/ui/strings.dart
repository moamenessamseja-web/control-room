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
  static String get seatsIntro => _t('seatsIntro');
  static String get seatsRepository => _t('seatsRepository');
  static String get loadSeatTasks => _t('loadSeatTasks');
  static String get selectTask => _t('selectTask');
  static String get nextSeat => _t('nextSeat');
  static String get handoffPreview => _t('handoffPreview');
  static String get copyHandoff => _t('copyHandoff');
  static String get copied => _t('copied');
  static String get openSeat => _t('openSeat');
  static String get noSeatLink => _t('noSeatLink');
  static String get seatOpenFailed => _t('seatOpenFailed');
  static String get seatOpened => _t('seatOpened');
  static String get openTaskCard => _t('openTaskCard');
  static String get acknowledgeHandoff => _t('acknowledgeHandoff');
  static String get handoffAcknowledged => _t('handoffAcknowledged');
  static String get editSeat => _t('editSeat');
  static String get seatLabel => _t('seatLabel');
  static String get seatLaunchUri => _t('seatLaunchUri');
  static String get seatLaunchUriHelp => _t('seatLaunchUriHelp');
  static String get seatStorageUnavailable => _t('seatStorageUnavailable');
  static String get save => _t('save');
  static String get cancel => _t('cancel');
  static String get seatSaved => _t('seatSaved');

  // inbox
  static String get inboxIntro => _t('inboxIntro');
  static String get inboxEmpty => _t('inboxEmpty');
  static String get inboxNoRepository => _t('inboxNoRepository');
  static String get inboxNoToken => _t('inboxNoToken');
  static String get inboxLoading => _t('inboxLoading');
  static String get inboxRefresh => _t('inboxRefresh');
  static String get inboxTypeCiFailure => _t('inboxTypeCiFailure');
  static String get inboxTypeOwnerDecision => _t('inboxTypeOwnerDecision');
  static String get inboxTypeUnassignedCard => _t('inboxTypeUnassignedCard');
  static String get inboxPriorityCritical => _t('inboxPriorityCritical');
  static String get inboxPriorityHigh => _t('inboxPriorityHigh');
  static String get inboxPriorityNormal => _t('inboxPriorityNormal');
  static String get inboxConfidenceConfirmed => _t('inboxConfidenceConfirmed');
  static String get inboxConfidenceInferred => _t('inboxConfidenceInferred');
  static String get inboxOpenSource => _t('inboxOpenSource');
  static String get inboxSource => _t('inboxSource');
  static String get inboxFactBranch => _t('inboxFactBranch');
  static String get inboxFactPullRequest => _t('inboxFactPullRequest');
  static String get inboxFactRunNumber => _t('inboxFactRunNumber');
  static String get inboxFactStatus => _t('inboxFactStatus');
  static String get inboxFactCardState => _t('inboxFactCardState');
  static String get inboxFactSeat => _t('inboxFactSeat');
  static String get inboxFactAuthor => _t('inboxFactAuthor');
  static String get inboxFactBaseBranch => _t('inboxFactBaseBranch');
  static String get inboxFactHeadBranch => _t('inboxFactHeadBranch');
  static String get inboxFactWorkflow => _t('inboxFactWorkflow');
  static String get inboxKnowledgeTitle => _t('inboxKnowledgeTitle');
  static String get inboxKnowledgeBody => _t('inboxKnowledgeBody');
  static String get inboxNotificationsEnabled => _t('inboxNotificationsEnabled');
  static String get inboxNotificationsDisabled => _t('inboxNotificationsDisabled');
  static String get inboxAllowNotifications => _t('inboxAllowNotifications');
  static String get inboxPermissionGranted => _t('inboxPermissionGranted');
  static String get inboxPermissionMissing => _t('inboxPermissionMissing');
  static String get inboxNotificationFailed => _t('inboxNotificationFailed');
  static String get inboxBaselineCreated => _t('inboxBaselineCreated');
  static String get inboxOpenFailed => _t('inboxOpenFailed');
  static String get inboxNotificationTitle => _t('inboxNotificationTitle');
  static String inboxCachedWarning(String time) =>
      _t('inboxCachedWarning').replaceAll('{time}', time);
  static String inboxLastSync(String time) =>
      _t('inboxLastSync').replaceAll('{time}', time);
  static String inboxNotifyCiFailure(String title) =>
      _t('inboxNotifyCiFailure').replaceAll('{title}', title);
  static String inboxNotifyOwnerDecision(String title) =>
      _t('inboxNotifyOwnerDecision').replaceAll('{title}', title);
  static String inboxNotifyUnassignedCard(String title) =>
      _t('inboxNotifyUnassignedCard').replaceAll('{title}', title);

  // honest hints for the pages that arrive in later cards
  static String get hintInbox => _t('hintInbox');
  static String get hintTasks => _t('hintTasks');
  static String get hintSeats => _t('hintSeats');
  static String get hintRepositories => _t('hintRepositories');
  static String get hintCi => _t('hintCi');
  static String get hintActivity => _t('hintActivity');
  static String get hintSettings => _t('hintSettings');


  // repositories
  static String get reposIntro => _t('reposIntro');
  static String get reposNoRepository => _t('reposNoRepository');
  static String get reposLoad => _t('reposLoad');
  static String get reposDefaultBranch => _t('reposDefaultBranch');
  static String get reposDescription => _t('reposDescription');
  static String get reposBranches => _t('reposBranches');
  static String get reposNoBranches => _t('reposNoBranches');
  static String get reposLoadMoreBranches => _t('reposLoadMoreBranches');
  static String get reposPullRequests => _t('reposPullRequests');
  static String get reposNoPullRequests => _t('reposNoPullRequests');
  static String get reposLoadMorePullRequests => _t('reposLoadMorePullRequests');
  static String get reposBranchCommit => _t('reposBranchCommit');
  static String get reposOpenOnGithub => _t('reposOpenOnGithub');
  static String get reposDetailsLoading => _t('reposDetailsLoading');
  static String get reposDetailsFailed => _t('reposDetailsFailed');
  static String get reposAuthor => _t('reposAuthor');
  static String get reposBase => _t('reposBase');
  static String get reposHead => _t('reposHead');
  static String get reposUpdated => _t('reposUpdated');
  static String get reposDraft => _t('reposDraft');
  static String get reposStateOpen => _t('reposStateOpen');
  static String get reposStateClosed => _t('reposStateClosed');
  static String get reposStateMerged => _t('reposStateMerged');
  static String get reposStateUnknown => _t('reposStateUnknown');
  static String get reposBadResponse => _t('reposBadResponse');
  static String get reposUnknownError => _t('reposUnknownError');

  // activity
  static String get activityIntro => _t('activityIntro');
  static String get activityNoRepository => _t('activityNoRepository');
  static String get activityLoad => _t('activityLoad');
  static String get activityLedger => _t('activityLedger');
  static String get activitySeatFailures => _t('activitySeatFailures');
  static String get activityNoEvents => _t('activityNoEvents');
  static String get activityNoFailures => _t('activityNoFailures');
  static String get activityFailureLogMissing => _t('activityFailureLogMissing');
  static String get activityStatus => _t('activityStatus');
  static String get activitySeat => _t('activitySeat');
  static String get activityDate => _t('activityDate');
  static String get activityResult => _t('activityResult');
  static String get activityOpenSource => _t('activityOpenSource');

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

  // CI & builds
  static String get ciIntro => _t('ciIntro');
  static String get ciRunsEmpty => _t('ciRunsEmpty');
  static String get ciNoRepository => _t('ciNoRepository');
  static String get ciNoToken => _t('ciNoToken');
  static String get ciLoadingRuns => _t('ciLoadingRuns');
  static String get ciRefresh => _t('ciRefresh');
  static String get ciOpenOnGithub => _t('ciOpenOnGithub');
  static String get ciWorkflowRun => _t('ciWorkflowRun');
  static String get ciBranch => _t('ciBranch');
  static String get ciEvent => _t('ciEvent');
  static String get ciRunNumber => _t('ciRunNumber');
  static String get ciJobs => _t('ciJobs');
  static String get ciSteps => _t('ciSteps');
  static String get ciArtifacts => _t('ciArtifacts');
  static String get ciNoJobs => _t('ciNoJobs');
  static String get ciNoArtifacts => _t('ciNoArtifacts');
  static String get ciLogs => _t('ciLogs');
  static String get ciSize => _t('ciSize');
  static String get ciCreatedAt => _t('ciCreatedAt');
  static String get ciExpiresAt => _t('ciExpiresAt');
  static String get ciStatusQueued => _t('ciStatusQueued');
  static String get ciStatusInProgress => _t('ciStatusInProgress');
  static String get ciStatusCompleted => _t('ciStatusCompleted');
  static String get ciStatusWaiting => _t('ciStatusWaiting');
  static String get ciStatusRequested => _t('ciStatusRequested');
  static String get ciStatusUnknown => _t('ciStatusUnknown');
  static String get ciConclusionSuccess => _t('ciConclusionSuccess');
  static String get ciConclusionFailure => _t('ciConclusionFailure');
  static String get ciConclusionNeutral => _t('ciConclusionNeutral');
  static String get ciConclusionCancelled => _t('ciConclusionCancelled');
  static String get ciConclusionSkipped => _t('ciConclusionSkipped');
  static String get ciConclusionTimedOut => _t('ciConclusionTimedOut');
  static String get ciConclusionActionRequired => _t('ciConclusionActionRequired');
  static String get ciConclusionStale => _t('ciConclusionStale');
  static String get ciConclusionUnknown => _t('ciConclusionUnknown');
  static String get ciArtifactExpired => _t('ciArtifactExpired');
  static String get ciDownload => _t('ciDownload');
  static String get ciDownloading => _t('ciDownloading');
  static String get ciDownloadSucceeded => _t('ciDownloadSucceeded');
  static String get ciShareDownloaded => _t('ciShareDownloaded');
  static String get ciShareFailed => _t('ciShareFailed');
  static String get ciDownloadFailed => _t('ciDownloadFailed');
  static String get ciDownloadManualHint => _t('ciDownloadManualHint');
  static String get ciDownloadExpired => _t('ciDownloadExpired');
  static String get ciDownloadUnsafeRedirect => _t('ciDownloadUnsafeRedirect');
  static String get ciDownloadWriteFailed => _t('ciDownloadWriteFailed');
  static String get ciDownloadNoToken => _t('ciDownloadNoToken');
  static String get ciDownloadNetwork => _t('ciDownloadNetwork');
  static String get ciDownloadHttpError => _t('ciDownloadHttpError');
  static String get ciDownloadInvalidUrl => _t('ciDownloadInvalidUrl');
  static String get ciDownloadEmptyFile => _t('ciDownloadEmptyFile');
  static String get ciDetailsFailed => _t('ciDetailsFailed');
  static String get ciBadResponse => _t('ciBadResponse');
  static String get ciCachedWarning => _t('ciCachedWarning');
  static String ciDownloadSucceededText(String path, String size) =>
      _t('ciDownloadSucceeded')
          .replaceAll('{path}', path)
          .replaceAll('{size}', size);
  static String ciCachedWarningText(String time) =>
      _t('ciCachedWarning').replaceAll('{time}', time);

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
    'seatsIntro': ['المقاعد مجهولة الهوية. عيّن لكل مقعد اسمًا محليًا ورابط فتح اختياريًا؛ لا تُرفع هذه البيانات إلى GitHub.', 'Seats are anonymous. Assign each a local label and optional launch link; this data is never uploaded to GitHub.'],
    'seatsRepository': ['المستودع لقراءة بطاقات المهام (owner/name)', 'Repository for task cards (owner/name)'],
    'loadSeatTasks': ['تحميل بطاقات المهام', 'Load task cards'],
    'selectTask': ['اختر المهمة', 'Select a task'],
    'nextSeat': ['المقعد التالي — اختره يدويًا', 'Next seat — choose manually'],
    'handoffPreview': ['نص الاستئناف', 'Handoff prompt'],
    'copyHandoff': ['نسخ نص الاستئناف', 'Copy handoff prompt'],
    'copied': ['تم النسخ', 'Copied'],
    'openSeat': ['فتح المقعد', 'Open seat'],
    'noSeatLink': ['لا يوجد رابط مسجل لهذا المقعد. انسخ النص ثم افتح التطبيق يدويًا.', 'No launch link is registered for this seat. Copy the prompt, then open the app manually.'],
    'seatOpenFailed': ['تعذر فتح وجهة المقعد. نُسخ نص الاستئناف إن كان جاهزًا؛ افتح التطبيق يدويًا.', 'The seat destination could not be opened. The prompt was copied if ready; open the app manually.'],
    'seatOpened': ['تم فتح وجهة المقعد بواسطة النظام.', 'The system opened the seat destination.'],
    'openTaskCard': ['فتح بطاقة المهمة', 'Open task card'],
    'acknowledgeHandoff': ['تم', 'Done'],
    'handoffAcknowledged': ['تم تأكيد التسليم محليًا على هذا الجهاز.', 'Handoff acknowledged locally on this device.'],
    'editSeat': ['إعداد المقعد', 'Configure seat'],
    'seatLabel': ['اسم عرض محلي', 'Local display label'],
    'seatLaunchUri': ['رابط التطبيق أو الـdeep link', 'App link or deep link'],
    'seatLaunchUriHelp': ['رابط https أو رابط فتح خاص بالتطبيق مثل app-name://…', 'An https URL or an app-specific link such as app-name://…'],
    'seatStorageUnavailable': ['التخزين المحلي للمقاعد غير متاح على هذا الجهاز.', 'Local seat storage is unavailable on this device.'],
    'save': ['حفظ', 'Save'],
    'cancel': ['إلغاء', 'Cancel'],
    'seatSaved': ['تم حفظ إعداد المقعد على هذا الجهاز.', 'Seat settings saved on this device.'],
    'hintInbox': [
      'ما يحتاج قرارك: فشل بناء مؤكد، أو تسليم ينتظرك، أو بطاقة جاهزة بلا مقعد.',
      'What needs you: a confirmed failed build, a delivery waiting for you, or a ready card without a seat.',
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
      'بيانات المستودع والفروع وآخر commits وطلبات الدمج المفتوحة.',
      'Repository details, branches, recent commits and open pull requests.',
    ],
    'hintCi': [
      'تشغيلات البناء الفعلية والمخرجات وتنزيل حزمة الـAPK.',
      'The real build runs, their artifacts and the APK download.',
    ],
    'hintActivity': [
      'حالات المهام من الدفتر المولّد وسجل إخفاق المقاعد.',
      'Task states from the generated ledger and the seat-failure log.',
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
    'ciIntro': [
      'تشغيلات الـCI الحقيقية لهذا المستودع: الحالة والـcommit والوظائف والـartifacts.',
      'The real CI runs of this repository: status, commit, jobs and artifacts.',
    ],
    'ciRunsEmpty': ['لا توجد تشغيلات لهذا المستودع بعد.', 'There are no runs for this repository yet.'],
    'ciNoRepository': [
      'لم تختر مستودعًا بعد. اختره من الإعدادات أولًا.',
      'No repository selected yet. Choose one in the settings first.',
    ],
    'ciNoToken': [
      'لا يوجد توكن GitHub محفوظ. أضفه من الإعدادات لقراءة التشغيلات وتنزيل المخرجات.',
      'No GitHub token is saved. Add one in Settings to read workflow runs and download artifacts.',
    ],
    'ciLoadingRuns': ['جارٍ قراءة التشغيلات…', 'Reading the runs…'],
    'ciRefresh': ['تحديث', 'Refresh'],
    'ciOpenOnGithub': ['فتح على GitHub', 'Open on GitHub'],
    'ciWorkflowRun': ['تشغيل', 'Run'],
    'ciBranch': ['الفرع', 'Branch'],
    'ciEvent': ['الحدث', 'Event'],
    'ciRunNumber': ['رقم التشغيل', 'Run number'],
    'ciJobs': ['الوظائف', 'Jobs'],
    'ciSteps': ['الخطوات', 'Steps'],
    'ciArtifacts': ['المخرجات', 'Artifacts'],
    'ciNoJobs': ['لا توجد وظائف لهذا التشغيل.', 'This run has no jobs.'],
    'ciNoArtifacts': ['لا توجد مخرجات لهذا التشغيل.', 'This run has no artifacts.'],
    'ciLogs': ['السجل', 'Logs'],
    'ciSize': ['الحجم', 'Size'],
    'ciCreatedAt': ['أُنشئ', 'Created'],
    'ciExpiresAt': ['ينتهي', 'Expires'],
    'ciStatusQueued': ['في الانتظار', 'Queued'],
    'ciStatusInProgress': ['يعمل الآن', 'In progress'],
    'ciStatusCompleted': ['انتهى', 'Completed'],
    'ciStatusWaiting': ['معلّق', 'Waiting'],
    'ciStatusRequested': ['مطلوب', 'Requested'],
    'ciStatusUnknown': ['غير معروف', 'Unknown'],
    'ciConclusionSuccess': ['نجح', 'Success'],
    'ciConclusionFailure': ['فشل', 'Failure'],
    'ciConclusionNeutral': ['محايد', 'Neutral'],
    'ciConclusionCancelled': ['أُلغي', 'Cancelled'],
    'ciConclusionSkipped': ['تم التخطي', 'Skipped'],
    'ciConclusionTimedOut': ['انتهت المهلة', 'Timed out'],
    'ciConclusionActionRequired': ['يحتاج إجراء', 'Action required'],
    'ciConclusionStale': ['قديم', 'Stale'],
    'ciConclusionUnknown': ['نتيجة غير معروفة', 'Unknown result'],
    'ciArtifactExpired': ['انتهت صلاحيته', 'Expired'],
    'ciDownload': ['تنزيل', 'Download'],
    'ciDownloading': ['جارٍ التنزيل…', 'Downloading…'],
    'ciDownloadSucceeded': ['تم التنزيل: {path} ({size})', 'Downloaded: {path} ({size})'],
    'ciShareDownloaded': ['فتح خيارات مشاركة الملف', 'Open sharing options'],
    'ciShareFailed': ['تعذر فتح الملف للمشاركة. ما زال رابط GitHub الرسمي متاحًا.', 'Could not open the file for sharing. The official GitHub link is still available.'],
    'ciDownloadFailed': ['فشل التنزيل.', 'The download failed.'],
    'ciDownloadManualHint': [
      'افتح رابط GitHub الرسمي لتنزيل الملف يدويًا ثم ثبّته على الجهاز.',
      'Open the official GitHub link to download the file by hand and install it.',
    ],
    'ciDownloadExpired': [
      'انتهت صلاحية هذا الـartifact، وGitHub حذف الملفات المنتهية.',
      'This artifact expired; GitHub deletes expired files.',
    ],
    'ciDownloadUnsafeRedirect': [
      'رُفضت وجهة التنزيل لأنها ليست مضيف تخزين معروفًا لـGitHub.',
      'The download destination was refused: it is not a known GitHub storage host.',
    ],
    'ciDownloadWriteFailed': ['تعذر حفظ الملف على الجهاز.', 'The file could not be saved on this device.'],
    'ciDownloadNoToken': ['لا يوجد توكن محفوظ يمكن به التنزيل.', 'There is no saved token to download with.'],
    'ciDownloadNetwork': ['تعذر الوصول إلى GitHub أثناء التنزيل.', 'Could not reach GitHub during the download.'],
    'ciDownloadHttpError': ['رفض GitHub طلب التنزيل.', 'GitHub refused the download request.'],
    'ciDownloadInvalidUrl': ['رابط التنزيل غير صالح.', 'The download link is not valid.'],
    'ciDownloadEmptyFile': ['الملف المنزَّل فارغ.', 'The downloaded file is empty.'],
    'ciDetailsFailed': ['تعذر قراءة تفاصيل هذا التشغيل.', 'Could not read the details of this run.'],
    'ciBadResponse': [
      'استجابة غير متوقعة من GitHub؛ لم تُعرض بيانات مفترضة.',
      'Unexpected response from GitHub; no default data was shown.',
    ],
    'ciCachedWarning': [
      'تعرض بيانات محفوظة؛ آخر تحديث {time}.',
      'Showing cached data; last update {time}.',
    ],
    'inboxIntro': [
      'ما يحتاج قرارك الآن: فشل بناء مؤكد، أو تسليم ومراجعة تنتظرانك، أو بطاقة جاهزة بلا مقعد.',
      'What needs your decision now: a confirmed failed build, a delivery or a review waiting for you, or a ready card without a seat.',
    ],
    'inboxEmpty': ['لا شيء يحتاج تدخلك الآن.', 'Nothing needs you right now.'],
    'inboxNoRepository': [
      'لم تختر مستودعًا بعد. اختره من الإعدادات أولًا.',
      'No repository selected yet. Choose one in the settings first.',
    ],
    'inboxNoToken': [
      'لم يُحفظ توكن GitHub بعد. احفظه من الإعدادات أولًا.',
      'No GitHub token is saved yet. Save it in the settings first.',
    ],
    'inboxLoading': ['جارٍ قراءة الصندوق…', 'Reading the inbox…'],
    'inboxRefresh': ['تحديث', 'Refresh'],
    'inboxTypeCiFailure': ['فشل بناء', 'Failed build'],
    'inboxTypeOwnerDecision': ['يحتاج قرارك', 'Needs your decision'],
    'inboxTypeUnassignedCard': ['بطاقة بلا مقعد', 'Card without a seat'],
    'inboxPriorityCritical': ['عاجل', 'Critical'],
    'inboxPriorityHigh': ['مهم', 'High'],
    'inboxPriorityNormal': ['عادي', 'Normal'],
    'inboxConfidenceConfirmed': ['مؤكد', 'Confirmed'],
    'inboxConfidenceInferred': ['مستنتج', 'Inferred'],
    'inboxOpenSource': ['فتح المصدر', 'Open the source'],
    'inboxSource': ['المصدر', 'Source'],
    'inboxFactBranch': ['الفرع', 'Branch'],
    'inboxFactPullRequest': ['طلب الدمج', 'Pull request'],
    'inboxFactRunNumber': ['رقم التشغيل', 'Run number'],
    'inboxFactStatus': ['الحالة', 'Status'],
    'inboxFactCardState': ['حالة البطاقة', 'Card state'],
    'inboxFactSeat': ['المقعد', 'Seat'],
    'inboxFactAuthor': ['الكاتب', 'Author'],
    'inboxFactBaseBranch': ['فرع الأساس', 'Base branch'],
    'inboxFactHeadBranch': ['فرع المصدر', 'Head branch'],
    'inboxFactWorkflow': ['سير العمل', 'Workflow'],
    'inboxKnowledgeTitle': ['ما لا يعرفه التطبيق', 'What the app cannot know'],
    'inboxKnowledgeBody': [
      'التطبيق لا يستطيع تأكيد توقف مقعد الذكاء الاصطناعي، ولا نفاد رصيده، ولا سبب غياب تحديث من وكيل خارجي. هذه احتمالات لا تُعرض كحقائق.',
      'The app cannot confirm that an AI seat stopped, that its credit ran out, or why an outside agent did not send an update. These are possibilities, not facts.',
    ],
    'inboxNotificationsEnabled': ['تنبيه عند عنصر جديد', 'Notify me about new items'],
    'inboxNotificationsDisabled': ['التنبيهات مغلقة في التطبيق.', 'Notifications are off in the app.'],
    'inboxAllowNotifications': ['السماح بالإشعارات', 'Allow notifications'],
    'inboxPermissionGranted': ['إذن الإشعارات ممنوح.', 'The notification permission is granted.'],
    'inboxPermissionMissing': [
      'لم يُمنح إذن الإشعارات بعد. التنبيه يعمل بعد الموافقة.',
      'The notification permission is not granted yet. Alerts work after you allow them.',
    ],
    'inboxNotificationFailed': ['فشل الإشعار؛ المزامنة نجحت.', 'The notification failed; the sync succeeded.'],
    'inboxBaselineCreated': [
      'هذه أول مزامنة: سُجّل ما هو موجود بلا تنبيهات.',
      'This is the first sync: what was already there was recorded without alerts.',
    ],
    'inboxOpenFailed': ['تعذر فتح المصدر.', 'The source could not be opened.'],
    'inboxNotificationTitle': ['غرفة العمليات: عناصر جديدة', 'Control Room: new items'],
    'inboxCachedWarning': ['تعرض بيانات محفوظة؛ آخر مزامنة {time}.', 'Showing cached data; last sync {time}.'],
    'inboxLastSync': ['آخر مزامنة: {time}', 'Last sync: {time}'],
    'inboxNotifyCiFailure': ['فشل البناء: {title}', 'The build failed: {title}'],
    'inboxNotifyOwnerDecision': ['يحتاج قرارك: {title}', 'It needs your decision: {title}'],
    'inboxNotifyUnassignedCard': ['بطاقة بلا مقعد: {title}', 'A card without a seat: {title}'],

    'reposIntro': ['بيانات المستودع وفروعه وآخر commits وطلبات الدمج المفتوحة. التحميل محدود، والمزيد بطلبك.', 'Repository details, branches, recent commits and open pull requests. Pages are bounded; load more only when requested.'],
    'reposNoRepository': ['لا يوجد مستودع محدد. أدخل owner/name ثم حمّل البيانات.', 'No repository selected. Enter owner/name and load its data.'],
    'reposLoad': ['تحميل المستودع', 'Load repository'],
    'reposDefaultBranch': ['الفرع الافتراضي', 'Default branch'],
    'reposDescription': ['الوصف', 'Description'],
    'reposBranches': ['الفروع وآخر commit', 'Branches and latest commit'],
    'reposNoBranches': ['لم تُرجع GitHub أي فروع.', 'GitHub returned no branches.'],
    'reposLoadMoreBranches': ['تحميل فروع إضافية', 'Load more branches'],
    'reposPullRequests': ['طلبات الدمج المفتوحة', 'Open pull requests'],
    'reposNoPullRequests': ['لا توجد طلبات دمج مفتوحة.', 'There are no open pull requests.'],
    'reposLoadMorePullRequests': ['تحميل طلبات إضافية', 'Load more pull requests'],
    'reposBranchCommit': ['فتح آخر commit', 'Open latest commit'],
    'reposOpenOnGithub': ['فتح على GitHub', 'Open on GitHub'],
    'reposDetailsLoading': ['جارٍ قراءة الحالة الفعلية من GitHub…', 'Reading the current state from GitHub…'],
    'reposDetailsFailed': ['تعذر قراءة تفاصيل طلب الدمج.', 'Could not read pull request details.'],
    'reposAuthor': ['الكاتب', 'Author'],
    'reposBase': ['فرع الأساس', 'Base branch'],
    'reposHead': ['فرع المصدر', 'Head branch'],
    'reposUpdated': ['آخر تحديث', 'Updated'],
    'reposDraft': ['مسودة', 'Draft'],
    'reposStateOpen': ['مفتوح', 'Open'],
    'reposStateClosed': ['مغلق', 'Closed'],
    'reposStateMerged': ['مدمج', 'Merged'],
    'reposStateUnknown': ['حالة غير معروفة', 'Unknown state'],
    'reposBadResponse': ['استجابة GitHub غير مكتملة أو مشوهة؛ لم تُعرض بيانات مفترضة.', 'GitHub returned incomplete or malformed data; no assumed values were shown.'],
    'reposUnknownError': ['حدث خطأ غير متوقع أثناء قراءة المستودع.', 'An unexpected error occurred while reading the repository.'],
    'activityIntro': ['سجل مصدره الدفتر المولّد وسجل إخفاق المقاعد. لا تُستنتج أحداث غير موجودة في المصدر.', 'A source-backed timeline from the generated ledger and seat-failure log. Events are never inferred beyond their source.'],
    'activityNoRepository': ['لا يوجد مستودع محدد. أدخل owner/name ثم حمّل النشاط.', 'No repository selected. Enter owner/name and load activity.'],
    'activityLoad': ['تحميل النشاط', 'Load activity'],
    'activityLedger': ['حالة المهام من الدفتر', 'Task states from the ledger'],
    'activitySeatFailures': ['سجل إخفاق المقاعد', 'Seat failure log'],
    'activityNoEvents': ['لا توجد صفوف مهام في الدفتر.', 'The ledger contains no task rows.'],
    'activityNoFailures': ['لا توجد إخفاقات مسجلة.', 'No seat failures are recorded.'],
    'activityFailureLogMissing': ['ملف سجل الإخفاقات غير موجود على الفرع الافتراضي؛ هذا مصدر اختياري.', 'The failure log is absent from the default branch; this source is optional.'],
    'activityStatus': ['الحالة', 'Status'],
    'activitySeat': ['المقعد', 'Seat'],
    'activityDate': ['التاريخ', 'Date'],
    'activityResult': ['النتيجة/الدليل', 'Result/evidence'],
    'activityOpenSource': ['فتح المصدر', 'Open source'],
  };
}
