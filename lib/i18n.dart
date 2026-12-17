// الترجمة (عربي ↔ إنجليزي).
// أي Text في التطبيق بيتترجم لوحده لما اللغة تبقى إنجليزي، لو النص موجود في _en تحت.
// النص اللي مالوش ترجمة (زي محتوى الدروس اللي المستر بيكتبه) بيفضل زي ما هو.
// لإضافة ترجمة جديدة: ضيف سطر 'النص العربي': 'English text' في _en.
// الأماكن اللي مش بتستخدم Text (labelText / hintText / validator / Tooltip) بتلف النص بـ tr(...).
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as fw show Text;
import 'prefs.dart';

String tr(String s) {
  if (!prefs.isEn || s.isEmpty) return s;
  if (_cache.length > 4000) _cache.clear();
  return _cache[s] ??= _translate(s);
}

final _cache = <String, String>{};

// أرقام عربية → أرقام إنجليزية (للمطابقة فقط)
String _nd(String s) {
  final b = StringBuffer();
  for (final c in s.codeUnits) {
    b.writeCharCode(c >= 0x0660 && c <= 0x0669 ? c - 0x0660 + 0x30 : c);
  }
  return b.toString();
}

String _translate(String s) {
  final t = s.trim();
  if (t.isEmpty) return s;
  final at = s.indexOf(t);
  final lead = s.substring(0, at), trail = s.substring(at + t.length);
  final key = _nd(t);
  final hit = _dict[key];
  if (hit != null) return '$lead$hit$trail';
  for (final r in _rules) {
    final m = r.$1.firstMatch(key);
    if (m != null) return '$lead${r.$2(m)}$trail';
  }
  // نص مركّب من أجزاء (مثلًا: الصف › الوحدة › الدرس)
  for (final sep in const ['  ›  ', ' — ']) {
    if (t.contains(sep)) {
      final out = t.split(sep).map(_translate).join(sep);
      if (out != t) return '$lead$out$trail';
    }
  }
  return s;
}

String _pts(String n) => n == '1' ? '1 point' : '$n points';

// نصوص فيها أرقام
final _rules = <(RegExp, String Function(RegExpMatch))>[
  (RegExp(r'^المستوى (\d+)$'), (m) => 'Level ${m[1]}'),
  (RegExp(r'^محاولات خاطئة: (\d+)$'), (m) => 'Wrong attempts: ${m[1]}'),
  (RegExp(r'^جملة (\d+) من (\d+)$'), (m) => 'Sentence ${m[1]} of ${m[2]}'),
  (RegExp(r'^سؤال (\d+) من (\d+)$'), (m) => 'Question ${m[1]} of ${m[2]}'),
  (RegExp(r'^\+(\d+) نقطة خبرة$'), (m) => '+${m[1]} XP'),
  (RegExp(r'^(\d+) من 100 نقطة$'), (m) => '${m[1]} of 100 XP'),
  (RegExp(r'^باقي (\d+) للمستوى (\d+)$'), (m) => '${m[1]} more to reach Level ${m[2]}'),
  (RegExp(r'^(\d+) نقطة للمستوى التالي$'), (m) => '${m[1]} XP to the next level'),
  (RegExp(r'^(\d+) نقطة$'), (m) => _pts(m[1]!)),
  (RegExp(r'^(\d+) من (\d+)$'), (m) => '${m[1]} of ${m[2]}'),
  (RegExp(r'^من (\d+)$'), (m) => 'of ${m[1]}'),
  (RegExp(r'^ملف (\d+)$'), (m) => 'File ${m[1]}'),
  (RegExp(r'^(\d+)٪$'), (m) => '${m[1]}%'),
];

final _dict = <String, String>{for (final e in _en.entries) _nd(e.key.trim()): e.value};

