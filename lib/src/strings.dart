/// Burmese (default) / English UI strings.
class S {
  final bool mm;
  const S(this.mm);
  String t(String mmText, String en) => mm ? mmText : en;

  String get appName => 'Mm Exam';
  String get appSubtitle =>
      t('AtuThin Ecosystem ၏ အစိတ်အပိုင်း', 'Part of the AtuThin Ecosystem');
  String get ecosystemTitle => 'AtuThin Ecosystem';
  String get ecosystemDesc => t(
    'Mm Exam သည် AtuThin ၏ စာမေးပွဲ လေ့ကျင့်ရေး app ဖြစ်ပါတယ်။ AtuThin မှာ သင်ခန်းစာများ လေ့လာပြီး ဒီမှာ mock စာမေးပွဲဖြင့် ကိုယ့်ကိုယ်ကို စမ်းသပ်ပါ။',
    'Mm Exam is the exam-practice app of AtuThin. Learn the lessons on AtuThin, then test yourself with mock exams here.',
  );
  String get ecosystemHomeDesc => t(
    'AtuThin သင်တန်းများနှင့် တွဲဖက် လေ့လာပါ — သင်ခန်းစာ လေ့လာပြီး mock ဖြေကြည့်ပါ။',
    'Study alongside AtuThin courses — learn the lesson, then sit a mock.',
  );
  String get ecosystemLifetimeNote => t(
    'Lifetime သည် Mm Exam အတွက်သာ ဖြစ်ပြီး AtuThin သင်တန်းများကို atuthin.com မှာ အခမဲ့ လေ့လာနိုင်ပါတယ်။',
    'Lifetime covers Mm Exam only; AtuThin courses stay free at atuthin.com.',
  );
  String get copyAtuThinLink => t('AtuThin link ကူးရန်', 'Copy AtuThin link');
  String get home => t('ပင်မ', 'Home');
  String get wrongBook => t('အမှားစာအုပ်', 'Wrong Book');
  String get studyPlan => t('လေ့လာမှုအစီအစဉ်', 'Study Plan');
  String get licence => t('Lifetime ဖွင့်ရန်', 'Lifetime Unlock');
  String get loading => t('ဖွင့်နေသည်…', 'Loading…');
  String get mockExam => t('Mock စာမေးပွဲ', 'Mock Exam');
  String get oldQuestions => t('မေးခွန်းဟောင်း ပုံစံ', 'Old Question Style');
  String get oldQuestionsDesc => t(
    'နှစ်အလိုက် (2025/2024/2023/Pilot) စာမေးပွဲ ပုံစံတူ လေ့ကျင့်ခန်း ၂၅ ခု',
    'Year sets (2025/2024/2023/Pilot), 25 questions in that year\'s paper style',
  );
  String get oldQuestionsHonestNote => t(
    'အစစ် မေးခွန်းဟောင်း မဟုတ်ပါ — နှစ်အလိုက် ပုံစံတူ ကိုယ်ပိုင်ရေးထားသော လေ့ကျင့်ခန်းများ ဖြစ်ပါတယ်။',
    'Not the real past papers — own-written practice matching each year\'s paper style.',
  );
  String get oldQuestionsStructure => t('စာမေးပွဲ ပုံစံ', 'Paper structure');
  String get oldQuestionsSourceNote => t(
    'အစစ် မေးခွန်းဟောင်းများကို Scribd / Facebook တွင် exam guide တင်ထားသူများထံ တွေ့နိုင်ပါတယ် — မူပိုင်ခွင့်ကြောင့် app ထဲ ကူးမထည့်ထားပါ။',
    'Real past papers circulate as exam-guide uploads on Scribd / Facebook — not copied into the app for copyright reasons.',
  );
  String get erTitle => t('Extended Response လေ့ကျင့်ရန်', 'Extended Response Practice');
  String get erDesc => t(
    'GED RLA စာစီစာကုံး — ဆန့်ကျင်ဘက် passage နှစ်ခု၊ ၄၅ မိနစ်၊ ပထမ ၂ စုံ အခမဲ့',
    'GED RLA essay — two opposing passages, 45 minutes, first 2 sets free',
  );
  String get erHonestNote => t(
    'ကိုယ်ပိုင်ရေးထားသော လေ့ကျင့်ခန်းများ ဖြစ်ပါတယ် — အစစ် စာမေးပွဲ passage မဟုတ်ပါ။',
    'Own-written practice sets — not real exam passages.',
  );
  String get erGuide => t(
    'နည်းလမ်း: passage နှစ်ခုလုံး ဖတ်ပါ (၅ မိနစ်)၊ ဘယ်ဘက်က အထောက်အထား ပိုခိုင်မာလဲ ဆုံးဖြတ်ပါ၊ outline ချပါ (၅ မိနစ်)၊ ရေးပါ (၃၀ မိနစ်)၊ ပြန်စစ်ပါ (၅ မိနစ်)။ ကိုယ့်အမြင်ထက် passage ထဲက အထောက်အထားကို သုံးပါ။',
    'Method: read both passages (5 min), decide which side is better supported, outline (5 min), write (30 min), proofread (5 min). Use evidence from the passages, not just your opinion.',
  );
  String get erStartTimer => t('Timer စရန်', 'Start timer');
  String get erPause => t('ခဏရပ်ရန်', 'Pause');
  String get erWords => t('စကားလုံး', 'words');
  String get erWriteHint => t('ဒီမှာ English လို ရေးပါ…', 'Write your response in English here…');
  String get erRubric => t('Rubric ကိုယ်တိုင် စစ်ရန်', 'Rubric self-check');
  String get erTrait1 => t('၁။ Analysis & Evidence (ခွဲခြမ်းစိတ်ဖြာမှုနှင့် အထောက်အထား)', '1. Analysis of arguments & use of evidence');
  List<String> get erTrait1Items => mm
      ? const ['ဘယ်ဘက် ပိုခိုင်မာလဲ ရှင်းရှင်း ဖော်ပြထားသည်', 'Passage နှစ်ခုလုံးမှ သက်ဆိုင်ရာ အထောက်အထား သုံးထားသည်', 'အထောက်အထားက ဘာကြောင့် ခိုင်မာ/အားနည်းလဲ ရှင်းပြထားသည်']
      : const ['Clearly states which position is better supported', 'Uses relevant evidence from BOTH passages', 'Explains why the evidence is strong or weak'];
  String get erTrait2 => t('၂။ Development & Structure (ဖွံ့ဖြိုးမှုနှင့် ဖွဲ့စည်းပုံ)', '2. Development of ideas & organisational structure');
  List<String> get erTrait2Items => mm
      ? const ['နိဒါန်း၊ ကိုယ်၊ နိဂုံး ရှင်းလင်းသည်', 'အပိုဒ်တိုင်းတွင် အဓိက အချက် တစ်ခုစီ ရှိသည်', 'Transition စကားလုံးများဖြင့် ချိတ်ဆက်ထားသည်']
      : const ['Clear introduction, body and conclusion', 'Each paragraph develops one main point', 'Ideas linked with transitions'];
  String get erTrait3 => t('၃။ Conventions (သဒ္ဒါနှင့် စာလုံးပေါင်း)', '3. Clarity & command of conventions');
  List<String> get erTrait3Items => mm
      ? const ['ဝါကျ အမျိုးမျိုး သုံးထားသည်', 'သဒ္ဒါ/အချိန် အမှား နည်းသည်', 'စာလုံးပေါင်း၊ ပုဒ်ဖြတ် မှန်သည်']
      : const ['Varied, clear sentences', 'Few grammar/tense errors', 'Spelling and punctuation mostly correct'];
  String get erModelOutline => t('Model outline ကြည့်ရန်', 'Show model outline');
  String get erSampleThesis => t('နမူနာ thesis', 'Sample thesis');
  String get practice => t('လေ့ကျင့်ရန်', 'Practice');
  String get start => t('စရန်', 'Start');
  String get submit => t('အဖြေတင်ရန်', 'Submit');
  String get check => t('အဖြေစစ်ရန်', 'Check answer');
  String get next => t('နောက်တစ်ခု', 'Next');
  String get previous => t('နောက်သို့', 'Previous');
  String get flag => t('မှတ်ထားရန်', 'Flag');
  String get explanation => t('ရှင်းလင်းချက်', 'Explanation');
  String get correct => t('မှန်ပါတယ်', 'Correct');
  String get incorrect => t('မှားပါတယ်', 'Not correct');
  String get contentComing =>
      t('မေးခွန်းထုပ် မကြာမီ လာမည်', 'Question pack coming soon');
  String get questions => t('မေးခွန်း', 'questions');
  String get minutes => t('မိနစ်', 'min');
  String get bestScore => t('အကောင်းဆုံးရမှတ်', 'Best score');
  String get attempts => t('ကြိုးစားမှု', 'attempts');
  String get estimateNote => t(
    'ဒါက mock ရမှတ်ကနေ ခန့်မှန်းထားတာပါ — အောင်မယ်လို့ အာမခံချက် မဟုတ်ပါဘူး။',
    'This is an estimate from your mock score — not a guarantee of passing.',
  );
  String get writtenSelfMark => t(
    'Written မေးခွန်းကို app က auto-mark မလုပ်ပါဘူး။ Model answer နဲ့ တိုက်ပြီး rubric အတိုင်း ကိုယ်တိုင် အမှန်ခြစ်ပါ။',
    'Written answers are not auto-marked. Compare with the model answer and tick the rubric honestly yourself.',
  );
  String get modelAnswer => t('Model အဖြေ', 'Model answer');
  String get weakTopics =>
      t('အရင်ပြင်ရမယ့် အားနည်းချက်', 'Weak topics to fix first');
  String get weakTopicTapHint =>
      t('နှိပ်ပြီး ဒီ topic ကို လေ့ကျင့်ရန်', 'Tap to drill this topic');
  String get reviewAnswers => t('အဖြေများ ပြန်ကြည့်ရန်', 'Review answers');
  String get lessonLink => t('AtuThin သင်ခန်းစာ', 'AtuThin lesson');
  String get calculator => t('ဂဏန်းတွက်စက်', 'Calculator');
  String get formulaSheet => t('Formula စာရွက်', 'Formula sheet');
  String get allChapters => t('အခန်းအားလုံး', 'All chapters');
  String get dueToday => t('ဒီနေ့ ပြန်လေ့ကျင့်ရမည်', 'Due for review today');
  String get noWrongYet => t(
    'အမှားစာရင်း မရှိသေးပါ။ Mock ဖြေလိုက်ရင် မှားတာတွေ ဒီမှာ စုပေးပါမယ်။',
    'No wrong questions yet. Finish a mock and your mistakes will collect here.',
  );
  String get examDate => t('စာမေးပွဲနေ့', 'Exam date');
  String get pickExamDate => t('စာမေးပွဲနေ့ ရွေးပါ', 'Pick your exam date');
  String get daysLeft => t('ရက်ကျန်သေးသည်', 'days left');
  String get streak => t('ဆက်တိုက်လေ့လာရက်', 'day streak');
  String get dailyTarget => t('တစ်နေ့ လေ့ကျင့်ရန်', 'Daily target');
  String get reminderBanner => t(
    'ဒီနေ့ မလေ့ကျင့်ရသေးပါ — မေးခွန်း အနည်းငယ်က စလိုက်ပါ။',
    'You have not studied today yet — start with a few questions.',
  );
  String get inAppReminderNote => t(
    'သတိပေးချက်က app ထဲမှာပဲ ပြတာပါ (notification မဟုတ်ပါ)။',
    'Reminder is shown in-app only (not a system notification).',
  );
  String get freeCore => t('Free core (ထာဝရ)', 'Free core (forever)');
  String get freeCoreDesc => t(
    'ဘာသာတိုင်း mock ၁ စုံ + practice ၁၀ ခု + သင်ခန်းစာ ပထမ ၅၀ ခု + အမှားစာအုပ် အခြေခံ',
    '1 mock + 10 practice + first 50 lessons per subject + basic wrong book',
  );
  String get lifetimeDesc => t(
    'တစ်ခါဝယ် ထာဝရ — လစဉ်ကြေး မရှိ၊ internet မလို',
    'Pay once, use forever — no subscription, no internet needed',
  );
  String get enterKey => t('Licence key ထည့်ပါ', 'Enter licence key');
  String get unlock => t('ဖွင့်ရန်', 'Unlock');
  String get keyInvalid => t(
    'Key မမှန်ပါ — free core အတိုင်း ဆက်သုံးနိုင်ပါတယ်၊ data မပျောက်ပါ။',
    'Key not valid — you stay on free core and your data is untouched.',
  );
  String get keyWrongDevice => t(
    'ဒီ key က အခြား device အတွက် ထုတ်ထားတာပါ — 1 device 1 key ဖြစ်လို့ ဒီ Device code နဲ့ key အသစ် တောင်းပါ။',
    'This key was issued for another device — 1 device, 1 key. Ask for a new key for this Device code.',
  );
  String get deviceCode => t('Device code (ဒီ device အတွက်)', 'Device code');
  String get deviceCodeDesc => t(
    'Lifetime ဝယ်ရင် ဒီ code ကို ရောင်းသူကို ပို့ပါ။ Key က ဒီ device မှာပဲ အလုပ်လုပ်ပါမယ်။ App ပြန် install လုပ်ရင် code အသစ် ဖြစ်ပြီး key အသစ် လိုပါမယ်။',
    'Send this code to the seller when buying Lifetime. Your key works only on this device. Reinstalling creates a new code and needs a new key.',
  );
  String get keyValid =>
      t('ဖွင့်ပြီးပါပြီ — ကျေးဇူးတင်ပါတယ်။', 'Unlocked — thank you.');
  String get locked => t('Lifetime ဖွင့်မှ ရပါမယ်', 'Needs Lifetime unlock');
  String get bookmark => t('မှတ်သားရန်', 'Bookmark');
  String get note => t('မှတ်စု', 'Note');
  String get copied => t('ကူးပြီးပါပြီ', 'Copied');

