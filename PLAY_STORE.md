# رفع تطبيق مُنادٍ إلى متجر Google Play


> **للخطوات الكاملة والنشر الاحترافي:** راجع **[دليل النشر الاحترافي](docs/PUBLISHING_GUIDE.md)**.

---

## 1. إنشاء مفتاح التوقيع (Keystore)

**مرة واحدة فقط** — احفظ الملف وكلمة المرور في مكان آمن. فقدانه يعني عدم القدرة على تحديث التطبيق على المتجر.

من مجلد المشروع (أو من `android`):

```bash
cd android
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

أجب عن الأسئلة (الاسم، المؤسسة، إلخ). كلمة المرور التي تدخلها ستُستخدم في `key.properties`.

---

## 2. إعداد ملف key.properties

1. انسخ الملف النموذجي:
   ```bash
   # من مجلد android
   copy key.properties.example key.properties
   ```

2. افتح `android/key.properties` وعدّل القيم:
   - `storePassword`: كلمة مرور الـ keystore
   - `keyPassword`: كلمة مرور المفتاح (غالباً نفس storePassword)
   - `keyAlias`: الـ alias الذي استخدمته (مثلاً `upload`)
   - `storeFile`: اسم الملف (مثلاً `upload-keystore.jks`) إذا كان داخل مجلد `android`

**مهم:** لا ترفع `key.properties` ولا ملف `.jks` إلى Git (موجودان في `.gitignore`).

---

## 3. بناء حزمة النشر (App Bundle)

يُفضّل استخدام **Android App Bundle** (.aab) لأن Google Play يطلبها للنشر الحديث:

```bash
flutter build appbundle
```

الملف الناتج:
`build/app/outputs/bundle/release/app-release.aab`

للتوقيع بـ release: تأكد من وجود `android/key.properties` وملف الـ keystore ثم نفّذ الأمر أعلاه.

---

## 4. إنشاء تطبيق في Google Play Console

1. ادخل إلى [Google Play Console](https://play.google.com/console).
2. سجّل الدخول بحساب Google (رسوم مرة واحدة حوالي 25$).
3. **إنشاء تطبيق:**
   - "إنشاء تطبيق" → اختر الاسم (مثلاً: مُنادٍ)، اللغة، النوع (تطبيق)، مجاني/مدفوع.

---

## 5. إكمال صفحة المتجر

- **لوحة التطبيق الرئيسية:**
  - رسوم/شعار التطبيق (مطلوب).
  - لقطة شاشة واحدة على الأقل لهاتف (مطلوب).
  - وصف قصير ووصف كامل.
  - تصنيف المحتوى (مثلاً: للجميع).
  - سياسة الخصوصية (رابط URL مطلوب).

- **السياسة:**
  - إذا استخدمت الموقع أو البيانات الشخصية، تحتاج سياسة خصوصية وتوضيحها في النموذج.

---

## 6. رفع الـ App Bundle

1. من القائمة الجانبية: **الإنتاج** → **الإصدارات** (أو "Testing" للتجربة أولاً).
2. **إنشاء إصدار جديد**.
3. **رفع** ملف `app-release.aab` من:
   `build/app/outputs/bundle/release/app-release.aab`
4. أضف "ملاحظات الإصدار" للمستخدمين.
5. احفظ وراجع ثم **مراجعة إصدار الإنتاج** واختر **بدء النشر**.

---

## 7. مراجعة السياسات والإصدار

- تأكد من استكمال كل البنود المطلوبة (الخصوصية، الإعلانات إن وُجدت، إلخ).
- بعد الإرسال، قد تستغرق المراجعة من ساعات إلى أيام.
- عند الموافقة، يمكنك اختيار "النشر على الإنتاج" أو النشر تدريجياً.

---

## ملخص أوامر سريع

| المهمة              | الأمر |
|---------------------|--------|
| بناء AAB للتوقيع   | `flutter build appbundle` |
| مسار الملف للرفع   | `build/app/outputs/bundle/release/app-release.aab` |

---

## تحديث الإصدار لاحقاً

1. في `pubspec.yaml` زِد الرقم، مثلاً:
   ```yaml
   version: 1.0.1+2   # 1.0.1 للمستخدم، 2 = versionCode للمتجر
   ```
2. شغّل مرة أخرى: `flutter build appbundle`
3. ارفع الـ AAB الجديد من Play Console في "إصدار جديد".

بالتوفيق في نشر تطبيق مُنادٍ على Google Play.