final _en = <String, String>{
  // ───── التنقل والفوتر ─────
  'الرئيسية': 'Home',
  'الدروس': 'Lessons',
  'إنجازاتي': 'Achievements',
  'حسابي': 'Profile',
  'المستر': 'Teacher',
  'لوحة المستر': 'Teacher panel',
  'الإعدادات': 'Settings',
  'ابدأ مجانًا': 'Start for free',
  'دخول': 'Sign in',
  'منصة تعليمية مجانية': 'A free educational platform',
  '© ٢٠٢٦ أ/ محمد النقيب — جميع الحقوق محفوظة': '© 2026 Mr. Mohamed Al-Naqeb — All rights reserved',
  'منصة النقيب': 'Al-Naqeb Platform',

  // ───── الشارات ─────
  'أول خطوة': 'First step',
  'أنهِ أول اختبار': 'Finish your first quiz',
  'متفوق': 'High achiever',
  'درجة كاملة في اختبار': 'Get a perfect score on a quiz',
  'مثابر': 'Persistent',
  'اجمع ٥٠ نقطة': 'Earn 50 points',
  'نجم المنصة': 'Platform star',
  'اجمع ١٠٠ نقطة': 'Earn 100 points',
  'محترف': 'Pro',
  'أنهِ ٣ اختبارات': 'Finish 3 quizzes',
  'أسطورة': 'Legend',
  'اجمع ٣٠٠ نقطة': 'Earn 300 points',

  // ───── الصفوف والمحافظات ─────
  'الأول الإعدادي': 'First Preparatory',
  'الثاني الإعدادي': 'Second Preparatory',
  'الثالث الإعدادي': 'Third Preparatory',
  'الأول الثانوي (بكالوريا)': 'First Secondary (Baccalaureate)',
  'الثاني الثانوي (بكالوريا)': 'Second Secondary (Baccalaureate)',
  'الثالث الثانوي (بكالوريا)': 'Third Secondary (Baccalaureate)',
  'الثانوية العامة (نظام قديم)': 'General Secondary (old system)',
  'القاهرة': 'Cairo',
  'الجيزة': 'Giza',
  'الإسكندرية': 'Alexandria',
  'الدقهلية': 'Dakahlia',
  'البحر الأحمر': 'Red Sea',
  'البحيرة': 'Beheira',
  'الفيوم': 'Fayoum',
  'الغربية': 'Gharbia',
  'الإسماعيلية': 'Ismailia',
  'المنوفية': 'Monufia',
  'المنيا': 'Minya',
  'القليوبية': 'Qalyubia',
  'الوادي الجديد': 'New Valley',
  'السويس': 'Suez',
  'أسوان': 'Aswan',
  'أسيوط': 'Asyut',
  'بني سويف': 'Beni Suef',
  'بورسعيد': 'Port Said',
  'دمياط': 'Damietta',
  'الشرقية': 'Sharqia',
  'جنوب سيناء': 'South Sinai',
  'كفر الشيخ': 'Kafr El Sheikh',
  'مطروح': 'Matrouh',
  'الأقصر': 'Luxor',
  'قنا': 'Qena',
  'شمال سيناء': 'North Sinai',
  'سوهاج': 'Sohag',

  // ───── رسائل النظام ─────
  'تعذّر تحميل الدروس، تأكد من الاتصال وحاول تاني.': 'Could not load the lessons. Check your connection and try again.',
  'البريد الإلكتروني أو كلمة المرور غير صحيحة.': 'The email or password is incorrect.',
  'هذا البريد مسجل مسبقاً، جرّب تسجيل الدخول.': 'This email is already registered. Try signing in.',
  'أكّد بريدك الإلكتروني الأول من الرسالة اللي وصلتك.': 'Please confirm your email first using the message we sent you.',
  'كلمة المرور ضعيفة، لازم ٦ حروف على الأقل.': 'The password is too weak. It must be at least 6 characters.',
  'تعذر الاتصال بالخادم، تأكد من الإنترنت أو إعدادات Supabase.': 'Could not reach the server. Check your internet or Supabase settings.',
  'بعتنالك رسالة تأكيد على بريدك. أكّده وبعدين سجّل الدخول.': 'We sent a confirmation message to your email. Confirm it, then sign in.',
  'تعذّر رفع الصورة. جرّب تاني بعد شوية.': 'Could not upload the photo. Try again in a moment.',
  'بدون اسم': 'No name',
  'طالبنا': 'Student',

  // ───── تسجيل الدخول وإنشاء الحساب ─────
  'مطلوب': 'Required',
  'أو': 'or',
  'المتابعة بحساب جوجل': 'Continue with Google',
  'جاري فتح جوجل...': 'Opening Google...',
  'أهلًا بيك في منصة النقيب': 'Welcome to Alnaqeb Platform',
  'كمّل بياناتك مرة واحدة بس عشان نحفظ تقدّمك وإنجازاتك.': 'Complete your details just once so we can save your progress and achievements.',
  'حفظ ومتابعة': 'Save and continue',
  'جاري الحفظ...': 'Saving...',
  'مش حسابك؟ تسجيل الخروج': 'Not your account? Sign out',
  'ماتمش تسجيل الدخول بجوجل. جرّب تاني.': 'Google sign-in failed. Please try again.',
  'إنشاء حساب جديد': 'Create a new account',
  'أهلًا بعودتك': 'Welcome back',
  'سجّل بياناتك لنحفظ تقدّمك وإنجازاتك.': 'Sign up so we can save your progress and achievements.',
  'سجّل دخولك وكمّل من حيث وقفت.': 'Sign in and continue where you left off.',
  'الاسم بالكامل': 'Full name',
  'الصف الدراسي': 'Grade',
  'رقم الهاتف': 'Phone number',
  'أدخل رقم هاتف صحيح': 'Enter a valid phone number',
  'المحافظة': 'Governorate',
  'العنوان بالتفصيل': 'Full address',
  'البريد الإلكتروني (Gmail)': 'Email (Gmail)',
  'أدخل بريدًا إلكترونيًا صحيحًا': 'Enter a valid email address',
  'كلمة المرور': 'Password',
  'كلمة المرور ٦ أحرف أو أرقام على الأقل': 'Password must be at least 6 characters',
  'جاري التنفيذ...': 'Please wait...',
  'إنشاء الحساب': 'Create account',
  'تسجيل الدخول': 'Sign in',
  'مين المتهم؟': 'Who is the suspect?',
  'اقرا الدليل واكشف إعراب الكلمة الحمرا.': 'Read the clue and reveal the role of the red word.',
  'اتسجلت في إنجازاتك': 'Added to your achievements',
  'سجّل دخولك عشان تتحسب في إنجازاتك': 'Sign in to save it to your achievements',
  'سري': 'Secret',
  'القضايا': 'Cases',
  'محقق مبتدئ': 'Junior detective',
  'محقق محترف': 'Pro detective',
  'حل أول قضية إعراب': 'Solve your first case',
  'حل 3 قضايا إعراب': 'Solve 3 cases',
  'دقايق التركيز': 'Focus minutes',
  'دقايق الراحة': 'Break minutes',
  'اتعلّم العربي صح،': 'Learn Arabic properly,',
  'خطوة بخطوة': 'step by step',
  'قضية إعراب': 'The grammar case',
  'الكلمة الحمرا هي المتهمة. اقرا الدليل واكشف إعرابها.': 'The red word is the suspect. Read the clue and reveal its role.',
  'القضية الجاية': 'Next case',
  'افتح ملف صفّك': 'Open your grade file',
  'مش هو ده. بص على الحركة اللي في آخر الكلمة وجرّب تاني.': 'Not that one. Check the vowel mark at the end of the word and try again.',
  'مهامي': 'My tasks',
  'عادية': 'Normal',
  'مهمة': 'Important',
  'عاجلة': 'Urgent',
  'اتمسحت المهمة': 'Task deleted',
  'تراجع': 'Undo',
  'ضيف مهمة جديدة': 'Add a new task',
  'النهارده': 'Today',
  'بكرة': 'Tomorrow',
  'تاريخ': 'Date',
  'من غير ميعاد': 'No date',
  'إضافة': 'Add',
  'ركّز عليها': 'Focus on it',
  'حذف': 'Delete',
  'وقت الراحة': 'Break time',
  'وقت التركيز': 'Focus time',
  'إيقاف مؤقت': 'Pause',
  'ابدأ': 'Start',
  'من جديد': 'Reset',
  'اليوم': 'Today',
  'القادم': 'Upcoming',
  'الكل': 'All',
  'المكتملة': 'Completed',
  'مفيش مهام هنا. ضيف أول مهمة من فوق.': 'No tasks here. Add your first one above.',
  'رتّب مذاكرتك وخلّصها حاجة حاجة.': 'Plan your study and finish it step by step.',
  'المهام محفوظة على الجهاز ده بس حاليًا.': 'Tasks are saved on this device only for now.',
  'نسيت كلمة السر؟': 'Forgot your password?',
  'هل نسيت كلمة السر؟': 'Forgot password?',
  'ابقَني مسجّل الدخول': 'Keep me signed in',
  'اكتب بريدك وهنبعتلك كود تغيّر بيه كلمة السر.': 'Enter your email and we will send you a reset code.',
  'اكتب الكود اللي وصلك على بريدك وكلمة السر الجديدة.': 'Enter the code from your email and a new password.',
  'كود التأكيد': 'Verification code',
  'اكتب الكود كامل': 'Enter the full code',
  'كلمة المرور الجديدة': 'New password',
  'ابعتلي الكود': 'Send the code',
  'غيّر كلمة السر': 'Change password',
  'الرجوع لتسجيل الدخول': 'Back to sign in',
  'إرسال الكود تاني': 'Send the code again',
  'الكود غير صحيح أو انتهت صلاحيته.': 'The code is wrong or has expired.',
  'محاولات كتير. استنى شوية وجرّب تاني.': 'Too many attempts. Wait a moment and try again.',
  'اختار كلمة سر مختلفة عن القديمة.': 'Choose a password different from the old one.',
  'تعذّر إرسال الإيميل. حاول تاني بعد شوية.': 'Could not send the email. Try again later.',
  'العربي مش صعب لمّا يتشرح صح وبالترتيب': 'Arabic is not hard when it is taught well and in order',
  'منصة النقيب بتجمع العربي للإعدادي والثانوي مع أ/ محمد النقيب في مكان واحد. بدل ما تتوه بين فيديوهات متفرقة وملازم كتير، كل صف ليه «ملف» خاص بيه، مترتب وحدة بوحدة: تشوف الدرس، تختبر نفسك فيه، وتثبّته باللعب.': 'Al Naqeb brings prep and secondary Arabic with Mr. Mohamed Al Naqeb into one place. Every grade has its own file, ordered unit by unit: watch the lesson, test yourself, then lock it in by playing.',
  'مجانية بالكامل': 'Completely free',
  'الدروس والاختبارات والألعاب من غير اشتراك ولا مصاريف.': 'Lessons, quizzes and games with no subscription or fees.',
  'مذاكرة مش مجرد فرجة': 'Studying, not just watching',
  'اختبار بعد كل درس يعرّفك مستواك، وألعاب مطابقة وترتيب جمل تثبّت القاعدة.': 'A quiz after every lesson, plus matching and sentence games.',
  'تقدّمك قدّام عينك': 'See your progress',
  'نقاط ومستويات وشارات، وكلها محفوظة على حسابك.': 'Points, levels and badges, all saved to your account.',
  'معاك على أي جهاز': 'On any device',
  'موقع وتطبيق أندرويد وتطبيق كمبيوتر بحساب واحد.': 'Website, Android app and desktop app with one account.',
  'الرجوع للرئيسية': 'Back to home',
  'حساب جديد': 'New account',
  'رحلتك مع العربية تبدأ من هنا': 'Your Arabic journey starts here',
  'دروس مرتبة، اختبار بعد كل درس، وشارات تحفّزك تكمّل.': 'Organized lessons, a quiz after every lesson, and badges to keep you going.',

  // ───── الصورة الشخصية ─────
  'الصورة كبيرة قوي. اختار صورة أصغر.': 'The image is too large. Choose a smaller one.',
  'الصورة دي مش مدعومة. اختار صورة JPG أو PNG.': 'This image is not supported. Choose a JPG or PNG image.',
  'تعذّر اختيار الصورة. جرّب تاني.': 'Could not pick the image. Try again.',
  'صورتك الشخصية': 'Your profile photo',
  'اختار صورة من جهازك، وهتتقصّ مربّعة تلقائيًا.': 'Choose a photo from your device. It will be cropped to a square automatically.',
  'جاري الرفع...': 'Uploading...',
  'غيّر الصورة': 'Change photo',
  'اختر صورة من جهازك': 'Choose a photo from your device',
  'التقط صورة بالكاميرا': 'Take a photo with the camera',
  'احذف الصورة': 'Remove photo',
  'إغلاق': 'Close',
  'غيّر صورتك': 'Change your photo',

  // ───── الرئيسية ─────
  'مجاني بالكامل • للإعدادي والثانوية العامة': 'Completely free • For Preparatory and General Secondary',
  'اتعلّم العربي صح،\nخطوة بخطوة —': 'Learn Arabic right,\nstep by step —',
  'مجانًا': 'for free',
  'دروس بالفيديو مرتبة، اختبار بعد كل درس، ألعاب تعليمية وامتحانات شاملة مع أ/ محمد النقيب.': 'Organized video lessons, a quiz after every lesson, educational games and comprehensive exams with Mr. Mohamed Al-Naqeb.',
  'ابدأ رحلتك مجانًا': 'Start your journey for free',
  'شاهد الدروس': 'Watch lessons',
  'دروس مرتبة': 'Organized lessons',
  'اختبار لكل درس': 'A quiz for every lesson',
  'تقدّمك محفوظ': 'Your progress is saved',
  'اطفي النور': 'Turn off the light',
  'نوّر المكتب': 'Light up the desk',
  'اختبار بعد كل درس': 'Quiz after every lesson',
  'اختر صفّك وابدأ': 'Choose your grade and start',
  'كل صف له دروسه واختباراته وألعابه الخاصة.': 'Each grade has its own lessons, quizzes and games.',
  'دروس • اختبارات • ألعاب': 'Lessons • Quizzes • Games',
  'افتح الملف': 'Open file',
  'دروس منظمة': 'Organized lessons',
  'فيديوهات مرتبة وحدة بوحدة، تشاهدها في أي وقت.': 'Videos organized unit by unit, available whenever you want.',
  'اعرف مستواك فورًا وراجع نقاط ضعفك.': 'Know your level instantly and review your weak points.',
  'ألعاب تعليمية': 'Educational games',
  'ذاكر وانت بتلعب، وراجع القاعدة بطريقة ممتعة.': 'Study while you play and review the rule in a fun way.',
  'امتحانات شاملة': 'Comprehensive exams',
  'استعد للامتحان الحقيقي واجمع الشارات.': 'Get ready for the real exam and collect badges.',
  'كل اللي تحتاجه في مكان واحد': 'Everything you need in one place',
  'جاهز تبدأ؟': 'Ready to start?',
  'أنشئ حسابك المجاني الآن وابدأ أول درس خلال دقيقة.': 'Create your free account now and start your first lesson in a minute.',
  'أنشئ حسابك': 'Create your account',

  // ───── قسم التحميل ─────
  'افتح الموقع': 'Open the website',
  'ادخل المنصة من أي متصفح من غير تثبيت، وحسابك وتقدّمك زي ما هما.': 'Use the platform from any browser without installing anything. Your account and progress stay the same.',
  'تطبيق الأندرويد': 'Android app',
  'ذاكر من موبايلك في أي وقت، وكمّل من حيث وقفت.': 'Study from your phone anytime and continue where you left off.',
  'نزّل تطبيق الأندرويد': 'Download the Android app',
  'تطبيق الكمبيوتر': 'Desktop app',
  'شاشة أكبر وتركيز أكتر وإنت بتذاكر.': 'A bigger screen and more focus while you study.',
  'نزّل تطبيق الكمبيوتر': 'Download the desktop app',
  'حمّل المنصة على جهازك': 'Get the platform on your device',
  'تطبيق للكمبيوتر وتطبيق للأندرويد، بنفس الدروس والاختبارات وتقدّمك محفوظ على حسابك.': 'A desktop app and an Android app, with the same lessons and quizzes. Your progress is saved on your account.',
  'ذاكر من الكمبيوتر كمان': 'Study from your computer too',
  'حسابك واحد على كل أجهزتك. افتح الموقع من أي متصفح، أو نزّل تطبيق الكمبيوتر.': 'One account on all your devices. Open the website from any browser, or download the desktop app.',
  'خد المنصة معاك في موبايلك': 'Take the platform with you on your phone',
  'نزّل تطبيق الأندرويد، أو افتح الموقع من أي متصفح.': 'Download the Android app, or open the website from any browser.',
  'ذاكر من أي جهاز': 'Study from any device',
  'افتح الموقع من أي متصفح، أو نزّل تطبيق الكمبيوتر.': 'Open the website from any browser, or download the desktop app.',
  'الأنسب لجهازك': 'Best for your device',
  'قريبًا': 'Coming soon',

  // ───── الدروس ─────
  'جاري تحميل الدروس...': 'Loading lessons...',
  'حاول تاني': 'Try again',
  'لسه مفيش دروس للصف ده. هتتضاف قريبًا.': 'There are no lessons for this grade yet. They will be added soon.',
  'أضف الدروس من لوحة المستر': 'Add lessons from the teacher panel',
  'محتوى المنهج': 'Course content',
  'الشرح': 'Explanation',
  'اختبر نفسك': 'Test yourself',
  'لعبة الدرس': 'Lesson game',
  'تم إنهاء الدرس': 'Lesson completed',
  'علّم الدرس كمكتمل': 'Mark lesson as complete',
  'فيديو الدرس هيظهر هنا قريبًا': 'The lesson video will appear here soon',
  'ملخص الدرس': 'Lesson summary',
  'لسه مفيش ملخص للدرس ده.': 'There is no summary for this lesson yet.',
  'سؤال مقالي': 'Essay question',
  'صح أو خطأ': 'True or false',
  'اختيار من متعدد': 'Multiple choice',
  'اختبار هذا الدرس هيتضاف قريبًا.': 'The quiz for this lesson will be added soon.',
  'خلّصت الأسئلة المقالية': 'You finished the essay questions',
  'الأسئلة المقالية للمراجعة بس ومش بتتحسب في الدرجة.': 'Essay questions are for review only and do not count toward your score.',
  'راجع الأسئلة تاني': 'Review the questions again',
  'أعد التحقيق': 'Investigate again',
  'ممتاز! درجة كاملة': 'Excellent! Perfect score',
  'أحسنت! أنت على الطريق الصحيح': 'Well done! You are on the right track',
  'حاول مرة أخرى بعد مراجعة الشرح': 'Try again after reviewing the explanation',
  'أعد الاختبار': 'Retake the quiz',
  'اكتب إجابتك هنا': 'Write your answer here',
  'تم': 'Done',
  'اعرض الإجابة النموذجية': 'Show the model answer',
  'الإجابة النموذجية': 'Model answer',
  'ده سؤال للمراجعة. قارن إجابتك بشرح المستر في الفيديو.': 'This is a review question. Compare your answer with the explanation in the video.',
  'شرح الإجابة': 'Answer explanation',
  'عرض النتيجة': 'Show result',
  'التالي': 'Next',

  // ───── الألعاب ─────
  'لعبة هذا الدرس قيد التجهيز': 'The game for this lesson is being prepared',
  'هتظهر هنا لعبة مطابقة أو ترتيب جمل أول ما المستر يضيفها.': 'A matching or sentence-ordering game will appear here as soon as the teacher adds it.',
  'تعذّر فتح رابط اللعبة': 'Could not open the game link',
  'لعبة الدرس جاهزة': 'The lesson game is ready',
  'هتفتح اللعبة في صفحة جديدة. العب وارجع كمّل الدرس.': 'The game opens in a new page. Play, then come back and continue the lesson.',
  'العب الآن': 'Play now',
  'طابق كل عبارة بما يناسبها': 'Match each phrase with its pair',
  'أحسنت': 'Well done',
  'العب من جديد': 'Play again',
  'تم حل القضية': 'Case solved',
  'رتّبت كل الجمل صح': 'You ordered all the sentences correctly',
  'رتّب الكلمات لتكوّن جملة صحيحة': 'Arrange the words to form a correct sentence',
  'اضغط على الكلمات بالترتيب هنا': 'Tap the words in order here',
  'الترتيب غلط، اضغط على أي كلمة علشان تشيلها وجرّب تاني.': 'Wrong order. Tap any word to remove it and try again.',
  'ابدأ من أول': 'Start over',
  'إنهاء': 'Finish',
  'الجملة التالية': 'Next sentence',

  // ───── حسابي والإنجازات ─────
  'تسجيل الخروج': 'Sign out',
  'نقاط الخبرة': 'XP points',
  'دروس مكتملة': 'Lessons completed',
  'اختبارات منجزة': 'Quizzes done',
  'متوسط الدرجات': 'Average score',
  'كمّل من حيث وقفت': 'Continue where you left off',
  'لسه مفيش دروس لصفك.': 'There are no lessons for your grade yet.',
  'أنهيت كل الدروس المتاحة، أحسنت!': 'You finished all available lessons. Well done!',
  'كمّل الدرس': 'Continue lesson',
  'آخر النتائج': 'Recent results',
  'لم تحل أي اختبار بعد — ابدأ بأول درس!': 'You have not taken any quiz yet. Start with the first lesson!',
  'المستوى': 'Level',
  'كل إجابة صحيحة = ١٠ نقاط': 'Every correct answer = 10 points',
  'شارات مكتسبة': 'Badges earned',
  'الشارات': 'Badges',

  // ───── الإعدادات ─────
  'المظهر': 'Appearance',
  'اختار الشكل اللي يريّحك في القراءة.': 'Choose the look that is easiest on your eyes.',
  'داكن': 'Dark',
  'فاتح': 'Light',
  'اللغة': 'Language',
  'اختار لغة الواجهة. محتوى الدروس يفضل زي ما كتبه المستر.': 'Choose the interface language. Lesson content stays as the teacher wrote it.',
  'حجم الخط': 'Font size',
  'كبّر الخط أو صغّره بالشكل اللي يريحك.': 'Make the text larger or smaller to suit you.',
  'ده مثال على حجم الخط اللي اخترته.': 'This is a preview of the font size you chose.',
  'الحساب': 'Account',
  'أنت غير مسجّل الدخول. سجّل حسابك علشان نحفظ تقدّمك وإنجازاتك.': 'You are not signed in. Sign in so we can save your progress and achievements.',
  'هل تريد تسجيل الخروج من حسابك؟': 'Do you want to sign out of your account?',
  'خروج': 'Sign out',
  'إلغاء': 'Cancel',
  'استعادة الإعدادات الافتراضية': 'Restore default settings',
  'عن المنصة': 'About',
};
 