  // --- Lessons ---
  String get lessons => t('သင်ခန်းစာများ', 'Lessons');
  String get lessonsDesc => t(
    'အဆင့်ဆင့် မြန်မာလို ရှင်းပြထားသော သင်ခန်းစာများ',
    'Step-by-step lessons explained in Burmese',
  );
  String get lessonsComing => t(
    'ဒီဘာသာအတွက် သင်ခန်းစာများ မကြာမီ လာမည်။ အခုတော့ AtuThin မှာ အခမဲ့ လေ့လာနိုင်ပါတယ်။',
    'Lessons for this subject are coming soon. Study free on AtuThin meanwhile.',
  );
  String get searchLessons => t('သင်ခန်းစာ ရှာရန်', 'Search lessons');
  String get noLessonResults =>
      t('ရှာတွေ့သော သင်ခန်းစာ မရှိပါ။', 'No lessons match your search.');
  String get keyPoints => t('အဓိကအချက်များ', 'Key points');
  String get example => t('ဥပမာ', 'Example');
  String get miniCheck => t('ကိုယ့်ကိုယ်ကို စစ်ရန်', 'Mini check');
  String get markComplete => t('ပြီးပြီဟု မှတ်ရန်', 'Mark as completed');
  String get completed => t('ပြီးပြီ', 'Completed');
  String get lessonFree => t('အခမဲ့', 'Free');
  String get nextLesson => t('နောက်သင်ခန်းစာ', 'Next lesson');
  String get prevLesson => t('ယခင်သင်ခန်းစာ', 'Previous lesson');
  String lessonsProgress(int done, int total) =>
      t('$done / $total ပြီးပြီ', '$done / $total completed');
  String get freeLessonsNote => t(
    'ဘာသာတိုင်း ပထမ သင်ခန်းစာ ၅၀ ခု အခမဲ့ပါ။ ကျန်တာက Lifetime (Pro) ဖွင့်မှ ရပါမယ်။',
    'First 50 lessons of every subject are free. The rest need Lifetime (Pro).',
  );
  String get greeting =>
      t('မင်္ဂလာပါ၊ ဆက်လေ့လာကြမယ်', 'Welcome back, keep learning');
  String get continueLearning => t('ဆက်လေ့လာရန်', 'Continue learning');
  String get subjects => t('ဘာသာရပ်များ', 'Subjects');
  String get theme => t('အရောင်', 'Theme');
  String get themeSystem => t('System အတိုင်း', 'System');
  String get themeLight => t('အလင်း (Light)', 'Light');
  String get themeDark => t('အမှောင် (Dark)', 'Dark');
  String get language => t('English', 'မြန်မာ');
  String get combination => t('ဘာသာတွဲ', 'Combination');
  String get palette => t('မေးခွန်းစာရင်း', 'Question palette');
  String get answered => t('ဖြေပြီး', 'Answered');
  String get skipped => t('ကျော်', 'Skipped');
  String get flagged => t('မှတ်ထား', 'Flagged');
  String get timeUp => t(
    'အချိန်ပြည့်ပါပြီ — အဖြေ အလိုအလျောက် တင်လိုက်ပါပြီ။',
    'Time is up — your answers were submitted automatically.',
  );
  String get confirmSubmit =>
      t('အဖြေ တင်မှာ သေချာလား။', 'Submit your answers?');
  String get cancel => t('မလုပ်တော့ပါ', 'Cancel');
  String get passLine => t('အောင်မှတ်', 'Pass line');
  String get totalEstimate => t('စုစုပေါင်း ခန့်မှန်း', 'Estimated total');
  String get scratchNote => t('မှတ်စုကြမ်း', 'Scratch note');
  String get yourAnswer => t('သင့်အဖြေ', 'Your answer');
  String get correctAnswer => t('အဖြေမှန်', 'Correct answer');

