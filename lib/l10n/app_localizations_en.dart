// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appLanguage => 'Language';

  @override
  String get chooseLanguage => 'Choose Language';

  @override
  String get languageIndonesian => 'Bahasa Indonesia';

  @override
  String get languageEnglish => 'English';

  @override
  String get themeTitle => 'Theme';

  @override
  String get unitTitle => 'Unit';

  @override
  String get unitSubtitle =>
      'Display unit for amounts in balance, send, receive, and history';

  @override
  String get themeSubtitle => 'Dark or light, as you like';

  @override
  String get changeThemeTooltip => 'Change theme';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get greetingNight => 'Good night';

  @override
  String get bootConnecting => 'Connecting to LSP…';

  @override
  String get splashTagline => 'Your money, your control.';

  @override
  String get bootFailedTitle => 'Failed to connect node';

  @override
  String get bootFailedRetry => 'Try again';

  @override
  String get bootOfflineButton => 'Continue without internet';

  @override
  String get bootTakingLong => 'Taking a while to connect?';

  @override
  String get bootSkippingToOffline => 'Preparing offline mode…';

  @override
  String get offlineSessionChip =>
      'No internet — only paths that are already ready can be used';

  @override
  String get bootGenericError =>
      'Something went wrong while starting the wallet.';

  @override
  String get lspNodeIdMissing =>
      'lspNodeId is not set in lib/config.dart — ask the operator for the LSP node id.';

  @override
  String seedCorrupt(int length, String path) {
    return 'Seed file corrupted (length $length, must be 64). Delete $path to regenerate (OLD FUNDS WILL BE LOST).';
  }

  @override
  String get seedSecureCorrupt =>
      'Seed in secure storage is corrupted. Restore the wallet from the 12-word backup phrase.';

  @override
  String get exitTitle => 'Exit ELNUX?';

  @override
  String get exitBody =>
      'The app will close. Payments to your ELNUX invoice will be held by the LSP and you will be notified — open ELNUX to receive them.';

  @override
  String get cancel => 'Cancel';

  @override
  String get exitConfirm => 'Exit';

  @override
  String get totalBalance => 'Total Balance';

  @override
  String get balanceViaLsp => 'Via LSP';

  @override
  String get balanceDirectChannel => 'Direct channels';

  @override
  String get balanceOnchain => 'On-chain';

  @override
  String get balanceSpendable => 'Spendable';

  @override
  String get balanceClosing =>
      'Channel closure broadcast — awaiting block confirmation';

  @override
  String get balanceTimelock => 'Awaiting timelock';

  @override
  String balanceTimelockUnlocks(int height) {
    return 'unlocks ~block $height';
  }

  @override
  String get balanceLspShort => 'LSP';

  @override
  String get balanceSelf => 'Self';

  @override
  String get balanceDirectShort => 'Direct';

  @override
  String get onchainTitle => 'On-chain Wallet';

  @override
  String get onchainSubtitle => 'On-chain balance and deposit address';

  @override
  String get onchainTotal => 'Total';

  @override
  String get onchainAddress => 'Deposit address';

  @override
  String get onchainAddressHint =>
      'Send NUX to this address to fund the on-chain wallet. The address stays the same until you ask for a new one.';

  @override
  String get onchainCopied => 'Address copied';

  @override
  String get onchainLoadFailed => 'Could not load the on-chain wallet';

  @override
  String get onchainNewAddress => 'New address';

  @override
  String get onchainPendingTitle => 'Incoming deposits';

  @override
  String get onchainPendingHint =>
      'Usable from 1 confirmation; 6 confirmations recommended.';

  @override
  String onchainDepositConfirmations(int done, int required) {
    return 'Confirmation $done/$required';
  }

  @override
  String onchainDepositWaitingFirst(int required) {
    return '0/$required — waiting for the first block';
  }

  @override
  String get onchainDepositConfirmationsUnknown => 'Confirmations unavailable';

  @override
  String get onchainSendTitle => 'Send On-chain';

  @override
  String get onchainSendButton => 'Send On-chain';

  @override
  String get onchainSendAddressLabel => 'Destination address';

  @override
  String get onchainSendAddressHint => 'Paste or scan the destination address';

  @override
  String get onchainSendAmountLabel => 'Amount';

  @override
  String get onchainSendAll => 'Send all';

  @override
  String onchainSendSpendable(String amount) {
    return 'Sendable: $amount';
  }

  @override
  String onchainSendFeeEstimate(String amount) {
    return 'Network fee (estimate): ≈ $amount';
  }

  @override
  String get onchainSendFeeFallback =>
      'Fee estimate unavailable — using the network minimum rate. The transaction may wait longer for confirmation.';

  @override
  String onchainSendReceivedEstimate(String amount) {
    return 'Destination receives (estimate): ≈ $amount';
  }

  @override
  String get onchainSendAddressEmpty =>
      'Paste or scan a destination address first.';

  @override
  String get onchainSendAddressInvalid =>
      'That destination address is not valid. Check it character by character.';

  @override
  String get onchainSendAddressWrongNetworkMainnet =>
      'That is a testnet address — this app is mainnet. Use a mainnet address (nu1…).';

  @override
  String get onchainSendAddressWrongNetworkTestnet =>
      'That is a mainnet address — this app is testnet. Use a testnet address (tn1…).';

  @override
  String get onchainSendAmountInvalid => 'That amount is not valid.';

  @override
  String get onchainSendAmountTooSmall =>
      'That amount is too small to send on-chain.';

  @override
  String get onchainSendAmountTooBig =>
      'Amount + fee exceeds the sendable balance.';

  @override
  String get onchainSendConfirmTitle => 'Send on-chain?';

  @override
  String get onchainSendConfirmBody =>
      'Check the destination address character by character. An on-chain send cannot be undone.';

  @override
  String onchainSendConfirmAmount(String amount) {
    return 'Amount: $amount';
  }

  @override
  String get onchainSendConfirmAll =>
      'Send all sendable balance (channel reserve is kept).';

  @override
  String onchainSendConfirmFee(String amount) {
    return 'Network fee (estimate): ≈ $amount';
  }

  @override
  String get onchainSendConfirmMining =>
      'Confirmation follows the network mining schedule — waiting is normal.';

  @override
  String get onchainSendConfirmButton => 'Send';

  @override
  String get onchainSendSending => 'Sending…';

  @override
  String get onchainSendSuccessTitle => 'Broadcast to the network';

  @override
  String get onchainSendSuccessBody =>
      'The transaction is broadcast and waiting for scheduled network confirmation. It shows in History as processing until confirmed.';

  @override
  String get onchainSendTxid => 'Transaction ID';

  @override
  String get onchainSendFailed => 'Send failed. No funds moved — try again.';

  @override
  String get onchainSendClearAddress => 'Clear address';

  @override
  String get onchainSendBack => 'Back';

  @override
  String get onchainRefreshing => 'Refreshing balance…';

  @override
  String get onchainHistoryTitle => 'On-chain send history';

  @override
  String get onchainHistoryHint =>
      'Stored on this phone only, starting from sends after this feature arrived.';

  @override
  String get onchainHistoryEmpty => 'No on-chain sends from this app yet.';

  @override
  String get onchainHistoryWaiting =>
      'Waiting for scheduled network confirmation';

  @override
  String get onchainHistoryDone => 'Confirmed';

  @override
  String get onchainHistoryFailed => 'Failed';

  @override
  String get onchainHistoryCopyTxid => 'Copy transaction ID';

  @override
  String get networkTestnet => 'Lightning Network • Testnet';

  @override
  String get networkMainnet => 'Lightning Network • Mainnet';

  @override
  String get lightningActive => 'Lightning active — ready for instant receive';

  @override
  String get lightningConnecting => 'Connecting Lightning…';

  @override
  String get lightningLspDisconnected => 'LSP not connected';

  @override
  String get legacyStrip =>
      'This wallet has no backup phrase yet. Open the Profile tab to create a new wallet with a phrase before receiving funds.';

  @override
  String get send => 'Send';

  @override
  String get receive => 'Receive';

  @override
  String get activity => 'Activity';

  @override
  String get seeAll => 'See all';

  @override
  String get noActivity => 'No activity yet';

  @override
  String get market => 'Explore';

  @override
  String get jelajahSource => 'Market price — CoinPaprika';

  @override
  String jelajahUpdated(String time) {
    return 'Updated $time';
  }

  @override
  String get jelajahChange24h => '24h change';

  @override
  String get jelajahBlockHeight => 'Block height';

  @override
  String get jelajahDirectory => 'Merchant Directory';

  @override
  String get jelajahSearchHint => 'Search merchants or goods…';

  @override
  String get jelajahAllCities => 'All cities';

  @override
  String get jelajahPointsProgram => 'Tokow Points Program';

  @override
  String get jelajahCopyOffer => 'Copy Offer';

  @override
  String get jelajahOfferCopied => 'Offer copied';

  @override
  String get jelajahEmpty =>
      'No merchants are listed yet. Merchant owners can register their shop through the Nusacoin community channels.';

  @override
  String get jelajahNoResults => 'No merchants match your search.';

  @override
  String get jelajahDisclaimer =>
      'Market information from public sources. Not financial advice.';

  @override
  String jelajahDirectoryUpdated(String time) {
    return 'Directory updated $time';
  }

  @override
  String get rentalTitle => 'Rent a Channel';

  @override
  String get rentalSubtitle =>
      'Borrow receiving capacity from the LSP — no on-chain funds needed, ready to use right away.';

  @override
  String get rentalCapacity => 'Capacity';

  @override
  String get rentalDuration => 'Duration';

  @override
  String get rentalFee => 'Fee';

  @override
  String rentalDays(int days) {
    return '$days days';
  }

  @override
  String get rentalTierKecil => 'Small';

  @override
  String get rentalTierSedang => 'Medium';

  @override
  String get rentalTierBesar => 'Large';

  @override
  String get rentalTierRaksasa => 'Giant';

  @override
  String get rentalTierPaus => 'Whale';

  @override
  String get rentalTierJumbo => 'Jumbo';

  @override
  String get rentalTierKolosal => 'Colossal';

  @override
  String get rentalTierTitan => 'Titan';

  @override
  String get rentalTierLegenda => 'Legend';

  @override
  String get rentalRentButton => 'Rent';

  @override
  String rentalRentPayButton(String fee) {
    return 'Rent — pay $fee';
  }

  @override
  String get rentalBenefitNoCapital =>
      'No on-chain funds needed — the channel capacity is LSP treasury money; you only pay the fee.';

  @override
  String get rentalBenefitNoWait =>
      'No on-chain confirmation wait — the channel is ready to use right after paying.';

  @override
  String get rentalStayConnectedTitle =>
      'Stay in the app until the channel is ready';

  @override
  String get rentalStayConnectedBody =>
      'Do not close ELNUX yet — the channel opens through this phone\'s connection. If the phone disconnects, the service waits until it reconnects.';

  @override
  String get rentalStayConnectedHint =>
      'Stay in the app until the channel is ready — do not close ELNUX yet.';

  @override
  String get rentalPayTitle => 'Pay the rental fee';

  @override
  String rentalPayFromBalanceHint(String fee) {
    return 'The $fee fee is paid from your ELNUX balance (off-chain, through an existing channel).';
  }

  @override
  String get rentalPayFromBalance => 'Pay from ELNUX Balance';

  @override
  String get rentalPayInvoiceLabel => 'Fee invoice';

  @override
  String get rentalPayExpiry =>
      'Pay within 15 minutes, or the order cancels automatically.';

  @override
  String get rentalPaying => 'Sending payment…';

  @override
  String get rentalPayFailed =>
      'Payment failed — check your balance and connection, then try again.';

  @override
  String get rentalCopyInvoice => 'Copy Invoice';

  @override
  String get rentalInvoiceCopied => 'Invoice copied';

  @override
  String get rentalWaitPayment =>
      'Payment sent — waiting for the service to confirm…';

  @override
  String get rentalPaid =>
      'Payment received — the service is opening the channel…';

  @override
  String get rentalOpening => 'Opening the channel…';

  @override
  String get rentalActive => 'Rental channel active';

  @override
  String rentalCanReceive(String amount) {
    return 'You can receive up to about $amount';
  }

  @override
  String rentalRemainingDays(int days, int hours) {
    return '$days days $hours hours left';
  }

  @override
  String rentalRemainingHours(int hours, int minutes) {
    return '$hours hours $minutes min left';
  }

  @override
  String rentalRemainingMinutes(int minutes) {
    return '$minutes min left';
  }

  @override
  String get rentalExpired => 'Rental period over';

  @override
  String rentalExpiresOn(String date) {
    return 'Ends $date';
  }

  @override
  String rentalChannelLabel(String label) {
    return 'Rental $label';
  }

  @override
  String get rentalClosing => 'Rental period over — closing the channel…';

  @override
  String get rentalDone => 'Rental finished — the channel is closed.';

  @override
  String get rentalFailed => 'Order cancelled — the fee was not paid in time.';

  @override
  String get rentalNewOrder => 'Create a New Order';

  @override
  String get rentalDoneButton => 'Done';

  @override
  String get rentalLoadFailed =>
      'Could not load packages — check your connection and try again.';

  @override
  String get rentalRetry => 'Try Again';

  @override
  String get rentalTrackTitle =>
      'Older order not showing? Find it by order ID.';

  @override
  String get rentalTrackHint => 'Order ID, e.g. sewa-…';

  @override
  String get rentalTrackButton => 'Find';

  @override
  String get rentalTrackFound => 'Order found — added to your rentals.';

  @override
  String get rentalTrackNotFound =>
      'Order not found — check the order ID and try again.';

  @override
  String get rentalTooManyOrders =>
      'Too many active orders for this wallet (max 3).';

  @override
  String get rentalNoTreasury =>
      'Not enough treasury funds for this package — try a smaller one.';

  @override
  String get rentalCtrlError =>
      'The rental service is having trouble — try again shortly.';

  @override
  String get rentalOrderFailed => 'Could not create the rental order.';

  @override
  String get rentalNodeNotReady =>
      'Wallet is not running — open the wallet first.';

  @override
  String get rentalPollFailed => 'Could not load the latest status — retrying…';

  @override
  String get profileNodeId => 'Wallet Node ID';

  @override
  String get profileNodeIdSubtitle =>
      'Used for channel rentals and manual phone-to-phone connections.';

  @override
  String get profileNodeNotReady =>
      'Wallet is not running — the node ID appears once the wallet is running.';

  @override
  String get home => 'Home';

  @override
  String get history => 'History';

  @override
  String get profile => 'Profile';

  @override
  String get received => 'Received';

  @override
  String get sent => 'Sent';

  @override
  String get pending => 'Pending';

  @override
  String get processing => 'Processing';

  @override
  String get failed => 'Failed';

  @override
  String get noTransactions =>
      'No transactions yet. Incoming and outgoing payments will appear here.';

  @override
  String get txDetailTitle => 'Transaction Details';

  @override
  String get txType => 'Type';

  @override
  String get txStatus => 'Status';

  @override
  String get txTime => 'Time';

  @override
  String get txPaymentId => 'Payment ID';

  @override
  String get txPaymentHash => 'Payment Hash';

  @override
  String get txNote => 'Note';

  @override
  String get txSucceeded => 'Succeeded';

  @override
  String get txExpiredBadge => 'Expired';

  @override
  String get txInvoiceExpiredNote =>
      'This invoice has expired and can no longer be paid. Create a new invoice to receive a payment.';

  @override
  String get txInvoiceNotSavedNote =>
      'This invoice was created before the saved-invoice feature existed, so its invoice string was not stored in the app and cannot be shown again.';

  @override
  String get txProcessingNote =>
      'Your money is safe and is waiting for its turn to be recorded on the network. It will complete on its own.';

  @override
  String get txJitNote =>
      'This payment also created a new receiving channel for you, so a 0.5% creation fee was deducted. Payments that follow through this channel won\'t be charged this fee.';

  @override
  String get txHeldNote =>
      'Held by the LSP while the app was closed, then forwarded when the app was opened again.';

  @override
  String get txCopied => 'Copied';

  @override
  String get receiveRestoredHint =>
      'Your last unpaid invoice was restored from storage.';

  @override
  String get receivePendingTitle => 'Invoices awaiting payment';

  @override
  String get receivePendingHint =>
      'Tap an invoice to show its QR and complete the payment. Invoices that are paid or expired leave this list on their own.';

  @override
  String receivePendingRemaining(String duration) {
    return '$duration left';
  }

  @override
  String get receivePendingAlreadyPaid =>
      'That invoice turns out to be paid already, so it was removed from the list.';

  @override
  String get receiveRestoredJitSkippedHint =>
      'Your previous invoice was not restored so a payment cannot get stuck. The amount is filled in — tap Create Invoice for a fresh invoice.';

  @override
  String get backupWallet => 'Backup Wallet';

  @override
  String get legacyWalletSubtitle =>
      'This wallet was created before the backup phrase feature existed';

  @override
  String get backupSubtitle => 'View your wallet backup phrase';

  @override
  String get noPhraseTitle => 'This wallet has no backup phrase';

  @override
  String get noPhraseBody =>
      'This wallet was created by a previous app version that stored keys without a phrase. If the phone is lost or damaged, funds in this wallet cannot be recovered.\n\nIf this wallet is still EMPTY (never received funds), create a new phrase-backed wallet now:';

  @override
  String get createNewWalletTitle => 'Create a new wallet?';

  @override
  String get deleteOldWalletBody =>
      'The old wallet will be PERMANENTLY DELETED along with all its data. Continue ONLY if the old wallet is still empty — any funds in it will be lost forever.';

  @override
  String get deleteAndCreate => 'Delete & create new';

  @override
  String get createNewWalletButton => 'Create a new wallet with a phrase';

  @override
  String get networkTestnetLabel => 'Network: Nusacoin Testnet';

  @override
  String get networkMainnetLabel => 'Network: Nusacoin Mainnet';

  @override
  String appVersionLabel(String version, String build) {
    return 'Version $version • Build $build';
  }

  @override
  String get backupWarning =>
      'Write these words on paper and store them somewhere safe. Anyone who has these words can take your funds.';

  @override
  String get showBackupWords => 'Show Backup Words';

  @override
  String get backupCopied => 'Backup words copied';

  @override
  String get copy => 'Copy';

  @override
  String get backupConfirmed => 'I have written these words somewhere safe';

  @override
  String get done => 'Done';

  @override
  String get invalidAmount => 'Enter a valid amount';

  @override
  String receiveInvoiceDesc(String amount) {
    return 'Receive $amount';
  }

  @override
  String get receiveNoteLabel => 'Note (optional)';

  @override
  String get receiveNoteHint => 'e.g. November fees';

  @override
  String get receiveExpiryLabel => 'Valid for';

  @override
  String get receiveExpiry1h => '1 hour';

  @override
  String get receiveExpiry24h => '24 hours';

  @override
  String get receiveExpiry30h => '30 hours';

  @override
  String get receiveExpiry48h => '2 days';

  @override
  String get createInvoiceFailed => 'Failed to create invoice. Try again.';

  @override
  String get receivePendingQuota =>
      'Too many unpaid invoices. Pay one or wait for one to expire, then try again.';

  @override
  String receiveHoldNote(String duration) {
    return 'This invoice is valid for $duration. A payment sent while the app is closed is held by the LSP and forwarded when the app is opened again.';
  }

  @override
  String get receiveHoldUnavailableNote =>
      'A regular invoice was created — receiving while the app is closed is currently unavailable. Keep the app open when the payment is sent so it can arrive.';

  @override
  String get receiveJitMinimumNote =>
      'For your first receive (which also creates your receiving channel), the smallest amount is 1,000 nusan. Once your channel is ready, you can receive any amount, including less than 1,000 nusan.';

  @override
  String get receiveTitle => 'Receive NUX';

  @override
  String get jitInfo =>
      'Lightning invoice with an instant channel (JIT). No need to wait for block confirmation.';

  @override
  String get amountLabel => 'Amount';

  @override
  String get createInvoice => 'Create Invoice';

  @override
  String get paymentReceived => 'Payment Received';

  @override
  String receivedAmount(String amount) {
    return '+$amount';
  }

  @override
  String get fundsArrived => 'Funds have arrived in your Lightning channel.';

  @override
  String get invoiceTitle => 'Lightning Invoice';

  @override
  String get invoiceCopied => 'Invoice copied';

  @override
  String get shareInvoiceHint =>
      'Share this invoice with the sender. The channel will open automatically when the payment is received.';

  @override
  String get staticCodeTitle => 'Static Payment Code';

  @override
  String get staticCodeHint =>
      'This code can be used again and again with no expiry — share it once, and the payer chooses the amount each time they pay.';

  @override
  String get staticCodeInactive =>
      'Static code is not active yet. Receive one payment via an invoice first — once the first path is in place, this code activates on its own.';

  @override
  String get staticCodeCopied => 'Payment code copied';

  @override
  String get staticCodeNeedsConnection =>
      'Your payment code is created once the wallet is connected. Check your connection, then try again.';

  @override
  String get staticCodeFailed =>
      'Couldn\'t create your payment code. Try again.';

  @override
  String get staticCodeOfflineNote =>
      'Static Payment Code can\'t be used without internet — receive with the invoice above.';

  @override
  String get staticOfferDescription => 'ELNUX payment code';

  @override
  String get confirmPayOfferTitle => 'Pay this payment code?';

  @override
  String sendOfferAmountLine(String amount) {
    return 'Amount: $amount';
  }

  @override
  String get sendOfferVariableHint =>
      'This payment code doesn\'t set an amount — choose how much to pay.';

  @override
  String get sendOfferInvalid => 'This payment code is invalid.';

  @override
  String get sendOfferExpired => 'This payment code has expired.';

  @override
  String get sendLnurlHint => 'Recipient LNURL code — choose how much to pay.';

  @override
  String sendLnurlRange(String min, String max) {
    return 'Payable: $min – $max';
  }

  @override
  String get sendLnurlResolving => 'Checking the recipient LNURL code…';

  @override
  String get sendLnurlInvalid => 'This LNURL code is invalid.';

  @override
  String get sendLnurlUnreachable =>
      'The recipient server is unreachable. Check your internet connection, then try again.';

  @override
  String get sendLnurlRejected => 'The recipient server rejected this payment.';

  @override
  String sendLnurlAmountRange(String min, String max) {
    return 'Amount outside the recipient range. Payable: $min – $max.';
  }

  @override
  String get sendLnurlInvoiceMismatch =>
      'The invoice from the recipient server does not match the requested amount. Payment cancelled.';

  @override
  String get confirmPayLnurlTitle => 'Pay this recipient?';

  @override
  String get pasteInvoiceFirst => 'Paste an invoice first';

  @override
  String get invalidInvoice => 'This is not a valid Lightning invoice';

  @override
  String get payFailed => 'Payment failed. Try again.';

  @override
  String get payWaitingOutcome => 'Waiting for the final payment result…';

  @override
  String get payFailedFinal =>
      'Payment failed. No funds were sent and your balance is unchanged.';

  @override
  String get payStillPending =>
      'The payment is still being processed past the wait limit. Its final result will appear in History — do not pay the same invoice again until its status is clear.';

  @override
  String get sendTitle => 'Send NUX';

  @override
  String get sendInfo =>
      'Paste or scan a recipient Lightning invoice / LNURL code. Instant payment via channel.';

  @override
  String sendableLine(String amount) {
    return 'Available to send: $amount';
  }

  @override
  String sendableLineDirect(String amount) {
    return 'Available to send via the direct path: $amount';
  }

  @override
  String receivableLine(String amount) {
    return 'You can receive: $amount';
  }

  @override
  String receiveExceedsReceivable(String receivable) {
    return 'This amount is more than you can currently receive ($receivable). The invoice can still be made — a new receiving channel will be opened for you (0.5% fee).';
  }

  @override
  String receiveExceedsReceivableSmall(String receivable) {
    return 'This amount is more than you can currently receive ($receivable). A new receiving channel can only be opened for 1,000 nusan or more.';
  }

  @override
  String get receiveOfflineActiveLinked =>
      'Offline Mode is on and connected — invoices are created through the direct channel, without instant channels (JIT).';

  @override
  String get receiveOfflineActiveSearching =>
      'Offline Mode is on — looking for a nearby device. Turn it off in the Offline Mode screen when not in use.';

  @override
  String get sendInsufficientBalance =>
      'Your balance is not enough to pay this invoice.';

  @override
  String get sendOwnInvoice =>
      'This is your own invoice. You can\'t pay an invoice you created — ask someone else for theirs.';

  @override
  String sendReserveNote(String reserve, String sendable) {
    return 'This amount can\'t be sent yet. Of your balance, $reserve is always kept aside as a safety reserve for your payment channel — it stays yours, it is not a fee, and it returns in full if the channel is closed. You can currently send: $sendable.';
  }

  @override
  String get sendZeroSendableHint =>
      'Receive a payment first so your balance rises above the reserve — after that you can send again.';

  @override
  String sendOfflinePeerLimit(String amount) {
    return 'This amount exceeds what can be sent to the linked device. The limit right now is $amount.';
  }

  @override
  String sendOfflinePeerLimitReserve(String balance, String reserve) {
    return 'Of $balance on this path, $reserve is kept aside as a channel safety reserve — still yours, returned in full when the path is closed.';
  }

  @override
  String get sendOfflineRouteFailed =>
      'The path to the linked device cannot carry this amount. Try a smaller amount.';

  @override
  String get backToHome => 'Back to Home';

  @override
  String get paste => 'Paste';

  @override
  String get scanQr => 'Scan QR';

  @override
  String get pay => 'Pay';

  @override
  String get confirmPayTitle => 'Pay this invoice?';

  @override
  String get confirmPayBody =>
      'Lightning payments are instant and cannot be cancelled. Double-check the invoice below before continuing.';

  @override
  String confirmPayAmountLine(String amount) {
    return 'Amount: $amount';
  }

  @override
  String get paymentSuccess => 'Payment Successful!';

  @override
  String get scanTitle => 'Scan QR Invoice';

  @override
  String get cameraDenied =>
      'Camera permission denied. Enable camera permission for ELNUX in phone Settings, then try again.';

  @override
  String get cameraUnavailable => 'Camera cannot be opened on this device.';

  @override
  String get pointCamera => 'Point the camera at the QR invoice';

  @override
  String get scanFromGallery => 'Choose from gallery';

  @override
  String get scanNoQrFound => 'No QR code found in that image';

  @override
  String get errorConnection =>
      'Cannot connect. Check your internet connection, then try again.';

  @override
  String get errorBalance => 'Insufficient balance.';

  @override
  String get errorInvoice => 'Invoice is invalid or has expired.';

  @override
  String get errorWalletData =>
      'Wallet data is corrupted. Contact the operator for help.';

  @override
  String get restoreWallet => 'Restore Wallet';

  @override
  String get restoreSubtitle => 'Restore your wallet from a backup phrase';

  @override
  String get restoreIntro =>
      'Enter the backup phrase of the wallet you want to restore. ELNUX phrases are in English, in the original order.';

  @override
  String get restoreHint =>
      'Paste the phrase, separating each word with a space';

  @override
  String restoreWordCount(int count) {
    return '$count words';
  }

  @override
  String get restoreInvalidCount =>
      'The phrase must have 12, 15, 18, 21, or 24 words (ELNUX phrases have 12 words).';

  @override
  String get restoreInvalidWords =>
      'Invalid phrase — check the spelling and word order.';

  @override
  String get restoreButton => 'Restore Wallet';

  @override
  String get restoreConfirmTitle => 'Restore this wallet?';

  @override
  String get restoreConfirmBody =>
      'The active wallet will be PERMANENTLY DELETED with all its data. Restoring any phrase — including another wallet\'s phrase — deletes this wallet and its channels. Continue ONLY if the active wallet is still empty, or its phrase is already backed up. A phrase restores the wallet — Lightning channel states are not restored.';

  @override
  String get restoreConfirmAction => 'Delete & Restore';

  @override
  String get restoreWorking => 'Restoring wallet…';

  @override
  String get restoreSuccess => 'Wallet restored successfully';

  @override
  String get restoreFailed => 'Failed to restore the wallet. Try again.';

  @override
  String get shareLog => 'Share Log';

  @override
  String get shareLogSubtitle =>
      'Send the node\'s technical log when something goes wrong';

  @override
  String get shareLogUnavailable => 'The log isn\'t available yet.';

  @override
  String get shareLogFailed => 'Couldn\'t share the log. Try again.';

  @override
  String get shareLogChoiceTitle => 'Which log should I share?';

  @override
  String get shareLogChoiceBody =>
      'The redacted log hides node IDs, payment hashes, txids, addresses, and IP addresses — safe to share with anyone. The full log contains everything — only send it to a developer you trust.';

  @override
  String get shareLogRedacted => 'Redacted (recommended)';

  @override
  String get shareLogFull => 'Full (for developers)';

  @override
  String get printer => 'Printer';

  @override
  String get printerSubtitle => 'Receipt printer, test print, header & footer';

  @override
  String get printerSettings => 'Printer Settings';

  @override
  String get printerSelect => 'Select printer';

  @override
  String get printerNoneSelected => 'No printer selected';

  @override
  String get printerNoPaired =>
      'No paired printers found. Pair the printer in Android Bluetooth settings first.';

  @override
  String get printerTest => 'Test Print';

  @override
  String get printerHeader => 'Header text';

  @override
  String get printerHeaderHint =>
      'Printed at the top of every receipt (e.g. shop name and address)';

  @override
  String get printerFooter => 'Footer text';

  @override
  String get printerFooterHint => 'Printed at the bottom of every receipt';

  @override
  String get print => 'Print';

  @override
  String get printSuccess => 'Receipt printed';

  @override
  String get printFailed => 'Couldn\'t print. Check the printer and try again.';

  @override
  String get printNoPrinter =>
      'No printer selected yet. Choose one in Profile, Printer.';

  @override
  String get printBluetoothOff => 'Bluetooth is off. Turn it on and try again.';

  @override
  String get printPermissionDenied =>
      'Bluetooth permission is needed to use the printer.';

  @override
  String get receiptDefaultFooter => 'Thank you';

  @override
  String get printerSearchHint => 'Search by name or address';

  @override
  String get printerTurnOn => 'Turn on Bluetooth';

  @override
  String get printerScan => 'Scan for printers';

  @override
  String get printerScanning => 'Scanning…';

  @override
  String get printerDiscovered => 'Found devices';

  @override
  String get printerTapToPair => 'Tap to pair and select';

  @override
  String get printerBondFailed => 'Couldn\'t pair with that device.';

  @override
  String get printerPairedSelected => 'Printer paired and selected';

  @override
  String get historyExport => 'Export CSV';

  @override
  String get historyExportFailed => 'Couldn\'t create the CSV file.';

  @override
  String get historyFilter => 'Date filter';

  @override
  String get historyLast7Days => 'Last 7 days';

  @override
  String get historyLast30Days => 'Last 30 days';

  @override
  String get historyCustomRange => 'Custom date range…';

  @override
  String get historyNoTransactionsInPeriod => 'No transactions in this period.';

  @override
  String get updateTitle => 'Update Available';

  @override
  String updateVersionAvailable(String versi) {
    return 'A new version is available: $versi';
  }

  @override
  String get updateNotes => 'Release notes';

  @override
  String get updateDownloadInstall => 'Download & Install';

  @override
  String get updateLater => 'Later';

  @override
  String updateDownloading(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get updateFailed =>
      'Download failed. Check your connection and try again.';

  @override
  String get updateRetry => 'Try Again';

  @override
  String get updateCheckTitle => 'Check for Updates';

  @override
  String get updateCheckSubtitle => 'See if a newer ELNUX version is available';

  @override
  String get updateUpToDate => 'ELNUX is up to date.';

  @override
  String get updateCheckFailed => 'Couldn\'t check for updates right now.';

  @override
  String get updateChecking => 'Checking for updates…';

  @override
  String get communityTitle => 'Community';

  @override
  String get communityWebsiteLabel => 'Website';

  @override
  String get communityTelegramGroup => 'Telegram Group';

  @override
  String get communityOpenFailed => 'Couldn\'t open the link.';

  @override
  String get storeMode => 'Tokow';

  @override
  String get storeModeSubtitle =>
      'Store cashier — rupiah sales & nusan points program';

  @override
  String get storeLicenseTitle => 'Tokow — One-Time Payment';

  @override
  String get storeLicensePrice => 'Rp300,000 one-time, lifetime';

  @override
  String get storeLicensePackageTitle => 'What you get';

  @override
  String get storeLicensePackage1 => 'Lifetime updates';

  @override
  String get storeLicensePackage2 => 'Free feature requests when possible';

  @override
  String get storeLicensePackage3 => 'Free consultation for in-store setup';

  @override
  String get storeLicenseNodeTitle => 'Wallet ID (node id)';

  @override
  String get storeLicenseNodeCopy => 'Copy';

  @override
  String get storeLicenseNodeCopied => 'Wallet ID copied';

  @override
  String get storeLicenseNodeMissing =>
      'Wallet is not running yet — open ELNUX until the wallet is active, then come back here.';

  @override
  String get storeLicenseCodeLabel => 'License code';

  @override
  String get storeLicenseCodeHint => 'Paste the code from the team here';

  @override
  String get storeLicenseActivate => 'Activate';

  @override
  String get storeLicenseValid => 'License active — Tokow is open.';

  @override
  String get storeLicenseOpenStore => 'Open Tokow';

  @override
  String get storeLicenseFormatError =>
      'Wrong code format — check what you pasted.';

  @override
  String get storeLicenseMismatch =>
      'This code does not match this wallet — a code is bound to the buyer\'s wallet ID.';

  @override
  String get storeLicenseNoKey =>
      'Licenses cannot be verified in this build yet — the operator key is not installed.';

  @override
  String get storeLicenseHowTitle => 'How to buy';

  @override
  String get storeLicenseHowBody =>
      '1. Copy the wallet ID above and send it to the team at taobotapp@gmail.com.\n2. Pay Rp300,000 by transfer/QRIS.\n3. Paste the license code the team sends you in the field above, then tap Activate.';

  @override
  String get storeLicensePlaySoon =>
      'Google Play payment comes when ELNUX launches on the Play Store.';

  @override
  String get storeLicenseFreeProducts =>
      'Free version: max 5 products — unlock to add more.';

  @override
  String get storeLicenseFreeReports => 'This report is for paid Tokow only.';

  @override
  String get storeLicenseFreeReceipt =>
      'Receipt settings are for paid Tokow only — defaults apply.';

  @override
  String get storeLicenseFreeUsers =>
      'Free version: max 1 user — unlock to add operators.';

  @override
  String get storeLicenseUnlockNow => 'Unlock Tokow';

  @override
  String get storeIdleHint =>
      'Build an order, then settle the payment in rupiah. Customers earn nusan points after a settled sale.';

  @override
  String get storeFreeAmountLabel => 'Custom Amount (Rp)';

  @override
  String get storeAddFreeItem => 'Add Custom Item';

  @override
  String get storeFreeItem => 'Custom Item';

  @override
  String get storeFreeTitleLabel => 'Item Name (optional)';

  @override
  String get storeSearchHint => 'Search products…';

  @override
  String get storeSearchNoResults => 'No products match your search.';

  @override
  String get storeRemoveLineTitle => 'Remove from Order?';

  @override
  String storeRemoveLineMessage(String name) {
    return 'Remove $name from the order?';
  }

  @override
  String get storeRemoveLineConfirm => 'Remove';

  @override
  String get storeAddNote => 'Add Note';

  @override
  String get storeLineNoteTitle => 'Item Note';

  @override
  String get storeNoteWord => 'Note';

  @override
  String get storeClearNote => 'Clear Note';

  @override
  String get storeSaveNote => 'Save';

  @override
  String get storeHoldOrder => 'Hold';

  @override
  String get storeHeldSaved =>
      'Order held — resume it any time from the Held list.';

  @override
  String get storeHeldTitle => 'Held Orders';

  @override
  String storeHeldBadge(int count) {
    return 'Held ($count)';
  }

  @override
  String get storeHeldEmpty => 'No orders are on hold.';

  @override
  String storeHeldEntryMeta(String time, int count, String total) {
    return '$time • $count item(s) • $total';
  }

  @override
  String get storeHeldResumeBlocked =>
      'The current order is not empty — hold or finish the order being built first.';

  @override
  String get storeHeldResumed => 'Held order resumed.';

  @override
  String get storeExitHoldTitle => 'Order Not Finished';

  @override
  String get storeExitHoldBody =>
      'The order you are putting together is not finished. If you leave now, it will be held automatically and can be resumed any time from the Held list.';

  @override
  String get storeExitStay => 'Stay Here';

  @override
  String get storeExitHoldLeave => 'Hold & Exit';

  @override
  String get storeExitHoldFailed =>
      'Could not hold the order — staying on this screen so the order is not lost.';

  @override
  String get storeDraftRestored =>
      'Your last order draft was restored — pick up right where you left off.';

  @override
  String get storeDeleteHeldTitle => 'Delete Held Order?';

  @override
  String storeDeleteHeldMessage(String summary) {
    return 'Delete the held order $summary? This can\'t be undone.';
  }

  @override
  String get storeKeypadModeQty => 'Qty';

  @override
  String get storeKeypadModeAmount => 'Amount';

  @override
  String storeQtyBadge(int qty) {
    return 'Qty: $qty';
  }

  @override
  String get storeQtyModeHint =>
      'Qty mode: tap digits as a multiplier, then tap a catalog product or scan its code — the product is added that many times.';

  @override
  String storeProductAddedQty(String name, int qty) {
    return 'Added: $name ×$qty';
  }

  @override
  String get storeOrderTitle => 'Order';

  @override
  String get storeOrderEmpty =>
      'No items yet — tap a catalog product, scan a code, or add a custom amount.';

  @override
  String get storeSubtotal => 'Subtotal';

  @override
  String get storeTotalDiscount => 'Total Discount';

  @override
  String get storeGrandTotal => 'Total';

  @override
  String get storeOrderDiscount => 'Order Discount';

  @override
  String get storeDiscount => 'Discount';

  @override
  String get storeSetDiscount => 'Set Discount';

  @override
  String get storeApplyDiscount => 'Apply';

  @override
  String get storeRemoveDiscount => 'Remove Discount';

  @override
  String get storeDiscountPercent => 'Percent (%)';

  @override
  String get storeDiscountFixed => 'Fixed (Rp)';

  @override
  String get storeDiscountValue => 'Discount Value';

  @override
  String get storeSessionTitle => 'This Session';

  @override
  String storeSessionSales(int count, String total) {
    return '$count sales • Rp$total';
  }

  @override
  String get storePrintReceipt => 'Print Receipt';

  @override
  String get storeScanCode => 'Scan Code';

  @override
  String get storeCatalogTitle => 'Product Catalog';

  @override
  String get storeManageCatalog => 'Manage';

  @override
  String get storeCatalogEmpty =>
      'The catalog is still empty — add the first product via Manage.';

  @override
  String get storeCategoryAll => 'All';

  @override
  String get storeCodeNotRegistered =>
      'This code isn\'t registered in the catalog yet.';

  @override
  String get storeRegisterNow => 'Register It Now';

  @override
  String get storeProductCode => 'Product Code';

  @override
  String get storeProductCodeHint =>
      'Filled in automatically — you may replace it with the product\'s barcode.';

  @override
  String get storeProductCodeLocked =>
      'The code can\'t be changed once the product exists.';

  @override
  String get storeProductCodeDuplicate =>
      'This product code is already used by another product.';

  @override
  String get storeProductName => 'Product Name';

  @override
  String get storeProductPrice => 'Price (Rp)';

  @override
  String get storeProductDiscount => 'Default Discount (optional)';

  @override
  String get storeSaveProduct => 'Save Product';

  @override
  String storeProductSaved(String name) {
    return 'Product saved: $name';
  }

  @override
  String storeProductAdded(String name) {
    return 'Added: $name';
  }

  @override
  String get storeClearKeypad => 'Clear';

  @override
  String get storeProductFormError =>
      'Check again: code, name, and a price above 0 are all required.';

  @override
  String get storeProductCategory => 'Category (optional)';

  @override
  String get storeShiftTitle => 'Cashier Shift';

  @override
  String get storeShiftNotOpen => 'Shift Not Open';

  @override
  String get storeShiftOpenHint =>
      'Open a shift first to build orders and take rupiah payments in Tokow.';

  @override
  String get storeShiftOpen => 'Open Shift';

  @override
  String get storeShiftClose => 'Close Shift';

  @override
  String storeShiftOpenedAt(String time) {
    return 'Opened $time';
  }

  @override
  String get storeShiftStillOpen => 'Still Open';

  @override
  String get storeCloseShiftBlocked =>
      'Can\'t close the shift yet: a points issuance is still in progress. Finish issuing the points first.';

  @override
  String get storeCloseShiftConfirmTitle => 'Close This Shift?';

  @override
  String get storeCloseShiftConfirmBody =>
      'Once closed, later sales go into a new shift.';

  @override
  String get storeCloseShiftHeldTitle => 'Held Orders Still Pending';

  @override
  String storeCloseShiftHeldBody(int count, String total) {
    return 'There are $count held orders (total $total) still unpaid. Held orders stay saved and can be resumed in the next shift.';
  }

  @override
  String get storeCloseShiftHeldConfirm => 'Close Shift Anyway';

  @override
  String get storeBack => 'Back';

  @override
  String get storeShiftClosedTitle => 'Shift Closed';

  @override
  String get storeShiftClosedBody =>
      'This shift\'s report is ready to view, print, or share as PDF.';

  @override
  String get storeLater => 'Later';

  @override
  String get storeViewReport => 'View Report';

  @override
  String get storeSalesReport => 'Sales Report';

  @override
  String get storeReportsTitle => 'Reports';

  @override
  String get storeExportPdf => 'Export PDF';

  @override
  String get storeReportPaymentsTitle => 'Payment Report';

  @override
  String get storeReportPaymentsSubtitle =>
      'Receipts by date, broken down by shift.';

  @override
  String get storePaymentReportBreakdown => 'Per-Shift Breakdown';

  @override
  String storeReportPointsUsed(int points, String amount) {
    return 'Points used: $points points (−$amount)';
  }

  @override
  String storePaymentReportInvoices(int count) {
    return '$count invoices';
  }

  @override
  String storePaymentReportTotalLine(int count, String amount) {
    return 'Total $count invoices • Rp$amount';
  }

  @override
  String get storeReportProductSalesTitle => 'Product Sales Report';

  @override
  String get storeReportProductSalesSubtitle =>
      'All sales per product in the selected period.';

  @override
  String get storeProductSalesGross => 'Gross';

  @override
  String get storeReportBestsellersTitle => 'Best-Selling Products';

  @override
  String get storeReportBestsellersSubtitle =>
      'Products ranked by how much they sold.';

  @override
  String get storeBestsellersEmpty => 'No sales in this period yet.';

  @override
  String get storePeriod7Days => 'Last 7 Days';

  @override
  String get storePeriod30Days => 'Last 30 Days';

  @override
  String get storePeriodAll => 'All Time';

  @override
  String get storePeriodCustom => 'Pick Dates';

  @override
  String storeBestsellersSoldQty(int qty) {
    return 'Sold $qty';
  }

  @override
  String storeBestsellersTotalLine(int qty, String amount) {
    return 'Total sold $qty • Rp$amount';
  }

  @override
  String get storeSalesHistory => 'Sales History';

  @override
  String get storeSalesHistoryEmpty => 'No sales recorded yet.';

  @override
  String get storeSaleDetailTitle => 'Sale Details';

  @override
  String get storeSalePaymentLabel => 'Payment';

  @override
  String get storeSaleReceiptUnavailable =>
      'Receipt not available for this record.';

  @override
  String get storeReprintReceipt => 'Reprint Receipt';

  @override
  String get storePreviewShareReceipt => 'Preview & Share';

  @override
  String get storeOperatorLoginTitle => 'Operator Login';

  @override
  String get storeOperatorSetupTitle => 'Create Owner Account';

  @override
  String get storeOperatorSetupBody =>
      'Tokow now uses operator logins. Create the first owner account: this account manages other operators and approves sensitive actions.';

  @override
  String get storeOperatorNameLabel => 'Operator Name';

  @override
  String get storeOperatorPinLabel => 'PIN (6 digits)';

  @override
  String get storeOperatorPinConfirmLabel => 'Repeat PIN';

  @override
  String get storeOperatorPinMismatch => 'PINs do not match.';

  @override
  String get storeOperatorPinInvalid => 'PIN must be 6 digits.';

  @override
  String get storeOperatorNameRequired => 'Operator name is required.';

  @override
  String get storeOperatorLoginButton => 'Log In';

  @override
  String get storeOperatorWrongPin => 'Wrong PIN.';

  @override
  String get storeOperatorSwitch => 'Switch Operator';

  @override
  String get storeOperatorRoleOwner => 'Owner';

  @override
  String get storeOperatorRoleCashier => 'Cashier';

  @override
  String get storeAdminPinTitle => 'Admin PIN';

  @override
  String get storeAdminPinBody =>
      'This action needs owner approval. Ask the owner to enter their PIN.';

  @override
  String get storeAdminApproved => 'Admin approval accepted.';

  @override
  String get storeVoidSaleButton => 'Void Sale';

  @override
  String get storeVoidSaleTitle => 'Void Settled Sale?';

  @override
  String get storeVoidSaleBody =>
      'The sale is marked VOID: it leaves report totals and its points journal entries are reversed. The original record stays, marked VOID. This cannot be undone.';

  @override
  String get storeVoidReasonLabel => 'Void reason (required)';

  @override
  String get storeVoidDone => 'Sale marked VOID.';

  @override
  String get storeOperatorsTitle => 'Manage Operators';

  @override
  String get storeOperatorLastOwner =>
      'Cannot deactivate the last active owner.';

  @override
  String get storeOperatorAdd => 'Add Operator';

  @override
  String get storeOperatorRoleLabel => 'Role';

  @override
  String get storeOperatorDeactivate => 'Deactivate';

  @override
  String get storeOperatorActivate => 'Activate';

  @override
  String get storeOperatorResetPin => 'Change PIN';

  @override
  String get storeOperatorInactiveBadge => 'Inactive';

  @override
  String get storeAuditTitle => 'Activity Log';

  @override
  String get storeAuditEmpty => 'No activity recorded yet.';

  @override
  String get storeSettingsAdminSection => 'Operators & Security';

  @override
  String get storeSettingsDiscountThresholdLabel =>
      'Cashier discount limit (%)';

  @override
  String get storeSettingsDiscountThresholdHint =>
      'Manual discounts above this limit must be approved with an admin PIN.';

  @override
  String get storeCustomerTitle => 'Customers';

  @override
  String get storeCustomerChoose => 'Choose Customer';

  @override
  String get storeCustomerAdd => 'Add Customer';

  @override
  String get storeCustomerNameLabel => 'Customer Name (optional)';

  @override
  String get storeCustomerOfferLabel => 'Static Payment Code (Bolt12)';

  @override
  String get storeCustomerScan => 'Scan';

  @override
  String get storeCustomerInvalidOffer =>
      'Invalid payment code — must be a Bolt12 offer (lno1…).';

  @override
  String get storeCustomerEmpty => 'No saved customers yet.';

  @override
  String get storeCustomerEdit => 'Edit';

  @override
  String get storeCustomerDelete => 'Delete';

  @override
  String get storeCustomerManage => 'Manage Customers';

  @override
  String get storeAuditLogin => 'Login';

  @override
  String get storeAuditLogout => 'Log out';

  @override
  String get storeAuditOperatorCreated => 'Operator created';

  @override
  String get storeAuditOperatorUpdated => 'Operator updated';

  @override
  String get storeAuditPinChanged => 'PIN changed';

  @override
  String get storeAuditShiftOpen => 'Shift opened';

  @override
  String get storeAuditShiftClose => 'Shift closed';

  @override
  String get storeAuditAdminOverride => 'Admin override';

  @override
  String get storeAuditSaleVoid => 'Sale voided';

  @override
  String get storeReportCurrentShift => 'Current Shift';

  @override
  String get storeReportByDate => 'By Date';

  @override
  String get storeReportPastShifts => 'Past Shifts';

  @override
  String get storeReportPrint => 'Print Report';

  @override
  String get storeReportSharePdf => 'Share PDF';

  @override
  String get storeReportEmpty => 'No sales recorded in this period yet.';

  @override
  String get storeReportSummaryTitle => 'SELECTED REPORT';

  @override
  String get storeReportDetailsTitle => 'MENU SALES DETAILS';

  @override
  String get storeReportItemQty => 'Item Qty';

  @override
  String get storeReportTotalOrder => 'Total ORDER';

  @override
  String get storeReportTotalOrderInfo => 'Total ORDER Info';

  @override
  String get storeReportInvoices => '#Sales';

  @override
  String get storeReportInvUnit => 'sales';

  @override
  String get storeReportVoidInfo => 'VOID Info';

  @override
  String get storeReportVoidItemQty => 'VOID Item Qty';

  @override
  String get storeReportVoidSubTotal => 'VOID Sub Total';

  @override
  String get storeReportVoidDiscount => 'VOID Discount';

  @override
  String get storeReportVoidTotalOrder => 'VOID Total ORDER';

  @override
  String get storeReportOther => 'OTHER';

  @override
  String get storeReportQty => 'Qty';

  @override
  String storeReportMenus(int count) {
    return '$count menu(s)';
  }

  @override
  String get storeReportGeneratedOn => 'Rpt.generated on';

  @override
  String storeReportShiftsNote(int count) {
    return 'Covers $count shift(s)';
  }

  @override
  String get storeCatalogManagerTitle => 'Manage Catalog';

  @override
  String get storeAddProduct => 'Add Product';

  @override
  String get storeEditProduct => 'Edit Product';

  @override
  String get storeNoDiscount => 'No Discount';

  @override
  String get storeCheckout => 'Finish';

  @override
  String get storePayTitle => 'Settle Payment';

  @override
  String get storePayTotalLabel => 'Order Total';

  @override
  String get storeCash => 'Cash';

  @override
  String get storeQris => 'QRIS';

  @override
  String get storeQrisNote =>
      'The customer pays via QRIS as usual at this store. The app only records the payment method — tap the button below once the QRIS payment has been received.';

  @override
  String get storeCashReceived => 'Cash Received';

  @override
  String get storeCashExact => 'Exact';

  @override
  String get storeChange => 'Change';

  @override
  String storeCashShort(String amount) {
    return 'Short Rp$amount';
  }

  @override
  String get storeSettle => 'Settled — Finish';

  @override
  String get storeSettleQris => 'QRIS Received — Finish';

  @override
  String get storeSettlePromo => 'Finish Without Payment';

  @override
  String get storePromoNote =>
      'Order total is Rp0 (promotion) — no payment is taken; the sale is still recorded.';

  @override
  String get storeCancelOrder => 'Cancel Order';

  @override
  String get storeVoidConfirmTitle => 'Cancel This Order?';

  @override
  String get storeVoidConfirmBody =>
      'The order is cancelled and recorded as VOID in the report. This can\'t be undone.';

  @override
  String get storeVoidRecorded => 'Order cancelled — recorded as VOID.';

  @override
  String get storeRedeemTitle => 'Redeem Nusan Points';

  @override
  String get storeRedeemHint =>
      'Redemption is read from this store\'s own points issuance records — the customer pays nothing. Ask the customer to show their Bolt12 offer in their ELNUX app, scan it, then apply a discount up to the points recorded for them.';

  @override
  String get storeRedeemScanOffer => 'Scan Customer Offer';

  @override
  String storeRedeemBalance(int balance) {
    return 'Recorded points for this customer: $balance points.';
  }

  @override
  String get storeRedeemNoBalance =>
      'No points are recorded for this offer at this store yet — redemption isn\'t possible.';

  @override
  String get storeRedeemNeedOffer =>
      'Redemption uses the customer\'s Bolt12 offer. That code isn\'t an offer — ask the customer to open their offer in ELNUX and scan again.';

  @override
  String get storeRedeemPointsLabel => 'Points';

  @override
  String get storeRedeemApply => 'Apply Discount';

  @override
  String storeRedeemApplied(int points, String amount) {
    return 'Redemption recorded: $points points = Rp$amount discount.';
  }

  @override
  String get storeRedeemUndo => 'Undo Redemption';

  @override
  String get storeRedeemScanAgain => 'Scan Again';

  @override
  String storeRedeemMaxNote(int max) {
    return 'At most $max points for this order.';
  }

  @override
  String storeRedeemClamped(int max) {
    return 'That exceeds the limit — using $max points.';
  }

  @override
  String get storeRedeemInvalidPoints =>
      'That points amount isn\'t valid, or exceeds the possible discount for this order.';

  @override
  String get storeSaleCompleted => 'Sale Completed';

  @override
  String storePointsEarnedLine(int points) {
    return 'Nusan points earned: $points points';
  }

  @override
  String get storePointsIssueButton => 'Scan & Issue';

  @override
  String get storePointsSkip => 'Skip';

  @override
  String get storePointsIssuedOk => 'Nusan points issued to the customer.';

  @override
  String get storeIssueInvalidCode =>
      'That code isn\'t a readable ELNUX invoice or payment code — scan the customer\'s code again.';

  @override
  String get storeIssueAmountMismatch =>
      'The code amount doesn\'t equal the points to issue — ask the customer to create a code for exactly the earned points.';

  @override
  String get storeIssueFailed =>
      'Issuing the points failed — they stay pending and can be issued from the Pending Points list.';

  @override
  String get storeIssueStillPending =>
      'The points payment is still in flight — it stays pending; check again from the Pending Points list.';

  @override
  String get storeIssueInvoiceNote =>
      'Points issued to a one-time invoice — they are not recorded in the store journal. To make points redeemable on the next visit, issue them to the customer\'s Bolt12 offer.';

  @override
  String get storeDoneButton => 'Done';

  @override
  String storePendingBadge(int count) {
    return 'Pending Points ($count)';
  }

  @override
  String get storePendingTitle => 'Pending Points';

  @override
  String get storePendingEmpty => 'No points are pending.';

  @override
  String storePendingEntryMeta(String time, String total) {
    return '$time • $total';
  }

  @override
  String get storePendingIssue => 'Issue';

  @override
  String get storePendingWaive => 'Cancel Issuance';

  @override
  String get storePendingWaiveTitle => 'Cancel Points Issuance?';

  @override
  String storePendingWaiveBody(String total, String time) {
    return 'The points from the $time sale (total $total) will NOT be issued to the customer. The sale record stays saved.';
  }

  @override
  String get storePendingWaived => 'Points issuance cancelled.';

  @override
  String get storeReceiptTotalPay => 'TOTAL TO PAY';

  @override
  String storeReceiptPointsDiscount(int points, String amount) {
    return 'Points redemption ($points pts) -Rp$amount';
  }

  @override
  String storeReceiptPointsEarned(int points) {
    return 'Nusan points earned: +$points points';
  }

  @override
  String storeReceiptPointsPending(int points) {
    return 'Nusan points earned: +$points points (not yet issued)';
  }

  @override
  String storeReceiptPointsRule(String rate) {
    return '1 nusan = Disc. Rp$rate';
  }

  @override
  String get storeReceiptPromo => 'No payment (promotion)';

  @override
  String get storeReceiptCustomer => 'Customer';

  @override
  String get storeReceiptDate => 'Date';

  @override
  String get storeReceiptBillNo => 'Bill';

  @override
  String get storeReceiptTokenNo => 'Tag/Outlet';

  @override
  String get storeReceiptItemHeader => 'Item';

  @override
  String get storeReceiptAmountHeader => 'Amount';

  @override
  String get storeReceiptOrderDiscount => 'Order Discount';

  @override
  String get storeReceiptLineDiscount => 'Item Disc.';

  @override
  String get storeReceiptGrandTotal => 'Pay';

  @override
  String get storeReceiptReprintBanner => '*** REPRINT ***';

  @override
  String get storeReceiptReprintLabel => 'Reprint';

  @override
  String get storeReceiptCashier => 'Cashier';

  @override
  String get storePayAmountLabel => 'Amount';

  @override
  String get storeAddPayMethod => 'Add Payment Method';

  @override
  String get storeNonCashOverNote =>
      'Non-cash methods cannot exceed the remaining total.';

  @override
  String get storeMethodSplit => 'Split';

  @override
  String get storeFilterToday => 'Today';

  @override
  String get storeFilterYesterday => 'Yesterday';

  @override
  String get storeFilterCurrentShift => 'Current Session';

  @override
  String get storeReportIncome => 'Income';

  @override
  String get storeReportOpeningFloat => 'Float';

  @override
  String get storeReportCashPosition => 'Cash Position';

  @override
  String get storeReportHeldInfo => 'Held Orders';

  @override
  String get storeReportHeldTotal => 'Held Total ORDER';

  @override
  String get storeOpeningFloatTitle => 'Shift Opening Float';

  @override
  String get storeOpeningFloatHint =>
      'Cash in the drawer when the shift opens (for change). Rp0 is fine — only cash payments add to the drawer position; non-cash methods do not affect it.';

  @override
  String get storeOpeningFloatLabel => 'Drawer Float';

  @override
  String get storePayMethodsTitle => 'Non-Cash Payment Methods';

  @override
  String get storePayMethodsHint =>
      'Methods offered in the payment page dropdown (Cash is always available). Tap × to remove.';

  @override
  String get storePayMethodNameLabel => 'New Method Name';

  @override
  String get storePayMethodAdd => 'Add';

  @override
  String get storeTelegramTitle => 'Send Report via Telegram';

  @override
  String get storeTelegramHint =>
      'The shift report is sent to Telegram automatically when a shift is closed — straight from the app, no middleman server. Create a bot via @BotFather, then fill in its token and the destination chat ID below.';

  @override
  String get storeTelegramTokenLabel => 'Telegram Bot Token';

  @override
  String get storeTelegramTokenHint => '123456789:AA…';

  @override
  String get storeTelegramChatLabel => 'Destination Chat ID';

  @override
  String get storeTelegramChatHint => 'e.g. -1001234567890';

  @override
  String get storeTelegramChatHelper =>
      'Numeric ID of the destination chat or group.';

  @override
  String get storeTelegramSent => 'Shift report sent to Telegram.';

  @override
  String get storeTelegramFailed =>
      'Telegram report failed to send — check the connection & settings.';

  @override
  String get staticCodeLabelTitle => 'Payment Code Label';

  @override
  String get staticCodeLabelEdit => 'Edit Label';

  @override
  String get staticCodeLabelHint =>
      'This label is written into the payment code and seen by payers. Changing it creates a NEW payment code — share the new code again. Leave empty to return to the default label.';

  @override
  String storeReceiptPointsDiscountLabel(String points) {
    return 'Disc. ($points nusan)';
  }

  @override
  String get storeReceiptFooterDefault => 'Thank You\nPlease Visit Again';

  @override
  String get storeShareReceipt => 'Share';

  @override
  String get storeReceiptPreviewTitle => 'Receipt';

  @override
  String get storeShareReceiptFailed => 'Could not create the receipt image.';

  @override
  String get storeSettingsAddress => 'Store Address (receipt header line)';

  @override
  String get storeSettingsCity => 'Store City (receipt header line)';

  @override
  String get storeSettingsShowToken => 'Show Tag Number on Receipt';

  @override
  String get storeSettingsShowTokenHint =>
      'Daily tag number on the receipt — can be used as a table number; restarts from 1 each day.';

  @override
  String get storeSettingsTaxTitle => 'Sales Tax';

  @override
  String get storeSettingsTaxEnabled => 'Tax On (default for each receipt)';

  @override
  String get storeSettingsTaxHint =>
      'When on, each receipt is taxed at the rate below — computed on the remainder after all discounts. The cashier can still turn it off for one receipt on the payment screen.';

  @override
  String get storeSettingsTaxRate => 'Tax Rate';

  @override
  String storeTaxSwitchLabel(int rate) {
    return 'Tax ($rate%)';
  }

  @override
  String storeReceiptTaxLabel(int rate) {
    return 'Tax ($rate%)';
  }

  @override
  String get storeSettingsFooterText => 'Receipt Footer Text';

  @override
  String get storeSettingsFooterTextHint => 'e.g. See you again!';

  @override
  String get storeSettingsFooterTextHelper =>
      'Leave empty for the default text in the app language.';

  @override
  String get storeSettingsTitle => 'Settings';

  @override
  String get storeSettingsStoreName => 'Store Name';

  @override
  String get storeSettingsPointsEnabled => 'Nusan Points Program On';

  @override
  String get storeSettingsPointsHint =>
      'Points are a promotional bonus on rupiah purchases — not a payment method. Points are only redeemed as a discount at this store.';

  @override
  String get storeSettingsEarnStep => 'Earning Step (Rp)';

  @override
  String get storeSettingsEarnPoints => 'Points per Step';

  @override
  String get storeSettingsRedeemRate => 'Discount Value per Point (Rp)';

  @override
  String get storeSettingsMaxRedeem => 'Max Points Discount (% of total)';

  @override
  String get storeSettingsMaxRedeemHint =>
      'May be left empty = no cap beyond the remaining order total.';

  @override
  String storeSettingsEarnPreview(String step, int points) {
    return 'Example: an Rp$step purchase earns $points points.';
  }

  @override
  String get storeSettingsSave => 'Save Settings';

  @override
  String get storeSettingsSaved => 'Store settings saved.';

  @override
  String get storeSettingsInvalid =>
      'Check again: the step and discount value must be above 0; the max cap is 1–100 when filled.';

  @override
  String get storeRulesTitle => 'Points Program Rules';

  @override
  String get storeRulesButton => 'Point Rules';

  @override
  String get storeRulesHeading => 'Nusan Points — Store Promotional Bonus';

  @override
  String get storeRulesP1 =>
      'Nusan points are a promotional bonus from this store — not money and not a payment method. Purchases at this store are always paid in rupiah (cash or QRIS).';

  @override
  String get storeRulesP2 =>
      'Points are earned only from settled rupiah purchases, under the earning terms in effect at this store.';

  @override
  String get storeRulesP3 =>
      'Points can only be redeemed as a discount on purchases at this store, at the per-point discount value set by the store.';

  @override
  String get storeRulesP4 =>
      'Points cannot be cashed out, sold, bought, or exchanged for cash in any form.';

  @override
  String get storeRulesP5 =>
      'The per-point discount value and program terms may change with prior notice at this store.';

  @override
  String get storeRulesP6 =>
      'To receive and redeem points, customers use their own ELNUX app.';

  @override
  String get storeRulesP7 =>
      'When first receiving points, the customer\'s wallet may be charged a one-time receiving-path creation fee of 0.5% of the amount received (a network rule, charged only when the path is created).';

  @override
  String get storeRulesFooter =>
      'These terms follow the store\'s points program guidelines. Keep your purchase receipt as proof of points earned and redeemed.';

  @override
  String get storeMigrationTitle => 'Tokow Updated';

  @override
  String get storeMigrationShiftClosed =>
      'An old shift (nusan pricing) that was still open has been closed and marked as legacy data. Sales are recorded in rupiah from now on.';

  @override
  String storeMigrationHeldDropped(int count) {
    return '$count held order(s) from the old version (nusan pricing) were dropped and not carried over.';
  }

  @override
  String get storeMigrationCatalog =>
      'The old nusan-priced catalog is no longer used. Refill the catalog with rupiah prices via the Manage button.';

  @override
  String get storeMigrationOk => 'Got It';

  @override
  String get storeReportCash => 'CASH';

  @override
  String get storeReportQris => 'QRIS';

  @override
  String get storeReportPointsDiscount => 'Points Discount';

  @override
  String get storeReportPointsIssued => 'Points Issued';

  @override
  String get storeReportPointsPending => 'Points Pending';

  @override
  String get storeReportPointsRedeemed => 'Points Redeemed';

  @override
  String get offlineSpike => 'Lightning Offline Test';

  @override
  String get offlineSpikeSubtitle =>
      'Connect two phones over Bluetooth (experimental)';

  @override
  String get offlineModeTitle => 'Offline Mode';

  @override
  String get offlineModeOff => 'Pay without internet with a nearby device';

  @override
  String get offlineModeSearching => 'Looking for nearby devices…';

  @override
  String get offlineModeConnect => 'Connect';

  @override
  String get offlineModeConnected => 'Connected';

  @override
  String offlineModeConnectedTo(String name) {
    return 'Connected to $name';
  }

  @override
  String get offlineModeMyCode => 'My device code';

  @override
  String get offlineModeNoPath => 'No payment path yet';

  @override
  String get offlineModeReady => 'Path ready — you can pay without internet';

  @override
  String offlineModeCanSendUpTo(String amount) {
    return 'Can send up to $amount';
  }

  @override
  String get offlineModeEndSession => 'End Session';

  @override
  String get offlineModeStartFailed =>
      'Offline Mode failed to start. Try again.';

  @override
  String get offlineModeConnectFailed =>
      'Couldn\'t connect to this device. Move both phones closer, then try again.';

  @override
  String get offlineModeStartFailedPermission =>
      'Allow Bluetooth and Location for ELNUX';

  @override
  String get offlineModeStartFailedLocation =>
      'Turn on Location to use Offline Mode';

  @override
  String get offlineModeStartFailedBluetooth =>
      'Turn on Bluetooth to use Offline Mode';

  @override
  String get offlineModeStartFailedUnknown =>
      'Offline Mode failed to start. Make sure Bluetooth and Location are on, then try again.';

  @override
  String get offlineModeMakePath => 'Create Payment Path';

  @override
  String get offlineModePreparing => 'Preparing the payment path…';

  @override
  String offlineModePreparingConfirmations(int done, int required) {
    return 'Confirmation $done/$required';
  }

  @override
  String offlineModePreparingOfRequired(int required) {
    return 'of $required confirmations needed';
  }

  @override
  String offlineModePreparingValue(String amount) {
    return 'Path value: $amount';
  }

  @override
  String offlineModePreparingFee(String amount) {
    return 'Network fee: $amount';
  }

  @override
  String get offlineModeWaitingFirst => 'Waiting for the first confirmation…';

  @override
  String get offlineModeWaitingConfirmations => 'Waiting for confirmation…';

  @override
  String get offlineModeWaitingFirstNote =>
      'New blocks appear on the network\'s mining schedule — please wait, or start mining on the Nusacoin network yourself.';

  @override
  String offlineModeReadyUnlinked(String name) {
    return 'Path ready — reconnect to $name to pay';
  }

  @override
  String get offlineModePathNeedsInternet =>
      'A new path needs internet once while it is prepared — payments over a ready path still work';

  @override
  String get offlineModeAmountTitle => 'Create Payment Path';

  @override
  String get offlineModeAmountDefaultNote => 'Default amount';

  @override
  String get offlineModeAmountOther => 'Another amount';

  @override
  String offlineModeAmountHint(String example) {
    return 'e.g. $example';
  }

  @override
  String offlineModeAmountHelper(String amount) {
    return 'At least $amount, worth a whole number of nusan.';
  }

  @override
  String offlineModeOnchainBalance(String amount) {
    return 'Your on-chain balance: $amount';
  }

  @override
  String offlineModeAmountTooSmall(String amount) {
    return 'At least $amount for one path.';
  }

  @override
  String offlineModeAmountInvalid(String unit) {
    return 'Enter a valid amount in $unit.';
  }

  @override
  String get offlineModeAmountContinue => 'Continue';

  @override
  String offlineModeConfirmTitle(String name) {
    return 'Create a path to $name?';
  }

  @override
  String get offlineModeConfirmAmount => 'Path amount';

  @override
  String get offlineModeConfirmFeeEstimate => 'Network fee (estimate)';

  @override
  String get offlineModeConfirmFeeUnknown => 'calculated when sending';

  @override
  String get offlineModeConfirmFeeWord => 'network fee';

  @override
  String get offlineModeConfirmTotal => 'Total from your on-chain wallet';

  @override
  String offlineModeConfirmDirection(String amount) {
    return '$amount moves from your on-chain wallet into this path — you will be the one who can send through it.';
  }

  @override
  String get offlineModeConfirmWait =>
      'The path is ready to use after 6 network confirmations. You will be notified when it is ready.';

  @override
  String get offlineModeConfirmCreate => 'Create Path';

  @override
  String get offlineModeNoBalanceTitle => 'On-chain balance too low';

  @override
  String offlineModeNoBalanceBody(String amount, String balance) {
    return 'Creating a $amount path needs that much on-chain balance, plus a small network fee. Your on-chain balance is now $balance. Top up your on-chain wallet first, then come back here to create the path.';
  }

  @override
  String get offlineModeNoBalanceDeposit => 'Top Up On-chain Wallet';

  @override
  String get offlineModeNoBalanceLater => 'Not now';

  @override
  String get offlineModeOpenFailedPeer =>
      'The device disconnected while creating the path. Bring both phones close, reconnect, then try again.';

  @override
  String get offlineModeOpenFailedGeneric =>
      'Creating the path failed. Try again.';

  @override
  String get offlineModeOpenFailedNotReady =>
      'The wallet is not ready yet. Try again in a moment.';

  @override
  String offlineModePathReadyTitle(String name) {
    return 'Your path to $name is ready';
  }

  @override
  String get offlineModePathReadyBody => 'You can pay without internet now.';

  @override
  String get offlineModeNotifyPermissionNote =>
      'Turn on notification permission so you are told when the path is ready.';

  @override
  String get offlineIntro =>
      'Stage 2 test: two ELNUX nodes connect as peers over a Bluetooth bridge, open a direct channel, then pay over Lightning while both phones are offline. Open the channel while the phones are side by side and the funder (the opening phone) is online; offline payments use a channel that is already ready. Turn on Bluetooth and Location services on both phones before starting.';

  @override
  String get offlineOwnNodeId => 'This Phone\'s Node ID';

  @override
  String get offlineNodeNotRunning => 'Node is not running yet';

  @override
  String get offlineCopy => 'Copy';

  @override
  String get offlineCopied => 'Node ID copied';

  @override
  String get offlineChooseRole => 'This Phone\'s Role';

  @override
  String get offlineRoleHost => 'Host (waits for a guest)';

  @override
  String get offlineRoleGuest => 'Guest (searches for a host)';

  @override
  String get offlineRoleCombined => 'Combined Mode (test, no roles)';

  @override
  String get offlineStop => 'Stop';

  @override
  String get offlineDiscoveredHosts => 'Discovered Hosts';

  @override
  String get offlineDiscoveredDevices => 'Discovered Devices';

  @override
  String get offlineHelloPeer => 'Peer node ID (from HELLO)';

  @override
  String get offlineConnect => 'Connect';

  @override
  String get offlineHostNodeIdLabel => 'Host Node ID';

  @override
  String get offlineHostNodeIdHint => 'Paste the node ID from the host phone';

  @override
  String get offlineConnectNode => 'Connect Lightning Node';

  @override
  String get offlineScan => 'Scan QR';

  @override
  String get offlinePeersTitle => 'Lightning Peers';

  @override
  String get offlinePeerConnected => 'Connected';

  @override
  String get offlinePeerDisconnected => 'Disconnected';

  @override
  String get offlineNoPeers => 'No peers yet.';

  @override
  String get offlineChannelTitle => 'Direct Channel';

  @override
  String get offlineTargetPeer => 'Target peer';

  @override
  String get offlineNoTargetPeer => 'not known yet';

  @override
  String get offlineOnchainAddress =>
      'Node on-chain address (for channel funds)';

  @override
  String get offlineOnchainBalance => 'Spendable on-chain balance';

  @override
  String get offlineChannelAmount => 'Channel amount (nusan)';

  @override
  String get offlineOpenChannel => 'Open Channel';

  @override
  String get offlineOpenChannelToLsp => 'Open Channel to LSP';

  @override
  String get offlineOpenBlockedOfflineSession =>
      'This session started without internet, so the node has no chain access and a new channel\'s funding broadcast cannot reach the network. Restart the app with internet to open a channel.';

  @override
  String get offlineChannelPending => 'Awaiting confirmations';

  @override
  String get offlineConfirmations => 'Confirmations';

  @override
  String get offlineChannelReady => 'Ready';

  @override
  String get offlineChannelReadyPeerDown => 'Ready (peer disconnected)';

  @override
  String get offlineNoDirectChannels => 'No direct channels yet.';

  @override
  String get offlineChannelValue => 'Value';

  @override
  String get offlineOutbound => 'Out';

  @override
  String get offlineInbound => 'In';

  @override
  String get offlinePayTestTitle => 'Test Payment';

  @override
  String get offlineInvoiceAmount => 'Invoice amount (nusan)';

  @override
  String get offlineCreateInvoice => 'Create Invoice';

  @override
  String get offlineInvoiceToPay => 'Invoice to pay';

  @override
  String get offlinePayNow => 'Pay';

  @override
  String get offlineLogTitle => 'Test Log';

  @override
  String get offlineStatusIdle => 'Not started';

  @override
  String get offlineStatusAdvertising => 'Advertising as host…';

  @override
  String get offlineStatusDiscovering => 'Searching for hosts…';

  @override
  String get offlineStatusConnecting => 'Connecting the bridge…';

  @override
  String get offlineStatusLinked => 'Bridge linked';

  @override
  String get offlineStatusError => 'Error';

  @override
  String get channelsTitle => 'Manage Channels';

  @override
  String get channelsSubtitle => 'View and close your Lightning channels';

  @override
  String get channelsEmpty => 'No channels yet';

  @override
  String get channelsEmptyHint =>
      'Your first channel is born automatically when you receive a payment via the LSP.';

  @override
  String get channelsLoadFailed => 'Failed to load channels';

  @override
  String get channelCapacity => 'Capacity';

  @override
  String get channelYourBalance => 'Your balance';

  @override
  String channelReceiveRoom(String amount) {
    return 'Receive room: $amount';
  }

  @override
  String reserveLine(String amount) {
    return 'Reserved: $amount';
  }

  @override
  String get reserveInfoTitle => 'Channel safety reserve';

  @override
  String get reserveInfoBody =>
      'Every channel keeps a reserve — at least 1,000 nusan, or 1% of the channel\'s capacity, whichever is larger. This reserve is a safety deposit: if one side tries to cheat by broadcasting an old channel state, the wronged side can claim the cheater\'s reserve. It stays yours, it is not a fee, and it returns in full when the channel closes.';

  @override
  String get reserveInfoClose => 'Got it';

  @override
  String get channelStatusReady => 'Ready';

  @override
  String get channelStatusPeerDown => 'Ready (peer not connected)';

  @override
  String get channelStatusPending => 'Awaiting confirmations';

  @override
  String get channelStatusClosing => 'Closing…';

  @override
  String get channelOpenToLsp => 'Open Channel to LSP';

  @override
  String get channelFundingTxid => 'Funding tx';

  @override
  String get channelLspRental => 'Via LSP — Rental';

  @override
  String get channelLspJit => 'Via LSP — JIT';

  @override
  String get channelLspSelfFunded => 'Via LSP — Self-Funded';

  @override
  String get channelDirect => 'Direct Channel';

  @override
  String get kelolaLspAmountTitle => 'Open Channel to LSP';

  @override
  String get kelolaLspAmountDefaultNote => 'Default amount';

  @override
  String get kelolaLspAmountOther => 'Another amount';

  @override
  String kelolaLspAmountHint(String example) {
    return 'e.g. $example';
  }

  @override
  String kelolaLspAmountHelper(String amount) {
    return 'At least $amount, a whole number of nusan.';
  }

  @override
  String kelolaLspOnchainBalance(String amount) {
    return 'Your on-chain balance: $amount';
  }

  @override
  String kelolaLspAmountTooSmall(String amount) {
    return 'At least $amount for one channel.';
  }

  @override
  String kelolaLspAmountInvalid(String unit) {
    return 'Enter a valid $unit amount.';
  }

  @override
  String get kelolaLspAmountContinue => 'Continue';

  @override
  String get kelolaLspConfirmTitle => 'Open a channel to the LSP?';

  @override
  String get kelolaLspConfirmAmount => 'Channel amount';

  @override
  String get kelolaLspConfirmFeeEstimate => 'Network fee (estimate)';

  @override
  String get kelolaLspConfirmFeeUnknown => 'calculated when sending';

  @override
  String get kelolaLspConfirmFeeWord => 'network fee';

  @override
  String get kelolaLspConfirmTotal => 'Total from on-chain wallet';

  @override
  String kelolaLspConfirmDirection(String amount) {
    return '$amount moves from your on-chain wallet into this channel — you can send to anyone through the LSP.';
  }

  @override
  String get kelolaLspConfirmWait =>
      'The channel is ready to use after 6 network confirmations.';

  @override
  String get kelolaLspConfirmCreate => 'Open Channel';

  @override
  String get kelolaLspNoBalanceTitle => 'On-chain balance is not enough';

  @override
  String kelolaLspNoBalanceBody(String amount, String balance) {
    return 'Opening a channel of $amount needs that much on-chain balance, plus a little network fee. Your on-chain balance is now $balance. Top up your on-chain wallet first, then come back here to open the channel.';
  }

  @override
  String get kelolaLspNoBalanceDeposit => 'Top Up On-chain Wallet';

  @override
  String get kelolaLspNoBalanceLater => 'Later';

  @override
  String get kelolaLspPreparing => 'Channel to the LSP is being prepared…';

  @override
  String kelolaLspPreparingConfirmations(int done, int required) {
    return 'Confirmations $done/$required';
  }

  @override
  String kelolaLspPreparingOfRequired(int required) {
    return 'of $required confirmations needed';
  }

  @override
  String kelolaLspPreparingValue(String amount) {
    return 'Channel value: $amount';
  }

  @override
  String kelolaLspPreparingFee(String amount) {
    return 'Network fee: $amount';
  }

  @override
  String get kelolaLspWaitingFirst => 'Waiting for the first confirmation…';

  @override
  String get kelolaLspWaitingConfirmations => 'Waiting for confirmations…';

  @override
  String get kelolaLspWaitingFirstNote =>
      'New blocks appear on the network\'s mining schedule — please wait, or start mining on the Nusacoin network yourself.';

  @override
  String get kelolaLspOfflineDisabled =>
      'Opening a channel needs internet — this session started without it.';

  @override
  String get kelolaLspOpenFailedGeneric =>
      'Opening a channel to the LSP failed. Try again.';

  @override
  String get kelolaLspOpenFailedNotReady =>
      'The wallet is not ready yet. Try again in a moment.';

  @override
  String get closeChannelButton => 'Close Channel';

  @override
  String get closeChannelTitle => 'Close this channel?';

  @override
  String closeChannelBody(String amount) {
    return 'Your Lightning balance in this channel ($amount) will return to your on-chain wallet once the closing transaction confirms on the network, minus the closing network fee.';
  }

  @override
  String get closeChannelLspWarning =>
      'This channel is your path to the LSP. Closing it stops receiving via the LSP — your Static Payment Code and channel-birthing invoices cannot be paid — until a new channel is born automatically on a future incoming payment while you are online.';

  @override
  String get closeChannelDirectWarning =>
      'This channel is your offline payment path to the device across from you. Closing it ends that path; opening it again has to go through the opening process from the start (mining).';

  @override
  String get closeChannelStarted =>
      'Cooperative closing has started. The balance will land in your on-chain wallet once the closing transaction confirms.';

  @override
  String get closeForceTitle => 'Cooperative close did not succeed';

  @override
  String get closeForceFallback =>
      'The channel counterparty cannot close together right now.';

  @override
  String get closeForceBody =>
      'A force close broadcasts the channel\'s last state unilaterally: your funds stay locked for a safety delay of 144 blocks before they are swept to your on-chain wallet, and its on-chain fees are higher. Use it only when there is no other way.';

  @override
  String closeForceUnlockEstimate(int height) {
    return 'Estimated unlock: around block $height.';
  }

  @override
  String get closeForceDaysNote =>
      'On the current network, 144 blocks ≈ 10 days.';

  @override
  String get closeForceButton => 'Force Close';

  @override
  String get closeForceStarted =>
      'Force close has started. Funds will be swept to your on-chain wallet after the safety delay ends.';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get privacyConsentCheck =>
      'I have read and agree to the Privacy Policy';

  @override
  String get privacyConsentContinue => 'Continue';

  @override
  String get privacyScrollHint => 'Scroll to the bottom to enable the checkbox';

  @override
  String get privacyLoadFailed =>
      'The privacy policy failed to load. Check your internet connection and try again.';

  @override
  String get privacyRetry => 'Reload';

  @override
  String get privacySkipForNow => 'Skip for now';

  @override
  String get channelOpenedLabel => 'Opened';

  @override
  String restoreConfirmBodyAmount(String amount) {
    return 'The active wallet will be PERMANENTLY DELETED with all its data. Restoring any phrase — including another wallet\'s phrase — deletes this wallet and its channels. Your channel balance is currently $amount. The phrase does NOT bring it back from this wallet — channels and their balance are not restored.';
  }

  @override
  String restoreConfirmCheckAmount(String amount) {
    return 'I understand the channel balance of $amount does not come back from the phrase';
  }

  @override
  String get restoreConfirmCheckGeneric =>
      'I understand the channel balance in this wallet does not come back from the phrase';

  @override
  String get securityTitle => 'Funds Safety';

  @override
  String get securitySubtitle =>
      'What the phrase protects, what lives only on this phone';

  @override
  String get securityProtectedTitle => 'Protected by your phrase';

  @override
  String get securityProtectedBody =>
      'On-chain balance. If the app is deleted or the phone is lost, these funds come back with your backup phrase alone.';

  @override
  String get securityPhoneOnlyTitle => 'Only on this phone';

  @override
  String get securityPhoneOnlyBody =>
      'Lightning channel balance. The phrase does not bring it back — these funds are safe only while this app is not deleted and you do not switch phones without closing channels first.';

  @override
  String get securityClosingTitle => 'Channel closure broadcast';

  @override
  String get securityClosingBody =>
      'The channel closing transaction has been broadcast but is not in a block yet. The safety delay starts after it confirms, then the funds arrive in the on-chain wallet by themselves. Do not uninstall the app or restore your phrase during this stage.';

  @override
  String get securityTimelockTitle => 'Waiting out the safety delay';

  @override
  String securityTimelockBody(int height) {
    return 'Closed-channel funds still locked until around block $height. After that they land in the on-chain wallet and are protected by the phrase. Do not delete the app before these funds land.';
  }

  @override
  String get securityTimelockBodyNoHeight =>
      'Closed-channel funds still locked in the safety delay. Once the delay ends they land in the on-chain wallet and are protected by the phrase. Do not delete the app before these funds land.';

  @override
  String get securityLegacyProtectedBody =>
      'This wallet has no backup phrase, so no funds are protected by a phrase. Every balance below lives only on this phone.';

  @override
  String get securityLegacyAdvice =>
      'To keep funds safe: close every channel, then create a new phrase wallet from Profile once this wallet is empty — or send the on-chain funds to a phrase wallet you own.';

  @override
  String securityOnchainLine(String amount) {
    return 'On-chain: $amount';
  }

  @override
  String securityChannelLine(String amount) {
    return 'Channels: $amount';
  }

  @override
  String get securityNodeDown =>
      'The node is not running yet, so the safety amounts cannot be read. Wait for the node to start, then try again.';

  @override
  String get securityLoadFailed =>
      'Could not read the safety amounts. Try again.';

  @override
  String get safetyRetry => 'Try Again';

  @override
  String get securityViewPhrase => 'View Backup Phrase';

  @override
  String get movePhoneTitle => 'Move to a New Phone Safely';

  @override
  String get movePhoneSubtitle =>
      'Close channels first, then delete or switch phones';

  @override
  String get movePhoneIntro =>
      'Follow these steps in order. Do not delete the app or switch phones before the last step is done.';

  @override
  String get moveReminderTitle => 'Phone move not finished';

  @override
  String get moveReminderBody =>
      'Do not delete the app yet. Tap to see which steps are still waiting.';

  @override
  String get moveStepCloseTitle => 'Close every channel';

  @override
  String get moveStepCloseBody =>
      'Channel balances return to your on-chain wallet once the closing transaction confirms.';

  @override
  String get moveStepCloseDone => 'No open channels.';

  @override
  String get moveCloseAll => 'Close All Channels';

  @override
  String get moveCloseAllConfirmTitle => 'Close all channels?';

  @override
  String moveCloseAllConfirmBody(int count, String amount) {
    return '$count channels with a total balance of $amount will be closed together with their peers. Balances return to the on-chain wallet once the closing transactions confirm, minus the network closing fees.';
  }

  @override
  String get moveCloseFailed =>
      'The channel could not be closed together right now. Check your connection and try again. If the peer stays unreachable, the force-close option is in Manage Channels with an explanation of its consequences.';

  @override
  String get moveStepWaitTitle => 'Wait for funds to land on-chain';

  @override
  String get moveStepWaitBody =>
      'Channels being closed and safety-delay funds must finish first before it is safe to switch phones.';

  @override
  String get moveStepWaitScheduledNote =>
      'On this network blocks are mined on a schedule, so the wait can take days — that is normal. Funds are not lost as long as the app is not deleted.';

  @override
  String get moveStepWaitDone => 'All funds are in the on-chain wallet.';

  @override
  String moveTimelockLine(String amount, int height) {
    return 'Still locked in the safety delay: $amount (around block $height)';
  }

  @override
  String moveTimelockLineNoHeight(String amount) {
    return 'Still locked in the safety delay: $amount';
  }

  @override
  String get moveStepPhraseTitle => 'Make sure your phrase is backed up';

  @override
  String get moveStepPhraseBody =>
      'View the backup phrase and make sure a copy is stored safely outside this phone. This phrase is what restores the on-chain wallet on the new phone.';

  @override
  String get moveStepPhraseButton => 'View & Verify Phrase';

  @override
  String get moveStepPhraseDone => 'Phrase verified on this phone.';

  @override
  String get moveLegacyPhraseBody =>
      'This wallet has no phrase, so this step cannot be completed in this wallet. Close every channel, empty the wallet, then create a new phrase wallet from Profile before switching phones.';

  @override
  String get moveStepDoneTitle => 'Safe to switch phones';

  @override
  String get moveStepDoneBody =>
      'Safe — now install ELNUX on the new phone and restore your phrase. Your on-chain funds will appear there after syncing.';

  @override
  String get moveStepDonePending => 'Done when every step above is complete.';

  @override
  String get bigChannelTitle => 'Your channel balance is now large';

  @override
  String bigChannelBody(String amount) {
    return 'Your channel balance is now $amount. One important thing to keep these funds safe:\n\n• The backup phrase protects the on-chain balance.\n• The channel balance is safe only while this app is not deleted. Switching phones or deleting the app without closing channels first can keep the channel balance from coming back from the phrase.\n• Moving to a new phone? Use the Move to a New Phone Safely button in Profile.\n• Already deleted the app? Contact Admin KMKS — the channel balance may still be recoverable. Never send your phrase to anyone.';
  }

  @override
  String get bigChannelUnderstand => 'Got it';

  @override
  String get recoveryTitle => 'Recover Channel Balance';

  @override
  String get recoverySubtitle =>
      'Rescue an old channel balance to your on-chain wallet';

  @override
  String get recoveryIntro =>
      'If the app was deleted or you switched phones, an old channel balance may still be recoverable to your on-chain wallet. Checking and recovery happen only inside this app.';

  @override
  String get recoveryAntiScam =>
      'Admin KMKS will never ask for your phrase. Never send your phrase to anyone claiming they can recover your balance.';

  @override
  String get recoveryChecking => 'Checking for an old channel balance…';

  @override
  String get recoveryCheckButton => 'Check Old Channel Balance';

  @override
  String get recoveryNotFound =>
      'No old channel balance was found for this wallet.';

  @override
  String get recoveryFoundTitle => 'Old channel balance found';

  @override
  String recoveryFoundBody(String amount) {
    return 'Old channel balance found: $amount. These funds can be recovered to your on-chain wallet.';
  }

  @override
  String recoveryHomeCardTitle(String amount) {
    return 'Old channel balance found: $amount';
  }

  @override
  String get recoveryHomeCardBody =>
      'Tap to recover it to your on-chain wallet.';

  @override
  String get recoveryStateOpen =>
      'The old channel is still open at the LSP. Funds can be recovered once its closing is confirmed by the network — check again later.';

  @override
  String get recoveryStateWaitingClose =>
      'The old channel is closed, waiting for its closing transaction to be broadcast. Check again later.';

  @override
  String get recoveryStateWaitingConfirmation =>
      'Waiting for network confirmation. On this network blocks are mined on a schedule, so the wait can take days — that is normal, funds are not lost.';

  @override
  String get recoveryStateReady => 'Ready to recover to your on-chain wallet.';

  @override
  String get recoveryStateTooSmall =>
      'This balance is too small to recover: the recovery fee exceeds its value.';

  @override
  String get recoveryStateAlreadySwept =>
      'This balance was already recovered earlier.';

  @override
  String get recoveryStateBroadcast =>
      'Recovery has been broadcast, waiting for network confirmation. Funds land in your on-chain wallet once confirmed.';

  @override
  String get recoveryStateUnverified =>
      'This old channel data does not match your wallet, so nothing was recovered. Contact Admin KMKS if you believe this is wrong.';

  @override
  String recoveryAmountLine(String amount) {
    return 'Old channel balance: $amount';
  }

  @override
  String recoveryFeeLine(String amount) {
    return 'Recovery fee: $amount';
  }

  @override
  String recoveryNetLine(String amount) {
    return 'You receive: $amount';
  }

  @override
  String recoveryTotalLine(String amount) {
    return 'Total you receive: $amount';
  }

  @override
  String get recoverySweepButton => 'Recover Now';

  @override
  String get recoverySweepAllButton => 'Recover All';

  @override
  String get recoveryConfirmTitle => 'Recover channel balance?';

  @override
  String recoveryConfirmBody(String amount, String fee) {
    return '$amount will be recovered to your on-chain wallet, after the $fee recovery fee. This cannot be undone once broadcast.';
  }

  @override
  String get recoveryConfirmAction => 'Yes, Recover';

  @override
  String get recoveryCancel => 'Cancel';

  @override
  String get recoveryLegacy =>
      'This wallet has no backup phrase, so channel balance recovery is not available. Contact Admin KMKS for help.';

  @override
  String get recoveryCustomLsp =>
      'This automatic check only covers channels to the official KMKS LSP. Channels to your own chosen LSP cannot be checked from here yet — contact that LSP operator or Admin KMKS.';

  @override
  String get recoveryErrorNetwork =>
      'The check failed because of the network. Check your connection and try again.';

  @override
  String get recoveryErrorServer =>
      'The checking service is unreachable right now. Try again later.';

  @override
  String get recoveryErrorGeneric =>
      'Recovery cannot run yet. Try again later.';

  @override
  String get recoveryRetry => 'Try Again';

  @override
  String get recoveryDoneLine =>
      'Done — funds land in your on-chain wallet after network confirmation.';
}
