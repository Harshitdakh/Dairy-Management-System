// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'Milk Hub';

  @override
  String get admin => 'व्यवस्थापक (Admin)';

  @override
  String get seller => 'विक्रेता';

  @override
  String get customer => 'ग्राहक';

  @override
  String get customers => 'ग्राहक';

  @override
  String get doodhwala => 'दूधवाला';

  @override
  String get deliveryBoy => 'वितरण सहायक';

  @override
  String get soloMilkman => 'स्वतंत्र दूध विक्रेता';

  @override
  String get save => 'सहेजें';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get delete => 'हटाएं';

  @override
  String get edit => 'संपादित करें';

  @override
  String get add => 'जोड़ें';

  @override
  String get confirm => 'पुष्टि करें';

  @override
  String get search => 'खोजें';

  @override
  String get refresh => 'रिफ्रेश करें';

  @override
  String get back => 'वापस';

  @override
  String get submit => 'जमा करें';

  @override
  String get done => 'पूर्ण';

  @override
  String get settings => 'सेटिंग्स';

  @override
  String get pending => 'लंबित';

  @override
  String get approved => 'स्वीकृत';

  @override
  String get rejected => 'अस्वीकृत';

  @override
  String get active => 'सक्रिय';

  @override
  String get inactive => 'निष्क्रिय';

  @override
  String get shift => 'शिफ्ट';

  @override
  String get morningShift => 'सुबह';

  @override
  String get eveningShift => 'शाम';

  @override
  String get bothShifts => 'दोनों समय';

  @override
  String get cowMilk => 'गाय का दूध';

  @override
  String get buffaloMilk => 'भैंस का दूध';

  @override
  String get mixedMilk => 'मिश्रित दूध';

  @override
  String get ratePerLiter => 'प्रति लीटर दर';

  @override
  String get quantity => 'मात्रा';

  @override
  String get liters => 'लीटर';

  @override
  String get milliliters => 'मिलीलीटर';

  @override
  String get delivered => '✔ दिया';

  @override
  String get notDeliveredToday => '✕ आज नहीं लिया';

  @override
  String get skipped => 'नहीं लिया';

  @override
  String get pausedVacation => '⛔ आज दूध बंद (छुट्टी)';

  @override
  String get vacation => 'छुट्टी (अवकाश)';

  @override
  String get deliveryEntry => 'दूध वितरण दर्ज करें';

  @override
  String get route => 'मार्ग';

  @override
  String get routes => 'वितरण मार्ग';

  @override
  String get stopSequence => 'स्टॉप क्रम';

  @override
  String get customerSequence => 'ग्राहक क्रम';

  @override
  String get routeCustomers => 'मार्ग के ग्राहक';

  @override
  String get reorderStops => 'स्टॉप क्रम बदलें';

  @override
  String get addRoute => 'नया मार्ग जोड़ें';

  @override
  String get editRoute => 'मार्ग संपादित करें';

  @override
  String get deleteRoute => 'मार्ग हटाएं';

  @override
  String get routeName => 'मार्ग का नाम';

  @override
  String get payViaUpi => 'UPI द्वारा भुगतान करें';

  @override
  String get scanQrToPay => 'QR कोड स्कैन करें';

  @override
  String get cashCollected => 'नकद मिला';

  @override
  String get doorstepCashCollected => 'नकद मिला';

  @override
  String get shareInvoiceWhatsapp => 'WhatsApp पर बिल भेजें';

  @override
  String get monthlyBill => 'मासिक बिल';

  @override
  String get totalLiters => 'कुल लीटर';

  @override
  String get totalAmount => 'कुल राशि';

  @override
  String get pendingAmount => 'बाकी राशि';

  @override
  String get paidAmount => 'जमा राशि';

  @override
  String get monthlySummary => 'मासिक सारांश';

  @override
  String get recordCollection => 'वसूली दर्ज करें';

  @override
  String get pauseMilk => 'दूध बंद करें';

  @override
  String get pauseRequest => 'दूध बंद अनुरोध';

  @override
  String get startDate => 'प्रारंभ तिथि';

  @override
  String get endDate => 'समाप्ति तिथि';

  @override
  String get reason => 'कारण';

  @override
  String get pendingApprovals => 'लंबित स्वीकृतियां';

  @override
  String get approvePause => 'स्वीकार करें';

  @override
  String get rejectPause => 'अस्वीकार करें';

  @override
  String get language => 'भाषा';

  @override
  String get english => 'अंग्रेज़ी';

  @override
  String get hindi => 'हिंदी';

  @override
  String get hindiLanguage => 'हिंदी';

  @override
  String get englishLanguage => 'English';

  @override
  String get switchLanguage => 'भाषा बदलें';

  @override
  String get switchLanguageSubtitle => 'Switch app language / ऐप की भाषा बदलें';

  @override
  String get keepScreenAwake => 'स्क्रीन ऑन रखें';

  @override
  String get logout => 'लॉगआउट';

  @override
  String get logoutSubtitle => 'सत्र समाप्त करें और पासवर्ड याद रखना हटाएं';

  @override
  String welcomeUser(String userName) {
    return 'स्वागत है, $userName';
  }

  @override
  String stopSequenceBadge(int sequence) {
    return 'स्टॉप #$sequence';
  }

  @override
  String formatRupees(String amount) {
    return '₹$amount';
  }

  @override
  String formatLiters(String liters) {
    return '$liters लीटर';
  }

  @override
  String get allShifts => 'सभी शिफ्ट';

  @override
  String get manageRoutes => 'मार्ग प्रबंधन';

  @override
  String get noRoutesFound => 'कोई वितरण मार्ग नहीं मिला';

  @override
  String get createFirstRoute => 'वितरण व्यवस्थित करने के लिए पहला मार्ग बनाएं';

  @override
  String get routeDescription => 'विवरण (वैकल्पिक)';

  @override
  String get assignedSeller => 'सौंपा गया विक्रेता';

  @override
  String get selectSeller => 'विक्रेता चुनें';

  @override
  String get noSellerAssigned => 'कोई विक्रेता नहीं (मालिक स्वयं वितरण)';

  @override
  String get unassigned => 'असाइन नहीं किया';

  @override
  String customerCountBadge(int count) {
    return '$count ग्राहक';
  }

  @override
  String get deleteRouteConfirmTitle => 'मार्ग हटाएं';

  @override
  String get deleteRouteConfirmMessage =>
      'क्या आप वाकई इस मार्ग को हटाना चाहते हैं? ग्राहकों के स्टॉप क्रम रीसेट हो जाएंगे।';

  @override
  String get sequenceUpdated => 'ग्राहक वितरण क्रम सफलतापूर्वक अपडेट किया गया';

  @override
  String get routeSaved => 'मार्ग सफलतापूर्वक सहेजा गया';

  @override
  String get routeDeleted => 'मार्ग सफलतापूर्वक हटा दिया गया';

  @override
  String get saveSequence => 'क्रम सहेजें';

  @override
  String get dragToReorder => 'वितरण क्रम बदलने के लिए खींचें';

  @override
  String get selectRoute => 'मार्ग चुनें';

  @override
  String get allRoutes => 'सभी मार्ग';

  @override
  String get activeRoute => 'सक्रिय मार्ग';

  @override
  String get noRoutesAssigned => 'अभी तक कोई मार्ग नहीं सौंपा गया';

  @override
  String get startDelivery => 'वितरण शुरू करें';

  @override
  String get viewCustomers => 'ग्राहक देखें';

  @override
  String get todaysInventory => 'आज का स्टॉक';

  @override
  String get assigned => 'आवंटित';

  @override
  String get soldToday => 'आज की बिक्री';

  @override
  String get remaining => 'बचा हुआ';

  @override
  String get collectionSnapshot => 'वसूली सारांश';

  @override
  String get billed => 'बिल बना';

  @override
  String get collected => 'वसूला गया';

  @override
  String get deliveryReminder => 'वितरण स्मरण';

  @override
  String get stockRefill => 'स्टॉक रिफिल';

  @override
  String get openCalendar => 'कैलेंडर खोलें';

  @override
  String get welcomeBack => 'वापसी पर स्वागत है';

  @override
  String get sellerNotFound =>
      'विक्रेता रिकॉर्ड नहीं मिला।\nकृपया व्यवस्थापक से संपर्क करें।';

  @override
  String get noCustomersOnRoute => 'इस मार्ग पर कोई ग्राहक नहीं हैं';

  @override
  String get ownerDelivery => 'मालिक स्वयं वितरण';

  @override
  String get deliverRoute => 'मार्ग पर दूध बांटें';

  @override
  String get quickDeliver => 'तुरंत वितरण करें';

  @override
  String get appTagline => 'आपका दूध, हर सुबह ✓';

  @override
  String get signIn => 'साइन इन';

  @override
  String get email => 'ईमेल';

  @override
  String get password => 'पासवर्ड';

  @override
  String get rememberMe => 'याद रखें';

  @override
  String get forgotPassword => 'पासवर्ड भूल गए?';

  @override
  String get createAccount => 'अकाउंट बनाएं';

  @override
  String get emailHint => 'name@example.com';

  @override
  String get passwordHint => '••••••••';

  @override
  String get chooseLanguage => 'अपनी भाषा चुनें';

  @override
  String get onboardingTitle1 => 'ताज़ा दूध, हर सुबह';

  @override
  String get onboardingDesc1 =>
      'स्थानीय डेयरियों से सीधे आपके घर तक शुद्ध दूध।';

  @override
  String get onboardingTitle2 => 'स्मार्ट खाता और आसान दूध बंद';

  @override
  String get onboardingDesc2 =>
      'छुट्टी पर जा रहे हैं? एक क्लिक में दूध वितरण बंद करें।';

  @override
  String get onboardingTitle3 => 'पारदर्शी मासिक बिलिंग';

  @override
  String get onboardingDesc3 =>
      'UPI द्वारा तुरंत भुगतान और दैनिक खपत का पूरा हिसाब।';

  @override
  String get getStarted => 'शुरू करें';

  @override
  String get skip => 'छोड़ें';

  @override
  String get next => 'आगे बढ़ें';

  @override
  String get roleCustomer => 'ग्राहक';

  @override
  String get roleSeller => 'दूधवाला';

  @override
  String get roleAdmin => 'प्रशासन';

  @override
  String get goodMorning => 'शुभ प्रभात';

  @override
  String get goodAfternoon => 'नमस्कार';

  @override
  String get goodEvening => 'शुभ संध्या';

  @override
  String get todayDelivery => 'आज की डिलीवरी';

  @override
  String get todaysMorningMilk => 'आज का सुबह का दूध';

  @override
  String get morningDrop => 'सुबह की डिलीवरी';

  @override
  String get eveningDrop => 'शाम की डिलीवरी';

  @override
  String deliveredAt(String time) {
    return 'डिलीवर हुआ $time';
  }

  @override
  String expectedBy(String time) {
    return 'अपेक्षित समय $time';
  }

  @override
  String get doorstepDrop => 'दरवाजे पर डिलीवरी';

  @override
  String bottleReturned(String count) {
    return 'बोतल वापस: $count';
  }

  @override
  String get skipUpcomingDates => 'आने वाली तारीखें छोड़ें';

  @override
  String get requestExtra => 'अतिरिक्त दूध';

  @override
  String get addForTomorrow => 'कल के लिए जोड़ें';

  @override
  String get yourMilkman => 'आपके दूधवाले';

  @override
  String dropsCount(String count) {
    return '$count+ डिलीवरी';
  }

  @override
  String routeMorningTiming(String route, String startTime, String endTime) {
    return 'रूट $route सुबह ($startTime - $endTime)';
  }

  @override
  String monthlyBilling(String monthYear) {
    return 'मासिक बिल: $monthYear';
  }

  @override
  String get monthlyDues => 'मासिक बकाया';

  @override
  String get deliveredThisMonth => 'इस माह डिलीवरी';

  @override
  String get pendingBalance => 'बकाया राशि';

  @override
  String targetPlan(String target) {
    return 'लक्ष्य: $target लीटर';
  }

  @override
  String get statement => 'खाता विवरण';

  @override
  String payMonthlyDues(String amount) {
    return 'मासिक बकाया ₹$amount चुकाएं';
  }

  @override
  String get payNow => 'अभी भुगतान करें';

  @override
  String get instantSettlementNote => 'GPay, PhonePe, Paytm तुरंत भुगतान';

  @override
  String get pastDeliveries => 'पिछली डिलीवरी';

  @override
  String get navHome => 'होम';

  @override
  String get navOrders => 'ऑर्डर';

  @override
  String get navWallet => 'वॉलेट';

  @override
  String get navProfile => 'प्रोफ़ाइल';

  @override
  String get pauseMilkDelivery => 'दूध डिलीवरी बंद करें';

  @override
  String get pauseMilkBadge => 'दूध बंद करें';

  @override
  String get activeDailySubscription => 'सक्रिय दैनिक सदस्यता';

  @override
  String get selectPauseDates => 'तारीखें चुनें';

  @override
  String get fromDate => 'प्रारंभ तिथि';

  @override
  String get toDate => 'अंतिम तिथि';

  @override
  String totalPausedSummary(String days, String liters, String amount) {
    return '📅 कुल बंद: $days दिन • $liters L बचत • ₹$amount छूट';
  }

  @override
  String get reasonForPause => 'बंद करने का कारण';

  @override
  String get reasonVacation => '🏖️ यात्रा / शहर से बाहर';

  @override
  String get reasonFestival => '🎉 त्योहार / पारिवारिक समारोह';

  @override
  String get reasonExcessMilk => '🥛 घर पर अतिरिक्त दूध बचा है';

  @override
  String get reasonEmergency => '✈️ आपातकालीन यात्रा';

  @override
  String get reasonOther => '📝 अन्य कारण';

  @override
  String get submitPauseRequest => 'दूध बंद अनुरोध भेजें';

  @override
  String get keepDeliveryActive => 'डिलीवरी चालू रखें • रद्द करें';

  @override
  String get requestExtraMilk => 'अतिरिक्त दूध मंगवाएं';

  @override
  String get extraMilkBadge => 'अतिरिक्त दूध';

  @override
  String get oneTimeExtraDesc => 'आगामी डिलीवरी के लिए एकमुश्त अतिरिक्त मात्रा';

  @override
  String get selectMilkVariety => 'दूध का प्रकार चुनें';

  @override
  String get freshCowMilkSub => '3.8% फैट • हल्का और देसी';

  @override
  String get thickBuffaloMilkSub => '6.8% फैट • गाढ़ी मलाई';

  @override
  String get chooseDeliveryDay => 'डिलीवरी का दिन चुनें';

  @override
  String get tomorrow => 'कल';

  @override
  String get dayAfter => 'परसों';

  @override
  String get pickDate => 'तारीख चुनें';

  @override
  String get deliveryShift => 'डिलीवरी शिफ्ट';

  @override
  String get stockGuaranteedNotice =>
      'दूध स्टॉक गारंटी: सुबह की क्रेट के साथ डिलीवर होगा';

  @override
  String get deliverySurcharge => 'डिलीवरी शुल्क';

  @override
  String get free => 'मुफ़्त';

  @override
  String get addToMonthlyKhata => 'मासिक खाते में जोड़ें';

  @override
  String confirmExtraMilkRequest(String amount) {
    return 'अतिरिक्त दूध की पुष्टि करें (₹$amount)';
  }

  @override
  String get monthlyMilkLogBilling => 'मासिक दूध लॉग और बिल';

  @override
  String selectedDateLabel(String date) {
    return 'चयनित: $date';
  }

  @override
  String get monthlyConsumptionStatement => 'मासिक उपभोग विवरण';

  @override
  String get totalActiveDays => 'कुल सक्रिय दिन';

  @override
  String daysPaused(String count) {
    return '$count दिन बंद';
  }

  @override
  String deliveredVolume(String milkType) {
    return 'डिलीवर मात्रा ($milkType)';
  }

  @override
  String get outstandingDues => 'बकाया राशि';

  @override
  String get instantUpiPayment => 'तुरंत UPI भुगतान';

  @override
  String get settleMonthlyBill => 'मासिक बिल का भुगतान करें';

  @override
  String get settleMonthlyBillHindi => 'दूध बिल भुगतान';

  @override
  String get netAmountDue => 'कुल देय राशि';

  @override
  String dueByDate(String date) {
    return 'अंतिम तिथि: $date';
  }

  @override
  String get liveDairyUpiQr => 'लाइव डेयरी UPI QR';

  @override
  String get copyUpiId => 'UPI ID कॉपी करें';

  @override
  String get saveQrToGallery => 'QR गैलरी में सहेजें';

  @override
  String get fastPayViaApps => 'UPI ऐप से तुरंत भुगतान';

  @override
  String get enterUtr => 'बाहरी ऐप से भुगतान किया? UTR दर्ज करें';

  @override
  String get verifyUtr => 'UTR सत्यापित करें';

  @override
  String get downloadPdfInvoice => 'बिल डाउनलोड करें (PDF)';

  @override
  String payViaInstantUpi(String amount) {
    return 'तुरंत UPI से ₹$amount चुकाएं';
  }

  @override
  String get profileAndSettings => 'प्रोफ़ाइल एवं सेटिंग्स';

  @override
  String get kycVerified => 'KYC सत्यापित';

  @override
  String get activeDailyPlan => 'सक्रिय दैनिक प्लान';

  @override
  String get changeQuantity => 'मात्रा बदलें';

  @override
  String get gateInstructions => 'गेट निर्देश';

  @override
  String get assignedDeliveryPartner => 'डिलीवरी पार्टनर';

  @override
  String get bottleReturnTracking => 'बोतल वापसी ट्रैकिंग';

  @override
  String bottlesHeld(String count) {
    return '$count आपके पास';
  }

  @override
  String get logoutOfMilkhub => 'मिल्कहब से लॉग आउट करें';

  @override
  String get changeDailyQuantity => 'दैनिक मात्रा बदलें';

  @override
  String get changeDailyQuantityHindi => 'मात्रा बदलें';

  @override
  String get updateDefaultPlanDesc => 'अपना नियमित दैनिक दूध प्लान अपडेट करें';

  @override
  String get currentPlan => 'वर्तमान प्लान';

  @override
  String get dailyCost => 'दैनिक लागत';

  @override
  String get estimatedMonthlyBill => 'अनुमानित मासिक बिल';

  @override
  String saveUpdateDailyQuantity(String qty) {
    return 'दैनिक मात्रा सहेजें ($qty L)';
  }

  @override
  String keepCurrentQuantity(String qty) {
    return 'वर्तमान मात्रा रखें ($qty L) • रद्द करें';
  }
}
