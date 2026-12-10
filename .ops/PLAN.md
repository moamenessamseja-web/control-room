# PLAN — Control Room

خطة الموجة الأولى لتطبيق `control_room` (GrapAI Control Room). المرجع الكامل: `docs/BRIEF.md`، وتقرير الاستكشاف والقرارات: `docs/DISCOVERY.md`.

## الهدف
تطبيق Android شخصي واحد يشتغل كغرفة عمليات: يقرأ من GitHub بطاقات `.ops` والدفتر والـworkflows،
ويقول للمالك **إيه اللي محتاج تصرف منه دلوقتي** — أي مهمة، أي مقعد تكمّل فيه، والنص الجاهز للصق —
ويوصّله للـAPK اللي الـCI بناه من غير ما يتنقل في GitHub يدويًا.

**تعريف "خلصنا الموجة الأولى"** (من الـbrief، قسم 14): المالك يفتح التطبيق فيرى المهام بحالتها الحقيقية،
وشعار "تسليم مطلوب" لمهمة واحدة على الأقل، وينسخ نص الاستئناف، ويفتح المقعد، ويشوف تشغيلات الـCI وآخر APK.

## النطاق
- داخل النطاق: التنقّل (درج جانبي)، صندوق المهام، البطاقات والدفتر، المقاعد والـhandoff، المستودعات وPRs، الـCI والـartifacts، التنبيهات المحلية، الإعدادات والتوكن.
- خارج النطاق (بقرار): أي backend أو FCM في هذه الموجة؛ أي تفاعل آلي مع مواقع الـAI؛ رسم بياني للمهام؛ الكتابة على GitHub (dispatch/merge) قبل أن تُطلب صراحةً.

