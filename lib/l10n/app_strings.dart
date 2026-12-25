import 'package:flutter/material.dart';

enum AppLanguage { en, ur }

/// Global language setting. Changing it rebuilds every screen.
final ValueNotifier<AppLanguage> appLanguage = ValueNotifier(AppLanguage.en);

/// Makes every widget that calls [tr] rebuild when the language changes.
class LanguageScope extends InheritedNotifier<ValueNotifier<AppLanguage>> {
  const LanguageScope({
    super.key,
    required ValueNotifier<AppLanguage> super.notifier,
    required super.child,
  });

  static AppLanguage of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LanguageScope>();
    return scope?.notifier?.value ?? AppLanguage.en;
  }
}

/// Translate a key for the current language.
String tr(BuildContext context, String key) {
  final lang = LanguageScope.of(context);
  final entry = _strings[key];
  if (entry == null) return key;
  return lang == AppLanguage.ur ? entry[1] : entry[0];
}

/// Translate a key for a given language (used outside widgets, e.g. PDF,
/// notifications, text-to-speech).
String trLang(AppLanguage lang, String key) {
  final entry = _strings[key];
  if (entry == null) return key;
  return lang == AppLanguage.ur ? entry[1] : entry[0];
}

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// e.g. "13 Dec 2026"
String formatDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// e.g. "13 Dec 2026, 8:05 PM"
String formatDateTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  final ampm = d.hour < 12 ? 'AM' : 'PM';
  return '${formatDate(d)}, $h:$m $ampm';
}

