class AppStrings {
  final String languageCode;
  const AppStrings(this.languageCode);

  bool get isArabic => languageCode == 'ar';

  String get appName => 'ESHARA';
  String get tagline => 'SEE THE WORLD DIFFERENTLY';
  String get subtitle =>
      isArabic ? 'مساعد الرؤية الذكي بالذكاء الاصطناعي' : 'Your AI-Powered Vision Assistant';

  // Navigation
  String get navHome => isArabic ? 'الرئيسية' : 'Home';
  String get navHistory => isArabic ? 'السجل' : 'History';
  String get navSettings => isArabic ? 'الإعدادات' : 'Settings';

  // Home
  String get welcomeTitle =>
      isArabic ? 'أهلاً بك في إشارة' : 'Welcome to ESHARA';
  String get welcomeBody => isArabic
      ? 'وجّه الكاميرا نحو أي مشهد وسأصفه لك تلقائيًا بصوت واضح وموجز.'
      : 'Point your camera at any scene and I will describe it aloud automatically.';
  String get startLiveVision =>
      isArabic ? 'ابدأ الرؤية المباشرة' : 'Start Live Vision';
  String get analyzeGalleryImage =>
      isArabic ? 'حلل صورة من المعرض' : 'Analyze Gallery Image';
  String get capturePhoto => isArabic ? 'التقاط صورة' : 'Capture Photo';
  String get readText => isArabic ? 'قراءة نص' : 'Read Text';
  String get translateText => isArabic ? 'ترجمة نص' : 'Translate';
  String get discoveriesShortcut => isArabic ? 'سجل الاكتشافات' : 'Discoveries';
  String get voiceOn => isArabic ? 'الصوت مفعّل' : 'Voice On';
  String get voiceMuted => isArabic ? 'الصوت مكتوم' : 'Voice Muted';
  String get demoModeBadge => isArabic
      ? 'رؤية محلية على الجهاز (أضف مفتاح Gemini لوصف أعمق)'
      : 'On-Device Vision (Add Gemini Key for deeper AI)';
  String get liveAiBadge =>
      isArabic ? 'متصل بالذكاء الاصطناعي' : 'AI Connected';
  String get analyzeNow => isArabic ? 'تحليل الآن' : 'Scan Now';

  // Live Vision
  String get liveVisionTitle => isArabic ? 'الرؤية المباشرة' : 'Live Vision';
  String get statusStarting =>
      isArabic ? 'جارٍ تشغيل الكاميرا...' : 'Starting camera...';
  String get statusAnalyzing => isArabic ? 'جارٍ الفهم...' : 'Analyzing...';
  String get statusRecognized => isArabic ? 'تم التعرف' : 'Recognized';
  String get statusSpeaking => isArabic ? 'يتحدث...' : 'Speaking...';
  String get statusPaused => isArabic ? 'متوقف مؤقتًا' : 'Paused';
  String get statusWaitingChange =>
      isArabic ? 'يراقب المشهد...' : 'Watching scene...';
  String get statusOffline =>
      isArabic ? 'تحقق من الاتصال بالإنترنت' : 'Check network connection';
  String get mute => isArabic ? 'كتم' : 'Mute';
  String get unmute => isArabic ? 'تشغيل الصوت' : 'Unmute';
  String get pause => isArabic ? 'إيقاف مؤقت' : 'Pause';
  String get resume => isArabic ? 'استئناف' : 'Resume';
  String get askEshara => isArabic ? 'اسأل إشارة' : 'Ask ESHARA';
  String get endSession => isArabic ? 'إنهاء' : 'End';
  String get switchCamera => isArabic ? 'تبديل الكاميرا' : 'Switch Camera';
  String get cameraPermissionRequired => isArabic
      ? 'يلزم منح إذن الكاميرا لبدء الرؤية المباشرة.'
      : 'Camera permission is required to start Live Vision.';
  String get grantPermission => isArabic ? 'منح الإذن' : 'Grant Permission';
  String get cameraActiveIndicator =>
      isArabic ? 'الكاميرا نشطة' : 'Camera Active';
  String get micActiveIndicator =>
      isArabic ? 'الميكروفون نشط' : 'Mic Active';
  String get initialSceneHint => isArabic
      ? 'وجّه الكاميرا نحو شيء أو مشهد ليبدأ التحليل التلقائي...'
      : 'Point the camera at a scene for automatic analysis...';

  // Result
  String get analysisResult => isArabic ? 'نتيجة التحليل' : 'Analysis Result';
  String get confidenceLabel => isArabic ? 'مستوى اليقين' : 'Confidence';
  String get detailsLabel => isArabic ? 'معلومات إضافية' : 'More Details';
  String get listen => isArabic ? 'استماع' : 'Listen';
  String get stopAudio => isArabic ? 'إيقاف الصوت' : 'Stop';
  String get askFollowUp => isArabic ? 'طرح سؤال متابعة' : 'Ask Follow-up';
  String get saveToHistory => isArabic ? 'حفظ في السجل' : 'Save';
  String get savedToHistory => isArabic ? 'تم الحفظ في السجل' : 'Saved to History';
  String get uncertaintyNotice => isArabic
      ? 'ملاحظة: نتائج الرؤية احتمالية وقد تكون غير دقيقة. في الأمور الطبية أو الخطرة يُرجى استشارة المختص.'
      : 'Note: Vision results are probabilistic and may be inaccurate. Consult a specialist for medical or safety matters.';