  // --- Pro (Lifetime) ---
  String get proTitle => t('Pro လေ့ကျင့်ခန်းများ', 'Pro training');
  String get proDesc => t(
    'Lifetime ဖွင့်ထားသူများအတွက် အားနည်းချက် drill, custom mock, ရမှတ် trend နှင့် report',
    'Weak-topic drill, custom mock, score trend and report for Lifetime',
  );
  String get weakDrill => t('အားနည်းချက် Drill', 'Weak-topic drill');
  String get weakDrillDesc => t(
    'အမှားများဆုံး topic တွေကနေ အလိုအလျောက် ထုတ်ပေးသော လေ့ကျင့်ခန်း',
    'Auto-built practice from your weakest topics',
  );
  String get customMock => t('Custom Mock ဆောက်ရန်', 'Custom mock builder');
  String get customMockDesc => t(
    'အခန်း၊ မေးခွန်းအရေအတွက်နှင့် အချိန် ကိုယ်တိုင် ရွေးပါ',
    'Choose chapters, question count and time yourself',
  );
  String get historyTrend =>
      t('Mock မှတ်တမ်းနှင့် Trend', 'Mock history & trend');
  String get readiness => t('အဆင်သင့် ခန့်မှန်းချက်', 'Readiness estimate');
  String get bookmarkReview =>
      t('မှတ်သားထားသည်များ ပြန်လေ့ကျင့်ရန်', 'Bookmark review');
  String get progressReport => t('တိုးတက်မှု Report', 'Progress report');
  String get progressReportDesc => t(
    'ဆရာ/မိဘကို ပို့ရန် စာသားအဖြစ် ကူးယူပါ',
    'Copy as text to send to a teacher or parent',
  );
  String get copyReport => t('Report ကူးရန်', 'Copy report');
  String get buyProContact => t(
    'Pro ဝယ်ရန် ဆက်သွယ်ပါ — Telegram @hidecard1',
    'Buy Pro — contact on Telegram @hidecard1',
  );
  String get buyProSteps => t(
    '1) Device code ကို @hidecard1 သို့ ပို့ပါ\n2) ငွေလွှဲပါ\n3) Key ရပြီး ဒီနေရာမှာ ထည့်ဖွင့်ပါ',
    '1) Send your Device code to @hidecard1\n2) Make payment\n3) Receive your key and enter it here',
  );
  String get copyTelegram => t('Telegram ကူးရန်', 'Copy Telegram');
  String get proLockedDesc => t(
    'ဒီ feature က Lifetime ဖွင့်မှ ရပါမယ်။ Free core က အမြဲ အခမဲ့ပါ။',
    'This feature needs Lifetime. Free core stays free forever.',
  );
  String get noAttemptsYet => t(
    'Mock မဖြေရသေးပါ — အရင် mock တစ်ခု ဖြေပါ။',
    'No mocks yet — finish a mock first.',
  );
  String get noBookmarksYet =>
      t('မှတ်သားထားသော မေးခွန်း မရှိသေးပါ။', 'No bookmarked questions yet.');
  String get questionCount => t('မေးခွန်းအရေအတွက်', 'Question count');
  String get timeMinutes => t('အချိန် (မိနစ်)', 'Time (minutes)');
  String get chooseChapters =>
      t('အခန်းများ ရွေးပါ (မရွေးရင် အားလုံး)', 'Choose chapters (none = all)');
  String readinessBand(int band) => switch (band) {
    0 => t('အခြေခံ ပြန်တည်ဆောက်ရန် လိုသည်', 'Rebuild the basics'),
    1 => t('တိုးတက်လာနေသည်', 'Building up'),
    2 => t('အောင်မှတ်နား ရောက်နေပြီ', 'Near the pass line'),
    _ => t('အဆင်သင့် ဖြစ်နေပြီ (ခန့်မှန်း)', 'Looking ready (estimate)'),
  };

