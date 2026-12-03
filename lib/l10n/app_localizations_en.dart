// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Milk Hub';

  @override
  String get admin => 'Admin';

  @override
  String get seller => 'Seller';

  @override
  String get customer => 'Customer';

  @override
  String get customers => 'Customers';

  @override
  String get doodhwala => 'Milkman (Doodhwala)';

  @override
  String get deliveryBoy => 'Delivery Boy';

  @override
  String get soloMilkman => 'Solo Milkman';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get add => 'Add';

  @override
  String get confirm => 'Confirm';

  @override
  String get search => 'Search';

  @override
  String get refresh => 'Refresh';

  @override
  String get back => 'Back';

  @override
  String get submit => 'Submit';

  @override
  String get done => 'Done';

  @override
  String get settings => 'Settings';

  @override
  String get pending => 'Pending';

  @override
  String get approved => 'Approved';

  @override
  String get rejected => 'Rejected';

  @override
  String get active => 'Active';

  @override
  String get inactive => 'Inactive';

  @override
  String get shift => 'Shift';

  @override
  String get morningShift => 'Morning';

  @override
  String get eveningShift => 'Evening';

  @override
  String get bothShifts => 'Both Shifts';

  @override
  String get cowMilk => 'Cow Milk';

  @override
  String get buffaloMilk => 'Buffalo Milk';

  @override
  String get mixedMilk => 'Mixed Milk';

  @override
  String get ratePerLiter => 'Rate per Liter';

  @override
  String get quantity => 'Quantity';

  @override
  String get liters => 'Liters';

  @override
  String get milliliters => 'Milliliters';

  @override
  String get delivered => '✔ Delivered';

  @override
  String get notDeliveredToday => '✕ Skipped Today';

  @override
  String get skipped => 'Skipped';

  @override
  String get pausedVacation => '⛔ Milk Paused (Vacation)';

  @override
  String get vacation => 'Vacation';

  @override
  String get deliveryEntry => 'Delivery Entry';

  @override
  String get route => 'Route';

  @override
  String get routes => 'Routes';

  @override
  String get stopSequence => 'Stop Sequence';

  @override
  String get customerSequence => 'Customer Sequence';

  @override
  String get routeCustomers => 'Route Customers';

  @override
  String get reorderStops => 'Reorder Stops';

  @override
  String get addRoute => 'Add Route';

  @override
  String get editRoute => 'Edit Route';

  @override
  String get deleteRoute => 'Delete Route';

  @override
  String get routeName => 'Route Name';

  @override
  String get payViaUpi => 'Pay via UPI';

  @override
  String get scanQrToPay => 'Scan QR Code to Pay';

  @override
  String get cashCollected => 'Cash Collected';

  @override
  String get doorstepCashCollected => 'Doorstep Cash Collected';

  @override
  String get shareInvoiceWhatsapp => 'Share Invoice on WhatsApp';

  @override
  String get monthlyBill => 'Monthly Bill';

  @override
  String get totalLiters => 'Total Liters';

  @override
  String get totalAmount => 'Total Amount';

  @override
  String get pendingAmount => 'Pending Amount';

  @override
  String get paidAmount => 'Paid Amount';

  @override
  String get monthlySummary => 'Monthly Summary';

  @override
  String get recordCollection => 'Record Collection';

  @override
  String get pauseMilk => 'Pause Milk Delivery';

  @override
  String get pauseRequest => 'Pause Request';

  @override
  String get startDate => 'Start Date';

  @override
  String get endDate => 'End Date';

  @override
  String get reason => 'Reason';

  @override
  String get pendingApprovals => 'Pending Approvals';

  @override
  String get approvePause => 'Approve Pause';

  @override
  String get rejectPause => 'Reject Pause';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get hindi => 'Hindi';

  @override
  String get hindiLanguage => 'Hindi (हिंदी)';

  @override
  String get englishLanguage => 'English';

  @override
  String get switchLanguage => 'Switch Language';

  @override
  String get switchLanguageSubtitle => 'Switch app language / ऐप की भाषा बदलें';

  @override
  String get keepScreenAwake => 'Keep Screen Awake';

  @override
  String get logout => 'Logout';

  @override
  String get logoutSubtitle => 'Ends session and clears Remember Me';

  @override
  String welcomeUser(String userName) {
    return 'Welcome, $userName';
  }

  @override
  String stopSequenceBadge(int sequence) {
    return 'Stop #$sequence';
  }

  @override
  String formatRupees(String amount) {
    return '₹$amount';
  }

  @override
  String formatLiters(String liters) {
    return '$liters L';
  }

  @override
  String get allShifts => 'All Shifts';

  @override
  String get manageRoutes => 'Manage Routes';

  @override
  String get noRoutesFound => 'No delivery routes found';

  @override
  String get createFirstRoute =>
      'Create your first route to organize deliveries';

  @override
  String get routeDescription => 'Description (Optional)';

  @override
  String get assignedSeller => 'Assigned Seller';

  @override
  String get selectSeller => 'Select Seller';

  @override
  String get noSellerAssigned => 'No seller assigned (Owner Delivery)';

  @override
  String get unassigned => 'Unassigned';

  @override
  String customerCountBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Customers',
      one: '1 Customer',
      zero: 'No customers',
    );
    return '$_temp0';
  }

  @override
  String get deleteRouteConfirmTitle => 'Delete Route';

  @override
  String get deleteRouteConfirmMessage =>
      'Are you sure you want to delete this route? Customer sequence assignments will be reset.';

  @override
  String get sequenceUpdated =>
      'Customer delivery sequence updated successfully';

  @override
  String get routeSaved => 'Route saved successfully';

  @override
  String get routeDeleted => 'Route deleted successfully';

  @override
  String get saveSequence => 'Save Sequence';

  @override
  String get dragToReorder => 'Drag handles to reorder delivery stops';

  @override
  String get selectRoute => 'Select Route';

  @override
  String get allRoutes => 'All Routes';

  @override
  String get activeRoute => 'Active Route';

  @override
  String get noRoutesAssigned => 'No routes assigned yet';

  @override
  String get startDelivery => 'Start Delivery';

  @override
  String get viewCustomers => 'View Customers';

  @override
  String get todaysInventory => 'Today\'s Inventory';

  @override
  String get assigned => 'Assigned';

  @override
  String get soldToday => 'Sold Today';

  @override
  String get remaining => 'Remaining';

  @override
  String get collectionSnapshot => 'Collection Snapshot';

  @override
  String get billed => 'Billed';

  @override
  String get collected => 'Collected';

  @override
  String get deliveryReminder => 'Delivery Reminder';

  @override
  String get stockRefill => 'Stock Refill';

  @override
  String get openCalendar => 'Open Calendar';

  @override
  String get welcomeBack => 'Welcome Back';

  @override
  String get sellerNotFound =>
      'Seller record not found.\nPlease contact admin.';

  @override
  String get noCustomersOnRoute => 'No customers on this route';

  @override
  String get ownerDelivery => 'Owner-Seller Delivery';

  @override
  String get deliverRoute => 'Deliver Route';

  @override
  String get quickDeliver => 'Deliver Now';

  @override
  String get appTagline => 'Your Fresh Milk, Every Morning ✓';

  @override
  String get signIn => 'Sign In';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get rememberMe => 'Remember me';

  @override
  String get forgotPassword => 'Forgot Password?';

  @override
  String get createAccount => 'Create an account';

  @override
  String get emailHint => 'name@example.com';

  @override
  String get passwordHint => '••••••••';

  @override
  String get chooseLanguage => 'Choose your language';

  @override
  String get onboardingTitle1 => 'Fresh Milk, Every Morning';

  @override
  String get onboardingDesc1 =>
      'Direct delivery from trusted local farms to your doorstep.';

  @override
  String get onboardingTitle2 => 'Smart Ledger & Easy Pause';

  @override
  String get onboardingDesc2 =>
      'Going out of town? Pause or resume deliveries with one tap.';

  @override
  String get onboardingTitle3 => 'Transparent Monthly Billing';

  @override
  String get onboardingDesc3 =>
      'Instant UPI payments and verified delivery receipts.';

  @override
  String get getStarted => 'Get Started';

  @override
  String get skip => 'Skip';

  @override
  String get next => 'Next';

  @override
  String get roleCustomer => 'Customer';

  @override
  String get roleSeller => 'Milkman';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get goodMorning => 'Good Morning';

  @override
  String get goodAfternoon => 'Good Afternoon';

  @override
  String get goodEvening => 'Good Evening';

  @override
  String get todayDelivery => 'Today\'s Delivery';

  @override
  String get todaysMorningMilk => 'Today\'s Morning Milk';

  @override
  String get morningDrop => 'Morning Drop';

  @override
  String get eveningDrop => 'Evening Drop';

  @override
  String deliveredAt(String time) {
    return 'Delivered at $time';
  }

  @override
  String expectedBy(String time) {
    return 'Expected by $time';
  }

  @override
  String get doorstepDrop => 'Doorstep Drop';

  @override
  String bottleReturned(String count) {
    return 'Bottle Returned: $count';
  }

  @override
  String get skipUpcomingDates => 'Skip upcoming dates';

  @override
  String get requestExtra => 'Request Extra';

  @override
  String get addForTomorrow => 'Add for Tomorrow';

  @override
  String get yourMilkman => 'Your Milkman';

  @override
  String dropsCount(String count) {
    return '$count+ drops';
  }

  @override
  String routeMorningTiming(String route, String startTime, String endTime) {
    return 'Route $route Morning ($startTime - $endTime)';
  }

  @override
  String monthlyBilling(String monthYear) {
    return 'Monthly Billing: $monthYear';
  }

  @override
  String get monthlyDues => 'Monthly Dues';

  @override
  String get deliveredThisMonth => 'Delivered This Month';

  @override
  String get pendingBalance => 'Pending Balance';

  @override
  String targetPlan(String target) {
    return 'Target: $target L plan';
  }

  @override
  String get statement => 'Statement';

  @override
  String payMonthlyDues(String amount) {
    return 'Pay Monthly Dues ₹$amount';
  }

  @override
  String get payNow => 'Pay Now';

  @override
  String get instantSettlementNote => 'GPay, PhonePe, Paytm Instant Settlement';

  @override
  String get pastDeliveries => 'Past Deliveries';

  @override
  String get navHome => 'Home';

  @override
  String get navOrders => 'Orders';

  @override
  String get navWallet => 'Wallet';

  @override
  String get navProfile => 'Profile';

  @override
  String get pauseMilkDelivery => 'Pause Milk Delivery';

  @override
  String get pauseMilkBadge => 'दूध बंद करें';

  @override
  String get activeDailySubscription => 'Active Daily Subscription';

  @override
  String get selectPauseDates => 'Select Pause Dates';

  @override
  String get fromDate => 'From Date';

  @override
  String get toDate => 'To Date';

  @override
  String totalPausedSummary(String days, String liters, String amount) {
    return '📅 Total Paused: $days Days • $liters L Saved • ₹$amount credited';
  }

  @override
  String get reasonForPause => 'Reason for Pause';

  @override
  String get reasonVacation => '🏖️ Going on Vacation / Out of Town';

  @override
  String get reasonFestival => '🎉 Festival / Family Function';

  @override
  String get reasonExcessMilk => '🥛 Excess Milk Stock at Home';

  @override
  String get reasonEmergency => '✈️ Emergency Travel';

  @override
  String get reasonOther => '📝 Other Reason';

  @override
  String get submitPauseRequest => 'Submit Pause Request (दूध बंद)';

  @override
  String get keepDeliveryActive => 'Keep Delivery Active • Cancel';

  @override
  String get requestExtraMilk => 'Request Extra Milk';

  @override
  String get extraMilkBadge => 'अतिरिक्त दूध';

  @override
  String get oneTimeExtraDesc =>
      'One-time extra quantity for upcoming delivery';

  @override
  String get selectMilkVariety => 'Select Milk Variety';

  @override
  String get freshCowMilkSub => '3.8% Fat • Light & Desi';

  @override
  String get thickBuffaloMilkSub => '6.8% Fat • Thick Malai';

  @override
  String get chooseDeliveryDay => 'Choose Delivery Day';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get dayAfter => 'Day After';

  @override
  String get pickDate => 'Pick Date';

  @override
  String get deliveryShift => 'Delivery Shift';

  @override
  String get stockGuaranteedNotice =>
      'Stock Guaranteed: Delivered alongside morning crate';

  @override
  String get deliverySurcharge => 'Delivery Surcharge';

  @override
  String get free => 'FREE';

  @override
  String get addToMonthlyKhata => 'Add to Monthly Khata (खाते में जोड़ें)';

  @override
  String confirmExtraMilkRequest(String amount) {
    return 'Confirm Extra Milk Request (₹$amount)';
  }

  @override
  String get monthlyMilkLogBilling => 'Monthly Milk Log & Billing';

  @override
  String selectedDateLabel(String date) {
    return 'Selected: $date';
  }

  @override
  String get monthlyConsumptionStatement => 'Monthly Consumption Statement';

  @override
  String get totalActiveDays => 'Total Active Days';

  @override
  String daysPaused(String count) {
    return '$count Days Paused';
  }

  @override
  String deliveredVolume(String milkType) {
    return 'Delivered Volume ($milkType)';
  }

  @override
  String get outstandingDues => 'Outstanding Dues';

  @override
  String get instantUpiPayment => 'Instant UPI Payment';

  @override
  String get settleMonthlyBill => 'Settle Monthly Bill';

  @override
  String get settleMonthlyBillHindi => 'दूध बिल भुगतान';

  @override
  String get netAmountDue => 'Net Amount Due';

  @override
  String dueByDate(String date) {
    return 'Due by $date';
  }

  @override
  String get liveDairyUpiQr => 'Live Dairy UPI QR';

  @override
  String get copyUpiId => 'Copy UPI ID';

  @override
  String get saveQrToGallery => 'Save QR to Gallery';

  @override
  String get fastPayViaApps => 'Fast Pay via UPI Apps';

  @override
  String get enterUtr => 'Paid via external app? Enter UTR';

  @override
  String get verifyUtr => 'Verify UTR';

  @override
  String get downloadPdfInvoice => 'Download Invoice (PDF)';

  @override
  String payViaInstantUpi(String amount) {
    return 'Pay ₹$amount via Instant UPI';
  }

  @override
  String get profileAndSettings => 'Profile & Settings';

  @override
  String get kycVerified => 'KYC Verified';

  @override
  String get activeDailyPlan => 'Active Daily Plan';

  @override
  String get changeQuantity => 'Change Quantity';

  @override
  String get gateInstructions => 'Gate Instructions';

  @override
  String get assignedDeliveryPartner => 'Assigned Delivery Partner';

  @override
  String get bottleReturnTracking => 'Bottle Return Tracking';

  @override
  String bottlesHeld(String count) {
    return '$count Held';
  }

  @override
  String get logoutOfMilkhub => 'Log Out of MilkHub';

  @override
  String get changeDailyQuantity => 'Change Daily Quantity';

  @override
  String get changeDailyQuantityHindi => 'मात्रा बदलें';

  @override
  String get updateDefaultPlanDesc =>
      'Update your default recurring daily milk plan';

  @override
  String get currentPlan => 'Current Plan';

  @override
  String get dailyCost => 'Daily Cost';

  @override
  String get estimatedMonthlyBill => 'Estimated Monthly Bill';

  @override
  String saveUpdateDailyQuantity(String qty) {
    return 'Save & Update Daily Quantity ($qty L)';
  }

  @override
  String keepCurrentQuantity(String qty) {
    return 'Keep Current Quantity ($qty L) • Cancel';
  }
}
