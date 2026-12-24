import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'SIP Irrigation'**
  String get appTitle;

  /// No description provided for @controllers.
  ///
  /// In en, this message translates to:
  /// **'Controllers'**
  String get controllers;

  /// No description provided for @noControllers.
  ///
  /// In en, this message translates to:
  /// **'No controllers yet. Scan the QR label inside the controller box to add one.'**
  String get noControllers;

  /// No description provided for @addController.
  ///
  /// In en, this message translates to:
  /// **'Add controller'**
  String get addController;

  /// No description provided for @scanQr.
  ///
  /// In en, this message translates to:
  /// **'Scan QR label'**
  String get scanQr;

  /// No description provided for @enterManually.
  ///
  /// In en, this message translates to:
  /// **'Enter manually'**
  String get enterManually;

  /// No description provided for @scanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the QR label printed from SIP (Plugins › Mobile App Bridge).'**
  String get scanHint;

  /// No description provided for @notSipQr.
  ///
  /// In en, this message translates to:
  /// **'This QR code is not a SIP controller label.'**
  String get notSipQr;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @bluetoothName.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth name'**
  String get bluetoothName;

  /// No description provided for @pairingPin.
  ///
  /// In en, this message translates to:
  /// **'Pairing PIN'**
  String get pairingPin;

  /// No description provided for @hotspotSsid.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi network (SSID)'**
  String get hotspotSsid;

  /// No description provided for @hotspotPassword.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi password'**
  String get hotspotPassword;

  /// No description provided for @ipAddress.
  ///
  /// In en, this message translates to:
  /// **'IP address'**
  String get ipAddress;

  /// No description provided for @port.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get port;

  /// No description provided for @passphrase.
  ///
  /// In en, this message translates to:
  /// **'SIP passphrase'**
  String get passphrase;

  /// No description provided for @passphraseHint.
  ///
  /// In en, this message translates to:
  /// **'Only needed if the passphrase is enabled in SIP'**
  String get passphraseHint;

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

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @deleteControllerQ.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\" from this phone?'**
  String deleteControllerQ(String name);

  /// No description provided for @connectVia.
  ///
  /// In en, this message translates to:
  /// **'Connect via'**
  String get connectVia;

  /// No description provided for @wifi.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get wifi;

  /// No description provided for @bluetooth.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get bluetooth;

  /// No description provided for @wifiNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'No Wi-Fi details'**
  String get wifiNotConfigured;

  /// No description provided for @bleNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'No Bluetooth details'**
  String get bleNotConfigured;

  /// No description provided for @lastUsedVia.
  ///
  /// In en, this message translates to:
  /// **'Last connected via {link}'**
  String lastUsedVia(String link);

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get connecting;

  /// No description provided for @connectingWifi.
  ///
  /// In en, this message translates to:
  /// **'Joining Wi-Fi {ssid}…'**
  String connectingWifi(String ssid);

  /// No description provided for @connectingBle.
  ///
  /// In en, this message translates to:
  /// **'Looking for {name} via Bluetooth…'**
  String connectingBle(String name);

  /// No description provided for @connectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect'**
  String get connectionFailed;

  /// No description provided for @disconnected.
  ///
  /// In en, this message translates to:
  /// **'Connection lost'**
  String get disconnected;

  /// No description provided for @reconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get reconnect;

  /// No description provided for @errUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The controller does not answer. Are you close to it and is it powered on?'**
  String get errUnreachable;

  /// No description provided for @errTimeout.
  ///
  /// In en, this message translates to:
  /// **'The controller took too long to answer.'**
  String get errTimeout;

  /// No description provided for @errBluetoothOff.
  ///
  /// In en, this message translates to:
  /// **'Turn on Bluetooth and try again.'**
  String get errBluetoothOff;

  /// No description provided for @errDeviceNotFound.
  ///
  /// In en, this message translates to:
  /// **'Controller not found nearby. Move closer and try again.'**
  String get errDeviceNotFound;

  /// No description provided for @errBadPin.
  ///
  /// In en, this message translates to:
  /// **'Wrong pairing PIN. Scan the QR label again.'**
  String get errBadPin;

  /// No description provided for @errPinLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong PINs. Wait a minute and try again.'**
  String get errPinLocked;

  /// No description provided for @errProtocol.
  ///
  /// In en, this message translates to:
  /// **'Unexpected answer from the controller ({detail}). Is the Mobile App Bridge plugin installed and up to date?'**
  String errProtocol(String detail);

  /// No description provided for @errPermission.
  ///
  /// In en, this message translates to:
  /// **'Permission denied. Allow Bluetooth and Location for this app in the phone settings.'**
  String get errPermission;

  /// No description provided for @errAuth.
  ///
  /// In en, this message translates to:
  /// **'The SIP passphrase is missing or wrong.'**
  String get errAuth;

  /// No description provided for @errGeneric.
  ///
  /// In en, this message translates to:
  /// **'Error: {detail}'**
  String errGeneric(String detail);

  /// No description provided for @enterPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Enter the SIP passphrase'**
  String get enterPassphrase;

  /// No description provided for @noBridgeWarning.
  ///
  /// In en, this message translates to:
  /// **'Mobile App Bridge plugin not found on the controller: backups and settings editing are unavailable.'**
  String get noBridgeWarning;

  /// No description provided for @tabStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get tabStatus;

  /// No description provided for @tabPrograms.
  ///
  /// In en, this message translates to:
  /// **'Programs'**
  String get tabPrograms;

  /// No description provided for @tabRunOnce.
  ///
  /// In en, this message translates to:
  /// **'Run once'**
  String get tabRunOnce;

  /// No description provided for @tabLog.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get tabLog;

  /// No description provided for @tabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// No description provided for @systemEnabled.
  ///
  /// In en, this message translates to:
  /// **'System enabled'**
  String get systemEnabled;

  /// No description provided for @systemOffWarn.
  ///
  /// In en, this message translates to:
  /// **'The system is off: no program will run.'**
  String get systemOffWarn;

  /// No description provided for @stopAll.
  ///
  /// In en, this message translates to:
  /// **'Stop all'**
  String get stopAll;

  /// No description provided for @stopAllQ.
  ///
  /// In en, this message translates to:
  /// **'Stop all running stations?'**
  String get stopAllQ;

  /// No description provided for @rainDelay.
  ///
  /// In en, this message translates to:
  /// **'Rain delay'**
  String get rainDelay;

  /// No description provided for @rainDelayActive.
  ///
  /// In en, this message translates to:
  /// **'Rain delay: {time} left'**
  String rainDelayActive(String time);

  /// No description provided for @rainSensed.
  ///
  /// In en, this message translates to:
  /// **'Rain sensed'**
  String get rainSensed;

  /// No description provided for @setRainDelay.
  ///
  /// In en, this message translates to:
  /// **'Set rain delay'**
  String get setRainDelay;

  /// No description provided for @hoursLabel.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get hoursLabel;

  /// No description provided for @cancelRainDelay.
  ///
  /// In en, this message translates to:
  /// **'Cancel rain delay'**
  String get cancelRainDelay;

  /// No description provided for @waterLevel.
  ///
  /// In en, this message translates to:
  /// **'Water level'**
  String get waterLevel;

  /// No description provided for @manualMode.
  ///
  /// In en, this message translates to:
  /// **'Manual mode'**
  String get manualMode;

  /// No description provided for @manualModeHint.
  ///
  /// In en, this message translates to:
  /// **'Turn on to start and stop stations by hand.'**
  String get manualModeHint;

  /// No description provided for @stationOn.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get stationOn;

  /// No description provided for @stationWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get stationWaiting;

  /// No description provided for @stationOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get stationOff;

  /// No description provided for @stationDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get stationDisabled;

  /// No description provided for @master.
  ///
  /// In en, this message translates to:
  /// **'Master'**
  String get master;

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String remaining(String time);

  /// No description provided for @startStation.
  ///
  /// In en, this message translates to:
  /// **'Start {name}'**
  String startStation(String name);

  /// No description provided for @minutesLabel.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get minutesLabel;

  /// No description provided for @untilStopped.
  ///
  /// In en, this message translates to:
  /// **'Until stopped'**
  String get untilStopped;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @deviceTime.
  ///
  /// In en, this message translates to:
  /// **'Controller time'**
  String get deviceTime;

  /// No description provided for @cpuTemp.
  ///
  /// In en, this message translates to:
  /// **'CPU'**
  String get cpuTemp;

  /// No description provided for @noPrograms.
  ///
  /// In en, this message translates to:
  /// **'No programs yet.'**
  String get noPrograms;

  /// No description provided for @newProgram.
  ///
  /// In en, this message translates to:
  /// **'New program'**
  String get newProgram;

  /// No description provided for @runNow.
  ///
  /// In en, this message translates to:
  /// **'Run now'**
  String get runNow;

  /// No description provided for @runNowQ.
  ///
  /// In en, this message translates to:
  /// **'Run \"{name}\" now? Running stations will stop.'**
  String runNowQ(String name);

  /// No description provided for @deleteProgramQ.
  ///
  /// In en, this message translates to:
  /// **'Delete program \"{name}\"?'**
  String deleteProgramQ(String name);

  /// No description provided for @programUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Program {n}'**
  String programUnnamed(String n);

  /// No description provided for @enabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get enabled;

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get schedule;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get weekly;

  /// No description provided for @interval.
  ///
  /// In en, this message translates to:
  /// **'Every N days'**
  String get interval;

  /// No description provided for @restriction.
  ///
  /// In en, this message translates to:
  /// **'Restriction'**
  String get restriction;

  /// No description provided for @noRestriction.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get noRestriction;

  /// No description provided for @evenDays.
  ///
  /// In en, this message translates to:
  /// **'Even days'**
  String get evenDays;

  /// No description provided for @oddDays.
  ///
  /// In en, this message translates to:
  /// **'Odd days'**
  String get oddDays;

  /// No description provided for @everyNDays.
  ///
  /// In en, this message translates to:
  /// **'Every {n} days'**
  String everyNDays(String n);

  /// No description provided for @startsIn.
  ///
  /// In en, this message translates to:
  /// **'Next run in (days)'**
  String get startsIn;

  /// No description provided for @intervalDays.
  ///
  /// In en, this message translates to:
  /// **'Interval (days)'**
  String get intervalDays;

  /// No description provided for @startTime.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get startTime;

  /// No description provided for @repeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat during the day'**
  String get repeat;

  /// No description provided for @repeatEvery.
  ///
  /// In en, this message translates to:
  /// **'Every (minutes)'**
  String get repeatEvery;

  /// No description provided for @endTime.
  ///
  /// In en, this message translates to:
  /// **'End time'**
  String get endTime;

  /// No description provided for @stations.
  ///
  /// In en, this message translates to:
  /// **'Stations'**
  String get stations;

  /// No description provided for @durationEach.
  ///
  /// In en, this message translates to:
  /// **'Duration of each station (minutes)'**
  String get durationEach;

  /// No description provided for @daysShort.
  ///
  /// In en, this message translates to:
  /// **'Mon,Tue,Wed,Thu,Fri,Sat,Sun'**
  String get daysShort;

  /// No description provided for @viewList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get viewList;

  /// No description provided for @viewCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get viewCalendar;

  /// No description provided for @calToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get calToday;

  /// No description provided for @calPrevDay.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get calPrevDay;

  /// No description provided for @calNextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get calNextDay;

  /// No description provided for @calDone.
  ///
  /// In en, this message translates to:
  /// **'Watered'**
  String get calDone;

  /// No description provided for @calPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get calPlanned;

  /// No description provided for @calNone.
  ///
  /// In en, this message translates to:
  /// **'No watering on this day'**
  String get calNone;

  /// No description provided for @calSystemOff.
  ///
  /// In en, this message translates to:
  /// **'The system is off: programs will not water.'**
  String get calSystemOff;

  /// No description provided for @calManual.
  ///
  /// In en, this message translates to:
  /// **'In manual mode programs do not water.'**
  String get calManual;

  /// No description provided for @calLogOff.
  ///
  /// In en, this message translates to:
  /// **'Could not read what was already watered.'**
  String get calLogOff;

  /// No description provided for @calRain.
  ///
  /// In en, this message translates to:
  /// **'Rain delay until {time}: only stations that ignore rain will water.'**
  String calRain(String time);

  /// No description provided for @errEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'End time must be later than start time.'**
  String get errEndBeforeStart;

  /// No description provided for @errNoStations.
  ///
  /// In en, this message translates to:
  /// **'Select at least one station.'**
  String get errNoStations;

  /// No description provided for @errBadInterval.
  ///
  /// In en, this message translates to:
  /// **'The interval must be at least 1 day.'**
  String get errBadInterval;

  /// No description provided for @errNoDays.
  ///
  /// In en, this message translates to:
  /// **'Select at least one day.'**
  String get errNoDays;

  /// No description provided for @errNoDuration.
  ///
  /// In en, this message translates to:
  /// **'Set a duration.'**
  String get errNoDuration;

  /// No description provided for @summaryAt.
  ///
  /// In en, this message translates to:
  /// **'at {time}'**
  String summaryAt(String time);

  /// No description provided for @summaryRepeat.
  ///
  /// In en, this message translates to:
  /// **'{start}–{end} every {n} min'**
  String summaryRepeat(String start, String end, String n);

  /// No description provided for @runOnceHint.
  ///
  /// In en, this message translates to:
  /// **'Set the minutes each station should water now. Stations run in sequence.'**
  String get runOnceHint;

  /// No description provided for @runOnceStart.
  ///
  /// In en, this message translates to:
  /// **'Start watering'**
  String get runOnceStart;

  /// No description provided for @runOnceStarted.
  ///
  /// In en, this message translates to:
  /// **'Watering started'**
  String get runOnceStarted;

  /// No description provided for @runOnceEmpty.
  ///
  /// In en, this message translates to:
  /// **'Set a duration for at least one station.'**
  String get runOnceEmpty;

  /// No description provided for @noLogEntries.
  ///
  /// In en, this message translates to:
  /// **'No watering recorded on this day.'**
  String get noLogEntries;

  /// No description provided for @clearLog.
  ///
  /// In en, this message translates to:
  /// **'Clear log'**
  String get clearLog;

  /// No description provided for @clearLogQ.
  ///
  /// In en, this message translates to:
  /// **'Delete the whole watering log?'**
  String get clearLogQ;

  /// No description provided for @controllerSection.
  ///
  /// In en, this message translates to:
  /// **'Controller'**
  String get controllerSection;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @sequential.
  ///
  /// In en, this message translates to:
  /// **'Sequential'**
  String get sequential;

  /// No description provided for @sequentialHint.
  ///
  /// In en, this message translates to:
  /// **'One station at a time'**
  String get sequentialHint;

  /// No description provided for @stationDelay.
  ///
  /// In en, this message translates to:
  /// **'Delay between stations (s)'**
  String get stationDelay;

  /// No description provided for @masterStation.
  ///
  /// In en, this message translates to:
  /// **'Master station'**
  String get masterStation;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @masterOnDelay.
  ///
  /// In en, this message translates to:
  /// **'Master on delay (s)'**
  String get masterOnDelay;

  /// No description provided for @masterOffDelay.
  ///
  /// In en, this message translates to:
  /// **'Master off delay (s)'**
  String get masterOffDelay;

  /// No description provided for @useRainSensor.
  ///
  /// In en, this message translates to:
  /// **'Use rain sensor'**
  String get useRainSensor;

  /// No description provided for @rainSensorNO.
  ///
  /// In en, this message translates to:
  /// **'Sensor normally open'**
  String get rainSensorNO;

  /// No description provided for @individualDurations.
  ///
  /// In en, this message translates to:
  /// **'Individual duration per station'**
  String get individualDurations;

  /// No description provided for @logging.
  ///
  /// In en, this message translates to:
  /// **'Keep watering log'**
  String get logging;

  /// No description provided for @expansionBoards.
  ///
  /// In en, this message translates to:
  /// **'Expansion boards (8 stations each)'**
  String get expansionBoards;

  /// No description provided for @stationsSection.
  ///
  /// In en, this message translates to:
  /// **'Stations'**
  String get stationsSection;

  /// No description provided for @ignoreRain.
  ///
  /// In en, this message translates to:
  /// **'Ignore rain'**
  String get ignoreRain;

  /// No description provided for @usesMaster.
  ///
  /// In en, this message translates to:
  /// **'Uses master'**
  String get usesMaster;

  /// No description provided for @backupSection.
  ///
  /// In en, this message translates to:
  /// **'Configuration backup'**
  String get backupSection;

  /// No description provided for @lastBackup.
  ///
  /// In en, this message translates to:
  /// **'Copy saved on this phone: {date}'**
  String lastBackup(String date);

  /// No description provided for @noBackup.
  ///
  /// In en, this message translates to:
  /// **'No copy saved on this phone yet'**
  String get noBackup;

  /// No description provided for @exportConfig.
  ///
  /// In en, this message translates to:
  /// **'Export configuration file'**
  String get exportConfig;

  /// No description provided for @applyConfig.
  ///
  /// In en, this message translates to:
  /// **'Apply configuration file…'**
  String get applyConfig;

  /// No description provided for @applyConfigQ.
  ///
  /// In en, this message translates to:
  /// **'Replace the options, stations and programs of \"{name}\" with the ones in this file?'**
  String applyConfigQ(String name);

  /// No description provided for @configApplied.
  ///
  /// In en, this message translates to:
  /// **'Configuration applied'**
  String get configApplied;

  /// No description provided for @invalidConfigFile.
  ///
  /// In en, this message translates to:
  /// **'This is not a SIP configuration file.'**
  String get invalidConfigFile;

  /// No description provided for @otherController.
  ///
  /// In en, this message translates to:
  /// **'The file comes from another controller ({name}).'**
  String otherController(String name);

  /// No description provided for @securitySection.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get securitySection;

  /// No description provided for @changePassphrase.
  ///
  /// In en, this message translates to:
  /// **'Change SIP passphrase'**
  String get changePassphrase;

  /// No description provided for @currentPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Current passphrase'**
  String get currentPassphrase;

  /// No description provided for @newPassphrase.
  ///
  /// In en, this message translates to:
  /// **'New passphrase'**
  String get newPassphrase;

  /// No description provided for @requirePassphrase.
  ///
  /// In en, this message translates to:
  /// **'Require passphrase'**
  String get requirePassphrase;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @connectionSection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get connectionSection;

  /// No description provided for @firmware.
  ///
  /// In en, this message translates to:
  /// **'SIP version'**
  String get firmware;

  /// No description provided for @errJoinWifi.
  ///
  /// In en, this message translates to:
  /// **'Could not join the Wi-Fi \"{ssid}\". Connect to it from the phone settings and tap Retry.'**
  String errJoinWifi(String ssid);

  /// No description provided for @demoController.
  ///
  /// In en, this message translates to:
  /// **'Demo controller'**
  String get demoController;

  /// No description provided for @tryDemo.
  ///
  /// In en, this message translates to:
  /// **'Try demo mode'**
  String get tryDemo;

  /// No description provided for @demoBanner.
  ///
  /// In en, this message translates to:
  /// **'DEMO MODE · simulated controller, nothing is watered'**
  String get demoBanner;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available'**
  String updateAvailable(String version);

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String downloading(String percent);

  /// No description provided for @installing.
  ///
  /// In en, this message translates to:
  /// **'Opening the installer…'**
  String get installing;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Update failed: {detail}'**
  String updateFailed(String detail);

  /// No description provided for @checkUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkUpdates;

  /// No description provided for @upToDate.
  ///
  /// In en, this message translates to:
  /// **'You have the latest version ({version})'**
  String upToDate(String version);

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not check for updates. Is there an internet connection?'**
  String get updateCheckFailed;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @statusOff.
  ///
  /// In en, this message translates to:
  /// **'System off'**
  String get statusOff;

  /// No description provided for @statusWatering.
  ///
  /// In en, this message translates to:
  /// **'Watering now'**
  String get statusWatering;

  /// No description provided for @statusIdle.
  ///
  /// In en, this message translates to:
  /// **'All quiet'**
  String get statusIdle;

  /// No description provided for @statusIdleHint.
  ///
  /// In en, this message translates to:
  /// **'No station is watering.'**
  String get statusIdleHint;

  /// No description provided for @nWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String nWaiting(int count);

  /// No description provided for @stationsHeader.
  ///
  /// In en, this message translates to:
  /// **'Stations'**
  String get stationsHeader;

  /// No description provided for @systemShort.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemShort;

  /// No description provided for @stateOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get stateOn;

  /// No description provided for @stateOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get stateOff;

  /// No description provided for @manualShort.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get manualShort;

  /// No description provided for @autoShort.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get autoShort;

  /// No description provided for @noneShort.
  ///
  /// In en, this message translates to:
  /// **'No delay'**
  String get noneShort;

  /// No description provided for @piUpdateAvailable.
  ///
  /// In en, this message translates to:
  /// **'New controller version: {version}'**
  String piUpdateAvailable(String version);

  /// No description provided for @piUpdateCurrent.
  ///
  /// In en, this message translates to:
  /// **'It runs {version}. The phone already downloaded it, no internet needed.'**
  String piUpdateCurrent(String version);

  /// No description provided for @piUpdateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get piUpdateNow;

  /// No description provided for @piUpdateConfirm.
  ///
  /// In en, this message translates to:
  /// **'Version {version} will be installed and the controller will restart. Any watering in progress stops.'**
  String piUpdateConfirm(String version);

  /// No description provided for @piUpdateBleHint.
  ///
  /// In en, this message translates to:
  /// **'Over Bluetooth it takes a few minutes.'**
  String get piUpdateBleHint;

  /// No description provided for @piUploading.
  ///
  /// In en, this message translates to:
  /// **'Sending to the controller… {percent}%'**
  String piUploading(String percent);

  /// No description provided for @piKeepUsing.
  ///
  /// In en, this message translates to:
  /// **'You can keep using the app meanwhile; just do not close it.'**
  String get piKeepUsing;

  /// No description provided for @piWifiTaken.
  ///
  /// In en, this message translates to:
  /// **'{name} is being updated over Wi-Fi. Wait until it finishes or connect over Bluetooth.'**
  String piWifiTaken(String name);

  /// No description provided for @errRestarting.
  ///
  /// In en, this message translates to:
  /// **'The controller is restarting. Wait a moment.'**
  String get errRestarting;

  /// No description provided for @piInstalling.
  ///
  /// In en, this message translates to:
  /// **'Installing…'**
  String get piInstalling;

  /// No description provided for @piRestarting.
  ///
  /// In en, this message translates to:
  /// **'Installing version {version}. The controller is restarting…'**
  String piRestarting(String version);

  /// No description provided for @piUpdated.
  ///
  /// In en, this message translates to:
  /// **'Controller updated to version {version}'**
  String piUpdated(String version);

  /// No description provided for @piUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update the controller: {error}'**
  String piUpdateFailed(String error);

  /// No description provided for @clockSynced.
  ///
  /// In en, this message translates to:
  /// **'Controller clock set from the phone ({diff})'**
  String clockSynced(String diff);

  /// No description provided for @checkPiUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check controller version'**
  String get checkPiUpdates;

  /// No description provided for @piPackageStored.
  ///
  /// In en, this message translates to:
  /// **'Controller version saved: {version}'**
  String piPackageStored(String version);

  /// No description provided for @piPackageNone.
  ///
  /// In en, this message translates to:
  /// **'No controller version saved'**
  String get piPackageNone;

  /// No description provided for @piDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading controller version… {percent}%'**
  String piDownloading(String percent);

  /// No description provided for @piUpToDate.
  ///
  /// In en, this message translates to:
  /// **'You already have the latest controller version ({version})'**
  String piUpToDate(String version);

  /// No description provided for @controllerUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update controller'**
  String get controllerUpdate;

  /// No description provided for @eventsHeader.
  ///
  /// In en, this message translates to:
  /// **'Controller news'**
  String get eventsHeader;

  /// No description provided for @eventsSeen.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get eventsSeen;

  /// No description provided for @eventsAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get eventsAll;

  /// No description provided for @eventsTitle.
  ///
  /// In en, this message translates to:
  /// **'Controller notices'**
  String get eventsTitle;

  /// No description provided for @eventsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notices yet'**
  String get eventsEmpty;

  /// No description provided for @evPowerOutage.
  ///
  /// In en, this message translates to:
  /// **'Power cut'**
  String get evPowerOutage;

  /// No description provided for @evPowerOutageBody.
  ///
  /// In en, this message translates to:
  /// **'Off from {from} to {to} ({duration}). Nothing was watered meanwhile.'**
  String evPowerOutageBody(String from, String to, String duration);

  /// No description provided for @evClockLost.
  ///
  /// In en, this message translates to:
  /// **'The controller lost the time'**
  String get evClockLost;

  /// No description provided for @evClockLostBody.
  ///
  /// In en, this message translates to:
  /// **'It started with an earlier time. Check the clock (RTC) battery; the phone sets it when it connects.'**
  String get evClockLostBody;

  /// No description provided for @evUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated to version {version}'**
  String evUpdated(String version);

  /// No description provided for @evUpdatedBody.
  ///
  /// In en, this message translates to:
  /// **'It had {from} before.'**
  String evUpdatedBody(String from);

  /// No description provided for @evRainStarted.
  ///
  /// In en, this message translates to:
  /// **'Rain started'**
  String get evRainStarted;

  /// No description provided for @evRainStartedBody.
  ///
  /// In en, this message translates to:
  /// **'The rain sensor pauses the programs.'**
  String get evRainStartedBody;

  /// No description provided for @evRainStopped.
  ///
  /// In en, this message translates to:
  /// **'Rain stopped'**
  String get evRainStopped;

  /// No description provided for @evRainStoppedBody.
  ///
  /// In en, this message translates to:
  /// **'Programs water again.'**
  String get evRainStoppedBody;

  /// No description provided for @evClockSet.
  ///
  /// In en, this message translates to:
  /// **'Clock corrected from the phone'**
  String get evClockSet;

  /// No description provided for @evClockSetBody.
  ///
  /// In en, this message translates to:
  /// **'Changed by {diff}.'**
  String evClockSetBody(String diff);

  /// No description provided for @evUnknown.
  ///
  /// In en, this message translates to:
  /// **'Notice: {type}'**
  String evUnknown(String type);

  /// No description provided for @whatsNew.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get whatsNew;

  /// No description provided for @whatsNewApp.
  ///
  /// In en, this message translates to:
  /// **'What\'s new in the app'**
  String get whatsNewApp;

  /// No description provided for @whatsNewPi.
  ///
  /// In en, this message translates to:
  /// **'What\'s new on the controller'**
  String get whatsNewPi;

  /// No description provided for @seeChanges.
  ///
  /// In en, this message translates to:
  /// **'See changes'**
  String get seeChanges;

  /// No description provided for @changelogVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String changelogVersion(String version);

  /// No description provided for @changelogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No changes recorded for these versions.'**
  String get changelogEmpty;

  /// No description provided for @changelogUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This version did not publish its list of changes.'**
  String get changelogUnavailable;

  /// No description provided for @chBreaking.
  ///
  /// In en, this message translates to:
  /// **'Important changes'**
  String get chBreaking;

  /// No description provided for @chFeature.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get chFeature;

  /// No description provided for @chFix.
  ///
  /// In en, this message translates to:
  /// **'Fixes'**
  String get chFix;

  /// No description provided for @chPerf.
  ///
  /// In en, this message translates to:
  /// **'Faster'**
  String get chPerf;

  /// No description provided for @chOther.
  ///
  /// In en, this message translates to:
  /// **'Other changes'**
  String get chOther;

  /// No description provided for @gotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotIt;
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
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
