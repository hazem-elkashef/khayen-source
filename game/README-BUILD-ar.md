# إصلاح بناء 2.1 — لازم يتحط قبل التشغيل

المشروع 2.1 اللي في الزيب الأصلي **مش هينفع يتبني على الـCI زي ما هو**، لثلاث أسباب
اتأكدت منها من `export_presets.cfg` اللي جواه:

1. **اسم الـpreset "Android"** مش "Android APK". الـworkflow بيصدّر بـ`--export-release "Android APK"`،
   فالبناء هيفشل من أول خطوة.
2. **`package/signed=false`** — يعني الـAPK هيطلع **من غير توقيع**، ومش هيثبت فوق النسخة اللي على موبايله.
3. **مفيش مفاتيح `gradle_build/export_format` ولا `gradle_build/target_sdk` ولا `keystore/*`**،
   وخطوات الـ`sed` في الـworkflow بتعدّل سطور موجودة بس — مش بتضيف سطور جديدة.
   النتيجة: خطوة الـAAB كانت هتطلع APK باسم .aab، والتوقيع مش هيتحقن.

## اللي في الزيب ده

- `export_presets.cfg` — نسخة مصححة من بتاعهم بنفس كل إعداداتهم، مع:
  - `name="Android APK"`
  - `package/signed=true`
  - `gradle_build/use_gradle_build=true`, `export_format=0`, `min_sdk="24"`, `target_sdk="35"`
  - مفاتيح `keystore/*` موجودة وفاضية (الـworkflow بيحقنها من الـsecrets)
  - الإصدار زي ما هو: `version/name="2.1"`, `version/code=21`
- `android/build/` — قالب البناء كامل (manifest + gradle wrapper + res + src + `config.gradle`
  بـcompileSdk/targetSdk 35 وminSdk 24)، ومفيهوش أي مخرجات بناء.

## الخطوات

1. حط `export_presets.cfg` في **جذر المشروع** (يستبدل بتاعهم).
2. حط مجلد `android/` في **جذر المشروع** كده: `<project>/android/build/config.gradle`.
   (المشروع نفسه لازم يكون في `game/` جوه الريبو.)
3. امسح أي `android/build/.build_version` قديم — الـworkflow بيكتبه.
4. ادفع وشغّل الـworkflow.

## التحقق بعد البناء

- الشهادة لازم تطلع SHA-256 تبدأ `DF:ED:AA:81:CD:7A:4B:9E:A9:E6:1E:1A:BC:0A:B0:06` (نفس مفتاح 0.6).
- `versionName 2.1` و`versionCode 21` و`targetSdkVersion 35`.
