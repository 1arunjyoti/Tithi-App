// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Sanskrit (`sa`).
class AppLocalizationsSa extends AppLocalizations {
  AppLocalizationsSa([String locale = 'sa']) : super(locale);

  @override
  String get appTitle => 'तिथिः';

  @override
  String get exportFestivalsJson => 'उत्सवान् निर्यातयतु (JSON)';

  @override
  String get exportFestivalsSubtitle =>
      'सर्वान् उत्सवान् पञ्चाङ्गविवरणैः सह सञ्चिकायां संरक्षयतु';

  @override
  String get exportFestivals => 'उत्सवान् निर्यातयतु';

  @override
  String get exportFestivalsSubtitleYear =>
      'चिते वर्षे प्रत्येकस्य उत्सवस्य प्रथमः आविर्भावः';

  @override
  String get exportFestivalsCalendar => 'गूगल-कैलण्डरे निर्यातयतु (.ics)';

  @override
  String get exportFestivalsCalendarSubtitle =>
      'उत्सवानां तिथयः कैलण्डरसञ्चिकायां संरक्षयतु याम् आयातयितुं शक्नोति';

  @override
  String get exportJsonYearSheetSubtitle =>
      'एकं वर्षं चिनुत। ततः JSON-सञ्चिकायाः संरक्षणस्थानं चिनोष्यति।';

  @override
  String get exportCalendarYearSheetSubtitle =>
      'एकं वर्षं चिनुत। ततः गूगल-कैलण्डराय .ics-सञ्चिकायाः संरक्षणस्थानं चिनोष्यति।';

  @override
  String exportYearAction(String year) {
    return '$year निर्यातयतु';
  }

  @override
  String festivalCalendarShareSubject(String year) {
    return 'Tithi-उत्सवाः $year (Calendar)';
  }

  @override
  String festivalCalendarShareText(String year) {
    return '$year वर्षस्य Tithi-उत्सवानां तिथयः गूगल-कैलण्डरे आयातयतु (.ics)';
  }

  @override
  String festivalsExportedToCalendar(int count, String year) {
    return '$year वर्षस्य $count उत्सवाः कैलण्डरे निर्यातिताः।';
  }

  @override
  String get vedaCalendar => 'वैदिकं पञ्चाङ्गम्';

  @override
  String get settings => 'संस्थापनम्';

  @override
  String get appearance => 'प्रदर्शनम्';

  @override
  String get preferences => 'प्राधान्यानि';

  @override
  String get calendar => 'पञ्चाङ्गम्';

  @override
  String get dataStorage => 'दत्तांशसंग्रहणम्';

  @override
  String get accessibility => 'सुगम्यता';

  @override
  String get about => 'परिचयः';

  @override
  String get themeAuto => 'स्वचालितम्';

  @override
  String get themeShukla => 'शुक्लः';

  @override
  String get themeDark => 'अन्धकारः';

  @override
  String get themeKrishna => 'कृष्णः';

  @override
  String get dailyNotifications => 'दैनिकसूचनाः';

  @override
  String get notificationScheduled => 'दैनिकं निर्धारितम्';

  @override
  String get getNotifiedTithiDaily => 'प्रतिदिनं तिथिसूचनां लभध्वम्';

  @override
  String get notificationTime => 'सूचनासमयः';

  @override
  String get autoLocation => 'स्वचालितस्थानम्';

  @override
  String get useGpsForTithi => 'सटीकतिथिगणनायै GPS उपयुज्यताम्';

  @override
  String usingLocation(String cityName) {
    return 'उपयोगः: $cityName';
  }

  @override
  String get fetchingLocation => 'स्थानं प्राप्यते...';

  @override
  String get locationUnavailable => 'स्थानम् अनुपलब्धम्';

  @override
  String get homeLocation => 'गृहस्थानम्';

  @override
  String get notSet => 'न निर्धारितम्';

  @override
  String get setHomeLocation => 'गृहस्थानं निर्धारयतु';

  @override
  String get dragMapToPin => 'गृहे पिनं स्थापयितुं मानचित्रं कर्षतु';

  @override
  String get setThisLocation => 'एतत् स्थानं निर्धारयतु';

  @override
  String homeLocationSetTo(String address) {
    return 'गृहस्थानं $address इत्यत्र निर्धारितम्';
  }

  @override
  String errorSettingLocation(String error) {
    return 'स्थाननिर्धारणे त्रुटिः: $error';
  }

  @override
  String get searchLocationHint => 'नगरं वा क्षेत्रं अन्विष्यताम्';

  @override
  String get noLocationsFound => 'स्थानं न प्राप्तम्';

  @override
  String get searchFailed =>
      'अन्वेषणं विफलम्। सन्धानं परीक्षतां पुनः प्रयततां च।';

  @override
  String get searchRateLimited =>
      'अत्यधिकानि अन्वेषणानि। क्षणानन्तरं पुनः प्रयतताम्।';

  @override
  String get clearSearch => 'अन्वेषणं शोधयतु';

  @override
  String get locationPermissionNeeded =>
      'वर्तमानस्थानस्य उपयोगाय स्थानानुज्ञा आवश्यकी।';

  @override
  String get couldNotGetCurrentLocation =>
      'वर्तमानस्थानं प्राप्तुं न शक्यम्। पुनः प्रयतताम्।';

  @override
  String get startOfWeek => 'सप्ताहारम्भः';

  @override
  String get sunday => 'रविवासरः';

  @override
  String get monday => 'सोमवासरः';

  @override
  String get primaryView => 'प्राथमिकदृश्यम्';

  @override
  String get tithi => 'तिथिः';

  @override
  String get tithiPratipada => 'प्रतिपदा';

  @override
  String get tithiDwitiya => 'द्वितीया';

  @override
  String get tithiTritiya => 'तृतीया';

  @override
  String get tithiChaturthi => 'चतुर्थी';

  @override
  String get tithiPanchami => 'पञ्चमी';

  @override
  String get tithiShashthi => 'षष्ठी';

  @override
  String get tithiSaptami => 'सप्तमी';

  @override
  String get tithiAshtami => 'अष्टमी';

  @override
  String get tithiNavami => 'नवमी';

  @override
  String get tithiDashami => 'दशमी';

  @override
  String get tithiEkadashi => 'एकादशी';

  @override
  String get tithiDwadashi => 'द्वादशी';

  @override
  String get tithiTrayodashi => 'त्रयोदशी';

  @override
  String get tithiChaturdashi => 'चतुर्दशी';

  @override
  String get tithiPurnima => 'पूर्णिमा';

  @override
  String get tithiAmavasya => 'अमावस्या';

  @override
  String get tithiUnknown => 'अज्ञातम्';

  @override
  String get festival => 'उत्सवः';

  @override
  String get moon => 'चन्द्रः';

  @override
  String get primaryCalendar => 'प्राथमिकपञ्चाङ्गम्';

  @override
  String get secondaryCalendar => 'द्वितीयपञ्चाङ्गम्';

  @override
  String get selectPrimaryCalendar => 'प्राथमिकपञ्चाङ्गं चिनुतु';

  @override
  String get selectSecondaryCalendar => 'द्वितीयपञ्चाङ्गं चिनुतु';

  @override
  String get clearLocationCache => 'स्थानसंचयं शोधयतु';

  @override
  String get locationCacheCleared => 'स्थानसंचयः शोधितः';

  @override
  String get resetAppSettings => 'अनुप्रयोगसंस्थापनं पुनःस्थापयतु';

  @override
  String get resetSettingsTitle => 'संस्थापनं पुनःस्थापयतु?';

  @override
  String get resetSettingsMessage =>
      'एतेन सर्वाणि प्राधान्यानि दत्तांशाश्च मूलस्थितौ पुनःस्थाप्यन्ते। इदं पूर्ववत् कर्तुं न शक्यते।';

  @override
  String get cancel => 'रद्दं करोतु';

  @override
  String get reset => 'पुनःस्थापयतु';

  @override
  String get appResetComplete => 'अनुप्रयोगपुनःस्थापनं सम्पूर्णम्';

  @override
  String get reduceMotion => 'गतिं न्यूनीकरोतु';

  @override
  String get disableAnimations => 'चलच्चित्राणि प्रभावाश्च निष्क्रियाणि करोतु';

  @override
  String get hapticFeedback => 'स्पर्शप्रतिक्रिया';

  @override
  String get vibrateOnTouch => 'स्पर्शे कम्पनम्';

  @override
  String get highContrast => 'उच्चविपर्ययः';

