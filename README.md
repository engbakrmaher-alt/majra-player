# Universal Player — مشغل الميديا

مشغل صوت وفيديو لـ **ويندوز** و**أندرويد**، مبني بـ Flutter ومحرك **mpv** (عن طريق media_kit)، وبيشغّل تقريبًا كل الصيغ:
MP3, MP4, MKV, AVI, WMV, MOV, FLV, WebM, FLAC, WAV, M4A, AAC, OGG, Opus, WMA, TS, MPG, VOB, 3GP… وكمان روابط البث (m3u8).

## المميزات
- قائمة تشغيل: التالي والسابق، العشوائي، التكرار (القائمة كلها أو ملف واحد)، وتقدر ترتب الملفات بالسحب
- ترجمة من ملف (SRT, ASS, VTT) أو الترجمة اللي جوه الفيلم، واختيار مسار الصوت
- سرعة تشغيل من 0.5x لحد 2x، ملء الشاشة، وتحكم بالكيبورد على الكمبيوتر
- على ويندوز بيظهر في قايمة «Open with» لكل الصيغ دي

## التحميل
افتح صفحة **Releases** في الـ repo ده وهتلاقي:
- `UniversalPlayer-Windows-Setup.exe` — ملف التثبيت لويندوز (64-bit)
- `UniversalPlayer-Windows-Portable.zip` — نسخة بتشتغل من غير تثبيت
- `UniversalPlayer-Android-arm64.apk` — لأغلب موبايلات الأندرويد

## البناء
مع كل push على `main` بيشتغل GitHub Actions (`.github/workflows/build.yml`) ويبني الملفات وينزّلها في Release جديد.
فولدرات `android/` و`windows/` بتتعمل تلقائيًا وقت البناء بأمر `flutter create`، والتعديلات عليها في `tool/patch.sh`.
