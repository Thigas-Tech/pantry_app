// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Pantry App';

  @override
  String get homeTab => 'Pantry';

  @override
  String get scanTab => 'Scan';

  @override
  String get shoppingTab => 'Shopping';

  @override
  String get settingsTab => 'Settings';

  @override
  String get expired => 'Expired';

  @override
  String get expiringSoon => 'Expiring soon';

  @override
  String get good => 'Good';

  @override
  String get emptyPantryTitle => 'Your pantry is empty';

  @override
  String get emptyPantrySubtitle =>
      'Scan a barcode or add a product manually to get started.';

  @override
  String get scanProduct => 'Scan a product';

  @override
  String get scanHint => 'Point the camera at a barcode';

  @override
  String get manualEntry => 'Enter manually';

  @override
  String get searchHint => 'Search products...';

  @override
  String get productDetail => 'Product details';

  @override
  String get addToPantry => 'Add to pantry';

  @override
  String get quantity => 'Quantity';

  @override
  String get unit => 'Unit';

  @override
  String get expiryDate => 'Expiry date';

  @override
  String get location => 'Location';

  @override
  String get notes => 'Notes';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get undo => 'Undo';

  @override
  String get itemDeleted => 'Item deleted';

  @override
  String get itemAdded => 'Item added to pantry';

  @override
  String get productNotFound => 'Product not found';

  @override
  String get offline => 'You are offline — showing cached data';

  @override
  String get addProductManually => 'Add product manually';

  @override
  String get productName => 'Product name';

  @override
  String get brand => 'Brand';

  @override
  String get barcode => 'Barcode';

  @override
  String get nameRequired => 'Name is required';

  @override
  String get barcodeRequired => 'Barcode is required';

  @override
  String get shoppingList => 'Shopping list';

  @override
  String get addItem => 'Add item';

  @override
  String get clearPurchased => 'Clear purchased';

  @override
  String get movePurchasedToPantry => 'Move purchased to pantry';

  @override
  String get purchased => 'Purchased';

  @override
  String get unpurchased => 'To buy';

  @override
  String get emptyShoppingList => 'Nothing to buy';

  @override
  String get settings => 'Settings';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get notifications => 'Expiry notifications';

  @override
  String get notificationsSubtitle => 'Remind me before items expire';

  @override
  String get pantries => 'Pantries';

  @override
  String get managePantries => 'Manage pantries';

  @override
  String get createPantry => 'Create pantry';

  @override
  String get renamePantry => 'Rename pantry';

  @override
  String get deletePantry => 'Delete pantry';

  @override
  String get pantryName => 'Pantry name';

  @override
  String get deletePantryConfirm => 'Delete this pantry and all its items?';

  @override
  String get confirm => 'Confirm';

  @override
  String get expiryReminderOneDayBefore => 'Expires tomorrow';

  @override
  String expiryReminderOneDayBeforeBody(Object product) {
    return '$product expires tomorrow.';
  }

  @override
  String get expiryReminderToday => 'Expires today';

  @override
  String expiryReminderTodayBody(Object product) {
    return '$product expires today.';
  }

  @override
  String get scanAgain => 'Scan again';

  @override
  String get recentScans => 'Recent scans';

  @override
  String get noRecentScans => 'No scans yet';

  @override
  String get nutritionPer100 => 'Nutrition per 100 g / 100 ml';

  @override
  String get energy => 'Energy';

  @override
  String get protein => 'Protein';

  @override
  String get carbs => 'Carbohydrates';

  @override
  String get fat => 'Fat';

  @override
  String get fiber => 'Fiber';

  @override
  String get salt => 'Salt';

  @override
  String get ingredients => 'Ingredients';

  @override
  String get servingSize => 'Serving size';

  @override
  String get category => 'Category';

  @override
  String get quantityLabel => 'Package quantity';

  @override
  String get pieces => 'pieces';

  @override
  String get grams => 'g';

  @override
  String get kilograms => 'kg';

  @override
  String get milliliters => 'ml';

  @override
  String get liters => 'L';

  @override
  String get pantry => 'Pantry';

  @override
  String get fridge => 'Fridge';

  @override
  String get freezer => 'Freezer';

  @override
  String get selectDate => 'Select date';

  @override
  String get noExpiryDate => 'No expiry date';

  @override
  String get addedToShoppingList => 'Added to shopping list';

  @override
  String get alreadyInPantry => 'Already in this pantry';

  @override
  String get dataTab => 'Data';

  @override
  String get metricsTitle => 'Spending data';

  @override
  String get monthlySpending => 'Monthly spending';

  @override
  String get spendingPerStore => 'Spending per store';

  @override
  String get totalSpent => 'Total spent';

  @override
  String get noPriceData => 'No price data yet';

  @override
  String get noPriceDataHint =>
      'Record prices on a product to see charts here.';

  @override
  String get priceHistory => 'Price history';

  @override
  String get addPrice => 'Add price';

  @override
  String get store => 'Store';

  @override
  String get price => 'Price';

  @override
  String get purchaseDate => 'Purchase date';

  @override
  String get packageQuantity => 'Package quantity';

  @override
  String get pricePerUnit => 'Price per unit';

  @override
  String get cheapestStore => 'Cheapest store';

  @override
  String get priceRecorded => 'Price recorded';

  @override
  String get priceChartTitle => 'Price over time by store';

  @override
  String get noHistoryForProduct => 'No price history for this product yet.';

  @override
  String get enterStore => 'Enter store name';

  @override
  String get enterPrice => 'Enter price';

  @override
  String get whatsNewTitle => 'What\'s new';

  @override
  String get whatsNewDismiss => 'Got it';

  @override
  String get sendFeedback => 'Send feedback';

  @override
  String get feedbackType => 'Type';

  @override
  String get feedbackTypeBug => 'Bug';

  @override
  String get feedbackTypeFeature => 'Feature request';

  @override
  String get feedbackTypeOther => 'Other';

  @override
  String get feedbackTitleLabel => 'Title';

  @override
  String get feedbackDescriptionLabel => 'Description';

  @override
  String get feedbackTitleTooShort => 'Title needs at least 5 characters';

  @override
  String get feedbackDescriptionTooShort =>
      'Description needs at least 10 characters';

  @override
  String get feedbackIncludeDiagnostics => 'Include diagnostics';

  @override
  String get feedbackIncludeDiagnosticsSubtitle =>
      'App version, Android version, device model and recent logs. You can review and remove them before submitting.';

  @override
  String get feedbackPrivacyNote =>
      'Reports are sent as public GitHub issues. Review the pre-filled content and remove anything personal before submitting.';

  @override
  String get feedbackSend => 'Send';

  @override
  String get feedbackSending => 'Sending...';

  @override
  String get feedbackDelivered =>
      'Opening GitHub so you can review and submit...';

  @override
  String get feedbackQueuedOffline =>
      'No internet: saved and will be sent automatically';

  @override
  String get feedbackQueuedFailed =>
      'Could not open now: saved and will retry automatically';

  @override
  String get feedbackError => 'Something went wrong while sending the feedback';

  @override
  String pendingFeedback(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pending reports',
      one: '1 pending report',
    );
    return '$_temp0';
  }

  @override
  String get retryNow => 'Try again now';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get scanModeBarcode => 'Barcode';

  @override
  String get scanModeReceipt => 'Receipt';

  @override
  String get scanReceiptHint =>
      'Point the camera at the QR code on the fiscal receipt';

  @override
  String get notAReceiptQr => 'This QR code is not a fiscal receipt';

  @override
  String get fetchingReceipt => 'Downloading the invoice...';

  @override
  String get receiptQueuedOffline =>
      'No internet: the receipt was saved and will be processed later';

  @override
  String get receiptFetchPending => 'This receipt has not been downloaded yet';

  @override
  String get receiptReviewTitle => 'Review receipt';

  @override
  String get identifyProduct => 'Identify product';

  @override
  String get unknownProductQuestion => 'Which product is this?';

  @override
  String get aliasSaved =>
      'Product identified — future receipts from this store will not ask again';

  @override
  String addItemsToPantry(int count) {
    return 'Add $count items to the pantry';
  }

  @override
  String itemsAdded(int count) {
    return '$count items added to the pantry';
  }

  @override
  String get receiptError => 'This receipt could not be processed';

  @override
  String get clearFiscalData => 'Clear fiscal data';

  @override
  String get clearFiscalDataConfirm =>
      'Delete all receipts, items and product aliases stored on this device?';

  @override
  String get fiscalDataCleared => 'Fiscal data deleted';

  @override
  String get proTitle => 'Pantry Pro';

  @override
  String get proIntro => 'Unlock the full Pantry App experience:';

  @override
  String get proFeatureUnlimitedPantries => 'Unlimited pantries';

  @override
  String get proFeatureMetrics => 'Advanced price metrics and data';

  @override
  String get proFeatureSupport => 'Support independent development';

  @override
  String get proActiveTitle => 'Pantry Pro is active';

  @override
  String get proActiveSubtitle => 'Thank you for supporting the app';

  @override
  String get proProductsUnavailable =>
      'Pro products are not available right now';

  @override
  String get proPurchaseFailed => 'Could not start the purchase';

  @override
  String get proRestore => 'Restore purchases';

  @override
  String get proRestoreDone => 'Purchases restored';

  @override
  String get proRestoreUnavailable => 'Store unavailable for restore';

  @override
  String get settingsPro => 'Pantry Pro';

  @override
  String get settingsRestorePurchases => 'Restore purchases';

  @override
  String get pantryLimitReached => 'Pantry limit reached';

  @override
  String pantryLimitReachedBody(int count) {
    return 'The free version includes up to $count pantries. Unlock unlimited pantries with Pantry Pro.';
  }

  @override
  String get viewPro => 'View Pantry Pro';

  @override
  String get adsPreferences => 'Ad preferences';

  @override
  String get exportBackup => 'Export backup';

  @override
  String get importBackup => 'Import backup';

  @override
  String get backupExported => 'Backup exported';

  @override
  String get backupImported =>
      'Backup imported — restart the app to see the restored data';

  @override
  String get backupFailed => 'Backup import failed';

  @override
  String get proFeatureBackup => 'Local backup export/import';
}