  @override
  String get solidBackgrounds => 'उत्तमपठनीयतायै दृढपृष्ठभूमिः';

  @override
  String get largeText => 'बृहत्पाठ्यम्';

  @override
  String get increaseTextSize => 'पाठ्यस्य आकारं सर्वत्र वर्धयतु';

  @override
  String get language => 'भाषा';

  @override
  String get selectLanguage => 'भाषां चिनुतु';

  @override
  String get systemDefault => 'यन्त्रमूलम्';

  @override
  String get privacyPolicy => 'गोपनीयतानीतिः';

  @override
  String get madeWithLove => 'सनातनधर्माय ❤️ निर्मितम्';

  @override
  String get shareApp => 'अनुप्रयोगं सम्प्रेषयतु';

  @override
  String get shareAppMessage =>
      'तिथिः - वैदिकपञ्चाङ्गानुप्रयोगं पश्यन्तु! अधुना अवतारयतु: https://tithiapp.netlify.app/';

  @override
  String get rateUs => 'मूल्याङ्कनं करोतु';

  @override
  String get aboutApp => 'परिचयः';

  @override
  String get calendarView => 'पञ्चाङ्गदृश्यम्';

  @override
  String get scheduleView => 'अनुसूचिदृश्यम्';

  @override
  String get switchToCalendar => 'मासिकपञ्चाङ्गं गच्छतु';

  @override
  String get switchToSchedule => 'कार्यक्रमसूचिं गच्छतु';

  @override
  String versionText(String version) {
    return 'संस्करणम् $version';
  }

  @override
  String get events => 'कार्यक्रमाः';

  @override
  String get festivalsAndEvents => 'उत्सवाः कार्यक्रमाश्च';

  @override
  String get noFestivalsOnThisDay => 'अस्मिन् दिने उत्सवो नास्ति';

  @override
  String get todaysFestival => 'अद्यतनोत्सवः';

  @override
  String get noFestivalsToday => 'तिथिः • अद्य उत्सवो नास्ति';

  @override
  String errorLoadingPanchang(String error) {
    return 'पञ्चाङ्गप्रापणे त्रुटिः: $error';
  }

  @override
  String get panchangDetails => 'पञ्चाङ्गविवरणम्';

  @override
  String get festivalsOnThisDay => 'अस्मिन् दिने उत्सवाः';

  @override
  String get viewFullPanchang => 'पूर्णं पञ्चाङ्गं पश्यतु';

  @override
  String get paksha => 'पक्षः';

  @override
  String pakshaWithName(String paksha) {
    return '$paksha पक्षः';
  }

  @override
  String get waxing => 'शुक्लः';

  @override
  String get waning => 'कृष्णः';

  @override
  String get waxingMoonPhase => 'शुक्लपक्षः - वर्धमानचन्द्रः';

  @override
  String get waningMoonPhase => 'कृष्णपक्षः - क्षीयमाणचन्द्रः';

  @override
  String get category => 'वर्गः';

  @override
  String get general => 'सामान्यम्';

  @override
  String get ritualsAndPractices => 'विधयः साधनाश्च';

  @override
  String get locationAccess => 'स्थानप्राप्तिः';

  @override
  String get enableLocation => 'स्थानं सक्रियं करोतु';

  @override
  String get skip => 'त्यजतु';

  @override
  String get locationAccessDescription =>
      'तिथिः भवतः नगराय सटीकपञ्चाङ्गदत्तांशं गणयितुं स्थानम् उपयुङ्क्ते।';

  @override
  String get locationAccessBenefits =>
      '• अधिकसटीकतिथिगणना\n• स्थानविशिष्टचन्द्रोदयसूर्यास्तसमयाः\n• भवतः स्थानदत्तांशः भवतः यन्त्रे एव तिष्ठति';

  @override
  String get locationDisabled => 'स्थानं निष्क्रियम्';

  @override
  String get locationDisabledMessage =>
      'स्थानं निष्क्रियम्। भवतः नगराधारितं अधिकसटीकपञ्चाङ्गगणनायै एनं सक्रियं करोतु।';

  @override
  String get notNow => 'अधुना न';

  @override
  String get enable => 'सक्रियं करोतु';

  @override
  String get pleaseEnableLocationServices =>
      'कृपया भवतः यन्त्रे स्थानसेवाः सक्रियाः करोतु';

  @override
  String get locationPermissionDenied =>
      'स्थानानुज्ञा निराकृता। मूलस्थानम् उपयुज्यते।';

  @override
  String get locationEnabledSuccess => 'स्थानं सफलतया सक्रियम्!';

  @override
  String get refreshLocation => 'स्थानं नवीकरोतु';

  @override
  String get goToToday => 'अद्य गच्छतु';

  @override
  String get initializing => 'प्रारम्भ्यते...';

  @override
  String get privacyYourDataStays => 'भवतः दत्तांशः भवता सह तिष्ठति';

  @override
  String get privacyYourDataDesc =>
      'तिथिः गोपनीयताप्रथम-जालरहितप्रथम वास्तुकलया निर्मिता। सर्वाणि ज्योतिर्गणनानि, पञ्चाङ्गनिर्माणं, कार्यक्रमप्रक्रियाश्च साक्षात् भवतः यन्त्रे एव भवन्ति, तथा च अनुप्रयोगः जालं विना अपि कार्यं करोति। वयं भवतः व्यक्तिगतदत्तांशं कस्मिन्नपि बाह्यसेवके न संगृह्णीमः, न सञ्चयामः, न च प्रेषयामः।';

  @override
  String get privacyLocationUsage => 'स्थानोपयोगः';

  @override
  String get privacyLocationDesc =>
      'वयं केवलं सटीकतिथि-नक्षत्र-सूर्योदयसूर्यास्तसमयगणनायै भवतः स्थानप्राप्तेः निवेदनं कुर्मः, या भवतः विशिष्टभौगोलिकनिर्देशाङ्केषु अवलम्बते। भवतः स्थानदत्तांशः अनुप्रयोगेण स्थानीयरूपेण एव संसाध्यते — तृतीयपक्षेभ्यः न प्रेष्यते, न च अस्माकं सेवकेषु सञ्चीयते।';

  @override
  String get privacyOffline => 'जालरहितकार्यक्षमता';

  @override
  String get privacyOfflineDesc =>
      'अनुप्रयोगः पूर्णतया जालं विना अपि कार्यं करोति। उच्चसटीकग्रहगणनायै आवश्यकः स्विस्-एफेमेरिस्-दत्तांशः अनुप्रयोगे एव अन्तर्निहितः अस्ति।';

  @override
  String get privacyOpenSource => 'मुक्तस्रोतपारदर्शिता';

  @override
  String get privacyOpenSourceDesc =>
      'तिथिः मुक्तस्रोतप्रकल्पः। अस्माकं कूटः परीक्षणाय सार्वजनिकरूपेण उपलब्धः, येन अस्माकं गोपनीयताप्रतिज्ञाः प्रमाणितपारदर्शितया पुष्टाः भवन्ति। यद् दृश्यते तदेव लभ्यते।';

  @override
  String get lastUpdated => 'अन्तिमं नवीकृतम्: अक्टोबर २०२६';

  @override
  String get applicationLegalese =>
      '© २०२५ तिथिः प्रकल्पः\nसनातनधर्माय ❤️ निर्मितम्';

  @override
  String get timezoneDataCredit =>
      'समयक्षेत्रसीमाः: © OpenStreetMap योगदानकर्तारः (ODbL), Timezone Boundary Builder द्वारा निर्मिताः।';

  @override
  String get moonPhases => 'चन्द्रकलाः';

  @override
  String get nextPurnima => 'अग्रिमा पूर्णिमा';

  @override
  String get nextAmavasya => 'अग्रिमा अमावस्या';

  @override
  String get purnima => 'पूर्णिमा';

  @override
  String get amavasya => 'अमावस्या';

  @override
  String get fullMoon => 'पूर्णचन्द्रः';

  @override
  String get newMoon => 'नवचन्द्रः';

  @override
  String get noUpcomingDates => 'आगामिदिनाङ्काः न प्राप्ताः';

  @override
  String get errorLoadingData => 'दत्तांशप्रापणे त्रुटिः';

  @override
  String get retry => 'पुनः प्रयततु';

  @override
  String get astronomy => 'खगोलविज्ञानम्';

  @override
  String get solarSystem => 'सौरमण्डलम्';

  @override
  String get planetPositions => 'ग्रहस्थितयः';

  @override
  String get selectDate => 'दिनाङ्कं चिनुतु';

  @override
  String get retrograde => 'वक्री';

