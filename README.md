# تصحيح: مكان قالب البناء + targetSdk 35

## الطريق اللي الـworkflow بيمشي عليه
المستودع **بيفضل شايل قالب البناء بنفسه** في `game/android/build/` (اللي فيه `config.gradle` بـcompileSdk/targetSdk 35)،
والـworkflow بيفشل بصوت عالي لو المجلد ده مش موجود — يعني مش هيسقط بصمت على قالب Godot الافتراضي.

## اللي لازم يتعمل في المستودع
1. **امسح** الملفات اللي كانت متحطّة غلط تحت `game/android/` مباشرة (AndroidManifest.xml، build.gradle،
   config.gradle، gradle.properties، gradlew، gradlew.bat، settings.gradle، gradle/، res/، src/).
2. حط مكانها محتويات `game/android/build/` اللي في الزيب ده (نفس الأسماء، جوّه `build/`).
3. انسخ فوق: `.github/workflows/android.yml`، و`game/net.gd`، و`game/flow.gd`، و`game/qr.gd`، و`game/data.gd`.
4. متحطّش `.build_version` ولا `.gdignore` من عندك — الـworkflow بيكتبهم بنفسه في خطوة الفحص.

## targetSdk
الـpreset بقى `gradle_build/target_sdk="35"` و`config.gradle` فيه 35، فالاثنين متفقين.
ده مش تخمين: كود Godot 4.4 بيبعت القيمة كـ`-Pexport_version_target_sdk`، و`config.gradle` (سطر ٦٣) بيستخدمها
لو موجودة قبل `versions.targetSdk`، ومفيش أي سقف 34 في تحقق الإعدادات (راجعته في `export_plugin.cpp` سطر ١٩٠٤).

## خطوات إضافية في الـworkflow
- `godot --headless --path . --import` قبل التصدير (الأصول في المستودع بدون `.import`).
- فحص إن `game/android/build/config.gradle` موجود، وإلا يوقف بخطأ واضح.
- `sha256sum` + فحص التوقيع + التأكد إن `targetSdkVersion:'35'` في الـAPK، وإلا يوقف.
- كاش لـgradle.