## المهام
| المهمة | العنوان | تعتمد على | المسار (lane) | دورات CI |
|---|---|---|---|---|
| T-00 | تهيئة التطبيق: الاسم، الـbrief، الخطة، البطاقات | - | كل الملفات (لقطة تأسيس) | 1 |
| T-01 | الهيكل: الدرج، الثيم، RTL، الإعدادات والتخزين | T-00 | lib/app.dart, lib/main.dart, lib/ui/**, lib/data/settings.dart, test/shell_test.dart | 2 |
| T-02 | الوصول إلى GitHub: التوكن الآمن، الناقل، GraphQL/REST | T-01 | lib/data/github/**, lib/data/secure_token.dart, lib/domain/github/**, lib/features/settings/**, lib/ui/strings.dart, lib/ui/shell.dart, lib/data/settings.dart, pubspec.yaml, test/github/**, test/shell_test.dart, test/strings_test.dart | 2 |
| T-03 | المهام: قراءة البطاقات والدفتر، الحالات المؤكدة والمستنتجة | T-02 | lib/features/tasks/**, lib/domain/ops/**, test/ops/**, lib/ui/shell.dart, lib/ui/strings.dart, test/shell_test.dart, test/strings_test.dart | 2 |
| T-04 | المقاعد والـhandoff: خريطة المقعد، نص الاستئناف، النسخ والفتح | T-03 | lib/features/seats/**, lib/domain/handoff/**, test/handoff/**, lib/ui/shell.dart, lib/ui/strings.dart, test/shell_test.dart, test/strings_test.dart, pubspec.yaml | 2 |
| T-05 | الـCI والبناءات: التشغيلات والسجلات والـartifacts والتنزيل والمشاركة المحلية | T-02 | lib/features/ci/**, lib/data/actions/**, lib/ui/shell.dart, lib/ui/strings.dart, pubspec.yaml, test/ci/**, test/ci_*.dart, test/shell_test.dart, test/strings_test.dart, tool/ci_android.sh, tool/ci_android_selftest.sh | 2 |
| T-06 | الصندوق والتنبيهات: تجميع ما يحتاج تدخل، تنبيه محلي، مزامنة صادقة | T-03, T-05 | lib/domain/inbox/**, lib/features/inbox/**, lib/data/sync/**, lib/data/notifications/**, lib/main.dart, lib/data/settings.dart, lib/ui/destinations.dart, lib/ui/shell.dart, lib/ui/strings.dart, pubspec.yaml, tool/android_features.txt, test/inbox/**, test/shell_test.dart, test/strings_test.dart | 2 |
| T-07 | المستودعات وPRs والنشاط + الصقل النهائي | T-02, T-03, T-06 | lib/features/repos/**, lib/features/activity/**, lib/ui/destinations.dart, lib/ui/shell.dart, lib/ui/strings.dart, test/repos/**, test/activity/**, test/shell_test.dart, test/strings_test.dart | 2 |
| T-08 | إصدار: نسخة، بناء APK، تثبيت وتجربة على الجهاز | T-04..T-07 | pubspec.yaml, docs/RELEASE.md | 1 |
| T-09 | إصلاح صلاحية الإنترنت في APK Android | T-02 | tool/ci_android.sh, tool/ci_android_selftest.sh | 1 |

## القرارات
| القرار | السبب | مجمّد؟ |
|---|---|---|
| الحالة: `ChangeNotifier` + `InheritedNotifier` فقط، بلا حزمة state خارجية | أقل اعتمادية وأسهل في الاختبار | نعم |
| النقل: `package:http` خلف واجهة `GitHubTransport` تُحقن في الاختبارات | اختبار الوحدات بلا شبكة وحدود واضحة للـAPI | نعم |
| التوكن: `flutter_secure_storage` (Android Keystore) ولا يُطبع ولا يُسجّل ولا يدخل أي بطاقة أو prompt | قسم الأمان في الـbrief؛ تسريب واحد = نهاية الثقة | نعم |
| GraphQL لعلاقات المستودع/الفروع/الـPRs، وREST لـActions والـartifacts والسجلات | GraphQL أنسب للقراءة المترابطة، وREST هو المدعوم رسميًا للـActions | نعم |
| لا backend ولا FCM في الموجة الأولى: تحديث عند الفتح + سحب يدوي + تنبيه محلي | الخلفية في Android غير مضمونة، والخادم تكلفة تشغيلية بلا داعٍ الآن | نعم |
| كل حالة غير مؤكدة تُعرض بعلامة "مستنتجة"، وإلا صارت `Needs Review` أو `Unknown` | الـCI لا يعرف موت المقعد ولا نفاد الرصيد؛ الادعاء الكاذب أسوأ من الجهل | نعم |
| لا رسم بياني في الموجة الأولى | ليس تنقّلًا أساسيًا وقيمته صفر بلا بيانات حقيقية | نعم |
| تنزيل artifacts: redirect صريح، وعدم تمرير Authorization إلى مضيف التخزين الخارجي | روابط التنزيل الموقعة مؤقتة؛ تسريب التوكن خارج api.github.com غير مقبول | نعم |

## قواعد التنسيق
- بطاقة واحدة = PR واحد = دورتا CI كحد أقصى.
- المجمّد الوحيد: `pubspec.lock` (يكتبه البوت).
- `lib/main.dart` و`lib/app.dart` و`lib/ui/destinations.dart` و`lib/ui/strings.dart` و`lib/ui/shell.dart` و`lib/data/settings.dart` و`pubspec.yaml` مشتركة وغير مجمّدة: **بطاقة واحدة فقط تلمسها في وقت واحد**، وتُذكر صراحة في الـlane. لذلك T-07 تعتمد الآن على T-06؛ لا تبدأ قبل دمجها وتحديث الدفتر.
- كل بطاقة تضيف نصوصها في `lib/ui/strings.dart` (القسم الخاص بها) وتحدّث `test/strings_test.dart` عند الحاجة.
- الـlane لا يتقاطع بين مهمتين متوازيتين؛ التوازي الأقصى كتابتان.