  @override
  String get zodiacSign => 'राशिः';

  @override
  String get degree => 'अंशः';

  @override
  String get longitude => 'रेखांशः';

  @override
  String get eclipses => 'ग्रहणानि';

  @override
  String get solarEclipses => 'सूर्यग्रहणानि';

  @override
  String get lunarEclipses => 'चन्द्रग्रहणानि';

  @override
  String get maxEclipse => 'परमग्रहणम्';

  @override
  String get visibleFromYourLocation => 'भवतः स्थानात् दृश्यम्';

  @override
  String get notVisibleFromYourLocation => 'भवतः स्थानात् अदृश्यम्';

  @override
  String get partialBegins => 'आंशिकचरणम् आरभ्यते';

  @override
  String get partialEnds => 'आंशिकचरणम् समाप्यते';

  @override
  String get totalityBegins => 'पूर्णताचरणम् आरभ्यते';

  @override
  String get totalityEnds => 'पूर्णताचरणम् समाप्यते';

  @override
  String get duration => 'अवधिः';

  @override
  String get date => 'दिनाङ्कः';

  @override
  String get days => 'दिनानि';

  @override
  String get today => 'अद्य';

  @override
  String illuminatedPercent(String percent) {
    return '$percent% प्रकाशितम्';
  }

  @override
  String get nextTithi => 'अग्रिमा तिथिः';

  @override
  String atTime(String time) {
    return '$time समये';
  }

  @override
  String get yesterday => 'ह्यः';

  @override
  String get tomorrow => 'श्वः';

  @override
  String daysFromNow(int days) {
    return '$days दिनानि';
  }

  @override
  String get now => 'अधुना!';

  @override
  String get currentMoonPhase => 'वर्तमानचन्द्रकलादर्शनम्';

  @override
  String get mapPinLocation => 'मानचित्रपिनस्थानम्';

  @override
  String get nearbyTemples => 'समीपवर्तिनः देवालयाः';

  @override
  String get searchHere => 'अत्र अन्वेषयतु';

  @override
  String get loadMore => 'अधिकं आनयतु';

  @override
  String get templeMarker => 'देवालयचिह्नम्';

  @override
  String kmAway(String distance) {
    return '$distance कि.मी. दूरम्';
  }

  @override
  String get nearby => 'समीपे';

  @override
  String get getDirections => 'दिशानिर्देशः प्राप्यताम्';

  @override
  String get couldNotOpenMaps => 'मानचित्रं न उद्घाटितम्';

  @override
  String errorLaunchingMaps(String error) {
    return 'मानचित्रप्रारम्भे त्रुटिः: $error';
  }

  @override
  String get templeSearchFailed => 'समीपदेवालयाः न प्राप्ताः। पुनः प्रयतध्वम्।';

  @override
  String get yourLocation => 'भवतः स्थानम्';

  @override
  String get newIntention => 'नवसङ्कल्पः';

  @override
  String get whatIsYourSankalpa => 'भवतः सङ्कल्पः कः?';

  @override
  String get intentionTitle => 'सङ्कल्पशीर्षकम्';

  @override
  String get intentionTitleHint => 'उदाहरणम्: गायत्रीमन्त्रं १०८ वारं जप';

  @override
  String get pleaseEnterTitle => 'कृपया शीर्षकं प्रविशतु';

  @override
  String get descriptionOptional => 'विवरणम् (वैकल्पिकम्)';

  @override
  String get descriptionHint => 'विशेषविवरणं वा मन्त्रपाठं योजयतु...';

  @override
  String get durationDays => 'अवधिः (दिनानि)';

  @override
  String daysCount(int count) {
    return '$count दिनानि';
  }

  @override
  String get custom => 'इच्छानुसारम्';

  @override
  String get customDays => 'इच्छानुसारदिनानि';

  @override
  String get dailyReminderTime => 'दैनिकस्मरणकालः';

  @override
  String get createSankalpa => 'सङ्कल्पं निर्मीयताम्';

  @override
  String get save => 'संरक्षयतु';

  @override
  String get sankalpaCreatedSuccessfully => 'सङ्कल्पः सफलतया निर्मितः!';

  @override
  String failedToSaveSankalpa(String error) {
    return 'सङ्कल्पसञ्चयने विफलम्: $error';
  }

  @override
  String get mySankalpas => 'मम सङ्कल्पाः';

  @override
  String get active => 'सक्रियः';

  @override
  String get completed => 'सम्पन्नः';

  @override
  String get noCompletedIntentionsYet =>
      'अद्यावधि कश्चित् सम्पन्नसङ्कल्पः नास्ति';

  @override
  String get startNewSpiritualJourney => 'नवाम् आध्यात्मिकयात्रां प्रारभध्वम्';

  @override
  String get deleteSankalpa => 'सङ्कल्पं अपसारयेत्?';

  @override
  String get deleteSankalpaMessage => 'एषा क्रिया प्रत्यावर्तनीया नास्ति।';

  @override
  String get delete => 'अपसारयतु';

  @override
  String get markCompleteIncomplete => 'सम्पन्न/असम्पन्न चिनुतु';

  @override
  String dayOf(int current, int total) {
    return 'दिनम् $current / $total';
  }

  @override
  String get doneForToday => 'अद्य कृतम्';

  @override
  String get markTodayAsDone => 'अद्य सम्पन्नं चिनुतु';

  @override
  String reminderAt(String time) {
    return 'स्मारणम्: $time';
  }

  @override
  String completedOn(String date) {
    return 'सम्पन्नम्: $date';
  }

  @override
  String errorMessage(String error) {
    return 'त्रुटिः: $error';
  }

  @override
  String get sunrise => 'सूर्योदयः';

  @override
  String get sunset => 'सूर्यास्तः';

  @override
  String get moonrise => 'चन्द्रोदयः';

  @override
  String get moonset => 'चन्द्रास्तः';

  @override
  String daylightDuration(int hours, int minutes) {
    return 'दिवालोकः: $hoursघ $minutesमि';
  }

  @override
  String get searchFestivals => 'उत्सवान् अन्विष्यताम्';

  @override
  String get permissionRequired => 'अनुमतिः अपेक्षिता';

  @override
  String get locationPermissionPermanentlyDenied =>
      'स्थानानुमतिः स्थायिरूपेण निषिद्धा। कृपया तन्त्रसंस्थापनेषु तां समर्थयतु।';

  @override
  String get openSettings => 'संस्थापनं उद्घाटयतु';

  @override
  String get selectMonth => 'मासः चयन्यताम्';

  @override
  String get recenterMap => 'मानचित्रं पुनः केन्द्रीकरोतु';

  @override
  String get zoomIn => 'विस्तारयतु';

  @override
  String get zoomOut => 'संकोचयतु';

  @override
  String get back30Days => '३० दिनानि पश्चात्';

  @override
  String get back1Day => '१ दिनं पश्चात्';

  @override
  String get forward1Day => '१ दिनं अग्रे';

  @override
  String get forward30Days => '३० दिनानि अग्रे';

  @override
  String get playAnimation => 'चलच्चित्रं चालयतु';

  @override
  String get pauseAnimation => 'चलच्चित्रं स्थगयतु';

  @override
  String get speedLabel => 'वेगः';

  @override
  String get heliocentric => 'सौरकेन्द्रितम्';

  @override
  String get geocentric => 'भूकेन्द्रितम्';

  @override
  String get distance => 'दूरता';

  @override
  String get orbit => 'कक्षा';

  @override
  String get festivalCountdowns => 'उत्सवकाउंटडाउन';

  @override
  String get addCountdown => 'काउंटडाउनं योजयतु';

  @override
  String get countdownHeading => 'उत्सवकाउंटडाउन';

  @override
  String get zeroDays => '०';

  @override
  String daysRemaining(Object days) {
    return '$days दिनानि शेषाणि';
  }

  @override
  String get removeFromHomeScreen => 'मुख्यपटलात् अपसारयतु';

  @override
  String get removeCountdown => 'काउंटडाउनं अपसारयतु';

  @override
  String get countdownRemoved => 'काउंटडाउनः अपसारितः';

  @override
  String get searchFestivalName => 'उत्सवनाम अन्विष्यताम्';

  @override
  String get noFestivalsFound => 'उत्सवाः न प्राप्ताः';

  @override
  String get noCountdownsYet => 'अद्यावधि काउंटडाउनः नास्ति';

  @override
  String get allFestivals => 'सर्वे उत्सवाः';

  @override
  String get previousYear => 'पूर्ववर्षम्';

