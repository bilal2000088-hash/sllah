import 'package:flutter/widgets.dart';

/// نص حسب لغة الواجهة للنصوص غير الموجودة في ملفات arb.
/// بقية اللغات تُترجم من [_tr] بمفتاح النص الإنجليزي، وإن غابت الترجمة يظهر الإنجليزي.
String trText(BuildContext context, String ar, String en) =>
    trLang(Localizations.localeOf(context).languageCode, ar, en);

String trLang(String lang, String ar, String en) {
  if (lang == 'ar') return ar;
  final t = _tr[en];
  return switch (lang) {
    'id' => t?.$1 ?? en,
    'tr' => t?.$2 ?? en,
    'ur' => t?.$3 ?? en,
    _ => en,
  };
}

bool isRtlLang(String lang) => lang == 'ar' || lang == 'ur';

bool isRtlText(BuildContext context) =>
    isRtlLang(Localizations.localeOf(context).languageCode);

/// عدد الأيام بصيغة صحيحة لكل لغة («يومان»، «3 أيام»، «51 يوماً»، "1 day").
String trDays(BuildContext context, int n) {
  switch (Localizations.localeOf(context).languageCode) {
    case 'ar':
      if (n == 1) return 'يوم واحد';
      if (n == 2) return 'يومان';
      final r = n % 100;
      if (r >= 3 && r <= 10) return '$n أيام';
      return r >= 11 ? '$n يوماً' : '$n يوم';
    case 'id':
      return '$n hari';
    case 'tr':
      return '$n gün';
    case 'ur':
      return '$n دن';
    default:
      return n == 1 ? '1 day' : '$n days';
  }
}

/// الإنجليزية ← (الإندونيسية، التركية، الأردية).
@visibleForTesting
const Map<String, (String, String, String)> trTable = _tr;

