# دفتر | Daftar ERP

دفتر تطبيق محاسبي عام متعدد الشركات. تطبيقات Flutter مستقلة لكل منصة، وتشترك في واجهة ومنطق أعمال وحزمة Supabase واحدة:

- `apps/mobile_desktop/` — Android وWindows وiOS.
- `apps/web/` — تطبيق Flutter للمتصفح.
- `packages/erp_core/` — تسجيل الدخول، واجهات الحسابات، النماذج، والمزامنة الفورية.
- `supabase/migrations/` — مخطط قاعدة البيانات وسياسات الوصول.

تطبيق الويب والهاتف وسطح المكتب تتصل مباشرة بمشروع Supabase نفسه؛ لا توجد قاعدة محلية أو مزامنة دون اتصال. يعزل النظام السجلات حسب الشركة باستخدام PostgreSQL Row Level Security، مع أدوار المالك والمدير والمحاسب والمشاهد.

## إعداد Supabase

1. أنشئ مشروع Supabase.
2. اربط المستودع بالمشروع عبر Supabase CLI (`npx supabase login` ثم `npx supabase link --project-ref YOUR_PROJECT_REF`) وشغّل `npx supabase db push` لتطبيق جميع ملفات الترحيل بالترتيب. أو نفّذ ملفات `supabase/migrations/` يدويًا في SQL Editor حسب ترتيب أسمائها.
3. من إعدادات المشروع خذ **Project URL** و**Publishable key** (أو المفتاح العام القديم `anon`).
4. لا تضع `service_role` في أي تطبيق أو متغير بناء؛ التطبيقات تستخدم مفتاحًا عامًا فقط، وتعتمد صلاحيات البيانات على RLS ودوال قاعدة البيانات.
5. لإنشاء المستخدمين، فعّل Email/Password في إعدادات Authentication. إذا كان تأكيد البريد مطلوبًا، يسجل المستخدم الدخول بعد تأكيده.

إضافة أعضاء الفريق متاحة للمستخدمين الذين أنشؤوا حسابًا بالفعل. لا توجد حاليًا دعوات بريدية آلية.

لتشغيل Supabase محليًا أو إجراء اختبارات قاعدة البيانات، ثبّت Docker وSupabase CLI:

```powershell
npx supabase start
```

تنشأ ملفات الترحيل الجديدة بأمر `npx supabase migration new <name>`؛ لا تعدّل مخطط الإنتاج يدويًا من Dashboard من دون إضافة التغيير إلى ترحيل في المستودع.

## تشغيل تطبيق بعينه

ثبّت Flutter 3.47.5 أو أحدث. من مجلد التطبيق المطلوب نفّذ `flutter pub get`، ثم شغّله مع إعدادات Supabase:

```powershell
cd apps\mobile_desktop
flutter pub get
flutter run -d windows --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLIC_KEY
```

للتطبيق الويب:

```powershell
cd apps\web
flutter pub get
flutter run -d chrome --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLIC_KEY
```

إن لم تُمرر القيم، يعرض التطبيق صفحة توضح إعدادات Supabase المطلوبة. لا تحفظ المفاتيح داخل ملفات المصدر.

## البناء محليًا

نفّذ الأوامر من مجلد التطبيق المستهدف:

```powershell
flutter build apk --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...
flutter build windows --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...
flutter build web --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...
```

يتطلب بناء Windows أدوات Visual Studio C++، ويتطلب Android إعداد Android SDK. يتطلب بناء iOS جهاز macOS؛ تثبيت التطبيق على أجهزة فعلية يحتاج توقيع Apple، لذلك لا يُنشر IPA في سير العمل الحالي.

## GitHub Actions والإصدارات

المستودع موجود في GitHub. أضف متغيري Actions التاليين في **Settings → Secrets and variables → Actions** إذا أردت إعادة ضبطهما أو ربطهما بمشروع مختلف:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`

المفتاح العام ليس بديلًا عن سياسات قاعدة البيانات. لا تضف `service_role` إلى الأسرار أو إلى البناء.

يفحص سير العمل التنسيق والتحليل والاختبارات لكل تطبيق وحزمة، ويبني APK وWindows وWeb. عند دفع وسم إصدار مثل `v1.0.0` ينشئ GitHub Release ويحمل:

- `Daftar-Android.apk`
- `Daftar-Windows-x64.zip`
- `Daftar-Web.zip` — ملفات ثابتة يمكن استضافتها على أي خدمة ويب.

يلزم إعداد متغيري Supabase قبل دفع وسم إصدار. فروع `main` تبني التطبيقات، وطلبات الدمج تشغّل الفحوصات دون نشر إصدار.

## النطاق الحالي

يتضمن الإصدار الحالي تسجيل الدخول، مساحات شركات وأدوارًا، دليل حسابات، قيودًا يومية مزدوجة عبر RPC متحقق من التوازن، فواتير مبيعات ومشتريات أساسية، سجل مخزون وموظفين، ميزان مراجعة، ملخص دخل، ومعجمًا عربيًا/إنجليزيًا. التغييرات تصل بين الجلسات عبر Supabase Realtime.

هذا إصدار تأسيسي وليس نظامًا محاسبيًا مكتملًا للاستخدام القانوني أو الضريبي: لا توجد بعد دورة حياة للفواتير/التحصيل/السداد، إدارة حركات وتقييم مخزون، رواتب، ضرائب محلية أو فواتير إلكترونية، أصول ثابتة وإهلاك، إقفال فترات، تقارير تدفق نقدي/ميزانية، تصدير أو تدقيق شامل. يجب تهيئة المتطلبات المحاسبية والقانونية لكل بلد قبل الاستخدام الإنتاجي.

المجلدات `lib/` و`android/` و`ios/` و`windows/` في جذر المستودع هي نموذج Flutter المحلي الأقدم؛ سير الإصدارات يبني فقط التطبيقات المستقلة تحت `apps/`.