  @override
  String get nextYear => 'अग्रिमवर्षम्';

  @override
  String get navToday => 'अद्य';

  @override
  String get navFestivals => 'उत्सवाः';

  @override
  String get navCountdowns => 'काउंटडाउन';

  @override
  String get festivalFilterAll => 'सर्वे';

  @override
  String get festivalFilterMajor => 'प्रमुख';

  @override
  String get festivalFilterVrat => 'व्रतम्';

  @override
  String get festivalFilterRecurring => 'पुनरावर्ती';

  @override
  String get festivalFilterFeatured => 'विशेषः';

  @override
  String get festivalFilterTitle => 'उत्सवचयनम्';

  @override
  String get festivalFilterSubtitle => 'वर्ष-वर्ग-क्षेत्रैः सूचीं सङ्कोचयत';

  @override
  String get festivalFilterRegion => 'क्षेत्रम्';

  @override
  String get festivalFilterAllRegions => 'सर्वे क्षेत्राः';

  @override
  String get searchFestivalsHint => 'उत्सवान् अन्विष्यताम्';

  @override
  String get closeFestivalSearch => 'अन्वेषणं बन्द कुरु';

  @override
  String get couldNotLoadFestivals =>
      'उत्सवाः न लब्धाः। कृपया पुनः प्रयतध्वम्।';

  @override
  String get oopsSomethingWentWrong => 'अरे! कश्चित् दोषः जातः';

  @override
  String get unexpectedErrorOccurred =>
      'अप्रत्याशिता त्रुटिः जाता। कृपया पुनः प्रयतध्वम्।';

  @override
  String get somethingWentWrong => 'कश्चित् दोषः जातः';

  @override
  String get unableToOpenPrivacyPolicy =>
      'गोपनीयतानीतेः वेबसाइट् उद्घाटयितुं न शक्यते।';

  @override
  String failedToShare(String error) {
    return 'सम्प्रेषणे विफलम्: $error';
  }

  @override
  String celebratingFestivalWithTithi(String festivalName) {
    return 'तिथि-अनुप्रयोगेण सह $festivalName मनायताम्!';
  }

  @override
  String get gotIt => 'अवगतम्';

  @override
  String get add => 'योजयतु';

  @override
  String get addWidgetManually => 'विजेटं स्वहस्तेन योजयतु';

  @override
  String get widgetPinRequested =>
      'विजेट्पिनं निवेदितम् — मुख्यपटले पुष्टिं करोतु';

  @override
  String get couldNotPinWidget =>
      'विजेटं पिनं कर्तुं न शक्यते। स्वहस्तेन योजयितुं प्रयतध्वम्: दीर्घस्पर्शः → विजेट्स् → तिथिः';

  @override
  String get infoTooltip => 'विवरणम्';

  @override
  String get dismissTooltip => 'उपेक्षतु';

  @override
  String get findingNextOccurrence => 'अग्रिमा घटना अन्विष्यते...';

  @override
  String get goToNextOccurrence => 'अग्रिमां घटनां गच्छतु';

  @override
  String get couldNotFindUpcomingOccurrence =>
      'वर्षाभ्यन्तरे आगामिकी घटना न प्राप्ता।';

  @override
  String get noFestivalsToExport => 'निर्यातयितुं कश्चित् उत्सवः नास्ति';

  @override
  String exportingYear(String year) {
    return '$year निर्यात्यते';
  }

  @override
  String festivalsExportedProgress(int done, int total) {
    return '$done / $total उत्सवाः';
  }

  @override
  String get exportCancelled => 'निर्यातः निरस्तः';

  @override
  String get couldNotSaveExportFile => 'निर्यातसञ्चिकां संरक्षयितुं न शक्यते';

  @override
  String get saved => 'संरक्षितम्';

  @override
  String festivalsExportedForYear(int count, String year) {
    return '$year कृते $count उत्सवाः निर्यातिताः।';
  }

  @override
  String get done => 'सम्पन्नम्';

  @override
  String get share => 'सम्प्रेषयतु';

  @override
  String exportFailed(String error) {
    return 'निर्याते विफलम्: $error';
  }

  @override
  String saveFestivalsYear(String year) {
    return 'उत्सवान् संरक्षयतु $year';
  }

  @override
  String get aboutBuiltForDailyPractice => 'दैनिकसाधनायै निर्मितम्';

  @override
  String get aboutDailyPracticeDescription =>
      'तिथिः पारम्परिकपञ्चाङ्गज्ञानं आधुनिकस्पष्टतया सह मिश्रयति, येन भवतः अनुष्ठानानि व्रतानि च समये सुकराणि तिष्ठन्ति।';

  @override
  String get aboutWhatsInside => 'अस्मिन् किमस्ति';

  @override
  String get aboutFeaturesDescription =>
      'शुद्धा तिथिनक्षत्रगणना, उत्सवकाउंटडाउनम्, स्थानीयः सूर्योदयः सूर्यास्तः च, शान्ता दैनिकी प्रेरणा च।';

  @override
  String get detailedPrivacyPolicy => 'विस्तृता गोपनीयतानीतिः';

  @override
  String get readFullPrivacyPolicy =>
      'सम्पूर्णां नीतिम् अस्माकं जालस्थले पठध्वम्';

  @override
  String get aboutTagline => 'आधुनिकजीवनाय वैदिकं पञ्चाङ्गम्';

  @override
  String get themePurple => 'नीललोहितः';

  @override
  String get notificationPermissionDenied =>
      'सूचनानुमतिः निषिद्धा। कृपया तां तन्त्रसंस्थापनेषु समर्थयतु।';

  @override
  String notificationToggleFailed(String state, String error) {
    String _temp0 = intl.Intl.selectLogic(state, {
      'on': 'प्रचालिताः',
      'other': 'निष्क्रियाः',
    });
    return 'सूचनाः $_temp0 कर्तुं न शक्यन्ते ($error)। कृपया पुनः प्रयतध्वम्।';
  }

  @override
  String get dailyShloka => 'दैनिकः श्लोकः';

  @override
  String get dailyShlokaSubtitle =>
      'प्रतिदिनम् एकः आध्यात्मिकः श्लोकः लभ्यताम्';

  @override
  String dailyShlokaToggleFailed(String state, String error) {
    String _temp0 = intl.Intl.selectLogic(state, {
      'on': 'प्रचालितः',
      'other': 'निष्क्रियः',
    });
    return 'दैनिकश्लोकः $_temp0 कर्तुं न शक्यते ($error)। कृपया पुनः प्रयतध्वम्।';
  }

  @override
  String get festivalReminders => 'उत्सवस्मारकाः';

  @override
  String get festivalRemindersSubtitle =>
      'केवलम् उत्सवेभ्यः सूचनाः, तस्मिन् दिने अथवा पूर्वम्';

  @override
  String festivalRemindersToggleFailed(String state, String error) {
    String _temp0 = intl.Intl.selectLogic(state, {
      'on': 'प्रचालिताः',
      'other': 'निष्क्रियाः',
    });
    return 'उत्सवस्मारकाः $_temp0 कर्तुं न शक्यन्ते ($error)। कृपया पुनः प्रयतध्वम्।';
  }

  @override
  String get festivalReminderTime => 'उत्सवस्मारकसमयः';

  @override
  String notificationTimeUpdateFailed(String error) {
    return 'सूचनासमयः न परिवर्तितः ($error)। कृपया पुनः प्रयतध्वम्।';
  }

  @override
  String get festivalReminderDayBefore => 'एकदिनपूर्वम्';

  @override
  String get festivalReminderBoth => 'उभौ';

  @override
  String get festivalReminderOnDay => 'तस्मिन् दिने';

  @override
  String reminderTimeUpdateFailed(String error) {
    return 'स्मारकसमयः न परिवर्तितः ($error)। कृपया पुनः प्रयतध्वम्।';
  }

  @override
  String get hinduMonthSystem => 'हिन्दूमासप्रणालिः';

  @override
  String get hinduMonthSystemSubtitle =>
      'कृष्णपक्षे मासानां नामकरणं कथं भवेत् तत् चिनुतु';

  @override
  String get panchangSchool => 'पञ्जिकाप्रणालिः';

  @override
  String get panchangSchoolSubtitle =>
      'प्रत्येकस्य तिथेः नक्षत्रस्य उत्सवदिनाङ्कस्य च गणनाप्रणालिं चिनुतु';

  @override
  String get festivalRegion => 'उत्सवक्षेत्रम्';

