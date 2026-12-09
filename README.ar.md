# Control Room

[English](README.md) · غرفة عمليات شخصية على أندرويد للشغل اللي بيديره الذكاء الاصطناعي على GitHub: تقرأ بطاقات `.ops`
والدفتر المُولَّد وتشغيلات Actions في المستودع، وتقول لك **إيه اللي محتاج قرارك الآن** — أي مهمة، وأي مقعد يكمّلها،
ونص الاستئناف الجاهز للصق — ثم توصّلك للـAPK اللي الـCI بناه.

- **معرّف التطبيق:** `com.moamen.control_room` (يتثبّت بعد أول تثبيت على الهاتف ولا يتغيّر)
- **Flutter:** مثبّت في `.github/workflows/build-apk.yml` (3.47.9)، والبناء كله على CI — بلا SDK محلي
- **الـbrief:** [`docs/BRIEF.md`](docs/BRIEF.md) · **الاستكشاف والقرارات:** [`docs/DISCOVERY.md`](docs/DISCOVERY.md)
- **الخطة والبطاقات:** [`.ops/PLAN.md`](.ops/PLAN.md) و[`.ops/tasks/`](.ops/tasks)

## ماذا يفعل (الإصدار الأول)

1. يتصل بمستودع بتوكن GitHub محدود الصلاحيات، ويخزّنه في التخزين الآمن لأندرويد، ولا يكتبه في أي log.
2. يعرض كل بطاقة بحالتها الحقيقية، وأي حالة استنتجها التطبيق تُوسم **مستنتجة** بصراحة.
3. يبرز التسليمات الصريحة: المقعد المجهول التالي، ونص استئناف مبني من `resume_hint` في البطاقة، مع نسخ وفتح.
4. يستعرض المستودع والـPRs وآخر الـcommits.
5. يعرض تشغيلات الـworkflow والفشل والـAPK، مع مسار تنزيل وتعليمات تثبيت.
6. يعترف بحدوده: الـCI لا يرى موت مقعد ولا نفاد رصيد مجاني.

خارج نطاق الإصدار الأول: أي خادم أو FCM، وأي تفاعل آلي مع مواقع الـAI، والرسم البياني، وأي كتابة على GitHub.

## التثبيت من CI

`Actions` → `Build APK` → آخر تشغيل أخضر → `Artifacts` → `android-apk` → فك الضغط → ثبّت نسخة `arm64-v8a`.
أول تثبيت يثبّت معرّف التطبيق؛ تغييره بعدها يحتاج إلغاء تثبيت.

## العمل في المستودع

اقرأ [`AGENTS.md`](AGENTS.md) أولًا. كل مهمة بطاقة في `.ops/tasks/`، والفرع `agent/<seat>/<task>`، والـPR يسمّي بطاقته
(`Ops-Task: T-xx`)، والـCI هو الحكم: بوابة `Ops` + `Build APK` + `Script check`.
الملفات البشرية بالعربية ([`LANGUAGE_POLICY.md`](LANGUAGE_POLICY.md))، والكود والإعدادات بالإنجليزية.

مولّد من [Flutter-App-Template](https://github.com/moamenessamseja-web/Flutter-App-Template) فوق بوابة
[Flutter-Android-Build](https://github.com/moamenessamseja-web/Flutter-Android-Build) (`v1.3.1`).