  // --- Readiness verdict (band free, weak drill Pro — Smith 2026-12-26) ---
  String get verdictTitle => t('အဆင်သင့် ခန့်မှန်းချက်', 'Readiness verdict');
  String get verdictFreeNote => t(
    'Verdict ကို အခမဲ့ ကြည့်နိုင်ပါတယ် — အားနည်းချက် Drill က Pro ပါ။',
    'The verdict is free — the weak-topic drill is Pro.',
  );

  /// Verdict wording per band (preview-approved copy; readinessBand above
  /// stays for history/report so those screens do not change wording).
  String verdictBand(int band) => switch (band) {
    0 => t('အဆင်သင့် မဖြစ်သေးပါ', 'Not ready yet'),
    1 => t('တည်ဆောက်နေဆဲ', 'Still building'),
    2 => t('အောင်မှတ်နဲ့ နီးနေပြီ', 'Close to the pass line'),
    _ => t('အဆင်သင့် ဖြစ်နေပြီ (ခန့်မှန်း)', 'Looking ready (estimate)'),
  };
  String get verdictNoMock => t('Mock အရင် ဖြေပါ', 'Sit a mock first');
  String get verdictNoMockDesc => t(
    'Mock ၁ ခု ဖြေပြီးမှ ခန့်မှန်းချက် ပြမယ်။',
    'Finish one mock and your verdict will appear here.',
  );
  String get verdictNoWeakYet => t(
    'Data မရှိသေးလို့ အားနည်းတဲ့ topic မပြနိုင်သေးပါ။',
    'No data yet, so weak topics cannot be shown.',
  );
  String get verdictWeakTitle => t(
    'အားနည်းတဲ့ Topic ၃ ခု — ဒါတွေ အရင် လေ့ကျင့်ပါ',
    'Your 3 weakest topics — practise these first',
  );
  String verdictAccuracy(int percent) =>
      t('မှန်နှုန်း $percent%', 'Accuracy $percent%');
  String get verdictDrill => t('Drill လုပ်ရန်', 'Drill');
  String get verdictTrendUp => t('တိုးတက်နေတယ်', 'Improving');
  String get verdictTrendDown => t('ကျနေတယ်', 'Slipping');
  String get verdictTrendFlat => t('တည်ငြိမ်နေတယ်', 'Steady');
  String get verdictNextStep => t('နောက်တစ်ဆင့်', 'Next step');
  String verdictNext(int band) => switch (band) {
    0 => t(
      'အခြေခံ သင်ခန်းစာတွေ ပြန်ဖတ်ပြီး အားနည်းတဲ့ topic drill လုပ်ပါ။ ပြီးရင် mock နောက်တစ်ခု ပြန်ဖြေပါ။',
      'Re-read the basic lessons, drill the weak topics, then sit another mock.',
    ),
    1 => t(
      'အားနည်းတဲ့ topic drill ၃ ခု လုပ်ပြီး mock နောက်တစ်ခု ပြန်ဖြေပါ။ Verdict က နောက်ဆုံး mock ကို ပိုအလေးပေးပြီး ပြန်တွက်မယ်။',
      'Drill the 3 weak topics, then sit another mock. The verdict weighs your newest mock most.',
    ),
    2 => t(
      'အောင်မှတ်နဲ့ နီးနေပြီ — အားနည်းတဲ့ topic တွေ ပိတ်ပြီး timed mock တစ်ခု အချိန်မှတ် ဖြေကြည့်ပါ။',
      'Close to the pass line — close out the weak topics and sit one timed mock.',
    ),
    _ => t(
      'အဆင်သင့် ဖြစ်နေပြီ (ခန့်မှန်း) — timed mock တွေ ဆက်ဖြေပြီး အမှားစာအုပ်က due တွေ ရှင်းထားပါ။',
      'Looking ready (estimate) — keep sitting timed mocks and clear your wrong-book dues.',
    ),
  };
  String get verdictNextNoMock => t(
    'Timed mock ၁ ခု အရင် ဖြေပါ။ ပြီးရင် ဒီနေရာမှာ verdict + အားနည်းတဲ့ topic တွေ ပေါ်လာမယ်။',
    'Sit one timed mock first. Your verdict and weak topics will appear here.',
  );
  String get verdictStartMock => t('Mock စဖြေရန်', 'Start a mock');

  /// Honest label — shown on the verdict screen in every state, always.
  String get verdictHonestLabel => t(
    'ဒါက app mock ရလဒ်အပေါ် အခြေခံတဲ့ ကိုယ်ပိုင် ခန့်မှန်းချက်သာ ဖြစ်သည်။ '
        'Official GED / Grade 12 score prediction မဟုတ်ပါ (official prediction မဟုတ်)၊ '
        'အောင်မည်ဟု အာမ မခံပါ။',
    'This is only an estimate from your app mock results. It is not an '
        'official GED / Grade 12 score prediction (official prediction မဟုတ်) '
        'and does not guarantee passing.',
  );
}