  @override
  String get festivalRegionSubtitle =>
      'एकस्मिन् दिने अनेके उत्सवाः भवेयुः चेत् कस्य क्षेत्रस्य उत्सवाः प्रथमं दृश्येयुः इति चिनुतु';

  @override
  String get festivalRegionAll => 'समग्रभारतम्';

  @override
  String get festivalRegionAllDescription =>
      'सर्वेषाम् उत्सवानां पूर्वनिर्धारितं क्रमं रक्षतु';

  @override
  String get festivalRegionNorth => 'उत्तरभारतम्';

  @override
  String get festivalRegionNorthDescription =>
      'समानतिथिषु उत्तरभारतीयाः उत्सवाः प्रथमं दर्श्यन्ताम्';

  @override
  String get festivalRegionSouth => 'दक्षिणभारतम्';

  @override
  String get festivalRegionSouthDescription =>
      'समानतिथिषु दक्षिणभारतीयाः उत्सवाः प्रथमं दर्श्यन्ताम्';

  @override
  String get festivalRegionEast => 'पूर्वभारतम्';

  @override
  String get festivalRegionEastDescription =>
      'समानतिथिषु पूर्वभारतीयाः उत्सवाः प्रथमं दर्श्यन्ताम्';

  @override
  String get festivalRegionWest => 'पश्चिमभारतम्';

  @override
  String get festivalRegionWestDescription =>
      'समानतिथिषु पश्चिमभारतीयाः उत्सवाः प्रथमं दर्श्यन्ताम्';

  @override
  String get festivalRegionCentral => 'मध्यभारतम्';

  @override
  String get festivalRegionCentralDescription =>
      'समानतिथिषु मध्यभारतीयाः उत्सवाः प्रथमं दर्श्यन्ताम्';

  @override
  String get festivalRegionNortheast => 'ईशान्यभारतम्';

  @override
  String get festivalRegionNortheastDescription =>
      'समानतिथिषु ईशान्यभारतीयाः उत्सवाः प्रथमं दर्श्यन्ताम्';

  @override
  String get hinduYearEra => 'हिन्दूवर्षसंवत्';

  @override
  String get hinduYearEraSubtitle => 'वर्षप्रदर्शनाय पञ्चाङ्गसंवत् चिनुतु';

  @override
  String get tithiDisplay => 'तिथिप्रदर्शनम्';

  @override
  String get tithiDisplayPakshaRange => 'पक्षः (१-१५)';

  @override
  String get tithiDisplaySubtitle => 'पञ्चाङ्गे तिथयः कथं गण्यन्ते तत् चिनुतु';

  @override
  String get tithiDisplayPakshaBased => 'पक्षाधारितम्';

  @override
  String get tithiDisplayPakshaDescription =>
      'प्रत्येकस्मै पक्षाय पृथक् १-१५ दर्शयतु';

  @override
  String get tithiDisplayContinuousDescription => 'अविच्छिन्नम् १-३० दर्शयतु';

  @override
  String festivalExportShareSubject(String year) {
    return 'तिथिः उत्सवाः $year';
  }

  @override
  String festivalExportShareText(String year) {
    return 'पञ्चाङ्गविवरणैः सह तिथिः उत्सवाः $year (JSON)';
  }

  @override
  String countdownAddedForFestival(String festivalName) {
    return '$festivalName इत्यस्य कृते काउंटडाउनं योजितम्';
  }

  @override
  String festivalAlreadyInCountdowns(String festivalName) {
    return '$festivalName पूर्वमेव भवतः काउंटडाउने अस्ति';
  }

  @override
  String get openStreetMapAttribution => 'OpenStreetMap योगदानकर्तारः';

  @override
  String get moonScrubHint => 'अन्वेषणाय कर्षयतु • द्विस्पर्शेन पुनःस्थाप्यते';

  @override
  String moonIllumination(String percentage) {
    return 'प्रकाशनम्: $percentage%';
  }

  @override
  String get dayUnitShort => 'दि';

  @override
  String get hourUnitShort => 'घं';

  @override
  String get minuteUnitShort => 'मि';

  @override
  String durationHoursMinutesShort(int hours, int minutes) {
    return '$hoursघं $minutesमि';
  }

  @override
  String durationMinutesShort(int minutes) {
    return '$minutesमि';
  }

  @override
  String distanceAstronomicalUnits(String distance) {
    return '$distance AU';
  }

  @override
  String orbitalPeriodDaysShort(String days) {
    return '$daysदि';
  }

  @override
  String orbitalPeriodYearsShort(String years) {
    return '$yearsव';
  }

  @override
  String get vikramSamvat => 'विक्रमसंवत्';

  @override
  String get shakaEra => 'शकसंवत्';

  @override
  String get bengaliEra => 'बङ्गसंवत्';

  @override
  String get selectYear => 'वर्षं चिनुतु';

  @override
  String get year => 'वर्षम्';

  @override
  String bengaliEraYear(int year) {
    return '$year बङ्गाब्दः';
  }

  @override
  String get monthJanuary => 'जनवरी';

  @override
  String get monthFebruary => 'फरवरी';

  @override
  String get monthMarch => 'मार्च';

  @override
  String get monthApril => 'अप्रैल';

  @override
  String get monthMay => 'मई';

  @override
  String get monthJune => 'जून';

  @override
  String get monthJuly => 'जुलाई';

  @override
  String get monthAugust => 'अगस्त';

  @override
  String get monthSeptember => 'सितम्बर';

  @override
  String get monthOctober => 'अक्टोबर';

  @override
  String get monthNovember => 'नवम्बर';

  @override
  String get monthDecember => 'दिसम्बर';

  @override
  String get weekdaySundayShort => 'रविः';

  @override
  String get weekdayMondayShort => 'सोमः';

  @override
  String get weekdayTuesdayShort => 'मङ्गलः';

  @override
  String get weekdayWednesdayShort => 'बुधः';

  @override
  String get weekdayThursdayShort => 'गुरुः';

  @override
  String get weekdayFridayShort => 'शुक्रः';

  @override
  String get weekdaySaturdayShort => 'शनिः';

  @override
  String get sharedViaTithiApp => 'तिथि-एप् माध्यमेन सम्प्रेषितम्';

  @override
  String get dailyWisdomShareMessage => 'दैनिकं ज्ञानम् — तिथि-एप्';

  @override
  String get shareAsImage => 'चित्ररूपेण सम्प्रेषयतु';

  @override
  String get verseCardPicture => 'श्लोकपत्रकस्य चित्रम्';

  @override
  String get shareAsText => 'पाठरूपेण सम्प्रेषयतु';

  @override
  String get verseWithTranslation => 'अनुवादेन सह श्लोकः';

  @override
  String get copyText => 'पाठं प्रतिलिख्यताम्';

  @override
  String get copyVerseToClipboard => 'श्लोकं क्लिप्बोर्डे प्रतिलिख्यताम्';

  @override
  String get couldNotCopyVerse => 'श्लोकः प्रतिलिखितुं न शक्यते';

  @override
  String get verseCopied => 'श्लोकः प्रतिलिखितः';

  @override
  String chosenForFestival(String festivalName) {
    return '$festivalName इत्यस्मै चितः';
  }

  @override
  String get showLess => 'अल्पं दर्शयतु';

  @override
  String get showMoreTranslations => 'अधिकान् अनुवादान् दर्शयतु';

  @override
  String get hideTranslation => 'अनुवादं गोपयतु';

  @override
  String get showTranslation => 'अनुवादं दर्शयतु';

  @override
  String get showLessTitleCase => 'अल्पं दर्शयतु';

  @override
  String get readMore => 'अधिकं पठतु';

  @override
  String tithiNameWithNumber(String tithiName, int number) {
    return '$tithiName (ति$number)';
  }

  @override
  String get masa => 'मासः';

  @override
  String get nakshatra => 'नक्षत्रम्';

  @override
  String get begins => 'आरम्भः';

  @override
  String get ends => 'समाप्तिः';

  @override
  String tithiWithNumber(int number) {
    return 'तिथिः $number';
  }

  @override
  String get fastingVrat => 'उपवासः / व्रतम्';

  @override
  String get mantra => 'मन्त्रः';

  @override
  String get timingNote => 'समयविषयका टिप्पणिः';

  @override
  String get timingNoteDescription =>
      'समयाः निर्देशाङ्काधारेण खगोलगणनया निर्धार्यन्ते, वायुमण्डलीयवक्रत्वेन, उन्नततया, गणनापद्धतिभिश्च कारणेन स्थानीयदेवालयपञ्चाङ्गेन सह कतिपयमिनट्पर्यन्तं भेदः भवेत्।';

