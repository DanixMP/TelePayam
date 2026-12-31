// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

  @override
  String get television => 'تلویزیون';

  @override
  String get tvChannel => 'شبکهٔ دانشگاه';

  @override
  String get tvNow => 'در حال پخش';

  @override
  String get tvUpcoming => 'برنامه‌های بعدی';

  @override
  String get tvOffAir => 'فعلاً برنامه‌ای در حال پخش نیست.';

  @override
  String get tvUnavailable => 'اطلاعات شبکه در دسترس نیست.';

  @override
  String get tvPause => 'توقف موقت';

  @override
  String get tvResume => 'ادامهٔ پخش';

  @override
  String get tvMute => 'قطع صدا';

  @override
  String get tvUnmute => 'روشن کردن صدا';

  @override
  String get tvFullscreen => 'تمام‌صفحه';

  @override
  String get tvExitFullscreen => 'خروج از تمام‌صفحه';

  @override
  String get tvQuality => 'کیفیت پخش';

  @override
  String get tvAuto => 'خودکار';

  @override
  String get tvConnecting => 'در حال اتصال به شبکه';

  @override
  String get tvTestPattern => 'آزمایش تصویر';

  @override
  String get tvColourBars => 'آزمایش رنگ';

  @override
  String get tvPlay => 'تماشای شبکه';

  @override
  String get tvReturnLive => 'بازگشت به پخش زنده';

  @override
  String get tvSeek => 'زمان پخش';

  @override
  String get tvBackTen => '۱۰ ثانیه عقب';

  @override
  String get tvForwardTen => '۱۰ ثانیه جلو';

  @override
  String get tvReplay => 'پخش دوباره';

  @override
  String get tvError => 'پخش شبکه ممکن نشد. دوباره تلاش کنید.';

  @override
  String get tvPaused => 'پخش متوقف شد';

  @override
  String get editPhone => 'ویرایش شماره تلفن';

  @override
  String get appTitle => 'پیام‌رسان دانشگاه';

  @override
  String get appDescription =>
      'پیام‌رسانی با هویت تأییدشده، خدمات دانشگاهی و کانال‌های آموزشی.';

  @override
  String get enableAccessibility => 'فعال‌کردن دسترس‌پذیری';

  @override
  String get welcomeTitle => 'دانشگاه شما، در یک گفت‌وگو';

  @override
  String get welcomeBody =>
      'با هویت تأییدشده دانشگاهی به همکلاسی‌ها و استادان پیام بدهید.';

  @override
  String get introductionMessagingTitle => 'بعد از کلاس هم در ارتباط بمانید';

  @override
  String get introductionMessagingBody =>
      'برای پروژه‌های گروهی گفت‌وگو کنید یا مستقیم به همکلاسی‌ها و استادان پیام بدهید.';

  @override
  String get introductionVerificationTitle => 'هویت دانشگاهی تأییدشده';

  @override
  String get introductionVerificationBody =>
      'دانشجویان اطلاعات دانشگاهی خود را برای بررسی می‌فرستند. استادان دعوت‌شده پروفایل خود را تأیید می‌کنند.';

  @override
  String get introductionChannelsTitle => 'کانال‌های استادان را دنبال کنید';

  @override
  String get introductionChannelsBody =>
      'اطلاعیه‌ها و خبرهای کلاس را از استادان خود دریافت کنید.';

  @override
  String get introductionReadyTitle => 'با تله‌پیام شروع کنید';

  @override
  String get introductionSkip => 'رد کردن معرفی';

  @override
  String get introductionNext => 'بعدی';

  @override
  String get introductionContinueWithPhone => 'ادامه با شماره همراه';

  @override
  String introductionProgress(int current, int total) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'مرحلهٔ $currentString از $totalString';
  }

  @override
  String get authBrandName => 'تله‌پیام';

  @override
  String get authWelcomeTitle => 'ورود به تله‌پیام';

  @override
  String get authWelcomeBody => 'با شماره همراهتان وارد شوید یا ثبت‌نام کنید.';

  @override
  String get authRestoringTitle => 'در حال بررسی نشست';

  @override
  String get authRestoringBody =>
      'برای ادامه، وضعیت نشست شما را بررسی می‌کنیم.';

  @override
  String get authRestoreFailedTitle => 'بازیابی نشست ممکن نشد';

  @override
  String get continueLabel => 'ادامه';

  @override
  String get persian => 'فارسی';

  @override
  String get english => 'انگلیسی';

  @override
  String get phoneTitle => 'به دانشگاه مسنجر خوش آمدید';

  @override
  String get phoneBody => 'برای شروع، شماره تلفن همراه خود را وارد کنید.';

  @override
  String get phoneCountryLabel => 'کشور';

  @override
  String get phoneCountryIran => 'ایران';

  @override
  String get phoneLabel => 'شماره همراه';

  @override
  String get phoneHint => '۹۱۲ ۱۲۳ ۴۵۶۷';

  @override
  String get sendCode => 'دریافت کد تأیید';

  @override
  String get invalidPhone => 'یک شماره همراه معتبر ایرانی وارد کنید.';

  @override
  String get termsNote =>
      'برای ورود امن، از شماره همراه و کد یک‌بارمصرف استفاده می‌شود.';

  @override
  String get otpTitle => 'تأیید شماره تلفن';

  @override
  String otpBody(String phone) {
    return 'کد تأیید شش‌رقمی مربوط به شمارهٔ $phone را وارد کنید.';
  }

  @override
  String get codeLabel => 'کد تأیید';

  @override
  String get verify => 'تأیید و ادامه';

  @override
  String resendIn(int seconds) {
    final intl.NumberFormat secondsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    return 'ارسال مجدد پس از $secondsString ثانیه';
  }

  @override
  String get resendCode => 'ارسال دوباره کد';

  @override
  String developmentCode(String code) {
    return 'کد محیط توسعه: $code';
  }

  @override
  String get invalidCode => 'کد شش‌رقمی کامل را وارد کنید.';

  @override
  String get changePhone => 'تغییر شماره تلفن';

  @override
  String get studentProfileTitle => 'ثبت‌نام دانشجویی';

  @override
  String get studentProfileBody =>
      'اطلاعات هویتی و تحصیلی خود را مطابق با پرونده دانشگاه وارد کنید.';

  @override
  String get professorProfileTitle => 'پروفایل استادی خود را تأیید کنید';

  @override
  String get professorProfileBody =>
      'دعوت‌نامه شما این حساب را به‌عنوان استاد ثبت کرده است.';

  @override
  String get firstName => 'نام';

  @override
  String get lastName => 'نام خانوادگی';

  @override
  String get nationalId => 'کد ملی';

  @override
  String get nationalIdHint => '۱۰ رقم';

  @override
  String get degree => 'مقطع تحصیلی';

  @override
  String get department => 'دانشکده یا گروه';

  @override
  String get universityId => 'شماره دانشجویی';

  @override
  String get academicTitle => 'عنوان علمی';

  @override
  String get next => 'بررسی اطلاعات';

  @override
  String get requiredField => 'تکمیل این بخش الزامی است.';

  @override
  String get invalidNationalId => 'یک کد ملی معتبر وارد کنید.';

  @override
  String get authPersonalDetails => 'اطلاعات هویتی';

  @override
  String get authAcademicDetails => 'اطلاعات تحصیلی';

  @override
  String get authBackToEdit => 'بازگشت و ویرایش';

  @override
  String get authMissingDraft =>
      'اطلاعاتی برای بازبینی در دسترس نیست. برای تکمیل فرم به مرحلهٔ قبل برگردید.';

  @override
  String get reviewTitle => 'اطلاعات خود را بررسی کنید';

  @override
  String get studentReviewBody =>
      'پیش از ارسال، تأیید کنید که اطلاعات با پروندهٔ دانشگاهی شما مطابقت دارد.';

  @override
  String get professorReviewBody =>
      'نحوه نمایش پروفایل خود به دانشجویان را تأیید کنید.';

  @override
  String get edit => 'ویرایش';

  @override
  String get submitForReview => 'ثبت و ارسال اطلاعات';

  @override
  String get activateProfile => 'فعال‌کردن پروفایل';

  @override
  String get pendingTitle => 'درخواست شما ثبت شد';

  @override
  String get pendingBody =>
      'اطلاعات حساب شما برای بررسی ارسال شده است. پس از تأیید، امکان استفاده از خدمات دانشگاه مسنجر برای شما فعال خواهد شد.';

  @override
  String get authPendingApproval => 'در انتظار تأیید';

  @override
  String get authAutomaticStatusCheck =>
      'وضعیت حساب در این صفحه به‌طور خودکار بررسی می‌شود.';

  @override
  String get submitted => 'ارسال شد';

  @override
  String get underReview => 'بررسی دانشگاه';

  @override
  String get decision => 'دسترسی پیام‌رسان';

  @override
  String get refreshStatus => 'بررسی وضعیت';

  @override
  String get checking => 'در حال بررسی…';

  @override
  String lastChecked(String time) {
    return 'آخرین بررسی: $time';
  }

  @override
  String get logout => 'خروج از حساب';

  @override
  String get rejectedTitle => 'نیاز به اصلاح اطلاعات';

  @override
  String get rejectedBody =>
      'برای ادامهٔ ثبت‌نام، اطلاعات پروفایل خود را بررسی و دوباره ارسال کنید.';

  @override
  String get correctSubmission => 'اصلاح اطلاعات';

  @override
  String get authCorrectionNote => 'یادداشت مدیر دانشگاه';

  @override
  String get correctionTitle => 'اصلاح اطلاعات درخواست شده است';

  @override
  String get correctionBody =>
      'با توجه به یادداشت مدیر، اطلاعات خود را به‌روز و دوباره ارسال کنید.';

  @override
  String get blockedTitle => 'حساب کاربری مسدود شده است';

  @override
  String get blockedBody =>
      'دسترسی به این حساب محدود شده است. برای پیگیری با مدیر سامانهٔ دانشگاه تماس بگیرید.';

  @override
  String get authUnavailableTitle => 'این حساب در دسترس نیست';

  @override
  String get authUnavailableBody =>
      'ثبت‌نام برای این حساب در دسترس نیست. برای پیگیری با مدیر سامانهٔ دانشگاه تماس بگیرید.';

  @override
  String get authAuthenticatorRequired =>
      'ورود به این حساب به کد برنامهٔ احراز هویت نیاز دارد. برای راهنمایی با مدیر سامانهٔ دانشگاه تماس بگیرید.';

  @override
  String get homeTitle => 'هویت شما تأیید شد';

  @override
  String get homeBody =>
      'حساب شما فعال است. گفت‌وگوها در مرحله بعدی محصول اینجا نمایش داده می‌شوند.';

  @override
  String get phoneStep => 'شماره تلفن';

  @override
  String get verifyStep => 'تأیید';

  @override
  String get profileStep => 'پروفایل';

  @override
  String get reviewStep => 'بازبینی';

  @override
  String verificationProgress(String step, int current, int total) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$step، مرحلهٔ $currentString از $totalString';
  }

  @override
  String get statusStep => 'وضعیت حساب';

  @override
  String get tryAgain => 'تلاش دوباره';

  @override
  String get genericError =>
      'مشکلی پیش آمد. اتصال اینترنت را بررسی و دوباره تلاش کنید.';

  @override
  String get otpExpired => 'زمان این کد تمام شده است. کد جدیدی بگیرید.';

  @override
  String get otpIncorrect => 'این کد درست نیست.';

  @override
  String get otpLocked => 'تعداد تلاش‌ها بیش از حد بود. کد جدیدی بگیرید.';

  @override
  String get otpRateLimited =>
      'تعداد درخواست کد زیاد است. کمی صبر و دوباره تلاش کنید.';

  @override
  String get profileExists =>
      'این هویت قبلاً ثبت شده است. با مدیر دانشگاه تماس بگیرید.';

  @override
  String get sessionExpired =>
      'نشست شما منقضی شد. شماره تلفن را دوباره تأیید کنید.';

  @override
  String get chats => 'گفت‌وگوها';

  @override
  String get connecting => 'در حال اتصال';

  @override
  String get updating => 'در حال به‌روزرسانی';

  @override
  String get searchChats => 'جست‌وجوی گفت‌وگو و پیام';

  @override
  String get noChats => 'هنوز گفت‌وگویی ندارید';

  @override
  String get noChatsBody =>
      'گفت‌وگوهای جدید پس از ایجاد در اینجا نمایش داده می‌شوند.';

  @override
  String get noSearchResults => 'گفت‌وگو یا پیام مرتبطی پیدا نشد';

  @override
  String get newMessage => 'پیام جدید';

  @override
  String get messageHint => 'پیام';

  @override
  String get sendMessage => 'ارسال پیام';

  @override
  String get typing => 'در حال نوشتن…';

  @override
  String membersCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString عضو';
  }

  @override
  String get channel => 'کانال';

  @override
  String get group => 'گروه';

  @override
  String get directMessage => 'گفت‌وگوی خصوصی';

  @override
  String get contacts => 'مخاطبان';

  @override
  String get profile => 'پروفایل';

  @override
  String get viewProfile => 'مشاهده پروفایل';

  @override
  String get profileUnavailable => 'پروفایل این مخاطب در دسترس نیست.';

  @override
  String get allMessages => 'همهٔ پیام‌ها';

  @override
  String get personalMessages => 'پیام‌های شخصی';

  @override
  String get groups => 'گروه‌ها';

  @override
  String get channels => 'کانال‌ها';

  @override
  String get academicChannels => 'کانال‌های استادان';

  @override
  String get noGroups => 'هنوز گروهی وجود ندارد';

  @override
  String get noChannels => 'هنوز کانالی وجود ندارد';

  @override
  String get noAcademicChannels => 'هنوز کانالی از استادان وجود ندارد';

  @override
  String get noGroupsBody => 'برای پیام‌رسانی با همکلاسی‌ها یک گروه بسازید.';

  @override
  String get noChannelsBody =>
      'کانال‌های عمومی پس از ایجاد در اینجا نمایش داده می‌شوند.';

  @override
  String get noAcademicChannelsBody =>
      'کانال‌های استادان پس از به اشتراک گذاشتن توسط استادان در اینجا نمایش داده می‌شوند.';

  @override
  String get online => 'آنلاین';

  @override
  String lastSeenAt(String time) {
    return 'آخرین بازدید: $time';
  }

  @override
  String get lastSeenUnknown => 'آخرین بازدید به تازگی';

  @override
  String get messageFailed => 'ارسال نشد · برای تلاش دوباره بزنید';

  @override
  String get messageSending => 'در حال ارسال';

  @override
  String get edited => 'ویرایش‌شده';

  @override
  String get loadEarlier => 'نمایش پیام‌های قدیمی‌تر';

  @override
  String get selectConversation =>
      'برای شروع پیام‌رسانی یک گفت‌وگو را انتخاب کنید';

  @override
  String get today => 'امروز';

  @override
  String get yesterday => 'دیروز';

  @override
  String get justNow => 'اکنون';

  @override
  String get syncError =>
      'به‌روزرسانی گفت‌وگوها انجام نشد. پیام‌های ذخیره‌شده نمایش داده می‌شوند.';

  @override
  String get retry => 'تلاش دوباره';

  @override
  String get adminPanel => 'پنل مدیریت';

  @override
  String get superAdminPanel => 'پنل مدیر ارشد';

  @override
  String get studentRequests => 'درخواست‌های ثبت‌نام دانشجویان';

  @override
  String get noStudentRequests => 'درخواست ثبت‌نامی در انتظار بررسی نیست.';

  @override
  String get approveStudent => 'تأیید';

  @override
  String get studentApproved => 'ثبت‌نام تأیید شد. حساب دانشجو اکنون فعال است.';

  @override
  String get requestAlreadyReviewed => 'این درخواست دیگر در انتظار بررسی نیست.';

  @override
  String get addAdmin => 'افزودن مدیر';

  @override
  String get createAdmin => 'ایجاد حساب مدیر';

  @override
  String get newAdminHint =>
      'شماره همراهی وارد کنید که قبلاً ثبت نشده باشد. این مدیر می‌تواند دانشجویان را تأیید کند، اما نمی‌تواند مدیر دیگری اضافه کند.';

  @override
  String get adminCreated => 'مدیر اضافه شد و می‌تواند با کد پیامکی وارد شود.';

  @override
  String get phoneAlreadyRegistered =>
      'این شماره قبلاً برای حساب دیگری ثبت شده است.';

  @override
  String get adminAccessRequired =>
      'دسترسی به این بخش به حساب مدیر فعال نیاز دارد.';

  @override
  String get refreshRequests => 'به‌روزرسانی درخواست‌ها';

  @override
  String get myProfile => 'پروفایل من';

  @override
  String get changePhoto => 'تغییر عکس پروفایل';

  @override
  String get removePhoto => 'حذف عکس';

  @override
  String get photoUpdateError =>
      'عکس به‌روزرسانی نشد. یک تصویر جی‌پی‌جی، پی‌ان‌جی یا وب‌پی تا ۲۵ مگابایت انتخاب کنید و دوباره تلاش کنید.';

  @override
  String get photoRemoveError => 'عکس پروفایل حذف نشد. دوباره تلاش کنید.';

  @override
  String get profilePhotos => 'عکس‌های پروفایل';

  @override
  String get addProfilePhoto => 'افزودن عکس';

  @override
  String get makePrimaryPhoto => 'انتخاب به‌عنوان عکس اصلی';

  @override
  String get mainProfilePhoto => 'عکس اصلی پروفایل';

  @override
  String profilePhotoCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString از ۲۰ عکس';
  }

  @override
  String get profilePhotoLimit =>
      'می‌توانید تا ۲۰ عکس پروفایل داشته باشید. برای افزودن عکس جدید، یکی را حذف کنید.';

  @override
  String get sharedMedia => 'رسانه‌های مشترک';

  @override
  String get sharedTabPhotos => 'عکس‌ها';

  @override
  String get sharedTabVideos => 'ویدیوها';

  @override
  String get sharedTabFiles => 'فایل‌ها';

  @override
  String get sharedTabMusic => 'موسیقی';

  @override
  String get sharedTabLinks => 'لینک‌ها';

  @override
  String get sharedTabGifs => 'گیف‌ها';

  @override
  String get sharedMediaEmpty => 'هنوز چیزی اینجا نیست';

  @override
  String get sharedMediaLoadError => 'بارگذاری این فهرست ممکن نشد.';

  @override
  String get copyUsername => 'کپی نام کاربری';

  @override
  String get copyLink => 'کپی لینک';

  @override
  String get copiedToClipboard => 'کپی شد';

  @override
  String get goToMessage => 'رفتن به پیام';

  @override
  String sharedPhotosCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString عکس';
  }

  @override
  String sharedVideosCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString ویدیو';
  }

  @override
  String sharedFilesCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString فایل';
  }

  @override
  String sharedAudioCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString فایل صوتی';
  }

  @override
  String sharedLinksCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString لینک';
  }

  @override
  String sharedGifsCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString گیف';
  }

  @override
  String get profileBanner => 'بنر پروفایل';

  @override
  String get changeProfileBanner => 'تغییر بنر';

  @override
  String get uploadProfileBanner => 'بارگذاری بنر';

  @override
  String get removeProfileBanner => 'حذف بنر';

  @override
  String get bannerBlueHour => 'ساعت آبی';

  @override
  String get bannerNightStudy => 'مطالعهٔ شبانه';

  @override
  String get bannerTerracotta => 'سفالی';

  @override
  String get bannerGarden => 'باغ دانشگاه';

  @override
  String get bannerPaper => 'کاغذ دفتر';

  @override
  String get bannerSunset => 'غروب';

  @override
  String get bannerOcean => 'اقیانوس';

  @override
  String get bannerLavender => 'یاسی';

  @override
  String get bannerPreview => 'پیش‌نمایش زنده';

  @override
  String get bannerPresets => 'طرح‌های آماده';

  @override
  String get bannerPixelArt => 'پیکسل‌آرت';

  @override
  String get bannerPixelHint =>
      'یک رنگ انتخاب کنید، سپس روی شبکه بزنید یا بکشید تا نقاشی کنید.';

  @override
  String get bannerSave => 'ذخیرهٔ بنر';

  @override
  String get bannerRedo => 'ازنو';

  @override
  String get bannerClearCanvas => 'پاک‌کردن بوم';

  @override
  String get bannerColorPalette => 'رنگ‌ها';

  @override
  String get bannerToolBrush => 'قلم‌مو';

  @override
  String get bannerToolEraser => 'پاک‌کن';

  @override
  String get bannerToolFill => 'پرکردن';

  @override
  String get nextBirthday => 'تولد بعدی';

  @override
  String get profileBirthday => 'تاریخ تولد';

  @override
  String get addProfileBirthday => 'افزودن تاریخ تولد (اختیاری)';

  @override
  String get removeProfileBirthday => 'حذف تاریخ تولد';

  @override
  String get privacy => 'حریم خصوصی';

  @override
  String get hidePresence => 'پنهان‌کردن آخرین بازدید و وضعیت آنلاین';

  @override
  String get hidePresenceDescription =>
      'دیگران نمی‌بینند چه زمانی آنلاین هستید یا آخرین بار چه زمانی فعال بوده‌اید.';

  @override
  String get shareBirthday => 'نمایش تاریخ تولد';

  @override
  String get shareBirthdayDescription =>
      'روز و ماه تولد در پروفایل نمایش داده می‌شود. سال تولد خصوصی می‌ماند.';

  @override
  String get shareProfileMedia => 'نمایش بنر و عکس‌های دیگر';

  @override
  String get shareProfileMediaDescription =>
      'بازدیدکنندگان پروفایل می‌توانند بنر و آلبوم شما را ببینند. عکس اصلی در هر دو حالت نمایش داده می‌شود.';

  @override
  String get username => 'نام کاربری';

  @override
  String get messengerId => 'شناسه پیام‌رسان';

  @override
  String get copyId => 'کپی شناسه';

  @override
  String get findById => 'جست‌وجو با شناسه';

  @override
  String get searchIdHint =>
      'دست‌کم دو حرف از نام کاربری یا شناسه کامل پیام‌رسان را وارد کنید.';

  @override
  String get noIdMatches => 'کاربر، گروه یا کانالی پیدا نشد.';

  @override
  String get findByPhone => 'جست‌وجو با شماره';

  @override
  String get directoryIdLabel => 'نام کاربری یا شناسه پیام‌رسان';

  @override
  String get searchPhoneHint => 'شماره همراه ایرانی را کامل وارد کنید.';

  @override
  String get noPhoneMatches => 'کاربری با این شماره پیدا نشد.';

  @override
  String get directorySearch => 'جست‌وجو';

  @override
  String get directorySearchRateLimited =>
      'تعداد جست‌وجوها بیش از حد مجاز است. کمی صبر کنید و دوباره تلاش کنید.';

  @override
  String get settings => 'تنظیمات';

  @override
  String get moreNavigation => 'مسیرهای بیشتر';

  @override
  String get language => 'زبان';

  @override
  String get appearance => 'ظاهر';

  @override
  String get textSize => 'اندازهٔ متن';

  @override
  String get appFont => 'فونت برنامه';

  @override
  String get fontVazirmatn => 'وزیرمتن';

  @override
  String get fontPeyda => 'پیدا';

  @override
  String get fontSample => 'سلام ۱۲۳';

  @override
  String get experiments => 'آزمایش‌ها';

  @override
  String get experimentsDescription =>
      'ویژگی‌های آزمایشی که هنوز در حال توسعه هستند. ممکن است تغییر کنند یا حذف شوند.';

  @override
  String get curvedNavigationBar => 'نوار ناوبری منحنی';

  @override
  String get curvedNavigationBarDescription =>
      'نوار ناوبری پیش‌فرض را با یک نوار منحنی در پایین صفحه جایگزین می‌کند.';

  @override
  String get sendMessageAnimation => 'انیمیشن ارسال پیام';

  @override
  String get sendMessageAnimationDescription =>
      'نحوهٔ نمایش پیام‌های ارسالی در گفتگو را انتخاب کنید.';

  @override
  String get sendAnimationOff => 'خاموش';

  @override
  String get sendAnimationFromButton => 'پرواز از دکمهٔ ارسال';

  @override
  String get sendAnimationFromBar => 'تغییر رنگ از نوار گفتگو';

  @override
  String get sendAnimationFromSide => 'ورود کشویی از کنار';

  @override
  String get sendAnimationPop => 'جهش فنری';

  @override
  String get replaySendAnimation => 'پخش دوبارهٔ انیمیشن';

  @override
  String get animationSpeed => 'سرعت انیمیشن';

  @override
  String get uiColorAdjustment => 'رنگ‌های تم سفارشی';

  @override
  String get uiColorAdjustmentDescription =>
      'هر رنگ را برای ساخت تم خودتان تنظیم کنید. اولین تغییر، تم سفارشی را می‌سازد و فعال می‌کند.';

  @override
  String get themeCustom => 'سفارشی';

  @override
  String get colorPrimary => 'رنگ اصلی';

  @override
  String get colorOnPrimary => 'متن روی رنگ اصلی';

  @override
  String get colorAccent => 'رنگ تأکیدی';

  @override
  String get colorOnAccent => 'متن روی رنگ تأکیدی';

  @override
  String get colorBackground => 'پس‌زمینه';

  @override
  String get colorSurface => 'کارت‌ها و سطوح';

  @override
  String get colorSecondarySurface => 'سطح فرعی';

  @override
  String get colorForeground => 'متن';

  @override
  String get colorMutedForeground => 'متن فرعی';

  @override
  String get colorBorder => 'حاشیه‌ها';

  @override
  String get colorDestructive => 'خطا';

  @override
  String get colorOnDestructive => 'متن روی خطا';

  @override
  String get resetCustomTheme => 'بازنشانی تم سفارشی';

  @override
  String get primaryColor => 'رنگ اصلی';

  @override
  String get accentColor => 'رنگ تأکیدی';

  @override
  String get reset => 'بازنشانی';

  @override
  String get exportColors => 'خروجی رنگ‌ها';

  @override
  String get colorsCopied => 'رنگ‌ها در کلیپ‌بورد کپی شدند.';

  @override
  String get colorThemes => 'تم‌های رنگی';

  @override
  String get themeBasicBlue => 'آبی پایه';

  @override
  String get themeBasicPurple => 'بنفش پایه';

  @override
  String get themeBasicGray => 'خاکستری پایه';

  @override
  String get themeBasicRose => 'قرمز پایه';

  @override
  String get themeBasicOrange => 'نارنجی پایه';

  @override
  String get themeBasicGreen => 'سبز پایه';

  @override
  String get themeBasicCyan => 'فیروزه‌ای پایه';

  @override
  String get themeProfessionalBlue => 'آبی حرفه‌ای';

  @override
  String get themeProfessionalBlack => 'مشکی حرفه‌ای';

  @override
  String get previousTheme => 'تم قبلی';

  @override
  String get nextTheme => 'تم بعدی';

  @override
  String get displayMode => 'حالت نمایش';

  @override
  String get chatBackground => 'پس‌زمینهٔ گفتگو';

  @override
  String get changeChatBackground => 'تغییر پس‌زمینه';

  @override
  String get chatBackgroundDescription =>
      'یک طرح انتخاب کنید یا از تصویر خودتان استفاده کنید.';

  @override
  String get chooseCustomBackground => 'انتخاب پس‌زمینهٔ سفارشی';

  @override
  String get removeCustomBackground => 'حذف پس‌زمینهٔ سفارشی';

  @override
  String get customBackground => 'پس‌زمینهٔ سفارشی';

  @override
  String get customBackgroundError =>
      'استفاده از این تصویر ممکن نشد. یک تصویر JPG، PNG یا WebP تا ۲۵ مگابایت انتخاب کنید و دوباره تلاش کنید.';

  @override
  String get previousBackground => 'پس‌زمینهٔ قبلی';

  @override
  String get nextBackground => 'پس‌زمینهٔ بعدی';

  @override
  String get chatPreview => 'پیش‌نمایش گفتگو';

  @override
  String get chatPreviewIncoming => 'کتابخانه همدیگه رو ببینیم؟';

  @override
  String get chatPreviewOutgoing => 'آره، می‌بینمت!';

  @override
  String get systemTheme => 'پیش‌فرض دستگاه';

  @override
  String get systemThemeDescription =>
      'از حالت روشن یا تیرهٔ دستگاه پیروی می‌کند.';

  @override
  String get lightTheme => 'روشن';

  @override
  String get darkTheme => 'تیره';

  @override
  String get darkMode => 'حالت تیره';

  @override
  String get mediaAndData => 'رسانه و داده‌ها';

  @override
  String get mediaAndDataDescription =>
      'ببینید چه گفتگوها، پروفایل‌ها و رسانه‌هایی روی این گوشی ذخیره شده‌اند.';

  @override
  String get totalStored => 'مجموع ذخیره‌شده';

  @override
  String get storageBreakdown => 'تفکیک فضای ذخیره‌سازی';

  @override
  String get storageSavedItems => 'موارد ذخیره‌شده';

  @override
  String get profileImages => 'تصاویر پروفایل';

  @override
  String get chatMessages => 'پیام‌ها';

  @override
  String get profilesData => 'پروفایل‌ها';

  @override
  String get otherData => 'سایر داده‌ها';

  @override
  String storageItemCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString مورد';
  }

  @override
  String get storageEmpty => 'هنوز داده‌ای روی این دستگاه ذخیره نشده است.';

  @override
  String mediaGigabytes(String size) {
    return '$size گیگابایت';
  }

  @override
  String get settingsSaveError =>
      'تنظیمات ذخیره نشد. برای تلاش دوباره یک گزینه انتخاب کنید.';

  @override
  String get pageNotFound => 'صفحه پیدا نشد';

  @override
  String get back => 'بازگشت';

  @override
  String get cancel => 'لغو';

  @override
  String get close => 'بستن';

  @override
  String get confirm => 'تأیید';

  @override
  String get dismiss => 'بستن پیام';

  @override
  String get refresh => 'به‌روزرسانی';

  @override
  String get create => 'ایجاد';

  @override
  String get open => 'باز کردن';

  @override
  String get delete => 'حذف';

  @override
  String get remove => 'حذف';

  @override
  String get done => 'انجام شد';

  @override
  String get copy => 'کپی';

  @override
  String get add => 'افزودن';

  @override
  String get unknown => 'نامشخص';

  @override
  String get networkError =>
      'اتصال به سرور برقرار نشد. اتصال اینترنت را بررسی کنید و دوباره تلاش کنید.';

  @override
  String get invalidForm => 'اطلاعات واردشده را بررسی کنید و دوباره تلاش کنید.';

  @override
  String get forbiddenError => 'اجازهٔ انجام این کار را ندارید.';

  @override
  String get callHistory => 'تاریخچهٔ تماس‌ها';

  @override
  String get callNoCalls => 'هنوز تماسی ندارید';

  @override
  String get callNoCallsBody =>
      'تماس‌های ورودی و خروجی شما اینجا نمایش داده می‌شوند.';

  @override
  String get callAudioCall => 'تماس صوتی';

  @override
  String get callVideoCall => 'تماس تصویری';

  @override
  String get callIncomingAudioCall => 'تماس صوتی ورودی';

  @override
  String get callIncomingVideoCall => 'تماس تصویری ورودی';

  @override
  String get callUnknownCaller => 'تماس‌گیرندهٔ ناشناس';

  @override
  String get callIncoming => 'تماس ورودی';

  @override
  String get callActive => 'تماس جاری';

  @override
  String get callReturn => 'بازگشت به تماس';

  @override
  String get callOutgoingCall => 'تماس خروجی';

  @override
  String get callCalling => 'در حال تماس…';

  @override
  String get callRinging => 'در حال زنگ خوردن…';

  @override
  String get callConnecting => 'در حال برقراری اتصال امن…';

  @override
  String get callReconnecting => 'در حال اتصال دوباره…';

  @override
  String get callConnected => 'متصل شد';

  @override
  String get callWaitingForAnswer => 'در انتظار پاسخ';

  @override
  String get callCallEnded => 'تماس پایان یافت';

  @override
  String get callDeclined => 'رد شد';

  @override
  String get callMissed => 'بی‌پاسخ';

  @override
  String get callAnswer => 'پاسخ';

  @override
  String get callDecline => 'رد تماس';

  @override
  String get callEndCall => 'پایان تماس';

  @override
  String get callEnding => 'در حال پایان تماس…';

  @override
  String get callLeft => 'از تماس خارج شدید';

  @override
  String get callEndFailed =>
      'پایان تماس تأیید نشد. برای تلاش دوباره، «پایان تماس» را بزنید.';

  @override
  String get callMute => 'بی‌صدا';

  @override
  String get callUnmute => 'وصل صدا';

  @override
  String get callSpeaker => 'بلندگو';

  @override
  String get callVideo => 'تصویر';

  @override
  String get callFlipCamera => 'تعویض';

  @override
  String get callSpeakerUnavailable =>
      'تغییر خروجی بلندگو در این دستگاه امکان‌پذیر نیست';

  @override
  String get callMicrophoneOn => 'قطع صدای میکروفون';

  @override
  String get callMicrophoneOff => 'وصل کردن صدای میکروفون';

  @override
  String get callSpeakerOn => 'پخش از گوشی تماس';

  @override
  String get callSpeakerOff => 'پخش از بلندگوی اصلی';

  @override
  String get callCameraOn => 'خاموش کردن دوربین';

  @override
  String get callCameraOff => 'روشن کردن دوربین';

  @override
  String get callSwitchCamera => 'تعویض دوربین';

  @override
  String get callWaitingForVideo => 'در انتظار تصویر';

  @override
  String get callIncomingCallEnded => 'این تماس دیگر زنگ نمی‌خورد.';

  @override
  String get callCallUnavailable => 'تماس در دسترس نیست';

  @override
  String get callCallInProgress => 'تماس دیگری در جریان است.';

  @override
  String get callDirectCallsOnly =>
      'تماس فقط در گفت‌وگوهای خصوصی در دسترس است.';

  @override
  String get callDirectCallUnavailable => 'تماس در این گفت‌وگو ممکن نیست.';

  @override
  String get callMediaConnectionError =>
      'صدا یا تصویر تماس برقرار نشد. مجوزهای دستگاه را بررسی کنید و دوباره تلاش کنید.';

  @override
  String get callMediaDeviceError =>
      'تنظیم دستگاه تغییر نکرد. مجوزهای دستگاه را بررسی کنید.';

  @override
  String get callActiveCallRequired => 'تماس قبلاً پایان یافته است.';

  @override
  String callIdentity(String name, String status) {
    return '$name، $status';
  }

  @override
  String dateAndTime(String date, String time) {
    return '$date، $time';
  }

  @override
  String get chatNavigation => 'باز کردن منو';

  @override
  String get savedMessages => 'پیام‌های ذخیره‌شده';

  @override
  String get messageDeleted => 'پیام حذف شد';

  @override
  String get photo => 'عکس';

  @override
  String get video => 'ویدیو';

  @override
  String get voiceMessage => 'پیام صوتی';

  @override
  String get audio => 'صدا';

  @override
  String get file => 'فایل';

  @override
  String get document => 'مدرک';

  @override
  String get album => 'آلبوم';

  @override
  String get poll => 'نظرسنجی';

  @override
  String get sticker => 'برچسب';

  @override
  String get gif => 'گیف';

  @override
  String get attachment => 'پیوست';

  @override
  String get attach => 'افزودن پیوست';

  @override
  String get media => 'رسانه';

  @override
  String get profilePhoto => 'عکس پروفایل';

  @override
  String get viewProfilePhoto => 'نمایش عکس پروفایل';

  @override
  String get noProfilePhoto =>
      'برای این حساب هنوز تصویر پروفایلی ثبت نشده است.';

  @override
  String get retryImage => 'تلاش دوباره برای بارگیری تصویر';

  @override
  String get retryAttachment => 'تلاش دوباره برای بارگیری پیوست';

  @override
  String get imageAttachment => 'تصویر پیوست‌شده';

  @override
  String get download => 'بارگیری';

  @override
  String mediaSavedTo(String path) {
    return 'در این مسیر ذخیره شد: $path';
  }

  @override
  String get mediaSaveFailed => 'پیوست ذخیره نشد. دوباره تلاش کنید.';

  @override
  String get mediaPlaybackUnavailable =>
      'پخش ممکن نیست. پیوست را بارگیری کنید.';

  @override
  String get mediaFormatUnavailable =>
      'این دستگاه نمی‌تواند این قالب را پخش کند. می‌توانید پیوست را بارگیری کنید.';

  @override
  String get mediaImageUnavailable => 'این تصویر نمایش داده نشد.';

  @override
  String get mediaZoomIn => 'بزرگ‌نمایی';

  @override
  String get mediaResetZoom => 'بازنشانی بزرگ‌نمایی';

  @override
  String get mediaOpenInPlayer => 'باز کردن در پخش‌کنندهٔ دستگاه';

  @override
  String get mediaPlay => 'پخش';

  @override
  String get mediaPlaybackPosition => 'موقعیت پخش';

  @override
  String get mediaPause => 'مکث';

  @override
  String get mediaClosePlayer => 'بستن پخش‌کننده';

  @override
  String mediaBytes(String size) {
    return '$size بایت';
  }

  @override
  String mediaKilobytes(String size) {
    return '$size کیلوبایت';
  }

  @override
  String mediaMegabytes(String size) {
    return '$size مگابایت';
  }

  @override
  String get chatAttachmentLimit => 'برای هر پیام حداکثر ۱۰ پیوست انتخاب کنید.';

  @override
  String get chatUploadFailed =>
      'بارگذاری انجام نشد. اتصال اینترنت را بررسی کنید و دوباره تلاش کنید.';

  @override
  String get chatCreatePoll => 'ایجاد نظرسنجی';

  @override
  String get chatPollQuestion => 'پرسش';

  @override
  String chatPollOption(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'گزینهٔ $numberString';
  }

  @override
  String chatPollVotes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString رأی';
  }

  @override
  String get chatStickerLoadError => 'برچسب‌های شما بارگیری نشد.';

  @override
  String get chatGifLoadError => 'گیف‌های شما بارگیری نشد.';

  @override
  String get chatStickerUploadFailed => 'برچسب اضافه نشد. دوباره تلاش کنید.';

  @override
  String get chatEmoji => 'شکلک';

  @override
  String get chatStickers => 'برچسب‌ها';

  @override
  String get chatGifs => 'گیف‌ها';

  @override
  String get chatAddSticker => 'افزودن برچسب';

  @override
  String get chatAddGif => 'افزودن گیف';

  @override
  String get chatSendStickerError =>
      'برچسب یا گیف ارسال نشد. دوباره تلاش کنید.';

  @override
  String get chatForwardTo => 'بازفرستادن به';

  @override
  String get chatForwardAdded => 'پیام به گفت‌وگو بازفرستاده شد';

  @override
  String get chatForwardFailed => 'پیام بازفرستاده نشد. دوباره تلاش کنید.';

  @override
  String get chatNoPinned => 'پیام سنجاق‌شده‌ای وجود ندارد';

  @override
  String get chatFavoriteSticker => 'افزودن برچسب به علاقه‌مندی‌ها';

  @override
  String get chatStickerFavorited => 'برچسب به علاقه‌مندی‌ها اضافه شد.';

  @override
  String get chatFavoriteFailed => 'برچسب به علاقه‌مندی‌ها اضافه نشد.';

  @override
  String get chatSaveGif => 'ذخیرهٔ گیف';

  @override
  String get chatRemoveSavedGif => 'حذف از گیف‌های ذخیره‌شده';

  @override
  String get chatGifSaved => 'گیف در مجموعهٔ شما ذخیره شد.';

  @override
  String get chatGifSaveFailed => 'گیف ذخیره نشد.';

  @override
  String get chatGifRemoveFailed => 'گیف از مجموعهٔ شما حذف نشد.';

  @override
  String get chatSavedGifs => 'گیف‌های ذخیره‌شده';

  @override
  String get chatFeaturedGifs => 'گیف‌های پیشنهادی';

  @override
  String get chatSendGif => 'ارسال گیف';

  @override
  String get chatSendSticker => 'ارسال برچسب';

  @override
  String get chatReply => 'پاسخ';

  @override
  String get chatSelectMessage => 'انتخاب پیام';

  @override
  String chatSelectedCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString انتخاب شده';
  }

  @override
  String get chatDeleteSelected => 'پیام‌های انتخاب‌شده حذف شوند؟';

  @override
  String chatRemoveReaction(String emoji) {
    return 'حذف واکنش $emoji';
  }

  @override
  String get chatReact => 'واکنش';

  @override
  String chatReactWith(String emoji) {
    return 'واکنش با $emoji';
  }

  @override
  String get chatForward => 'بازفرستادن';

  @override
  String get chatPinMessage => 'سنجاق کردن پیام';

  @override
  String get chatUnpinMessage => 'برداشتن سنجاق پیام';

  @override
  String get chatMessageCopied => 'پیام کپی شد';

  @override
  String get chatSeen => 'دیده‌شده';

  @override
  String get chatNotSeenYet => 'هنوز دیده نشده';

  @override
  String get chatReactions => 'واکنش‌ها';

  @override
  String get chatYou => 'شما';

  @override
  String chatReactedAt(String time) {
    return 'واکنش در $time';
  }

  @override
  String chatSeenAt(String time) {
    return 'دیده شد $time';
  }

  @override
  String get chatConversationInfo => 'اطلاعات گفت‌وگو';

  @override
  String get chatPinnedMessages => 'پیام‌های سنجاق‌شده';

  @override
  String get chatArchived => 'بایگانی‌شده';

  @override
  String get chatArchive => 'بایگانی گفت‌وگو';

  @override
  String get chatUnarchive => 'بازگرداندن گفت‌وگو';

  @override
  String get chatClearHistory => 'پاک کردن تاریخچه';

  @override
  String get chatDeleteChat => 'حذف گفت‌وگو';

  @override
  String get chatLeaveChat => 'ترک گفت‌وگو';

  @override
  String get chatArchiveConfirm =>
      'این گفت‌وگو بایگانی شود؟ به گفت‌وگوهای بایگانی‌شده منتقل می‌شود.';

  @override
  String get chatUnarchiveConfirm =>
      'این گفت‌وگو از بایگانی خارج شود؟ به لیست گفت‌وگوهای شما بازمی‌گردد.';

  @override
  String get chatClearHistoryConfirm =>
      'تمام پیام‌های این گفت‌وگو پاک شود؟ این کار قابل بازگشت نیست.';

  @override
  String get chatDeleteChatConfirm =>
      'این گفت‌وگو حذف شود؟ این کار قابل بازگشت نیست.';

  @override
  String get chatLeaveChatConfirm =>
      'از این گفت‌وگو خارج شوید؟ دیگر پیام دریافت نخواهید کرد.';

  @override
  String get chatPin => 'سنجاق کردن گفت‌وگو';

  @override
  String get chatUnpin => 'برداشتن سنجاق گفت‌وگو';

  @override
  String get chatPinned => 'سنجاق‌شده';

  @override
  String get chatArchivedChats => 'گفت‌وگوهای بایگانی‌شده';

  @override
  String get chatArchivedEmptyTitle => 'گفت‌وگوی بایگانی‌شده‌ای وجود ندارد';

  @override
  String get chatArchivedEmptyBody =>
      'گفت‌وگوهایی که بایگانی کنید اینجا نگه‌داری می‌شوند و حذف نمی‌شوند.';

  @override
  String get chatArchiveDone => 'به بایگانی منتقل شد';

  @override
  String get chatUnarchiveDone => 'به گفت‌وگوهای شما بازگردانده شد';

  @override
  String chatPinLimit(String count) {
    return 'حداکثر $count گفت‌وگو را می‌توانید سنجاق کنید.';
  }

  @override
  String get chatActionFailed =>
      'تغییر ذخیره نشد. اتصال خود را بررسی کنید و دوباره تلاش کنید.';

  @override
  String chatsSelected(String count) {
    return '$count مورد انتخاب شد';
  }

  @override
  String get chatMoreActions => 'گزینه‌های بیشتر';

  @override
  String get chatDeleteDmConfirm =>
      'این گفت‌وگو حذف شود؟ همه پیام‌ها برای شما و طرف مقابل برای همیشه پاک می‌شوند. این کار قابل بازگشت نیست.';

  @override
  String get chatDeleteCommunityConfirm =>
      'این گفت‌وگو برای همه اعضا حذف شود؟ همه پیام‌ها برای همیشه پاک می‌شوند. این کار قابل بازگشت نیست.';

  @override
  String chatDeleteManyTitle(String count) {
    return '$count گفت‌وگو حذف شود؟';
  }

  @override
  String get chatDeleteManyConfirm =>
      'گفت‌وگوهای انتخاب‌شده و همه پیام‌های آن‌ها برای تمام شرکت‌کنندگان برای همیشه پاک می‌شوند. این کار قابل بازگشت نیست.';

  @override
  String get undo => 'واگرد';

  @override
  String get chatForwardedMessage => 'پیام بازفرستاده‌شده';

  @override
  String chatForwardedFrom(String name) {
    return 'بازفرستاده‌شده از $name';
  }

  @override
  String get chatViewOriginal => 'دیدن پیام اصلی';

  @override
  String get chatOriginalMessage => 'پیام اصلی';

  @override
  String get chatOriginalUnavailable => 'پیام اصلی در دسترس نیست.';

  @override
  String get chatNoStickers => 'برچسبی نصب نشده است';

  @override
  String get chatNoGifs => 'گیف ذخیره‌شده‌ای وجود ندارد';

  @override
  String get chatEditingMessage => 'در حال ویرایش پیام';

  @override
  String get chatMessageSent => 'ارسال شد';

  @override
  String get chatStickerFavorites => 'علاقه‌مندی‌ها';

  @override
  String get chatStickerRecents => 'برچسب‌های اخیر';

  @override
  String get chatAttachments => 'پیوست‌ها';

  @override
  String get chatBrowseMedia => 'انتخاب عکس و ویدیو';

  @override
  String get chatBrowseMusic => 'انتخاب موسیقی';

  @override
  String get chatBrowseFiles => 'انتخاب فایل';

  @override
  String chatRemoveAttachment(String name) {
    return 'حذف $name';
  }

  @override
  String get chatCampusNotes => 'یادداشت‌های دانشگاه';

  @override
  String get chatMyStickers => 'برچسب‌های من';

  @override
  String get chatServerRequired =>
      'برای شروع گفت‌وگو به سرور پیام‌رسان متصل شوید.';

  @override
  String get message => 'پیام';

  @override
  String get account => 'حساب کاربری';

  @override
  String get professor => 'استاد';

  @override
  String get reportSubmitTitle => 'گزارش تخلف';

  @override
  String get reportSubmitBody =>
      'به تیم نظارت بگویید چه اتفاقی افتاده است. تا زمانی که گزارش باز است، بخش مرتبط گفت‌وگو ممکن است بررسی شود.';

  @override
  String get reportTarget => 'مورد گزارش‌شده';

  @override
  String get reportTargetUnknown => 'مورد نامشخص';

  @override
  String get reportReason => 'دلیل';

  @override
  String get reportChooseReason => 'یک دلیل انتخاب کنید';

  @override
  String get reportReasonHarassment => 'آزار یا توهین';

  @override
  String get reportReasonSpam => 'هرزنامه یا کلاهبرداری';

  @override
  String get reportReasonHate => 'نفرت‌پراکنی یا تبعیض';

  @override
  String get reportReasonImpersonation => 'جعل هویت';

  @override
  String get reportReasonViolence => 'خشونت یا تهدید';

  @override
  String get reportReasonOther => 'سایر موارد';

  @override
  String get reportDescribeReason => 'دلیل را توضیح دهید';

  @override
  String get reportReasonRequired => 'دلیلی را انتخاب یا وارد کنید.';

  @override
  String get reportReasonTooShort => 'دست‌کم ۲ نویسه وارد کنید.';

  @override
  String get reportReasonTooLong => 'دلیل نباید بیش از ۸۰ نویسه باشد.';

  @override
  String get reportNote => 'توضیحات بیشتر (اختیاری)';

  @override
  String get reportNoteHint =>
      'جزئیاتی بنویسید که به ناظر در بررسی گزارش کمک کند.';

  @override
  String get reportNoteTooLong => 'توضیحات نباید بیش از ۱٬۰۰۰ نویسه باشد.';

  @override
  String get reportPrivacyNotice =>
      'با ارسال گزارش، نسخه‌ای محافظت‌شده از شواهد ثبت می‌شود. ناظر فقط پس از قبول بررسی گزارش به گفت‌وگو دسترسی پیدا می‌کند.';

  @override
  String get reportSubmitAction => 'ارسال گزارش';

  @override
  String get reportSubmitting => 'در حال ارسال گزارش';

  @override
  String get reportSubmitted => 'گزارش ارسال شد';

  @override
  String get reportSubmittedBody =>
      'می‌توانید نتیجه را در «گزارش‌های من» دنبال کنید.';

  @override
  String get reportMyReportsTitle => 'گزارش‌های من';

  @override
  String get reports => 'گزارش‌ها';

  @override
  String get reportNoReportsTitle => 'هنوز گزارشی ندارید';

  @override
  String get reportNoReportsBody =>
      'گزارش‌هایی که ارسال می‌کنید و نتیجهٔ آن‌ها اینجا نمایش داده می‌شوند.';

  @override
  String get reportLoadingReports => 'در حال بارگیری گزارش‌ها';

  @override
  String get reportStatusAssigned => 'در حال بررسی';

  @override
  String get reportStatusResolved => 'رسیدگی‌شده';

  @override
  String get reportStatusDismissed => 'ردشده';

  @override
  String get reportOutcomeWarn => 'اخطار ثبت شد';

  @override
  String get reportOutcomeMute => 'محدودیت ارسال پیام ثبت شد';

  @override
  String get reportOutcomeRemoveContent => 'محتوای گزارش‌شده حذف شد';

  @override
  String get reportOutcomeBan => 'حساب واجد شرایط مسدود شد';

  @override
  String get reportOutcomeEscalate => 'ارجاع گزارش ثبت شد';

  @override
  String get reportOutcomeUnknown => 'نتیجه ثبت شد';

  @override
  String get reportModeratorNote => 'یادداشت ناظر';

  @override
  String get reportAwaitingOutcome => 'هنوز نتیجه‌ای ثبت نشده است.';

  @override
  String get reportUnderReview => 'این گفت‌وگو در حال بررسی توسط ناظر است.';

  @override
  String get reportUnderReviewBody =>
      'ناظر تا پایان رسیدگی، به پیام‌های مرتبط با گزارش دسترسی موقت دارد.';

  @override
  String get reportReviewStarted => 'آغاز بررسی';

  @override
  String get reportModerationQueue => 'صف بررسی گزارش‌ها';

  @override
  String get reportModerationTitle => 'گزارش‌های نظارت';

  @override
  String get reportModerationAccessTitle => 'دسترسی ناظر لازم است';

  @override
  String get reportModerationAccessBody =>
      'این بخش فقط در دسترس حساب‌های ناظر است.';

  @override
  String get reportNoQueueTitle => 'صف بررسی خالی است';

  @override
  String get reportNoQueueBody =>
      'هیچ گزارش واگذارشده یا بدون ناظری برای بررسی وجود ندارد.';

  @override
  String get reportLoadingQueue => 'در حال بارگیری صف بررسی گزارش‌ها';

  @override
  String get unassigned => 'واگذارنشده';

  @override
  String get reportAssignedToYou => 'واگذارشده به شما';

  @override
  String get reportOpenReport => 'باز کردن گزارش';

  @override
  String get reportReportDetails => 'جزئیات گزارش';

  @override
  String get reportReportId => 'شناسهٔ گزارش';

  @override
  String get reportConversationId => 'شناسهٔ گفت‌وگو';

  @override
  String get reportMessageId => 'شناسهٔ پیام';

  @override
  String get reportReporterId => 'شناسهٔ گزارش‌دهنده';

  @override
  String get reportTargetId => 'شناسهٔ مورد گزارش‌شده';

  @override
  String get reportReportNote => 'یادداشت گزارش‌دهنده';

  @override
  String get reportNoNote => 'یادداشتی ثبت نشده است.';

  @override
  String get reportClaimReport => 'قبول بررسی گزارش';

  @override
  String get reportClaimingReport => 'در حال واگذاری گزارش به شما';

  @override
  String get reportClaimBody =>
      'با قبول گزارش، به شواهد گفت‌وگوی مرتبط دسترسی موقت می‌گیرید. این دسترسی ثبت می‌شود.';

  @override
  String get reportAssignedElsewhere =>
      'این گزارش به ناظر دیگری واگذار شده است.';

  @override
  String get reportEvidenceTitle => 'شواهد گزارش';

  @override
  String get reportEvidenceAccess => 'در حال بررسی گزارش';

  @override
  String get reportEvidenceAccessBody =>
      'دسترسی فقط برای خواندن پیام‌های مشخص‌شده است و در سرور ثبت می‌شود.';

  @override
  String get reportEvidenceAfterClaim =>
      'برای درخواست دسترسی به پیام‌های مرتبط، بررسی این گزارش را قبول کنید.';

  @override
  String get reportNoConversationEvidence =>
      'این گزارش شواهدی از گفت‌وگو برای نمایش ندارد.';

  @override
  String get reportLoadingEvidence => 'در حال بارگیری شواهد مجاز';

  @override
  String get reportEvidenceExpired =>
      'دسترسی به شواهد گزارش منقضی یا لغو شده است.';

  @override
  String get reportNoEvidenceMessages =>
      'در محدودهٔ مجاز شواهد، پیامی برای نمایش وجود ندارد.';

  @override
  String get reportMessageType => 'نوع پیام';

  @override
  String get reportSender => 'فرستنده';

  @override
  String get reportSequence => 'شمارهٔ ترتیب';

  @override
  String get reportReportedMessage => 'پیام گزارش‌شده';

  @override
  String get reportResolveReport => 'ثبت نتیجهٔ گزارش';

  @override
  String get reportResolvingReport => 'در حال ثبت نتیجهٔ گزارش';

  @override
  String get reportResolutionNote => 'یادداشت رسیدگی (اختیاری)';

  @override
  String get reportResolutionNoteHint =>
      'یادداشت کوتاهی برای سابقهٔ بررسی بنویسید.';

  @override
  String get reportResolutionNoteTooLong =>
      'یادداشت رسیدگی نباید بیش از ۵۰۰ نویسه باشد.';

  @override
  String get reportDismissAction => 'رد گزارش';

  @override
  String get reportDismissDescription =>
      'گزارش را بدون اقدام دربارهٔ حساب یا محتوا ببندید.';

  @override
  String get reportRemoveContentAction => 'حذف محتوای گزارش‌شده';

  @override
  String get reportRemoveContentDescription =>
      'محتوای پیام گزارش‌شده را حذف کنید.';

  @override
  String get reportBanAction => 'مسدود کردن حساب واجد شرایط';

  @override
  String get reportBanDescription =>
      'حساب دانشجو یا استاد گزارش‌شده را مسدود کنید. سرور حساب‌های فاقد شرایط را نمی‌پذیرد.';

  @override
  String get reportResolutionFinal =>
      'ثبت نتیجه قطعی است و دسترسی به شواهد را لغو می‌کند.';

  @override
  String get reportReportResolved => 'نتیجهٔ گزارش ثبت شد';

  @override
  String get reportResolvedBody => 'گزارش بسته شد و دسترسی به شواهد آن لغو شد.';

  @override
  String get reportInvalidTargetError => 'مورد گزارش‌شده دیگر در دسترس نیست.';

  @override
  String get reportMessageRequiredError =>
      'برای این کار باید پیامی گزارش شده باشد.';

  @override
  String get reportNotFoundError => 'این گزارش دیگر در دسترس نیست.';

  @override
  String get reportModeratorConflictError =>
      'نمی‌توانید گزارشی را بررسی کنید که به حساب خودتان مربوط است.';

  @override
  String get reportAlreadyAssignedError =>
      'ناظر دیگری قبلاً بررسی این گزارش را قبول کرده است.';

  @override
  String get reportClosedError => 'این گزارش قبلاً بسته شده است.';

  @override
  String get reportUnsafeBanError =>
      'حساب گزارش‌شده واجد شرایط مسدود شدن نیست.';

  @override
  String get createGroup => 'ساخت گروه';

  @override
  String get createChannel => 'ساخت کانال';

  @override
  String get createGroupOrChannel => 'ساخت گروه یا کانال';

  @override
  String get discoverCommunities => 'یافتن گروه‌ها و کانال‌ها';

  @override
  String get universityServices => 'خدمات دانشگاه';

  @override
  String get services => 'خدمات';

  @override
  String get serviceCatalog => 'فهرست خدمات';

  @override
  String get serviceMyRequests => 'درخواست‌های من';

  @override
  String get serviceStaffQueue => 'صف درخواست‌ها';

  @override
  String get serviceAvailable => 'آمادهٔ واگذاری';

  @override
  String get serviceAssignedToMe => 'واگذارشده به من';

  @override
  String get serviceSubmitRequest => 'ارسال درخواست';

  @override
  String get serviceNewRequest => 'درخواست جدید';

  @override
  String get serviceClaimRequest => 'قبول درخواست';

  @override
  String get serviceRequestClaimed => 'درخواست به شما واگذار شد';

  @override
  String get serviceRequestCancelled => 'درخواست لغو شد';

  @override
  String get serviceRequestSubmitted => 'درخواست ارسال شد';

  @override
  String get serviceChangeStatus => 'تغییر وضعیت';

  @override
  String get serviceUpdateStatus => 'به‌روزرسانی وضعیت';

  @override
  String get serviceResultDocument => 'سند نتیجه';

  @override
  String get serviceAssociateResult => 'پیوست سند نتیجه';

  @override
  String get serviceReplaceResult => 'جایگزینی سند نتیجه';

  @override
  String get serviceTicketChat => 'گفت‌وگوی درخواست';

  @override
  String get serviceAddAttachment => 'افزودن پیوست';

  @override
  String get serviceRemoveAttachment => 'حذف پیوست';

  @override
  String get details => 'جزئیات';

  @override
  String get documents => 'مدارک';

  @override
  String get review => 'بازبینی';

  @override
  String get serviceTimeline => 'روند درخواست';

  @override
  String get serviceRequestDetails => 'جزئیات درخواست';

  @override
  String get serviceRequestData => 'اطلاعات درخواست';

  @override
  String get serviceRequiredDocuments => 'مدارک لازم';

  @override
  String get serviceAssigned => 'واگذارشده';

  @override
  String get status => 'وضعیت';

  @override
  String get lastUpdated => 'آخرین به‌روزرسانی';

  @override
  String serviceEstimatedTime(int hours) {
    final intl.NumberFormat hoursNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String hoursString = hoursNumberFormat.format(hours);

    return 'زمان تقریبی: $hoursString ساعت';
  }

  @override
  String get serviceOptionalNote => 'یادداشت (اختیاری)';

  @override
  String get serviceNote => 'یادداشت';

  @override
  String get serviceEmail => 'رایانامه';

  @override
  String get serviceDate => 'تاریخ';

  @override
  String serviceFieldIdentifier(String identifier) {
    return 'فیلد: $identifier';
  }

  @override
  String get invalidNumber => 'عدد معتبری وارد کنید.';

  @override
  String get invalidWholeNumber => 'عدد صحیح معتبری وارد کنید.';

  @override
  String get serviceLoadServicesError => 'بارگیری خدمات ممکن نبود';

  @override
  String get serviceLoadRequestsError => 'بارگیری درخواست‌ها ممکن نبود';

  @override
  String get serviceLoadRequestError => 'بارگیری این درخواست ممکن نبود';

  @override
  String get serviceLoadMessagesError => 'بارگیری پیام‌های درخواست ممکن نبود';

  @override
  String get serviceNoServices => 'خدمتی در دسترس نیست';

  @override
  String get serviceNoServicesBody =>
      'خدمات جدید دانشگاه اینجا نمایش داده می‌شوند.';

  @override
  String get serviceNoRequests => 'هنوز درخواستی ندارید';

  @override
  String get serviceNoRequestsBody =>
      'برای ارسال اولین درخواست، یکی از خدمات را انتخاب کنید.';

  @override
  String get serviceNoQueue => 'صف درخواست‌ها خالی است';

  @override
  String get serviceNoQueueBody =>
      'درخواست‌های جدید واحد شما اینجا نمایش داده می‌شوند.';

  @override
  String get serviceNoAssigned => 'درخواستی به شما واگذار نشده است';

  @override
  String get serviceNoAssignedBody =>
      'یکی از درخواست‌های آمادهٔ واگذاری را قبول کنید.';

  @override
  String get serviceNoMessages => 'این درخواست هنوز پیامی ندارد';

  @override
  String get serviceNoMessagesBody =>
      'پیام‌های دانشجو و کارشناس مسئول اینجا نمایش داده می‌شوند.';

  @override
  String get serviceNoTimeline => 'هنوز رویدادی برای این درخواست ثبت نشده است.';

  @override
  String get serviceNoDocuments => 'مدرکی پیوست نشده است.';

  @override
  String get serviceNoRequestData => 'اطلاعات بیشتری ثبت نشده است.';

  @override
  String get serviceFieldHelp => 'اطلاعات لازم برای این خدمت را وارد کنید.';

  @override
  String get serviceDocumentHelp =>
      'برای هر مدرک لازم یک پرونده بارگذاری کنید.';

  @override
  String get serviceReviewHelp =>
      'اطلاعات را پیش از ارسال بررسی کنید. پس از ارسال نمی‌توانید درخواست را ویرایش کنید.';

  @override
  String get serviceCancellationTitle => 'درخواست لغو شود؟';

  @override
  String get serviceCancellationBody =>
      'فقط پیش از شروع رسیدگی توسط کارشناس می‌توانید درخواست را لغو کنید.';

  @override
  String get serviceCancelRequest => 'لغو درخواست';

  @override
  String get serviceKeepRequest => 'نگه داشتن درخواست';

  @override
  String get serviceUnsupportedRole => 'خدمات برای این نوع حساب در دسترس نیست.';

  @override
  String get serviceUnknownService => 'خدمت نامشخص';

  @override
  String get serviceRequest => 'درخواست';

  @override
  String get yes => 'بله';

  @override
  String get no => 'خیر';

  @override
  String get serviceDraft => 'پیش‌نویس';

  @override
  String get serviceInReview => 'در حال بررسی';

  @override
  String get serviceNeedsInfo => 'نیازمند اطلاعات بیشتر';

  @override
  String get serviceApproved => 'تأییدشده';

  @override
  String get serviceRejected => 'ردشده';

  @override
  String get serviceReadyForPickup => 'آمادهٔ دریافت حضوری';

  @override
  String get serviceDeliveredDigitally => 'تحویل الکترونیکی';

  @override
  String get serviceCompleted => 'انجام‌شده';

  @override
  String get serviceCancelled => 'لغوشده';

  @override
  String get serviceUnknownStatus => 'وضعیت نامشخص';

  @override
  String get serviceEventClaimed => 'کارشناس رسیدگی به درخواست را قبول کرد';

  @override
  String get serviceEventResultUploaded => 'سند نتیجه پیوست شد';

  @override
  String serviceEventStatusChanged(String status) {
    return 'وضعیت تغییر کرد: $status';
  }

  @override
  String get serviceUnknownEvent => 'درخواست به‌روز شد';

  @override
  String get serviceRequestMissing => 'این درخواست دیگر در دسترس نیست.';

  @override
  String get serviceTypeMissing => 'این خدمت دیگر در دسترس نیست.';

  @override
  String get serviceRequirementsMissing =>
      'همهٔ فیلدهای لازم را پر کنید و مدارک موردنیاز را بارگذاری کنید.';

  @override
  String get serviceDocumentUnavailable =>
      'یکی از مدارک یا پیوست‌ها در دسترس نیست. پرونده را دوباره انتخاب کنید.';

  @override
  String get serviceAlreadyAssigned =>
      'کارشناس دیگری این درخواست را قبول کرده است.';

  @override
  String get serviceInvalidTransition =>
      'این تغییر وضعیت دیگر ممکن نیست. درخواست را به‌روز کنید و دوباره تلاش کنید.';

  @override
  String get serviceCannotCancel =>
      'رسیدگی شروع شده است و دیگر نمی‌توانید درخواست را لغو کنید.';

  @override
  String get chooseFile => 'انتخاب پرونده';

  @override
  String get replace => 'جایگزینی';

  @override
  String get upload => 'بارگذاری';

  @override
  String get pdfDocuments => 'سندهای پی‌دی‌اف';

  @override
  String get send => 'ارسال';

  @override
  String get degreeBachelor => 'کارشناسی';

  @override
  String get degreeMaster => 'کارشناسی ارشد';

  @override
  String get degreeDoctorate => 'دکتری';

  @override
  String get degreeOther => 'سایر';

  @override
  String get communityStudentGroup => 'گروه دانشجویی';

  @override
  String get communityCreateStudentGroup => 'ساخت گروه دانشجویی';

  @override
  String get communityGroupsUnavailable => 'گروه‌های دانشجویی در دسترس نیستند';

  @override
  String get communityGroupsUnavailableBody =>
      'فقط دانشجویان می‌توانند گروه دانشجویی بسازند.';

  @override
  String get communityChannelsUnavailable => 'ساخت کانال در دسترس نیست';

  @override
  String get communityChannelsUnavailableBody =>
      'فقط دانشجویان و استادان می‌توانند کانال بسازند.';

  @override
  String get communityUnavailable => 'گروه‌ها و کانال‌ها در دسترس نیستند';

  @override
  String get communityUnavailableBody =>
      'فقط دانشجویان و استادان با حساب فعال می‌توانند از گروه‌ها و کانال‌ها استفاده کنند.';

  @override
  String get communityCreate => 'ساخت گروه یا کانال';

  @override
  String get name => 'نام';

  @override
  String get enterName => 'نامی وارد کنید.';

  @override
  String get descriptionOptional => 'توضیحات (اختیاری)';

  @override
  String get visibility => 'دسترسی';

  @override
  String get publicVisibility => 'عمومی';

  @override
  String get privateVisibility => 'خصوصی';

  @override
  String get handleOptional => 'نام کاربری (اختیاری)';

  @override
  String get communityHandleRequired =>
      'برای گروه یا کانال عمومی نام کاربری لازم است.';

  @override
  String get communityProfessorChannel => 'کانال استاد';

  @override
  String get communityProfessorChannelHelp =>
      'این کانال در بخش کانال‌های استادان نمایش داده می‌شود.';

  @override
  String get communityJoin => 'عضویت';

  @override
  String get communityJoinWithInvite => 'عضویت با دعوت‌نامه';

  @override
  String get communityInviteToken => 'کد دعوت';

  @override
  String get communityPasteInvite => 'کد دعوت را اینجا جای‌گذاری کنید';

  @override
  String get communitySearch => 'جست‌وجوی نام و نام کاربری';

  @override
  String get clearSearch => 'پاک کردن جست‌وجو';

  @override
  String get communityAllPublic => 'همهٔ عمومی‌ها';

  @override
  String get communityProfessorChannels => 'کانال‌های استادان';

  @override
  String get communityLoadError => 'بارگیری گروه‌ها و کانال‌ها ممکن نبود';

  @override
  String get communityNotFoundList => 'گروه یا کانالی پیدا نشد';

  @override
  String get communityNoPublic =>
      'هنوز گروه یا کانال عمومی‌ای در این دسته نیست.';

  @override
  String get communityNoMatches => 'نام یا نام کاربری دیگری را امتحان کنید.';

  @override
  String communityJoined(String name) {
    return 'به «$name» پیوستید.';
  }

  @override
  String get communityInfo => 'اطلاعات گروه یا کانال';

  @override
  String get communityUnderReview => 'گفت‌وگو در حال بررسی است';

  @override
  String get communityUnderReviewBody =>
      'تا پایان بررسی گزارش، ممکن است برخی اقدام‌ها محدود باشند.';

  @override
  String get about => 'درباره';

  @override
  String get members => 'اعضا';

  @override
  String get created => 'تاریخ ایجاد';

  @override
  String get manage => 'مدیریت';

  @override
  String get communityDetailsAndSettings => 'مشخصات و تنظیمات';

  @override
  String get communityInviteLinks => 'پیوندهای دعوت';

  @override
  String get communityReport => 'گزارش گروه یا کانال';

  @override
  String get communityDelete => 'حذف گروه یا کانال';

  @override
  String get communityLeave => 'خروج از گروه یا کانال';

  @override
  String communityLeaveTitle(String name) {
    return 'از «$name» خارج می‌شوید؟';
  }

  @override
  String get communityLeaveBody =>
      'برای دیدن پیام‌های تازه باید دوباره عضو شوید.';

  @override
  String get leave => 'خروج';

  @override
  String communityDeleteTitle(String name) {
    return '«$name» حذف شود؟';
  }

  @override
  String get communityDeleteBody =>
      'گروه یا کانال و گفت‌وگوی آن برای همیشه حذف می‌شوند.';

  @override
  String get communityLoadOneError => 'بارگیری این گروه یا کانال ممکن نبود';

  @override
  String get communityJoinAction => 'پیوستن به گروه یا کانال';

  @override
  String get communityCannotJoin =>
      'امکان عضویت در این گروه یا کانال را ندارید';

  @override
  String get communityChatUnavailable => 'گفت‌وگو در دسترس نیست';

  @override
  String get communityOpenChat => 'باز کردن گفت‌وگو';

  @override
  String get communityDetails => 'مشخصات گروه یا کانال';

  @override
  String get communitySaveDetails => 'ذخیرهٔ مشخصات';

  @override
  String get communityDetailsSaved => 'مشخصات ذخیره شد.';

  @override
  String get communityConversationSettings => 'تنظیمات گفت‌وگو';

  @override
  String get communitySlowMode => 'فاصلهٔ ارسال پیام (ثانیه)';

  @override
  String get communitySlowModeHelp => 'برای برداشتن محدودیت، ۰ وارد کنید.';

  @override
  String get communitySlowModeInvalid => 'عددی بین ۰ و ۸۶٬۴۰۰ ثانیه وارد کنید.';

  @override
  String get communityMembersCanPost => 'ارسال پیام توسط اعضا';

  @override
  String get communityMembersCanPostHelp => 'اعضای عادی بتوانند پیام بفرستند.';

  @override
  String get communityMembersCanInvite => 'دعوت توسط اعضا';

  @override
  String get communityMembersCanInviteHelp =>
      'اعضا بتوانند پیوند دعوت را به اشتراک بگذارند.';

  @override
  String get communityCommentsEnabled => 'دیدگاه‌ها';

  @override
  String get communityCommentsEnabledHelp =>
      'اعضا بتوانند برای مطالب کانال دیدگاه بنویسند.';

  @override
  String get saveSettings => 'ذخیرهٔ تنظیمات';

  @override
  String get communitySettingsSaved => 'تنظیمات گفت‌وگو ذخیره شد.';

  @override
  String get communityAddMember => 'افزودن عضو';

  @override
  String get communityLoadMembersError => 'بارگیری اعضا ممکن نبود';

  @override
  String get communityNoMembers => 'عضوی وجود ندارد';

  @override
  String get communityNoMembersBody => 'هیچ عضو فعالی پیدا نشد.';

  @override
  String get communityManageMember => 'مدیریت عضو';

  @override
  String get communityOwnerRole => 'مالک';

  @override
  String get communityAdminRole => 'مدیر';

  @override
  String get communityMemberRole => 'عضو';

  @override
  String get communitySubscriberRole => 'عضو کانال';

  @override
  String get communityBannedRole => 'مسدودشده';

  @override
  String get communityPromoteMember => 'ارتقا به مدیر';

  @override
  String get communityDemoteMember => 'گرفتن دسترسی مدیریت';

  @override
  String get communityBanMember => 'مسدود کردن عضو';

  @override
  String get ban => 'مسدود کردن';

  @override
  String get communityRemoveMember => 'حذف عضو';

  @override
  String communityBanMemberTitle(String name) {
    return '«$name» مسدود شود؟';
  }

  @override
  String communityRemoveMemberTitle(String name) {
    return '«$name» حذف شود؟';
  }

  @override
  String get communityBanMemberBody =>
      'این عضو حذف می‌شود و نمی‌تواند دوباره بپیوندد.';

  @override
  String get communityRemoveMemberBody =>
      'این عضو از گروه یا کانال حذف می‌شود.';

  @override
  String get communityMemberPromoted => 'عضو به مدیر ارتقا یافت.';

  @override
  String get communityMemberDemoted => 'دسترسی مدیریت برداشته شد.';

  @override
  String get communityMemberBanned => 'عضو مسدود شد.';

  @override
  String get communityMemberRemoved => 'عضو حذف شد.';

  @override
  String communityMemberAdded(String name) {
    return '«$name» اضافه شد.';
  }

  @override
  String get communityInviteCreated => 'پیوند دعوت ساخته شد';

  @override
  String get communityCopyInviteHelp =>
      'کد را همین حالا کپی کنید. دوباره نمایش داده نمی‌شود.';

  @override
  String get communityInviteCopied => 'کد دعوت کپی شد.';

  @override
  String get communityRevokeInvite => 'لغو دعوت‌نامه';

  @override
  String get communityRevokeInviteTitle => 'این دعوت‌نامه لغو شود؟';

  @override
  String get communityRevokeInviteBody => 'دعوت‌نامه بلافاصله از کار می‌افتد.';

  @override
  String get communityInviteRevoked => 'دعوت‌نامه لغو شد.';

  @override
  String get communityCreateInvite => 'ساخت پیوند دعوت';

  @override
  String get communityLoadInvitesError => 'بارگیری دعوت‌نامه‌ها ممکن نبود';

  @override
  String get communityNoInvites => 'هنوز پیوند دعوتی وجود ندارد';

  @override
  String get communityNoInvitesBody =>
      'برای این گروه یا کانال پیوند دعوت بسازید.';

  @override
  String get communityActiveInvite => 'دعوت‌نامهٔ فعال';

  @override
  String get communityRevokedInvite => 'دعوت‌نامهٔ لغوشده';

  @override
  String get communityExpiredInvite => 'دعوت‌نامهٔ منقضی‌شده';

  @override
  String get communityUsedInvite => 'سقف استفاده پر شده است';

  @override
  String get communityExpiresAfter => 'مدت اعتبار';

  @override
  String get communityExpiryOneDay => '۲۴ ساعت';

  @override
  String get communityExpiryOneWeek => '۷ روز';

  @override
  String get communityExpiryThirtyDays => '۳۰ روز';

  @override
  String get communityNeverExpires => 'بدون انقضا';

  @override
  String get communityMaxUses => 'حداکثر دفعات استفاده (اختیاری)';

  @override
  String get communityMaxUsesInvalid => 'عددی بین ۱ و ۱۰٬۰۰۰ وارد کنید.';

  @override
  String communityInviteUses(int uses) {
    final intl.NumberFormat usesNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String usesString = usesNumberFormat.format(uses);

    return '$usesString بار استفاده';
  }

  @override
  String communityInviteUsesOf(int uses, int maxUses) {
    final intl.NumberFormat usesNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String usesString = usesNumberFormat.format(uses);
    final intl.NumberFormat maxUsesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String maxUsesString = maxUsesNumberFormat.format(maxUses);

    return '$usesString بار از $maxUsesString بار استفاده شده';
  }

  @override
  String communityInviteExpires(String date) {
    return 'اعتبار تا $date';
  }

  @override
  String get communityInvalidHandle => 'نام کاربری معتبری وارد کنید.';

  @override
  String get communityHandleTaken => 'این نام کاربری قبلاً گرفته شده است.';

  @override
  String get communityInvalidGroupMember =>
      'فقط دانشجویان می‌توانند عضو گروه‌های دانشجویی شوند.';

  @override
  String get communityRejoinDenied =>
      'این حساب نمی‌تواند دوباره به گروه یا کانال بپیوندد.';

  @override
  String get communityMissing => 'این گروه یا کانال دیگر در دسترس نیست.';

  @override
  String get communityInviteInvalid =>
      'این دعوت‌نامه نامعتبر یا منقضی شده است.';

  @override
  String get communityUserMissing => 'کاربری با این نام کاربری پیدا نشد.';

  @override
  String get communityAlreadyMember => 'این کاربر از قبل عضو است.';

  @override
  String get communityOwnerCannotLeave =>
      'پیش از خروج، مالکیت را واگذار کنید یا گروه یا کانال را حذف کنید.';

  @override
  String get communityMemberMissing => 'این شخص دیگر عضو نیست.';

  @override
  String get communityInvalidMemberRole =>
      'این نقش برای این گروه یا کانال تعریف نشده است.';

  @override
  String get communityDmUnavailable =>
      'این اقدام در گفت‌وگوی خصوصی در دسترس نیست.';

  @override
  String communityOfficialDescription(String name) {
    return 'کانال رسمی $name';
  }

  @override
  String get mediaInvalidSize =>
      'پرونده‌ای غیرخالی با حجم حداکثر ۲۵ مگابایت انتخاب کنید.';

  @override
  String get mediaUnsupportedType =>
      'پرونده‌ای با قالب پشتیبانی‌شده انتخاب کنید.';

  @override
  String get mediaInvalidContent =>
      'محتوای پرونده با قالب آن سازگار نیست. پروندهٔ دیگری انتخاب کنید.';

  @override
  String get chatDemoStudy => 'گروه مطالعهٔ الگوریتم‌ها';

  @override
  String get chatDemoProfessor => 'استاد رحیمی · ساختمان داده‌ها';

  @override
  String get chatDemoSara => 'سارا احمدی';

  @override
  String get chatDemoStudyOne =>
      'کسی می‌خواهد امروز برنامه‌نویسی پویا را مرور کنیم؟';

  @override
  String get chatDemoStudyTwo => 'بله، بعد از کلاس ساعت ۲ برای من مناسب است.';

  @override
  String get chatDemoStudyThree => 'مجموعهٔ تمرین‌ها را بارگذاری کردم.';

  @override
  String get chatDemoProfessorOne => 'اسلایدهای هفتهٔ ششم در دسترس هستند.';

  @override
  String get chatDemoProfessorTwo => 'ساعت پاسخ‌گویی به ۱۴:۳۰ تغییر کرد.';

  @override
  String get chatDemoSaraPreview => 'در کتابخانه می‌بینمت.';
}