const Map<String, (String, String, String)> _tr = {
  // الرئيسية والجدول
  'Monthly timetable': ('Jadwal bulanan', 'Aylık vakitler', 'ماہانہ اوقات'),
  'Prayer times for the next 30 days at your location': (
    'Waktu salat 30 hari ke depan di lokasi Anda',
    'Konumunuz için 30 günlük namaz vakitleri',
    'آپ کے مقام کے لیے اگلے 30 دن کے اوقاتِ نماز',
  ),
  'Good morning': ('Selamat pagi', 'Günaydın', 'صبح بخیر'),
  'Good evening': ('Selamat malam', 'İyi akşamlar', 'شام بخیر'),
  'Could not get your location; times use the last saved location. Enable location for accurate times.': (
    'Lokasi tidak ditemukan; waktu memakai lokasi terakhir. Aktifkan lokasi agar akurat.',
    'Konum alınamadı; vakitler son kayıtlı konuma göre. Doğru vakitler için konumu açın.',
    'مقام معلوم نہیں ہو سکا؛ اوقات آخری محفوظ مقام کے مطابق ہیں۔ درست اوقات کے لیے لوکیشن آن کریں۔',
  ),
  'Enable': ('Aktifkan', 'Aç', 'آن کریں'),
  'Method': ('Metode', 'Yöntem', 'طریقہ'),
  'Prayer timetable': ('Jadwal salat', 'Namaz vakitleri', 'اوقاتِ نماز'),
  'Day': ('Hari', 'Gün', 'دن'),
  'Remaining': ('Tersisa', 'Kalan', 'باقی'),
  'Today': ('Hari ini', 'Bugün', 'آج'),
  'Next': ('Berikutnya', 'Sıradaki', 'اگلی'),
  'Next prayer': ('Salat berikutnya', 'Sonraki namaz', 'اگلی نماز'),
  'Now': ('Sekarang', 'Şimdi', 'ابھی'),
  'Sunrise': ('Terbit', 'Güneş', 'طلوع'),
  // المصحف
  'Search by surah name or number': (
    'Cari nama atau nomor surah',
    'Sure adı veya numarası ara',
    'سورت کا نام یا نمبر تلاش کریں',
  ),
  'No matching surah': ('Surah tidak ditemukan', 'Sure bulunamadı', 'کوئی سورت نہیں ملی'),
  'Start reading': ('Mulai membaca', 'Okumaya başla', 'پڑھنا شروع کریں'),
  'Continue reading': ('Lanjutkan membaca', 'Okumaya devam et', 'پڑھنا جاری رکھیں'),
  'Pick a surah below': ('Pilih surah di bawah', 'Aşağıdan bir sure seçin', 'نیچے سے سورت منتخب کریں'),
  'Surah': ('Surah', 'Sure', 'سورۃ'),
  'page': ('halaman', 'sayfa', 'صفحہ'),
  'Medinan': ('Madaniyah', 'Medenî', 'مدنی'),
  'Meccan': ('Makkiyah', 'Mekkî', 'مکی'),
  'Bookmarks': ('Penanda', 'Yer imleri', 'نشانیاں'),
  'Tap any ayah in the mushaf, then “Add bookmark”.': (
    'Ketuk nomor ayat di mushaf, lalu “Tambah penanda”.',
    'Mushafta bir ayet numarasına dokunun, sonra “Yer imi ekle”.',
    'مصحف میں آیت کے نمبر پر ٹیپ کریں، پھر ”نشانی لگائیں“۔',
  ),
  'Add bookmark': ('Tambah penanda', 'Yer imi ekle', 'نشانی لگائیں'),
  'Remove bookmark': ('Hapus penanda', 'Yer imini kaldır', 'نشانی ہٹائیں'),
  'Tafsir': ('Tafsir', 'Tefsir', 'تفسیر'),
  'Translation': ('Terjemahan', 'Meal', 'ترجمہ'),
  'Listen': ('Dengarkan', 'Dinle', 'سنیں'),
  'Share': ('Bagikan', 'Paylaş', 'شیئر کریں'),
  'Choose a reciter': ('Pilih qari', 'Kâri seçin', 'قاری منتخب کریں'),
  'Ayah': ('Ayat', 'Ayet', 'آیت'),
  'Ayahs': ('Ayat', 'Ayetler', 'آیات'),
  // الحفظ
  'Memorization plan': ('Rencana hafalan', 'Ezber planı', 'حفظ کا منصوبہ'),
  'Change surah': ('Ganti surah', 'Sureyi değiştir', 'سورت بدلیں'),
  'New ayahs a day': ('Ayat baru per hari', 'Günlük yeni ayet', 'روزانہ نئی آیات'),
  'Time to finish the surah: {n}': (
    'Waktu menyelesaikan surah: {n}',
    'Surenin tamamlanma süresi: {n}',
    'سورت مکمل ہونے کی مدت: {n}',
  ),
  'Start memorizing': ('Mulai menghafal', 'Ezbere başla', 'حفظ شروع کریں'),
  'Cancel': ('Batal', 'İptal', 'منسوخ'),
  'Read': ('Baca', 'Oku', 'پڑھیں'),
  'Recite': ('Setorkan', 'Ezberden oku', 'زبانی سنائیں'),
  'New today': ('Hafalan baru', 'Bugünün ezberi', 'آج کا نیا سبق'),
  'Review': ('Murajaah', 'Tekrar', 'دہرائی'),
  'Masha’Allah, you finished this surah 🤍': (
    'Masya Allah, surah ini selesai dihafal 🤍',
    'Maşallah, bu sureyi tamamladınız 🤍',
    'ما شاء اللہ، آپ نے یہ سورت مکمل کر لی 🤍',
  ),
  'Choose the next surah': ('Pilih surah berikutnya', 'Sonraki sureyi seçin', 'اگلی سورت منتخب کریں'),
  'Done for today. See you tomorrow, insha’Allah': (
    'Selesai untuk hari ini. Sampai besok, insya Allah',
    'Bugünlük tamam. Yarın görüşmek üzere, inşallah',
    'آج کا سبق مکمل۔ ان شاء اللہ کل ملیں گے',
  ),
  "I memorized today's ayahs": (
    'Saya sudah hafal ayat hari ini',
    'Bugünün ayetlerini ezberledim',
    'میں نے آج کی آیات حفظ کر لیں',
  ),
  'Completed surahs (tap to review)': (
    'Surah yang selesai (ketuk untuk murajaah)',
    'Tamamlanan sureler (tekrar için dokunun)',
    'مکمل سورتیں (دہرائی کے لیے ٹیپ کریں)',
  ),
  // رمضان والختمة
  'Ramadan': ('Ramadan', 'Ramazan', 'رمضان'),
  'Imsakiya, iftar countdown and suhoor alert': (
    'Imsakiyah, hitung mundur berbuka, dan pengingat sahur',
    'İmsakiye, iftar geri sayımı ve sahur uyarısı',
    'سحر و افطار کا کیلنڈر، افطار کا کاؤنٹ ڈاؤن اور سحری کا الرٹ',
  ),
  'Quran khatma': ('Khatam Al-Qur’an', 'Kur’an hatmi', 'ختمِ قرآن'),
  'Khatma': ('Khatam', 'Hatim', 'ختم'),
  'Spread the Quran over the month': (
    'Bagi bacaan Al-Qur’an sepanjang bulan',
    'Kur’an’ı aya yayın',
    'قرآن کو مہینے کے دنوں پر تقسیم کریں',
  ),
  'Suhoor alert before Fajr': ('Pengingat sahur sebelum Subuh', 'Sabah ezanından önce sahur uyarısı', 'فجر سے پہلے سحری کا الرٹ'),
  'Off': ('Mati', 'Kapalı', 'بند'),
  '{n} min': ('{n} mnt', '{n} dk', '{n} منٹ'),
  'Ramadan start in your country': ('Awal Ramadan di negara Anda', 'Ülkenizde Ramazan başlangıcı', 'آپ کے ملک میں رمضان کا آغاز'),
  '1 day earlier': ('1 hari lebih awal', '1 gün önce', 'ایک دن پہلے'),
  'By calendar': ('Sesuai kalender', 'Takvime göre', 'کیلنڈر کے مطابق'),
  '1 day later': ('1 hari kemudian', '1 gün sonra', 'ایک دن بعد'),
  'Dates use the Umm al-Qura calendar; follow the official announcement in your country.': (
    'Tanggal memakai kalender Umm al-Qura; ikuti pengumuman resmi di negara Anda.',
    'Tarihler Ümmü’l-Kura takvimine göredir; ülkenizdeki resmî ilanı esas alın.',
    'تاریخیں ام القریٰ کیلنڈر کے مطابق ہیں؛ اپنے ملک کے سرکاری اعلان پر عمل کریں۔',
  ),
  'Until Ramadan': ('Menuju Ramadan', 'Ramazan’a kalan', 'رمضان میں باقی'),
  'Ramadan day {n}': ('Ramadan hari ke-{n}', 'Ramazan {n}. gün', '{n} رمضان'),
  'Until iftar': ('Menuju berbuka', 'İftara kalan', 'افطار میں باقی'),
  'Until Fajr': ('Menuju Subuh', 'İmsaka kalan', 'فجر میں باقی'),
  'Date': ('Tanggal', 'Tarih', 'تاریخ'),
  'Imsak': ('Imsak', 'İhtiyat', 'احتیاط'),
  'Iftar': ('Berbuka', 'İftar', 'افطار'),
  'Imsak is a 10-minute precaution; fasting begins at Fajr.': (
    'Imsak adalah kehati-hatian 10 menit; puasa dimulai saat Subuh.',
    'İhtiyat vakti 10 dakikalık tedbirdir; oruç fecirle başlar.',
    'احتیاطی وقت فجر سے 10 منٹ پہلے ہے؛ روزہ فجر سے شروع ہوتا ہے۔',
  ),
  'New khatma': ('Khatam baru', 'Yeni hatim', 'نیا ختم'),
  'Start a new khatma?': ('Mulai khatam baru?', 'Yeni hatim başlatılsın mı?', 'نیا ختم شروع کریں؟'),
  'Your current khatma progress will be cleared.': (
    'Kemajuan khatam saat ini akan dihapus.',
    'Mevcut hatim ilerlemeniz silinecek.',
    'موجودہ ختم کی پیش رفت مٹا دی جائے گی۔',
  ),
  'Start over': ('Mulai ulang', 'Baştan başla', 'نئے سرے سے شروع کریں'),
  'Ramadan khatma': ('Khatam Ramadan', 'Ramazan hatmi', 'ختمِ رمضان'),
  'Starts on the first day of Ramadan': ('Dimulai hari pertama Ramadan', 'Ramazan’ın ilk günü başlar', 'رمضان کے پہلے دن سے شروع'),
  'Starts today': ('Mulai hari ini', 'Bugün başlar', 'آج سے شروع'),
  'One juz a day': ('Satu juz per hari', 'Günde bir cüz', 'روزانہ ایک پارہ'),
  'Two juz a day': ('Dua juz per hari', 'Günde iki cüz', 'روزانہ دو پارے'),
  'Three juz a day': ('Tiga juz per hari', 'Günde üç cüz', 'روزانہ تین پارے'),
  'Khatma in {n}': ('Khatam dalam {n}', '{n} içinde hatim', '{n} میں ختم'),
  'Congratulations, khatma complete 🤍': ('Selamat, khatam selesai 🤍', 'Tebrikler, hatim tamamlandı 🤍', 'مبارک ہو، ختم مکمل ہوا 🤍'),
  "Today's reading is done": ('Bacaan hari ini selesai', 'Bugünkü okuma tamam', 'آج کی تلاوت مکمل'),
  "Today's reading: juz": ('Bacaan hari ini: juz', 'Bugünkü okuma: cüz', 'آج کی تلاوت: پارہ'),
  'Read now': ('Baca sekarang', 'Şimdi oku', 'ابھی پڑھیں'),
  'Tap a juz when you finish it; long-press to open it': (
    'Ketuk juz setelah selesai; tekan lama untuk membuka',
    'Bitirdiğiniz cüze dokunun; açmak için basılı tutun',
    'پارہ مکمل ہونے پر ٹیپ کریں؛ کھولنے کے لیے دبائے رکھیں',
  ),
  // متابعة الصلوات
  'Prayer tracker': ('Catatan salat', 'Namaz takibi', 'نمازوں کا ریکارڈ'),
  '{n} of 5 prayers logged today': (
    '{n} dari 5 salat tercatat hari ini',
    'Bugün 5 namazdan {n} tanesi işaretlendi',
    'آج 5 میں سے {n} نمازیں درج ہوئیں',
  ),
  'Last 7 days': ('7 hari terakhir', 'Son 7 gün', 'پچھلے 7 دن'),
  'On time': ('Tepat waktu', 'Vaktinde', 'وقت پر'),
  'Day streak': ('Hari beruntun', 'Gün üst üste', 'مسلسل دن'),
  'Not yet': ('Belum masuk', 'Vakti girmedi', 'وقت نہیں ہوا'),
  'Made up': ('Qada', 'Kaza', 'قضا'),
  'Your log stays on this phone only.': (
    'Catatan hanya tersimpan di ponsel ini.',
    'Kayıtlarınız yalnızca bu telefonda kalır.',
    'آپ کا ریکارڈ صرف اسی فون میں رہتا ہے۔',
  ),
  // الويدجت
  'Home screen widget': ('Widget layar utama', 'Ana ekran widget’ı', 'ہوم اسکرین ویجیٹ'),
  'Next prayer and countdown on your home screen': (
    'Salat berikutnya dan hitung mundur di layar utama',
    'Sonraki namaz ve geri sayım ana ekranınızda',
    'اگلی نماز اور باقی وقت ہوم اسکرین پر',
  ),
  'Long-press your home screen, tap Widgets, then choose Munadi.': (
    'Tekan lama layar utama, ketuk Widget, lalu pilih Munadi.',
    'Ana ekrana basılı tutun, Widget’lar’a dokunun ve Munadi’yi seçin.',
    'ہوم اسکرین کو دبائے رکھیں، ویجیٹس پر ٹیپ کریں، پھر Munadi منتخب کریں۔',
  ),
  // طريقة الحساب
  'The official calculation authority is chosen automatically for your country.': (
    'Lembaga resmi dipilih otomatis sesuai negara Anda.',
    'Ülkenize göre resmî kurum otomatik seçilir.',
    'آپ کے ملک کے مطابق سرکاری ادارہ خودکار طور پر منتخب ہوتا ہے۔',
  ),
  'Currently using': ('Sedang digunakan', 'Şu an kullanılan', 'اس وقت زیرِ استعمال'),
  'Asr calculation': ('Perhitungan Asar', 'İkindi hesabı', 'عصر کا حساب'),
  'Standard (Shafi, Maliki, Hanbali)': (
    'Standar (Syafi’i, Maliki, Hanbali)',
    'Cumhur (Şafiî, Malikî, Hanbelî)',
    'جمہور (شافعی، مالکی، حنبلی)',
  ),
  'Shadow length = 1×': ('Panjang bayangan = 1×', 'Gölge boyu = 1×', 'سایہ = 1×'),
  'Hanafi': ('Hanafi', 'Hanefî', 'حنفی'),
  'Shadow length = 2×': ('Panjang bayangan = 2×', 'Gölge boyu = 2×', 'سایہ = 2×'),
  'Calculation method': ('Metode perhitungan', 'Hesaplama yöntemi', 'حساب کا طریقہ'),
  // المسبحة
  'Bead style': ('Gaya tasbih', 'Tesbih türü', 'تسبیح کا انداز'),
  'Total': ('Total', 'Toplam', 'کل'),
  'Amber': ('Ambar', 'Kehribar', 'عنبر'),
  'Sandalwood': ('Cendana', 'Sandal ağacı', 'صندل'),
  'Turquoise': ('Pirus', 'Turkuaz', 'فیروزہ'),
  'Pearl': ('Mutiara', 'İnci', 'موتی'),
  'Black onyx': ('Oniks hitam', 'Siyah oniks', 'سیاہ عقیق'),
  'New version of Munadi': ('Versi baru Munadi', 'Munadi’nin yeni sürümü', 'منادی کا نیا ورژن'),
  'New features and fixes are waiting': ('Fitur dan perbaikan baru menanti', 'Yeni özellikler ve düzeltmeler sizi bekliyor', 'نئی خصوصیات اور اصلاحات دستیاب ہیں'),
  'Downloading update': ('Mengunduh pembaruan', 'Güncelleme indiriliyor', 'اپ ڈیٹ ڈاؤن لوڈ ہو رہی ہے'),
  'You can keep using the app': ('Anda tetap bisa memakai aplikasi', 'Uygulamayı kullanmaya devam edebilirsiniz', 'آپ ایپ استعمال کرتے رہ سکتے ہیں'),
  'Update ready': ('Pembaruan siap', 'Güncelleme hazır', 'اپ ڈیٹ تیار ہے'),
  'The app restarts for a few seconds': ('Aplikasi dimulai ulang beberapa detik', 'Uygulama birkaç saniyede yeniden başlar', 'ایپ چند سیکنڈ کے لیے دوبارہ شروع ہوگی'),
  'Restart': ('Mulai ulang', 'Yeniden başlat', 'دوبارہ شروع کریں'),
  'Update': ('Perbarui', 'Güncelle', 'اپ ڈیٹ کریں'),
  'Later': ('Nanti', 'Daha sonra', 'بعد میں'),
};