// ───── Text بيترجم لوحده ─────
// كل ملف بيعمل: import 'package:flutter/material.dart' hide Text; وبياخد Text ده من core.dart
class Text extends StatelessWidget {
  final String? data;
  final InlineSpan? textSpan;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final bool? softWrap;
  final TextOverflow? overflow;
  final int? maxLines;
  final String? semanticsLabel;

  const Text(
    String this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.textDirection,
    this.softWrap,
    this.overflow,
    this.maxLines,
    this.semanticsLabel,
  }) : textSpan = null;

  const Text.rich(
    InlineSpan this.textSpan, {
    super.key,
    this.style,
    this.textAlign,
    this.textDirection,
    this.softWrap,
    this.overflow,
    this.maxLines,
    this.semanticsLabel,
  }) : data = null;

  @override
  Widget build(BuildContext context) {
    final d = data;
    if (d != null) {
      return fw.Text(
        tr(d),
        style: style,
        textAlign: textAlign,
        textDirection: textDirection,
        softWrap: softWrap,
        overflow: overflow,
        maxLines: maxLines,
        semanticsLabel: semanticsLabel,
      );
    }
    return fw.Text.rich(
      _span(textSpan!),
      style: style,
      textAlign: textAlign,
      textDirection: textDirection,
      softWrap: softWrap,
      overflow: overflow,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel,
    );
  }
}

InlineSpan _span(InlineSpan s) {
  if (s is! TextSpan) return s;
  return TextSpan(
    text: s.text == null ? null : tr(s.text!),
    children: s.children?.map(_span).toList(),
    style: s.style,
    recognizer: s.recognizer,
    semanticsLabel: s.semanticsLabel,
  );
}