  @override
  String get noFestivalsInNextThreeDays =>
      'उपागतेषु त्रीसु दिनेषु उत्सवः नास्ति';

  @override
  String couldNotLoadFestivalsWithError(String error) {
    return 'उत्सवाः न लब्धाः: $error';
  }

  @override
  String viewAllFestivalsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सर्वान् $count उत्सवान् पश्यतु',
      one: 'सर्वान् $count उत्सवान् पश्यतु',
    );
    return '$_temp0';
  }

  @override
  String get viewAllFestivals => 'सर्वान् उत्सवान् पश्यतु';

  @override
  String get day => 'दिनम्';

  @override
  String festivalCountdownTitle(String title) {
    return '$title काउंटडाउनः';
  }

  @override
  String festivalInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days दिनेषु',
      one: 'एकदिने',
    );
    return '$_temp0';
  }

  @override
  String get searchFestivalsVratsAndEvents =>
      'उत्सवाः व्रतानि कार्यक्रमाः च अन्विष्यन्ताम्';

  @override
  String get homeScreenWidget => 'मुख्यपटलविजेट्';

  @override
  String get homeWidgetCountdownDescription =>
      'मुख्यपटले उत्सवकाउंटडाउनं योजयतु';

  @override
  String get homeWidgetManualHint =>
      'मुख्यपटले दीर्घस्पर्शं करोतु → विजेट् → तिथिः';

  @override
  String get homeWidgetManualInstructions =>
      '१. मुख्यपटले दीर्घस्पर्शं करोतु\n२. \"विजेट्\" इत्यत्र ताड़यतु\n३. \"तिथिः\" इति अन्विष्य \"उत्सवकाउंटडाउन\" मुख्यपटलं प्रति कर्षयतु\n\nविजेट् भवतः काउंटडाउनपृष्ठस्य सर्वान् उत्सवान् दर्शयति।';

  @override
  String get unableToLoadMoonPhaseData => 'चन्द्रकलाविषयकं दत्तं न लब्धम्';

  @override
  String get countdownNow => 'अधुना';

  @override
  String countdownDaysHours(int days, int hours) {
    return '$daysदि $hoursघं';
  }

  @override
  String get selected => 'चितः';

  @override
  String moonPhaseIlluminated(String phase, String percentage) {
    return '$phase · $percentage% प्रकाशितम्';
  }

  @override
  String nextTithiAt(String tithiName, String time) {
    return 'अग्रिमा तिथिः $tithiName, समये $time';
  }

  @override
  String tithiBeginsAt(String tithiName, String time) {
    return '$tithiName आरभ्यते $time समये';
  }

  @override
  String tithiEndsAtDateTime(String tithiName, String dateTime) {
    return '$tithiName समाप्यते $dateTime';
  }

  @override
  String get udayaTithiExplanation =>
      'उदयतिथिः: सूर्योदयसमये प्रचलति तिथिः। एका लघ्वी तिथिः द्वयोः सूर्योदययोः मध्ये आरभ्य समाप्य च भवितुमर्हति — काचित् तिथिः अवमिता न स्यात् इत्यर्थं उभे तिथी उपरि दर्शिते स्तः।';

  @override
  String get beginsUppercase => 'आरम्भः';

  @override
  String get endsUppercase => 'समाप्तिः';

  @override
  String get transition => 'सङ्क्रमणम्';

  @override
  String get observanceRuleUdaya => 'सूर्योदयसमये प्रचलति तिथिः';

  @override
  String get observanceRuleMadhyahna => 'मध्याह्नसमये (मध्यदिने) प्रचलति तिथिः';

  @override
  String get observanceRuleAparahna => 'अपराह्णसमये प्रचलति तिथिः';

  @override
  String get observanceRuleNishita => 'निशितासमये (मध्यरात्रौ) प्रचलति तिथिः';

  @override
  String get observanceRulePradosha => 'प्रदोषसमये (सायंकाले) प्रचलति तिथिः';

  @override
  String get observanceRuleMoonrise => 'चन्द्रोदयसमये प्रचलति तिथिः';

  @override
  String observedOnTheDay(String rule) {
    return '$rule इति नियमानुसारं तस्मिन् दिने पर्व';
  }

  @override
  String get pujaSamay => 'पूजासमयः';

  @override
  String get sandhiJunction => 'सन्धिः';

  @override
  String get pujaWindow => 'पूजावेला';

  @override
  String pujaWindowDuration(int count, String kala) {
    return '$kala · $count घटिका';
  }

  @override
  String get paranLabel => 'पारणम् (उपवाससमाप्तिः):';

  @override
  String get paranReasonMoonrise => 'चन्द्रोदयानन्तरम्';

  @override
  String get paranReasonSunrise => 'सूर्योदयानन्तरम्';

  @override
  String paranReasonPujaKala(String kala) {
    return '$kalaपूजानन्तरम्';
  }

  @override
  String get paranReasonDwadashi => 'द्वादशीसमये';

  @override
  String get shuklaPakshaInitial => 'शु';

  @override
  String get krishnaPakshaInitial => 'कृ';

  @override
  String get tithiDisplayThirtyDays => '३० दिनानि';

  @override
  String get couldNotCreateImage => 'चित्रं निर्मातुं न शक्यते';

  @override
  String get shareVerse => 'श्लोकं सम्प्रेषयतु';

  @override
  String get previousDaysVerse => 'पूर्वदिनस्य श्लोकः';

  @override
  String get nextDaysVerse => 'आगामिदिनस्य श्लोकः';

  @override
  String get shareCard => 'पत्रकं सम्प्रेषयतु';

  @override
  String get homeWidgetCanPin => 'मुख्यपटले उत्सवकाउंटडाउनं योजयतु';

  @override
  String get homeWidgetGallerySubtitle => 'मुख्यपटले पञ्चाङ्गविजेट् योजयतु';

  @override
  String get widgetCountdownsLabel => 'उत्सवगणना';

  @override
  String get widgetHeroLabel => 'मुख्यपत्रम्';

  @override
  String get widgetHeroDescription => 'अद्यतन तिथिः पक्षः उत्सवश्च';

  @override
  String get widgetAuspiciousLabel => 'शुभसमयाः';

  @override
  String get widgetAuspiciousDescription => 'अभिजित्, ब्रह्ममुहूर्तम्, गोधूलिः';

  @override
  String get widgetInauspiciousLabel => 'अशुभसमयाः';

  @override
  String get widgetInauspiciousDescription => 'राहुकालः, यमगण्डः, गुलिकः';

  @override
  String get widgetCombinedLabel => 'शुभाशुभसमयाः';

  @override
  String get widgetCombinedDescription => 'उभौ समयौ एकस्मिन् विजेट्';

  @override
  String get widgetOpenToRefresh => 'नवीकरणाय तिथिं उद्घाटयतु';

  @override
  String get widgetAddTooltip => 'मुख्यपटले योजयतु';

  @override
  String get dailyWisdom => 'दैनिकं ज्ञानम्';

  @override
  String get tithiTimings => 'तिथिसमयाः';

  @override
  String get tithiBegins => 'आरम्भः';

  @override
  String get tithiEnds => 'समाप्तिः';

  @override
  String get tithiTransition => 'सङ्क्रमणम्';

  @override
  String get udayaTithiExplainer =>
      'उदयतिथिः: सूर्योदयसमये प्रचलति तिथिः। एका लघ्वी तिथिः द्वयोः सूर्योदययोः मध्ये आरभ्य समाप्य च भवितुमर्हति — काचित् तिथिः अवमिता न स्यात् इत्यर्थं उभे तिथी उपरि दर्शिते स्तः।';

  @override
  String get nakshatraTimings => 'नक्षत्रम्';

  @override
  String nakshatraUntil(String nakshatra, String time) {
    return '$nakshatra $time पर्यन्तम्';
  }

  @override
  String nakshatraLord(String lord) {
    return 'अधिपतिः: $lord';
  }

  @override
  String nakshatraElapsed(String percent) {
    return '$percent% अतीतम्';
  }

  @override
  String nakshatraNext(String nakshatra, String time) {
    return 'अग्रिमम्: $nakshatra, $time समये';
  }

  @override
  String get lordKetu => 'केतुः';

  @override
  String get lordVenus => 'शुक्रः';

  @override
  String get lordSun => 'सूर्यः';

  @override
  String get lordMoon => 'चन्द्रः';

  @override
  String get lordMars => 'मङ्गलः';

  @override
  String get lordRahu => 'राहुः';

  @override
  String get lordJupiter => 'बृहस्पतिः';

  @override
  String get lordSaturn => 'शनिः';

  @override
  String get lordMercury => 'बुधः';

  @override
  String get yogaKaranaTimings => 'योगः करणं च';

  @override
  String get yogaLabel => 'योगः';

  @override
  String get karanaLabel => 'करणम्';

  @override
  String untilThen(String time, String next) {
    return '$time पर्यन्तम्, ततः $next';
  }

  @override
  String get inauspiciousTimings => 'अशुभसमयाः';

  @override
  String get rahuKalam => 'राहुकालः';

  @override
  String get yamaganda => 'यमगण्डः';

  @override
  String get gulikaKalam => 'गुलिकाकालः';

  @override
  String get auspiciousTimings => 'शुभसमयाः';

  @override
  String get abhijit => 'अभिजित्';

  @override
  String get brahmaMuhurta => 'ब्रह्ममुहूर्तः';

  @override
  String get madhyahna => 'मध्याह्नः';

  @override
  String get nishita => 'निशिता';

  @override
  String get godhuli => 'गोधूलिः';

  @override
  String get pradosha => 'प्रदोषः';

  @override
  String get abhijitAvoided => 'बुधवासरे परिहृतम्';

  @override
  String get abhijitAuspicious => 'अद्य विशेषतः शुभम्';

  @override
  String midpointAt(String time) {
    return 'मध्यबिन्दुः $time';
  }

  @override
  String get checkForUpdates => 'नवीकरणानि परीक्षतु';

  @override
  String get checkingForUpdates => 'नवीकरणानि परीक्ष्यन्ते...';

  @override
  String get appUpToDate => 'भवान् नवीनतमे संस्करणे वर्तते';

  @override
  String get updateAvailable => 'नवीकरणम् उपलब्धम्';

  @override
  String updateAvailableVersion(String version) {
    return 'संस्करणम् $version उपलब्धम् अस्ति';
  }

  @override
  String get youHaveLatestVersion => 'भवतः समीपे नवीनतमं संस्करणम् अस्ति';

  @override
  String get noReleasesPublished => 'अद्यावधि किमपि प्रकाशनं न प्रकाशितम्';

  @override
  String get downloadUpdate => 'नवीकरणम् अवतारयतु';

  @override
  String get downloadingUpdate => 'नवीकरणम् अवतर्यते...';

  @override
  String downloadProgressPercent(String percent) {
    return '$percent% अवतीर्णम्';
  }

  @override
  String get installUpdate => 'नवीकरणं संस्थापयतु';

  @override
  String get installingUpdate => 'संस्थापकं उद्घाट्यते...';

  @override
  String get cancellingUpdate => 'निरस्यते...';

  @override
  String get updateDownloaded => 'नवीकरणस्य अवतारणं सम्पन्नम्';

  @override
  String get updateCheckFailed => 'नवीकरणानि परीक्षितुं न शक्यते';

  @override
  String get viewReleasesOnGitHub => 'GitHub इत्यत्र प्रकाशनानि पश्यतु';

  @override
  String get releaseNotes => 'नवीनं किमस्ति';

  @override
  String get allowInstallPermissionNote =>
      'तन्त्रसंस्थापनेषु Tithi कृते संस्थापनानुमतिं ददतु, ततः पुनः संस्थापयतु इत्यत्र ताड़यतु।';

  @override
  String get enlargeArtworkHint => 'चित्रं वर्धयितुं दीर्घं निपीडयतु';

  @override
  String get swipeArtworkHint =>
      'अन्यचित्रं द्रष्टुं स्वाइप् कुरुत, वर्धयितुं दीर्घं निपीडयतु';

  @override
  String get aiAssistSection => 'कृत्रिमबुद्धिसहायः';

  @override
  String get aiAssist => 'कृत्रिमबुद्धिसहायः';

  @override
  String get aiAssistSubtitle =>
      'पृच्छति चेत् पञ्चाङ्गविवरणं भवतः कृत्रिमबुद्धि-अनुप्रयोगाय प्रेष्यते';

  @override
  String get aiAskAi => 'कृत्रिमबुद्धिं पृच्छतु';

  @override
  String get aiAskAboutToday => 'अद्यतनविषये कृत्रिमबुद्धिं पृच्छतु';

  @override
  String get aiAskAboutDay => 'अस्मिन् दिने कृत्रिमबुद्धिं पृच्छतु';

  @override
  String get aiAskAboutFestival => 'अस्मिन् उत्सवे कृत्रिमबुद्धिं पृच्छतु';

  @override
  String get aiOpensYourApp => 'भवतः कृत्रिमबुद्धि-अनुप्रयोगम् उद्घाटयति';

  @override
  String get aiYourQuestion => 'भवतः प्रश्नः';

  @override
  String get aiQuestionHint => 'किं ज्ञातुम् इच्छथ?';

  @override
  String get aiWhatWillBeShared => 'किं प्रेषयिष्यते';

  @override
  String get aiShowAll => 'सर्वं दर्शयतु';

  @override
  String get aiHidePreview => 'गोपयतु';

  @override
  String get aiPreviewFull => 'यथावत् सन्देशं दर्शयतु';

  @override
  String get aiPreviewSummary => 'सङ्क्षेपं दर्शयतु';

  @override
  String get aiAlsoSends =>
      'भवतः प्रश्नम् अपि प्रेषयति, उत्तरं च भवतः अनुप्रयोगभाषायां याचते।';

  @override
  String get aiPreparing => 'मासस्य पञ्चाङ्गं सज्जीक्रियते...';

  @override
  String get aiMonthFailed => 'अस्य मासस्य पञ्चाङ्गं सज्जीकर्तुं न शक्यते।';

  @override
  String get aiLocationNote =>
      'भवतः GPS-स्थानं कदापि न प्रेष्यते — केवलं नगरनाम प्रेष्यते।';

  @override
  String get aiOpenApp => 'कृत्रिमबुद्धि-अनुप्रयोगम् उद्घाटयतु';

  @override
  String aiOpenInApp(String app) {
    return '$app उद्घाटयतु';
  }

  @override
  String get aiAppSetting => 'कृत्रिमबुद्धि-अनुप्रयोगः';

  @override
  String get aiAppAutomatic => 'स्वचालितम्';

  @override
  String get aiAppAutomaticSubtitle =>
      'प्रथमं Gemini, ततः अन्ये संस्थापिताः कृत्रिमबुद्धि-अनुप्रयोगाः प्रयुज्यन्ते';

  @override
  String get aiAppPickerTitle => 'प्रश्नाः कस्मिन् उद्घाट्यन्ताम्';

  @override
  String get aiAppPickerFailed =>
      'कृत्रिमबुद्धि-अनुप्रयोगस्य चयनं संरक्षितुं न शक्यते';

  @override
  String get aiAppNotInstalled => 'न संस्थापितः';

  @override
  String aiAppUnavailable(String app) {
    return '$app उपलब्धः नास्ति';
  }

  @override
  String get aiAppUnavailableBody =>
      'तत् अपसारितं भवेत्। तस्य स्थाने प्रश्नं सम्प्रेषयितुं शक्नोति, अथवा तं प्रतिलिख्य भवतः कृत्रिमबुद्धि-अनुप्रयोगे स्थापयितुं शक्नोति।';

  @override
  String get aiOpenShareSheet => 'तस्य स्थाने सम्प्रेषयतु';

  @override
  String get aiCopy => 'प्रतिलिख्यताम्';

  @override
  String get aiCopied => 'प्रश्नः प्रतिलिखितः';

  @override
  String get aiCopyFailed => 'प्रश्नः प्रतिलिखितुं न शक्यते';

  @override
  String get aiShareFailed =>
      'एतत् सम्प्रेषयितुम् अनुप्रयोगः उद्घाटयितुं न शक्यते';

  @override
  String get aiShareFailedCopied =>
      'एतत् सम्प्रेषयितुम् अनुप्रयोगः न उद्घाटितः — तस्य स्थाने प्रश्नः प्रतिलिखितः।';

  @override
  String get aiFooterNote =>
      'तिथेः स्वकीया कृत्रिमबुद्धिः नास्ति। एतत् विवरणैः सह भवतः कृत्रिमबुद्धि-अनुप्रयोगम् उद्घाटयति — उत्तरं तत्रैव दृश्यते।';

  @override
  String get aiTitleToday => 'अद्यतनविषये पृच्छतु';

  @override
  String get aiTitleMonth => 'अस्मिन् मासे पृच्छतु';

  @override
  String get aiDefaultQuestionToday => 'अद्यतनां तिथिं सरलभाषया व्याख्यातु।';

  @override
  String get aiDefaultQuestionFestival =>
      'अस्य उत्सवस्य अर्थं तस्य आचरणप्रकारं च व्याख्यातु।';

  @override
  String get aiDefaultQuestionMonth =>
      'अस्य मासस्य उत्सवान् प्रमुखाः तिथीः च सङ्क्षेपेण वदतु।';

  @override
  String get aiConsentTitle => 'कृत्रिमबुद्धिसहायः सक्रियः कर्तव्यः?';

  @override
  String get aiConsentBody =>
      'यदा भवान् कृत्रिमबुद्धिं पृच्छति, तदा तिथिः पञ्चाङ्गस्य लघुसङ्क्षेपं निर्माय भवता चिताय कृत्रिमबुद्धि-अनुप्रयोगाय समर्पयति।';

  @override
  String get aiConsentBulletSend =>
      'भवतः नगरस्य पञ्चाङ्गं (तिथिः, नक्षत्रम्, सूर्योदयः, सूर्यास्तः), उत्सवविषये पृष्टे तस्य विवरणं, तथा भवता लिखितं प्रश्नं प्रेषयति।';

  @override
  String get aiConsentBulletLocation =>
      'भवतः GPS-निर्देशाङ्काः यथार्थं स्थानं वा कदापि न प्रेष्यन्ते।';

  @override
  String get aiConsentBulletWhere =>
      'भवतः कृत्रिमबुद्धि-अनुप्रयोगम् उद्घाटयति — उत्तरं तत्रैव दृश्यते, तिथौ न।';

  @override
  String get aiConsentEnable => 'सक्रियं करोतु';

  @override
  String get aiHowItWorks => 'कथं कार्यं करोति';

  @override
  String get aiHowItWorksSubtitle => 'किं प्रेष्यते किं न';

  @override
  String get aiHowItWorksRule => 'तिथिः गणयति। सहायकः व्याख्याति।';

  @override
  String get aiHowItWorksBody =>
      'सङ्क्षेपे ये तिथि-नक्षत्र-सूर्योदयसूर्यास्तसमयाः सन्ति, ते सर्वे तिथेः स्वकीयगणनया यन्त्रे एव निर्धारिताः। कृत्रिमबुद्धिः केवलं तान् सङ्ख्यान् भवतः भाषया व्याख्यातुम् अर्थ्यते, अतः तान् परिवर्तयितुं न शक्नोति। अनुप्रयोगात् किमपि प्रेषणात् पूर्वं भवान् यथावत् पाठं पश्यति, तथा कृत्रिमबुद्धि-अनुप्रयोगम् उद्घाटयितुम् इच्छा न चेत् तं प्रतिलिखितुम् अपि शक्नोति।';

  @override
  String get aiToggleFailed =>
      'कृत्रिमबुद्धिसहायस्य संस्थापनं संरक्षितुं न शक्यते';

  @override
  String get privacyAiTitle => 'कृत्रिमबुद्धिसहायः (ऐच्छिकः)';

  @override
  String get privacyAiDesc =>
      'कृत्रिमबुद्धिसहायः मूलरूपेण निष्क्रियः अस्ति। यदा भवान् तं सक्रियं कृत्वा कृत्रिमबुद्धिं पृच्छितुम् इच्छति, तदा तिथिः लघुसङ्क्षेपं निर्माति — भवतः नगरस्य पञ्चाङ्गं (दिनाङ्कः, तिथिः, नक्षत्रम्, सूर्योदयः, सूर्यास्तः), उत्सवविषये पृष्टे तस्य विवरणं, भवता लिखितं प्रश्नं च — तं च भवता संस्थापनेषु चिताय कृत्रिमबुद्धि-अनुप्रयोगाय समर्पयति, सः अनुप्रयोगः अनुपलब्धः चेत् तन्त्रस्य सम्प्रेषणपटलाय। भवतः GPS-निर्देशाङ्काः कदापि न समाविष्टाः, तिथिः स्वयम् किमपि न प्रेषयति, ततः परं संवादः तस्य अनुप्रयोगस्य स्वकीयगोपनीयतानीत्या नियम्यते।';

  @override
  String get wolfMoon => 'वृकचन्द्रः';

  @override
  String get snowMoon => 'हिमचन्द्रः';

  @override
  String get wormMoon => 'कृमिचन्द्रः';

  @override
  String get pinkMoon => 'लोहितचन्द्रः';

  @override
  String get flowerMoon => 'पुष्पचन्द्रः';

  @override
  String get strawberryMoon => 'सर्तकचन्द्रः';

  @override
  String get buckMoon => 'हरिणचन्द्रः';

  @override
  String get sturgeonMoon => 'शफरीचन्द्रः';

  @override
  String get cornMoon => 'धान्यचन्द्रः';

  @override
  String get huntersMoon => 'लुब्धकचन्द्रः';

  @override
  String get beaverMoon => 'अवदारचन्द्रः';

  @override
  String get coldMoon => 'शीतचन्द्रः';

  @override
  String get harvestMoon => 'कर्तनचन्द्रः';

  @override
  String get blueMoon => 'नीलचन्द्रः';

  @override
  String get guruPurnima => 'गुरुपूर्णिमा';

  @override
  String get shravaniPurnima => 'श्रावणीपूर्णिमा';

  @override
  String get sharadPurnima => 'शारदीयपूर्णिमा';

  @override
  String get kartikiPurnima => 'कार्तिकीपूर्णिमा';

  @override
  String get holiPurnima => 'होलिकापूर्णिमा';

  @override
  String get waxingCrescent => 'वर्धमानचन्द्रः';

  @override
  String get firstQuarterMoon => 'प्रथमपादचन्द्रः';

  @override
  String get waxingGibbous => 'वर्धमानगिब्बसः';

  @override
  String get waningGibbous => 'क्षीयमाणगिब्बसः';

  @override
  String get lastQuarterMoon => 'अन्तिमपादचन्द्रः';

  @override
  String get waningCrescent => 'क्षीयमाणचन्द्रः';

  @override
  String moonAge(String days) {
    return 'चन्द्रस्य आयुः: $days दिनानि';
  }

  @override
  String get bestViewingTime => 'दर्शनस्य उत्तमः समयः';

  @override
  String get moonNotVisible => 'अन्धकारे चन्द्रः क्षितिजाधः';

  @override
  String get moonViewingMorning => 'सूर्योदयात् पूर्वम्';

  @override
  String get moonViewingEvening => 'सूर्यास्तात् परम्';

  @override
  String get moonDistance => 'चन्द्रस्य दूरम्';

  @override
  String moonDistanceKm(String distance) {
    return 'पृथिव्याः $distance किमि';
  }

  @override
  String get supermoon => 'महाचन्द्रः';

  @override
  String get micromoon => 'लघुचन्द्रः';

  @override
  String get averageDistance => 'मध्यमदूरम्';

  @override
  String get nextEclipse => 'अग्रिमग्रहणम्';

  @override
  String get viewEclipseDetails => 'विवरणम् पश्यतु';

  @override
  String get chooseMoonDate => 'दिनाङ्कं गच्छतु';

  @override
  String get moonEventsToggle => 'चन्द्रग्रहणसूचनाः';

  @override
  String get moonEventsToggleSubtitle =>
      'पूर्णिमा, अमावास्या, नीलचन्द्रः च ग्रहणानि च';

  @override
  String get moonEventsToggleFailed => 'चन्द्रसूचनाः अद्यतुम् न शक्यन्ते';

  @override
  String get fullMoonNotificationTitle => 'अद्य रात्रौ पूर्णिमा';

  @override
  String get fullMoonNotificationBody =>
      'चन्द्रः पूर्णः - आकाशदर्शनस्य शुभा रात्रिः।';

  @override
  String get newMoonNotificationTitle => 'अद्य रात्रौ अमावास्या';

  @override
  String get newMoonNotificationBody =>
      'चन्द्रः नवः - तारकादर्शने अन्धतमः रात्रिः।';

  @override
  String get blueMoonNotificationTitle => 'अद्य रात्रौ नीलचन्द्रः';

  @override
  String get blueMoonNotificationBody =>
      'अस्मिन् मासे द्वितीया पूर्णिमा - मा विस्मरतु।';

  @override
  String get eclipseNotificationTitle => 'अद्य ग्रहणम्';

  @override
  String get eclipseNotificationBody => 'तिथौ स्थानीयग्रहणसमयः पश्यतु।';

  @override
  String get upcomingMoonDates => 'अग्रिम दिनाङ्कानि';
}