  // Chat / Ask ESHARA
  String get chatTitle => isArabic ? 'اسأل إشارة' : 'Ask ESHARA';
  String get typeQuestionHint =>
      isArabic ? 'اكتب سؤالك عن المشهد...' : 'Type your question about the scene...';
  String get listeningNow => isArabic ? 'يستمع الآن...' : 'Listening...';
  String get thinkingNow => isArabic ? 'جارٍ التفكير...' : 'Thinking...';
  String get tapMicToSpeak =>
      isArabic ? 'اضغط الميكروفون للتحدث' : 'Tap mic to speak';
  String get send => isArabic ? 'إرسال' : 'Send';

  // Text & Translation
  String get textTranslationTitle =>
      isArabic ? 'قراءة وترجمة النصوص' : 'Text & Translation';
  String get lightingNotice => isArabic
      ? 'تنبيه: تتأثر دقة قراءة النص بالإضاءة ووضوح الصورة وزاوية التصوير.'
      : 'Note: Text accuracy depends on lighting, clarity, and camera angle.';
  String get extractedText => isArabic ? 'النص المستخرج' : 'Extracted Text';
  String get translatedText => isArabic ? 'الترجمة' : 'Translation';
  String get targetLanguage => isArabic ? 'ترجمة إلى' : 'Translate to';
  String get pickImageForOcr =>
      isArabic ? 'اختر صورة أو التقطها' : 'Capture or Pick Image';

  // History
  String get historyTitle => isArabic ? 'سجل الاكتشافات' : 'Discovery History';
  String get searchHistoryHint =>
      isArabic ? 'ابحث في السجل...' : 'Search discoveries...';
  String get noHistory => isArabic
      ? 'لا توجد اكتشافات محفوظة بعد. يتم الحفظ فقط باختيارك.'
      : 'No saved discoveries yet. Items are only saved when you choose to save them.';
  String get clearAll => isArabic ? 'حذف الكل' : 'Clear All';
  String get confirmClearAll => isArabic
      ? 'هل تريد حذف جميع الاكتشافات المحفوظة؟'
      : 'Delete all saved discoveries?';
  String get cancel => isArabic ? 'إلغاء' : 'Cancel';
  String get delete => isArabic ? 'حذف' : 'Delete';

  // Settings
  String get settingsTitle => isArabic ? 'الإعدادات' : 'Settings';
  String get languageSection => isArabic ? 'اللغة والصوت' : 'Language & Voice';
  String get appLanguage => isArabic ? 'لغة التطبيق والرد' : 'App & Voice Language';
  String get speechRate => isArabic ? 'سرعة النطق' : 'Speech Rate';
  String get speechVolume => isArabic ? 'مستوى الصوت' : 'Speech Volume';
  String get detailLevel => isArabic ? 'مستوى تفصيل الوصف' : 'Description Detail';
  String get brief => isArabic ? 'مختصر (افتراضي)' : 'Brief (Default)';
  String get detailed => isArabic ? 'تفصيلي' : 'Detailed';
  String get autoSpeakLabel => isArabic ? 'الكلام التلقائي' : 'Auto Speak';
  String get performanceSection =>
      isArabic ? 'الأداء والبطارية' : 'Performance & Data';
  String get dataSaver => isArabic ? 'وضع توفير البيانات' : 'Data Saver Mode';
  String get batterySaver => isArabic ? 'وضع توفير البطارية' : 'Battery Saver Mode';
  String get textSize => isArabic ? 'حجم الخط' : 'Text Size';
  String get aiProviderSection =>
      isArabic ? 'إعدادات مزود الذكاء الاصطناعي' : 'AI Provider Configuration';
  String get backendUrlLabel =>
      isArabic ? 'رابط الخادم (Backend API URL)' : 'Backend API URL';
  String get geminiKeyLabel =>
      isArabic ? 'مفتاح Gemini API (اختياري للاختبار المباشر)' : 'Gemini API Key (Optional direct mode)';
  String get privacySection => isArabic ? 'الخصوصية والأذونات' : 'Privacy & Permissions';
  String get cameraPerm => isArabic ? 'إذن الكاميرا' : 'Camera Permission';
  String get micPerm => isArabic ? 'إذن الميكروفون' : 'Microphone Permission';
  String get granted => isArabic ? 'ممنوح' : 'Granted';
  String get notGranted => isArabic ? 'غير ممنوح' : 'Not Granted';
  String get deleteAllData => isArabic ? 'حذف جميع البيانات المحلية' : 'Delete All Local Data';
  String get privacyNote => isArabic
      ? 'لا يلتقط إشارة أو يخزن الصور أو الصوت في الخلفية. يتم حفظ الصور فقط عند اختيارك الصريح.'
      : 'ESHARA never captures or stores images/audio in the background. Images are saved only when you explicitly choose to.';
}
