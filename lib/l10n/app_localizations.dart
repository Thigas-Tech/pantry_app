import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('pt'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Pantry App'**
  String get appTitle;

  /// No description provided for @homeTab.
  ///
  /// In en, this message translates to:
  /// **'Pantry'**
  String get homeTab;

  /// No description provided for @scanTab.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get scanTab;

  /// No description provided for @shoppingTab.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get shoppingTab;

  /// No description provided for @settingsTab.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTab;

  /// No description provided for @expired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get expired;

  /// No description provided for @expiringSoon.
  ///
  /// In en, this message translates to:
  /// **'Expiring soon'**
  String get expiringSoon;

  /// No description provided for @good.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get good;

  /// No description provided for @emptyPantryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your pantry is empty'**
  String get emptyPantryTitle;

  /// No description provided for @emptyPantrySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scan a barcode or add a product manually to get started.'**
  String get emptyPantrySubtitle;

  /// No description provided for @scanProduct.
  ///
  /// In en, this message translates to:
  /// **'Scan a product'**
  String get scanProduct;

  /// No description provided for @scanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at a barcode'**
  String get scanHint;

  /// No description provided for @manualEntry.
  ///
  /// In en, this message translates to:
  /// **'Enter manually'**
  String get manualEntry;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search products...'**
  String get searchHint;

  /// No description provided for @productDetail.
  ///
  /// In en, this message translates to:
  /// **'Product details'**
  String get productDetail;

  /// No description provided for @addToPantry.
  ///
  /// In en, this message translates to:
  /// **'Add to pantry'**
  String get addToPantry;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @unit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unit;

  /// No description provided for @expiryDate.
  ///
  /// In en, this message translates to:
  /// **'Expiry date'**
  String get expiryDate;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @itemDeleted.
  ///
  /// In en, this message translates to:
  /// **'Item deleted'**
  String get itemDeleted;

  /// No description provided for @itemAdded.
  ///
  /// In en, this message translates to:
  /// **'Item added to pantry'**
  String get itemAdded;

  /// No description provided for @productNotFound.
  ///
  /// In en, this message translates to:
  /// **'Product not found'**
  String get productNotFound;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'You are offline — showing cached data'**
  String get offline;

  /// No description provided for @addProductManually.
  ///
  /// In en, this message translates to:
  /// **'Add product manually'**
  String get addProductManually;

  /// No description provided for @productName.
  ///
  /// In en, this message translates to:
  /// **'Product name'**
  String get productName;

  /// No description provided for @brand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get brand;

  /// No description provided for @barcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get barcode;

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name is required'**
  String get nameRequired;

  /// No description provided for @barcodeRequired.
  ///
  /// In en, this message translates to:
  /// **'Barcode is required'**
  String get barcodeRequired;

  /// No description provided for @shoppingList.
  ///
  /// In en, this message translates to:
  /// **'Shopping list'**
  String get shoppingList;

  /// No description provided for @addItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItem;

  /// No description provided for @clearPurchased.
  ///
  /// In en, this message translates to:
  /// **'Clear purchased'**
  String get clearPurchased;

  /// No description provided for @movePurchasedToPantry.
  ///
  /// In en, this message translates to:
  /// **'Move purchased to pantry'**
  String get movePurchasedToPantry;

  /// No description provided for @purchased.
  ///
  /// In en, this message translates to:
  /// **'Purchased'**
  String get purchased;

  /// No description provided for @unpurchased.
  ///
  /// In en, this message translates to:
  /// **'To buy'**
  String get unpurchased;

  /// No description provided for @emptyShoppingList.
  ///
  /// In en, this message translates to:
  /// **'Nothing to buy'**
  String get emptyShoppingList;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Expiry notifications'**
  String get notifications;

  /// No description provided for @notificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Remind me before items expire'**
  String get notificationsSubtitle;

  /// No description provided for @pantries.
  ///
  /// In en, this message translates to:
  /// **'Pantries'**
  String get pantries;

  /// No description provided for @managePantries.
  ///
  /// In en, this message translates to:
  /// **'Manage pantries'**
  String get managePantries;

  /// No description provided for @createPantry.
  ///
  /// In en, this message translates to:
  /// **'Create pantry'**
  String get createPantry;

  /// No description provided for @renamePantry.
  ///
  /// In en, this message translates to:
  /// **'Rename pantry'**
  String get renamePantry;

  /// No description provided for @deletePantry.
  ///
  /// In en, this message translates to:
  /// **'Delete pantry'**
  String get deletePantry;

  /// No description provided for @pantryName.
  ///
  /// In en, this message translates to:
  /// **'Pantry name'**
  String get pantryName;

  /// No description provided for @deletePantryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this pantry and all its items?'**
  String get deletePantryConfirm;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @expiryReminderOneDayBefore.
  ///
  /// In en, this message translates to:
  /// **'Expires tomorrow'**
  String get expiryReminderOneDayBefore;

  /// No description provided for @expiryReminderOneDayBeforeBody.
  ///
  /// In en, this message translates to:
  /// **'{product} expires tomorrow.'**
  String expiryReminderOneDayBeforeBody(Object product);

  /// No description provided for @expiryReminderToday.
  ///
  /// In en, this message translates to:
  /// **'Expires today'**
  String get expiryReminderToday;

  /// No description provided for @expiryReminderTodayBody.
  ///
  /// In en, this message translates to:
  /// **'{product} expires today.'**
  String expiryReminderTodayBody(Object product);

  /// No description provided for @scanAgain.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get scanAgain;

  /// No description provided for @recentScans.
  ///
  /// In en, this message translates to:
  /// **'Recent scans'**
  String get recentScans;

  /// No description provided for @noRecentScans.
  ///
  /// In en, this message translates to:
  /// **'No scans yet'**
  String get noRecentScans;

  /// No description provided for @nutritionPer100.
  ///
  /// In en, this message translates to:
  /// **'Nutrition per 100 g / 100 ml'**
  String get nutritionPer100;

  /// No description provided for @energy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get energy;

  /// No description provided for @protein.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get protein;

  /// No description provided for @carbs.
  ///
  /// In en, this message translates to:
  /// **'Carbohydrates'**
  String get carbs;

  /// No description provided for @fat.
  ///
  /// In en, this message translates to:
  /// **'Fat'**
  String get fat;

  /// No description provided for @fiber.
  ///
  /// In en, this message translates to:
  /// **'Fiber'**
  String get fiber;

  /// No description provided for @salt.
  ///
  /// In en, this message translates to:
  /// **'Salt'**
  String get salt;

  /// No description provided for @ingredients.
  ///
  /// In en, this message translates to:
  /// **'Ingredients'**
  String get ingredients;

  /// No description provided for @servingSize.
  ///
  /// In en, this message translates to:
  /// **'Serving size'**
  String get servingSize;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @quantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Package quantity'**
  String get quantityLabel;

  /// No description provided for @pieces.
  ///
  /// In en, this message translates to:
  /// **'pieces'**
  String get pieces;

  /// No description provided for @grams.
  ///
  /// In en, this message translates to:
  /// **'g'**
  String get grams;

  /// No description provided for @kilograms.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get kilograms;

  /// No description provided for @milliliters.
  ///
  /// In en, this message translates to:
  /// **'ml'**
  String get milliliters;

  /// No description provided for @liters.
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get liters;

  /// No description provided for @pantry.
  ///
  /// In en, this message translates to:
  /// **'Pantry'**
  String get pantry;

  /// No description provided for @fridge.
  ///
  /// In en, this message translates to:
  /// **'Fridge'**
  String get fridge;

  /// No description provided for @freezer.
  ///
  /// In en, this message translates to:
  /// **'Freezer'**
  String get freezer;

  /// No description provided for @selectDate.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get selectDate;

  /// No description provided for @noExpiryDate.
  ///
  /// In en, this message translates to:
  /// **'No expiry date'**
  String get noExpiryDate;

  /// No description provided for @addedToShoppingList.
  ///
  /// In en, this message translates to:
  /// **'Added to shopping list'**
  String get addedToShoppingList;

  /// No description provided for @alreadyInPantry.
  ///
  /// In en, this message translates to:
  /// **'Already in this pantry'**
  String get alreadyInPantry;

  /// No description provided for @dataTab.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get dataTab;

  /// No description provided for @metricsTitle.
  ///
  /// In en, this message translates to:
  /// **'Spending data'**
  String get metricsTitle;

  /// No description provided for @monthlySpending.
  ///
  /// In en, this message translates to:
  /// **'Monthly spending'**
  String get monthlySpending;

  /// No description provided for @spendingPerStore.
  ///
  /// In en, this message translates to:
  /// **'Spending per store'**
  String get spendingPerStore;

  /// No description provided for @totalSpent.
  ///
  /// In en, this message translates to:
  /// **'Total spent'**
  String get totalSpent;

  /// No description provided for @noPriceData.
  ///
  /// In en, this message translates to:
  /// **'No price data yet'**
  String get noPriceData;

  /// No description provided for @noPriceDataHint.
  ///
  /// In en, this message translates to:
  /// **'Record prices on a product to see charts here.'**
  String get noPriceDataHint;

  /// No description provided for @priceHistory.
  ///
  /// In en, this message translates to:
  /// **'Price history'**
  String get priceHistory;

  /// No description provided for @addPrice.
  ///
  /// In en, this message translates to:
  /// **'Add price'**
  String get addPrice;

  /// No description provided for @store.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get store;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @purchaseDate.
  ///
  /// In en, this message translates to:
  /// **'Purchase date'**
  String get purchaseDate;

  /// No description provided for @packageQuantity.
  ///
  /// In en, this message translates to:
  /// **'Package quantity'**
  String get packageQuantity;

  /// No description provided for @pricePerUnit.
  ///
  /// In en, this message translates to:
  /// **'Price per unit'**
  String get pricePerUnit;

  /// No description provided for @cheapestStore.
  ///
  /// In en, this message translates to:
  /// **'Cheapest store'**
  String get cheapestStore;

  /// No description provided for @priceRecorded.
  ///
  /// In en, this message translates to:
  /// **'Price recorded'**
  String get priceRecorded;

  /// No description provided for @priceChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Price over time by store'**
  String get priceChartTitle;

  /// No description provided for @noHistoryForProduct.
  ///
  /// In en, this message translates to:
  /// **'No price history for this product yet.'**
  String get noHistoryForProduct;

  /// No description provided for @enterStore.
  ///
  /// In en, this message translates to:
  /// **'Enter store name'**
  String get enterStore;

  /// No description provided for @enterPrice.
  ///
  /// In en, this message translates to:
  /// **'Enter price'**
  String get enterPrice;

  /// No description provided for @whatsNewTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get whatsNewTitle;

  /// No description provided for @whatsNewDismiss.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get whatsNewDismiss;

  /// No description provided for @sendFeedback.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get sendFeedback;

  /// No description provided for @feedbackType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get feedbackType;

  /// No description provided for @feedbackTypeBug.
  ///
  /// In en, this message translates to:
  /// **'Bug'**
  String get feedbackTypeBug;

  /// No description provided for @feedbackTypeFeature.
  ///
  /// In en, this message translates to:
  /// **'Feature request'**
  String get feedbackTypeFeature;

  /// No description provided for @feedbackTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get feedbackTypeOther;

  /// No description provided for @feedbackTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get feedbackTitleLabel;

  /// No description provided for @feedbackDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get feedbackDescriptionLabel;

  /// No description provided for @feedbackTitleTooShort.
  ///
  /// In en, this message translates to:
  /// **'Title needs at least 5 characters'**
  String get feedbackTitleTooShort;

  /// No description provided for @feedbackDescriptionTooShort.
  ///
  /// In en, this message translates to:
  /// **'Description needs at least 10 characters'**
  String get feedbackDescriptionTooShort;

  /// No description provided for @feedbackIncludeDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Include diagnostics'**
  String get feedbackIncludeDiagnostics;

  /// No description provided for @feedbackIncludeDiagnosticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'App version, Android version, device model and recent logs. You can review and remove them before submitting.'**
  String get feedbackIncludeDiagnosticsSubtitle;

  /// No description provided for @feedbackPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Reports are sent as public GitHub issues. Review the pre-filled content and remove anything personal before submitting.'**
  String get feedbackPrivacyNote;

  /// No description provided for @feedbackSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get feedbackSend;

  /// No description provided for @feedbackSending.
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get feedbackSending;

  /// No description provided for @feedbackDelivered.
  ///
  /// In en, this message translates to:
  /// **'Opening GitHub so you can review and submit...'**
  String get feedbackDelivered;

  /// No description provided for @feedbackQueuedOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet: saved and will be sent automatically'**
  String get feedbackQueuedOffline;

  /// No description provided for @feedbackQueuedFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open now: saved and will retry automatically'**
  String get feedbackQueuedFailed;

  /// No description provided for @feedbackError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while sending the feedback'**
  String get feedbackError;

  /// No description provided for @pendingFeedback.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 pending report} other{{count} pending reports}}'**
  String pendingFeedback(int count);

  /// No description provided for @retryNow.
  ///
  /// In en, this message translates to:
  /// **'Try again now'**
  String get retryNow;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @scanModeBarcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get scanModeBarcode;

  /// No description provided for @scanModeReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get scanModeReceipt;

  /// No description provided for @scanReceiptHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the QR code on the fiscal receipt'**
  String get scanReceiptHint;

  /// No description provided for @notAReceiptQr.
  ///
  /// In en, this message translates to:
  /// **'This QR code is not a fiscal receipt'**
  String get notAReceiptQr;

  /// No description provided for @fetchingReceipt.
  ///
  /// In en, this message translates to:
  /// **'Downloading the invoice...'**
  String get fetchingReceipt;

  /// No description provided for @receiptQueuedOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet: the receipt was saved and will be processed later'**
  String get receiptQueuedOffline;

  /// No description provided for @receiptFetchPending.
  ///
  /// In en, this message translates to:
  /// **'This receipt has not been downloaded yet'**
  String get receiptFetchPending;

  /// No description provided for @receiptReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review receipt'**
  String get receiptReviewTitle;

  /// No description provided for @identifyProduct.
  ///
  /// In en, this message translates to:
  /// **'Identify product'**
  String get identifyProduct;

  /// No description provided for @unknownProductQuestion.
  ///
  /// In en, this message translates to:
  /// **'Which product is this?'**
  String get unknownProductQuestion;

  /// No description provided for @aliasSaved.
  ///
  /// In en, this message translates to:
  /// **'Product identified — future receipts from this store will not ask again'**
  String get aliasSaved;

  /// No description provided for @addItemsToPantry.
  ///
  /// In en, this message translates to:
  /// **'Add {count} items to the pantry'**
  String addItemsToPantry(int count);

  /// No description provided for @itemsAdded.
  ///
  /// In en, this message translates to:
  /// **'{count} items added to the pantry'**
  String itemsAdded(int count);

  /// No description provided for @receiptError.
  ///
  /// In en, this message translates to:
  /// **'This receipt could not be processed'**
  String get receiptError;

  /// No description provided for @clearFiscalData.
  ///
  /// In en, this message translates to:
  /// **'Clear fiscal data'**
  String get clearFiscalData;

  /// No description provided for @clearFiscalDataConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all receipts, items and product aliases stored on this device?'**
  String get clearFiscalDataConfirm;

  /// No description provided for @fiscalDataCleared.
  ///
  /// In en, this message translates to:
  /// **'Fiscal data deleted'**
  String get fiscalDataCleared;

  /// No description provided for @proTitle.
  ///
  /// In en, this message translates to:
  /// **'Pantry Pro'**
  String get proTitle;

  /// No description provided for @proIntro.
  ///
  /// In en, this message translates to:
  /// **'Unlock the full Pantry App experience:'**
  String get proIntro;

  /// No description provided for @proFeatureUnlimitedPantries.
  ///
  /// In en, this message translates to:
  /// **'Unlimited pantries'**
  String get proFeatureUnlimitedPantries;

  /// No description provided for @proFeatureMetrics.
  ///
  /// In en, this message translates to:
  /// **'Advanced price metrics and data'**
  String get proFeatureMetrics;

  /// No description provided for @proFeatureSupport.
  ///
  /// In en, this message translates to:
  /// **'Support independent development'**
  String get proFeatureSupport;

  /// No description provided for @proActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Pantry Pro is active'**
  String get proActiveTitle;

  /// No description provided for @proActiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Thank you for supporting the app'**
  String get proActiveSubtitle;

  /// No description provided for @proProductsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Pro products are not available right now'**
  String get proProductsUnavailable;

  /// No description provided for @proPurchaseFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start the purchase'**
  String get proPurchaseFailed;

  /// No description provided for @proRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get proRestore;

  /// No description provided for @proRestoreDone.
  ///
  /// In en, this message translates to:
  /// **'Purchases restored'**
  String get proRestoreDone;

  /// No description provided for @proRestoreUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Store unavailable for restore'**
  String get proRestoreUnavailable;

  /// No description provided for @settingsPro.
  ///
  /// In en, this message translates to:
  /// **'Pantry Pro'**
  String get settingsPro;

  /// No description provided for @settingsRestorePurchases.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get settingsRestorePurchases;

  /// No description provided for @pantryLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Pantry limit reached'**
  String get pantryLimitReached;

  /// No description provided for @pantryLimitReachedBody.
  ///
  /// In en, this message translates to:
  /// **'The free version includes up to {count} pantries. Unlock unlimited pantries with Pantry Pro.'**
  String pantryLimitReachedBody(int count);

  /// No description provided for @viewPro.
  ///
  /// In en, this message translates to:
  /// **'View Pantry Pro'**
  String get viewPro;

  /// No description provided for @adsPreferences.
  ///
  /// In en, this message translates to:
  /// **'Ad preferences'**
  String get adsPreferences;

  /// No description provided for @exportBackup.
  ///
  /// In en, this message translates to:
  /// **'Export backup'**
  String get exportBackup;

  /// No description provided for @importBackup.
  ///
  /// In en, this message translates to:
  /// **'Import backup'**
  String get importBackup;

  /// No description provided for @backupExported.
  ///
  /// In en, this message translates to:
  /// **'Backup exported'**
  String get backupExported;

  /// No description provided for @backupImported.
  ///
  /// In en, this message translates to:
  /// **'Backup imported — restart the app to see the restored data'**
  String get backupImported;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup import failed'**
  String get backupFailed;

  /// No description provided for @proFeatureBackup.
  ///
  /// In en, this message translates to:
  /// **'Local backup export/import'**
  String get proFeatureBackup;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