/// key: [English, Urdu]
const Map<String, List<String>> _strings = {
  // ---------- General ----------
  'appTitle': ['Skin Lesion Checker', 'جلد کے نشان کی جانچ'],
  'switchLang': ['اردو', 'English'],
  'errorTitle': ['Something went wrong', 'کچھ غلط ہو گیا'],
  'ok': ['OK', 'ٹھیک ہے'],

  // ---------- Welcome ----------
  'welcomeSubtitle': [
    'Take a photo of a skin spot and see which type an AI model thinks it looks like.',
    'جلد کے کسی نشان کی تصویر لیں اور دیکھیں کہ اے آئی ماڈل اسے کس قسم کا سمجھتا ہے۔',
  ],
  'disclaimerTitle': ['Important', 'اہم'],
  'disclaimerBody': [
    'This app is an experimental educational prototype. It is NOT a medical device and cannot diagnose skin cancer. The model often misses melanoma. Always consult a qualified doctor or dermatologist about any skin concern.',
    'یہ ایپ ایک تجرباتی تعلیمی پروٹوٹائپ ہے۔ یہ کوئی طبی آلہ نہیں ہے اور جلد کے کینسر کی تشخیص نہیں کر سکتی۔ یہ ماڈل اکثر میلانوما کو پہچاننے میں غلطی کرتا ہے۔ جلد کے کسی بھی مسئلے کے لیے ہمیشہ مستند ڈاکٹر یا ماہرِ امراضِ جلد سے رجوع کریں۔',
  ],
  'classesInfo': [
    'The model only knows 3 types: BCC, Melanoma and Nevus (common mole). Any other skin condition will still be forced into one of these three.',
    'یہ ماڈل صرف تین اقسام جانتا ہے: بی سی سی، میلانوما اور نیوس (عام تل)۔ جلد کی کوئی اور بیماری بھی انہی تین میں سے کسی ایک میں ڈال دی جائے گی۔',
  ],
  'featPhoto': ['Guided photo', 'رہنمائی والی تصویر'],
  'featAi': ['AI check', 'اے آئی جانچ'],
  'featOffline': ['Works offline', 'آف لائن کام'],
  'classesTitle': ['What the model knows', 'ماڈل کیا پہچانتا ہے'],
  'iUnderstand': [
    'I understand this is not a medical diagnosis',
    'میں سمجھتا/سمجھتی ہوں کہ یہ طبی تشخیص نہیں ہے',
  ],
  'continue': ['Continue', 'آگے بڑھیں'],

  // ---------- Camera wizard ----------
  'wizardTitle': ['Guided Scan', 'رہنمائی کے ساتھ اسکین'],
  'stepTips': ['Tips', 'ہدایات'],
  'stepCapture': ['Capture', 'تصویر'],
  'stepCheck': ['Check', 'جائزہ'],
  'tipsTitle': ['For the best photo', 'بہترین تصویر کے لیے'],
  'tip1': ['Good light', 'اچھی روشنی'],
  'tip2': ['Spot in centre', 'نشان بیچ میں'],
  'tip3': ['Close & sharp', 'قریب اور صاف'],
  'next': ['Next', 'اگلا'],
  'captureTitle': ['Choose a photo', 'تصویر منتخب کریں'],
  'captureHint': [
    'Take a new photo or pick one from your gallery.',
    'نئی تصویر کھینچیں یا گیلری سے منتخب کریں۔',
  ],
  'takePhoto': ['Take photo', 'تصویر کھینچیں'],
  'fromGallery': ['Choose from gallery', 'گیلری سے منتخب کریں'],
  'takePhotoSub': ['Use your phone camera', 'فون کا کیمرہ استعمال کریں'],
  'fromGallerySub': ['Pick a saved photo', 'محفوظ تصویر منتخب کریں'],
  'previewTitle': [
    'Is the spot clear and in the centre?',
    'کیا نشان واضح اور بیچ میں ہے؟',
  ],
  'retake': ['Retake', 'دوبارہ لیں'],
  'analyze': ['Analyze', 'تجزیہ کریں'],
  'analyzing': ['Analyzing…', 'تجزیہ ہو رہا ہے…'],
  'back': ['Back', 'پیچھے'],

  // ---------- Result ----------
  'resultTitle': ['Result', 'نتیجہ'],
  'modelSays': [
    'The model thinks this looks most like:',
    'ماڈل کے خیال میں یہ سب سے زیادہ اس سے ملتا ہے:',
  ],
  'allScores': ['Scores for all classes', 'تمام اقسام کے اسکور'],
  'lowConfidence': [
    'The model is not confident. Treat this result as uncertain.',
    'ماڈل کو یقین نہیں ہے۔ اس نتیجے کو غیر یقینی سمجھیں۔',
  ],
  'triageTitle': ['What to do next', 'اب کیا کریں'],
  'careTipTitle': ['Care tip', 'احتیاطی مشورہ'],
  'scanAnother': ['Scan another photo', 'دوسری تصویر اسکین کریں'],
  'resultDisclaimer': [
    'Experimental educational prototype — not a diagnosis. Please consult a doctor.',
    'تجرباتی تعلیمی پروٹوٹائپ — یہ تشخیص نہیں ہے۔ براہِ کرم ڈاکٹر سے رجوع کریں۔',
  ],
  'technicalDetails': ['Technical details', 'تکنیکی تفصیلات'],

  // ---------- Classes ----------
  'name_BCC': ['Basal Cell Carcinoma (BCC)', 'بیسل سیل کارسینوما (BCC)'],
  'name_MEL': ['Melanoma (MEL)', 'میلانوما (MEL)'],
  'name_NEV': ['Nevus — common mole (NEV)', 'نیوس — عام تل (NEV)'],
  'desc_BCC': [
    'A common type of skin cancer that usually grows slowly. It is very treatable when found early.',
    'جلد کے کینسر کی ایک عام قسم جو عموماً آہستہ بڑھتی ہے۔ جلد پتہ چل جائے تو اس کا علاج بہت حد تک ممکن ہے۔',
  ],
  'desc_MEL': [
    'A serious type of skin cancer that can spread. Early checking by a doctor is very important.',
    'جلد کے کینسر کی ایک سنگین قسم جو پھیل سکتی ہے۔ ڈاکٹر سے جلد معائنہ بہت ضروری ہے۔',
  ],
  'desc_NEV': [
    'A common mole that is usually harmless.',
    'ایک عام تل جو عموماً بے ضرر ہوتا ہے۔',
  ],

  // ---------- Triage ----------
  'triageLevel_MEL': ['Urgent: see a doctor soon', 'فوری: جلد ڈاکٹر کو دکھائیں'],
  'triageLevel_BCC': ['Book a doctor visit', 'ڈاکٹر سے وقت لیں'],
  'triageLevel_NEV': ['Keep monitoring', 'نظر رکھیں'],
  'triage_MEL': [
    'Please see a dermatologist as soon as possible, ideally within a few days. Do not rely on this app.',
    'براہِ کرم جتنی جلدی ممکن ہو، بہتر ہے چند دنوں کے اندر، ماہرِ امراضِ جلد کو دکھائیں۔ اس ایپ پر انحصار نہ کریں۔',
  ],
  'triage_BCC': [
    'Please book an appointment with a dermatologist in the coming weeks to have this spot checked.',
    'براہِ کرم آنے والے ہفتوں میں ماہرِ امراضِ جلد سے وقت لے کر اس نشان کا معائنہ کروائیں۔',
  ],
  'triage_NEV': [
    'This app can miss melanoma, so keep watching this spot. See a doctor if it changes in size, shape or colour, bleeds, itches, or looks different from your other moles.',
    'یہ ایپ میلانوما کو نظرانداز کر سکتی ہے، اس لیے اس نشان پر نظر رکھیں۔ اگر اس کا سائز، شکل یا رنگ بدلے، خون نکلے، خارش ہو یا یہ آپ کے دوسرے تلوں سے مختلف لگے تو ڈاکٹر کو دکھائیں۔',
  ],

  // ---------- Disease-specific tips (4 per class) ----------
  'careTipsTitle': ['Care tips for this result', 'اس نتیجے کے لیے احتیاطی تدابیر'],

  'tips_BCC_1': [
    'Use sunscreen (SPF 30+) every day and reapply every 2 hours when outside.',
    'روزانہ سن اسکرین (SPF 30+) لگائیں اور باہر ہوں تو ہر 2 گھنٹے بعد دوبارہ لگائیں۔',
  ],
  'tips_BCC_2': [
    'Wear a hat and cover the area. Avoid strong sun between 10 am and 4 pm.',
    'ٹوپی پہنیں اور اس جگہ کو ڈھانپیں۔ صبح 10 سے شام 4 بجے تک تیز دھوپ سے بچیں۔',
  ],
  'tips_BCC_3': [
    'Do not scratch, pick or try to remove the spot.',
    'نشان کو نہ کھجائیں، نہ چھیڑیں اور نہ ہٹانے کی کوشش کریں۔',
  ],
  'tips_BCC_4': [
    'Tell your doctor if it bleeds, crusts, or a sore does not heal within a few weeks.',
    'اگر خون آئے، پپڑی جمے یا زخم چند ہفتوں میں ٹھیک نہ ہو تو ڈاکٹر کو بتائیں۔',
  ],

  'tips_MEL_1': [
    'Book a dermatologist visit as soon as possible. Do not wait.',
    'جتنی جلدی ہو سکے ماہرِ امراضِ جلد سے وقت لیں۔ انتظار نہ کریں۔',
  ],
  'tips_MEL_2': [
    'Take a clear photo now and note the date, so the doctor can see any change.',
    'ابھی ایک صاف تصویر لیں اور تاریخ نوٹ کریں تاکہ ڈاکٹر کسی بھی تبدیلی کو دیکھ سکے۔',
  ],
  'tips_MEL_3': [
    'Do not cut or scratch it, and do not use home remedies or creams on it.',
    'اسے نہ کاٹیں، نہ کھجائیں، اور اس پر گھریلو ٹوٹکے یا کریم استعمال نہ کریں۔',
  ],
  'tips_MEL_4': [
    'Check the rest of your skin for other spots that look unusual.',
    'باقی جلد پر بھی دیکھیں کہ کوئی اور غیر معمولی نشان تو نہیں۔',
  ],

  'tips_NEV_1': [
    'Check this mole once a month using ABCDE: Asymmetry, Border, Colour, Diameter, Evolving.',
    'ہر مہینے ABCDE سے اس تل کو دیکھیں: بے ترتیب شکل، کنارے، رنگ، قطر اور تبدیلی۔',
  ],
  'tips_NEV_2': [
    'Take a photo every month to compare its size and colour.',
    'اس کے سائز اور رنگ کا موازنہ کرنے کے لیے ہر مہینے تصویر لیں۔',
  ],
  'tips_NEV_3': [
    'Use sunscreen and avoid getting sunburnt.',
    'سن اسکرین لگائیں اور دھوپ سے جلنے سے بچیں۔',
  ],
  'tips_NEV_4': [
    'See a doctor if it changes, bleeds, itches or looks different from your other moles.',
    'اگر یہ بدلے، خون نکلے، خارش ہو یا دوسرے تلوں سے مختلف لگے تو ڈاکٹر کو دکھائیں۔',
  ],

  // ---------- Care tips (old one-line version, kept for reference) ----------
  'care_MEL': [
    'Protect the area from the sun. Do not scratch, pick or try to remove the spot yourself.',
    'اس جگہ کو دھوپ سے بچائیں۔ نشان کو نہ کھجائیں، نہ چھیڑیں اور نہ خود ہٹانے کی کوشش کریں۔',
  ],
  'care_BCC': [
    'Use sunscreen (SPF 30+) and cover the area outdoors. Note any bleeding or a sore that does not heal.',
    'سن اسکرین (SPF 30+) استعمال کریں اور باہر جاتے وقت اس جگہ کو ڈھانپیں۔ اگر خون آئے یا زخم ٹھیک نہ ہو تو نوٹ کریں۔',
  ],
  'care_NEV': [
    'Photograph this spot every month to compare. Remember ABCDE: Asymmetry, Border, Colour, Diameter, Evolving.',
    'موازنے کے لیے ہر مہینے اس نشان کی تصویر لیں۔ ABCDE یاد رکھیں: بے ترتیب شکل، کنارے، رنگ، قطر اور تبدیلی۔',
  ],

  // ---------- Home ----------
  'homeTitle': ['Skin Lesion Checker', 'جلد کے نشان کی جانچ'],
  'homeHello': ['What would you like to do?', 'آپ کیا کرنا چاہتے ہیں؟'],
  'newScan': ['New scan', 'نیا اسکین'],
  'newScanSub': ['Take or choose a photo of a skin spot', 'جلد کے نشان کی تصویر لیں یا منتخب کریں'],
  'history': ['Scan history', 'اسکین کی تاریخ'],
  'historySub': ['{n} saved scans', '{n} محفوظ اسکین'],
  'compare': ['Compare scans', 'اسکین کا موازنہ'],
  'compareSub': ['See how a spot changed', 'دیکھیں نشان کیسے بدلا'],
  'reminders': ['Reminders', 'یاد دہانیاں'],
  'remindersSub': ['Get a reminder to re-check', 'دوبارہ جانچ کی یاد دہانی'],
  'findDoctor': ['Find a dermatologist', 'ماہرِ جلد تلاش کریں'],
  'findDoctorSub': ['Skin doctors near you', 'قریبی جلد کے ڈاکٹر'],
  'settings': ['Settings', 'ترتیبات'],
  'settingsSub': ['Language, backup, data', 'زبان، بیک اپ، ڈیٹا'],
  'lastScan': ['Last scan', 'آخری اسکین'],
  'noScansYet': ['No scans yet. Start with a new scan.', 'ابھی کوئی اسکین نہیں۔ نئے اسکین سے شروع کریں۔'],
  'openLabel': ['Open', 'کھولیں'],

  // ---------- Result actions ----------
  'actionsTitle': ['Next steps', 'اگلے اقدامات'],
  'listen': ['Listen', 'سنیں'],
  'stopListening': ['Stop', 'روکیں'],
  'shareReport': ['PDF summary', 'پی ڈی ایف خلاصہ'],
  'remindMe': ['Remind me', 'یاد دلائیں'],
  'savedToHistory': ['Saved to your scan history', 'آپ کی اسکین تاریخ میں محفوظ ہو گیا'],
  'deleteScan': ['Delete this scan', 'یہ اسکین حذف کریں'],
  'deleteConfirmTitle': ['Delete scan?', 'اسکین حذف کریں؟'],
  'deleteConfirmBody': [
    'This removes the photo and result from this phone, and from the cloud if backup is on.',
    'اس سے تصویر اور نتیجہ اس فون سے، اور اگر بیک اپ آن ہے تو کلاؤڈ سے بھی ہٹ جائے گا۔',
  ],
  'delete': ['Delete', 'حذف کریں'],
  'cancel': ['Cancel', 'منسوخ'],
  'voiceMissing': [
    'This phone has no voice for this language. Install it in phone Settings > Google Text-to-speech, or switch the app to English.',
    'اس فون میں اس زبان کی آواز موجود نہیں۔ فون کی ترتیبات > Google Text-to-speech میں انسٹال کریں، یا ایپ کو انگریزی میں کریں۔',
  ],
  'ttsIntro': ['The model thinks this looks most like', 'ماڈل کے خیال میں یہ سب سے زیادہ اس سے ملتا ہے'],
  'ttsConfidence': ['Confidence', 'یقین'],
  'ttsPercent': ['percent', 'فیصد'],
  'ttsEnd': [
    'This app does not give a diagnosis. Please consult a doctor.',
    'یہ ایپ تشخیص نہیں کرتی۔ براہِ کرم ڈاکٹر سے رجوع کریں۔',
  ],
  'noPhoto': ['No photo saved', 'کوئی تصویر محفوظ نہیں'],
  'scannedOn': ['Scanned on {date}', '{date} کو اسکین کیا گیا'],

  // ---------- History ----------
  'historyEmpty': ['No scans yet. Your scans will appear here.', 'ابھی کوئی اسکین نہیں۔ آپ کے اسکین یہاں نظر آئیں گے۔'],
  'backedUp': ['Backed up', 'بیک اپ ہو گیا'],
  'onlyPhone': ['On this phone', 'صرف اس فون پر'],

  // ---------- Compare ----------
  'compareTitle': ['Compare scans', 'اسکین کا موازنہ'],
  'olderScan': ['Older scan', 'پرانا اسکین'],
  'newerScan': ['Newer scan', 'نیا اسکین'],
  'pickScan': ['Choose a scan', 'ایک اسکین منتخب کریں'],
  'tapToChange': ['Tap to change', 'بدلنے کے لیے ٹیپ کریں'],
  'needTwoScans': [
    'You need at least two scans to compare. Photograph the same spot again later.',
    'موازنے کے لیے کم از کم دو اسکین چاہییں۔ بعد میں اسی نشان کی دوبارہ تصویر لیں۔',
  ],
  'daysApart': ['{n} days apart', '{n} دن کا فرق'],
  'changeTitle': ['What changed', 'کیا بدلا'],
  'changeBig': [
    'The model output changed noticeably between these scans. Show both photos to a dermatologist.',
    'ان اسکینز کے درمیان ماڈل کا نتیجہ کافی بدل گیا ہے۔ دونوں تصاویر ماہرِ جلد کو دکھائیں۔',
  ],
  'changeSmall': [
    'The model output is similar in both scans. Keep checking regularly, and see a doctor if the spot looks different to you.',
    'دونوں اسکینز میں ماڈل کا نتیجہ ملتا جلتا ہے۔ باقاعدگی سے جانچ جاری رکھیں، اور اگر نشان آپ کو مختلف لگے تو ڈاکٹر کو دکھائیں۔',
  ],
  'scoreChange': ['Change in score', 'اسکور میں تبدیلی'],

  // ---------- Reminders ----------
  'remindersTitle': ['Re-scan reminders', 'دوبارہ اسکین کی یاد دہانی'],
  'remindersIntro': [
    'Photograph the same spot regularly, then compare the scans to see if it changes.',
    'ایک ہی نشان کی باقاعدگی سے تصویر لیں، پھر اسکینز کا موازنہ کر کے دیکھیں کہ کیا یہ بدلتا ہے۔',
  ],
  'in2Weeks': ['In 2 weeks', '2 ہفتے بعد'],
  'in1Month': ['In 1 month', '1 مہینے بعد'],
  'in3Months': ['In 3 months', '3 مہینے بعد'],
  'setReminder': ['Set reminder', 'یاد دہانی لگائیں'],
  'cancelReminder': ['Cancel reminder', 'یاد دہانی ختم کریں'],
  'nextReminder': ['Next reminder: {date}', 'اگلی یاد دہانی: {date}'],
  'noReminder': ['No reminder set', 'کوئی یاد دہانی نہیں'],
  'testNotification': ['Send a test notification now', 'ابھی آزمائشی اطلاع بھیجیں'],
  'notifTitle': ['Time to re-check your skin spot', 'جلد کے نشان کی دوبارہ جانچ کا وقت'],
  'notifBody': [
    'Open the app and take a new photo of the same spot to compare.',
    'ایپ کھولیں اور موازنے کے لیے اسی نشان کی نئی تصویر لیں۔',
  ],
  'permissionDenied': [
    'Notifications are off for this app. Allow them in the phone settings.',
    'اس ایپ کی اطلاعات بند ہیں۔ فون کی ترتیبات میں اجازت دیں۔',
  ],
  'reminderSaved': ['Reminder set', 'یاد دہانی لگ گئی'],
  'reminderCancelled': ['Reminder cancelled', 'یاد دہانی ختم ہو گئی'],

  // ---------- Doctor finder ----------
  'doctorTitle': ['Find a dermatologist', 'ماہرِ جلد تلاش کریں'],
  'doctorIntro': [
    'A dermatologist (skin specialist) can examine a spot properly. Google Maps will show skin doctors near you.',
    'ماہرِ جلد (اسکن اسپیشلسٹ) نشان کا صحیح معائنہ کر سکتا ہے۔ گوگل میپس آپ کے قریب جلد کے ڈاکٹر دکھائے گا۔',
  ],
  'searchDerm': ['Dermatologists near me', 'میرے قریب ماہرِ جلد'],
  'searchHospital': ['Skin hospitals near me', 'میرے قریب جلد کے ہسپتال'],
  'bringTitle': ['Take with you', 'ساتھ لے جائیں'],
  'bring1': ['The PDF summary of your scans', 'اپنے اسکینز کا پی ڈی ایف خلاصہ'],
  'bring2': ['When you first noticed the spot, and any changes', 'نشان پہلی بار کب دیکھا، اور کوئی تبدیلی'],
  'bring3': ['Any bleeding, itching or pain', 'خون، خارش یا درد ہو تو بتائیں'],
  'shareLastPdf': ['Share PDF of last scan', 'آخری اسکین کی پی ڈی ایف بھیجیں'],
  'mapsFailed': ['Could not open Google Maps.', 'گوگل میپس نہیں کھل سکا۔'],

  // ---------- Settings ----------
  'settingsTitle': ['Settings', 'ترتیبات'],
  'language': ['Language', 'زبان'],
  'cloudTitle': ['Cloud backup (Firebase)', 'کلاؤڈ بیک اپ (فائر بیس)'],
  'cloudBackup': ['Back up scan results', 'اسکین کے نتائج کا بیک اپ'],
  'cloudBackupSub': [
    'Saves dates and scores to Firebase with an anonymous account. No name or email is used.',
    'تاریخ اور اسکور فائر بیس پر ایک گمنام اکاؤنٹ سے محفوظ ہوتے ہیں۔ نام یا ای میل استعمال نہیں ہوتی۔',
  ],
  'photoBackup': ['Also back up a small photo', 'چھوٹی تصویر کا بھی بیک اپ'],
  'photoBackupSub': [
    'Skin photos are health data. Turn this on only if you agree to store a small copy of each photo in the cloud.',
    'جلد کی تصاویر صحت کا ڈیٹا ہیں۔ اسے صرف تب آن کریں جب آپ ہر تصویر کی چھوٹی کاپی کلاؤڈ میں رکھنے پر راضی ہوں۔',
  ],
  'photoConsentTitle': ['Store photos in the cloud?', 'تصاویر کلاؤڈ میں رکھیں؟'],
  'agree': ['I agree', 'میں راضی ہوں'],
  'syncNow': ['Sync now', 'ابھی سنک کریں'],
  'restoreCloud': ['Restore from cloud', 'کلاؤڈ سے واپس لائیں'],
  'cloudNotSetup': [
    'Firebase is not set up in this build, so cloud backup is off. Everything else works offline.',
    'اس ورژن میں فائر بیس سیٹ نہیں، اس لیے کلاؤڈ بیک اپ بند ہے۔ باقی سب کچھ آف لائن کام کرتا ہے۔',
  ],
  'anonId': ['Anonymous ID', 'گمنام شناخت'],
  'syncedN': ['Uploaded {n} scans', '{n} اسکین اپ لوڈ ہوئے'],
  'restoredN': ['Restored {n} scans', '{n} اسکین واپس آئے'],
  'dataTitle': ['Your data', 'آپ کا ڈیٹا'],
  'clearHistory': ['Delete all scans', 'تمام اسکین حذف کریں'],
  'clearConfirm': [
    'Delete all scans from this phone, and from the cloud if backup is on?',
    'تمام اسکین اس فون سے، اور بیک اپ آن ہو تو کلاؤڈ سے بھی حذف کریں؟',
  ],
  'cleared': ['All scans deleted', 'تمام اسکین حذف ہو گئے'],
  'aboutTitle': ['About', 'ایپ کے بارے میں'],
  'aboutBody': [
    'Experimental educational prototype. Model: EfficientNetB0 trained on HAM10000 + PAD-UFES-20 (BCC, MEL, NEV), running fully on the phone.',
    'تجرباتی تعلیمی پروٹوٹائپ۔ ماڈل: EfficientNetB0، جو HAM10000 اور PAD-UFES-20 پر تربیت یافتہ ہے (BCC، MEL، NEV)، اور مکمل طور پر فون پر چلتا ہے۔',
  ],
  'showDisclaimer': ['Read the disclaimer', 'اعلان دستبرداری پڑھیں'],
  'somethingFailed': ['That did not work: {e}', 'یہ کام نہیں ہوا: {e}'],
};
