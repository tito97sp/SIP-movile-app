// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'SIP Irrigation';

  @override
  String get controllers => 'Controllers';

  @override
  String get noControllers =>
      'No controllers yet. Scan the QR label inside the controller box to add one.';

  @override
  String get addController => 'Add controller';

  @override
  String get scanQr => 'Scan QR label';

  @override
  String get enterManually => 'Enter manually';

  @override
  String get scanHint =>
      'Point the camera at the QR label printed from SIP (Plugins › Mobile App Bridge).';

  @override
  String get notSipQr => 'This QR code is not a SIP controller label.';

  @override
  String get name => 'Name';

  @override
  String get bluetoothName => 'Bluetooth name';

  @override
  String get pairingPin => 'Pairing PIN';

  @override
  String get hotspotSsid => 'Wi-Fi network (SSID)';

  @override
  String get hotspotPassword => 'Wi-Fi password';

  @override
  String get ipAddress => 'IP address';

  @override
  String get port => 'Port';

  @override
  String get passphrase => 'SIP passphrase';

  @override
  String get passphraseHint =>
      'Only needed if the passphrase is enabled in SIP';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get retry => 'Retry';

  @override
  String get ok => 'OK';

  @override
  String get required => 'Required';

  @override
  String deleteControllerQ(String name) {
    return 'Remove \"$name\" from this phone?';
  }

  @override
  String get connectVia => 'Connect via';

  @override
  String get wifi => 'Wi-Fi';

  @override
  String get bluetooth => 'Bluetooth';

  @override
  String get wifiNotConfigured => 'No Wi-Fi details';

  @override
  String get bleNotConfigured => 'No Bluetooth details';

  @override
  String lastUsedVia(String link) {
    return 'Last connected via $link';
  }

  @override
  String get connecting => 'Connecting…';

  @override
  String connectingWifi(String ssid) {
    return 'Joining Wi-Fi $ssid…';
  }

  @override
  String connectingBle(String name) {
    return 'Looking for $name via Bluetooth…';
  }

  @override
  String get connectionFailed => 'Could not connect';

  @override
  String get disconnected => 'Connection lost';

  @override
  String get reconnect => 'Reconnect';

  @override
  String get errUnreachable =>
      'The controller does not answer. Are you close to it and is it powered on?';

  @override
  String get errTimeout => 'The controller took too long to answer.';

  @override
  String get errBluetoothOff => 'Turn on Bluetooth and try again.';

  @override
  String get errDeviceNotFound =>
      'Controller not found nearby. Move closer and try again.';

  @override
  String get errBadPin => 'Wrong pairing PIN. Scan the QR label again.';

  @override
  String get errPinLocked =>
      'Too many wrong PINs. Wait a minute and try again.';

  @override
  String errProtocol(String detail) {
    return 'Unexpected answer from the controller ($detail). Is the Mobile App Bridge plugin installed and up to date?';
  }

  @override
  String get errPermission =>
      'Permission denied. Allow Bluetooth and Location for this app in the phone settings.';

  @override
  String get errAuth => 'The SIP passphrase is missing or wrong.';

  @override
  String errGeneric(String detail) {
    return 'Error: $detail';
  }

  @override
  String get enterPassphrase => 'Enter the SIP passphrase';

  @override
  String get noBridgeWarning =>
      'Mobile App Bridge plugin not found on the controller: backups and settings editing are unavailable.';

  @override
  String get tabStatus => 'Status';

  @override
  String get tabPrograms => 'Programs';

  @override
  String get tabRunOnce => 'Run once';

  @override
  String get tabLog => 'Log';

  @override
  String get tabSettings => 'Settings';

  @override
  String get systemEnabled => 'System enabled';

  @override
  String get systemOffWarn => 'The system is off: no program will run.';

  @override
  String get stopAll => 'Stop all';

  @override
  String get stopAllQ => 'Stop all running stations?';

  @override
  String get rainDelay => 'Rain delay';

  @override
  String rainDelayActive(String time) {
    return 'Rain delay: $time left';
  }

  @override
  String get rainSensed => 'Rain sensed';

  @override
  String get setRainDelay => 'Set rain delay';

  @override
  String get hoursLabel => 'Hours';

  @override
  String get cancelRainDelay => 'Cancel rain delay';

  @override
  String get waterLevel => 'Water level';

  @override
  String get manualMode => 'Manual mode';

  @override
  String get manualModeHint => 'Turn on to start and stop stations by hand.';

  @override
  String get stationOn => 'Running';

  @override
  String get stationWaiting => 'Waiting';

  @override
  String get stationOff => 'Off';

  @override
  String get stationDisabled => 'Disabled';

  @override
  String get master => 'Master';

  @override
  String remaining(String time) {
    return '$time left';
  }

  @override
  String startStation(String name) {
    return 'Start $name';
  }

  @override
  String get minutesLabel => 'Minutes';

  @override
  String get untilStopped => 'Until stopped';

  @override
  String get start => 'Start';

  @override
  String get stop => 'Stop';

  @override
  String get deviceTime => 'Controller time';

  @override
  String get cpuTemp => 'CPU';

  @override
  String get noPrograms => 'No programs yet.';

  @override
  String get newProgram => 'New program';

  @override
  String get runNow => 'Run now';

  @override
  String runNowQ(String name) {
    return 'Run \"$name\" now? Running stations will stop.';
  }

  @override
  String deleteProgramQ(String name) {
    return 'Delete program \"$name\"?';
  }

  @override
  String programUnnamed(String n) {
    return 'Program $n';
  }

  @override
  String get enabled => 'Enabled';

  @override
  String get schedule => 'Days';

  @override
  String get weekly => 'Weekdays';

  @override
  String get interval => 'Every N days';

  @override
  String get restriction => 'Restriction';

  @override
  String get noRestriction => 'None';

  @override
  String get evenDays => 'Even days';

  @override
  String get oddDays => 'Odd days';

  @override
  String everyNDays(String n) {
    return 'Every $n days';
  }

  @override
  String get startsIn => 'Next run in (days)';

  @override
  String get intervalDays => 'Interval (days)';

  @override
  String get startTime => 'Start time';

  @override
  String get repeat => 'Repeat during the day';

  @override
  String get repeatEvery => 'Every (minutes)';

  @override
  String get endTime => 'End time';

  @override
  String get stations => 'Stations';

  @override
  String get durationEach => 'Duration of each station (minutes)';

  @override
  String get daysShort => 'Mon,Tue,Wed,Thu,Fri,Sat,Sun';

  @override
  String get viewList => 'List';

  @override
  String get viewCalendar => 'Calendar';

  @override
  String get calToday => 'Today';

  @override
  String get calPrevDay => 'Previous day';

  @override
  String get calNextDay => 'Next day';

  @override
  String get calDone => 'Watered';

  @override
  String get calPlanned => 'Planned';

  @override
  String get calNone => 'No watering on this day';

  @override
  String get calSystemOff => 'The system is off: programs will not water.';

  @override
  String get calManual => 'In manual mode programs do not water.';

  @override
  String get calLogOff => 'Could not read what was already watered.';

  @override
  String calRain(String time) {
    return 'Rain delay until $time: only stations that ignore rain will water.';
  }

  @override
  String get errEndBeforeStart => 'End time must be later than start time.';

  @override
  String get errNoStations => 'Select at least one station.';

  @override
  String get errBadInterval => 'The interval must be at least 1 day.';

  @override
  String get errNoDays => 'Select at least one day.';

  @override
  String get errNoDuration => 'Set a duration.';

  @override
  String summaryAt(String time) {
    return 'at $time';
  }

  @override
  String summaryRepeat(String start, String end, String n) {
    return '$start–$end every $n min';
  }

  @override
  String get runOnceHint =>
      'Set the minutes each station should water now. Stations run in sequence.';

  @override
  String get runOnceStart => 'Start watering';

  @override
  String get runOnceStarted => 'Watering started';

  @override
  String get runOnceEmpty => 'Set a duration for at least one station.';

  @override
  String get noLogEntries => 'No watering recorded on this day.';

  @override
  String get clearLog => 'Clear log';

  @override
  String get clearLogQ => 'Delete the whole watering log?';

  @override
  String get controllerSection => 'Controller';

  @override
  String get location => 'Location';

  @override
  String get sequential => 'Sequential';

  @override
  String get sequentialHint => 'One station at a time';

  @override
  String get stationDelay => 'Delay between stations (s)';

  @override
  String get masterStation => 'Master station';

  @override
  String get none => 'None';

  @override
  String get masterOnDelay => 'Master on delay (s)';

  @override
  String get masterOffDelay => 'Master off delay (s)';

  @override
  String get useRainSensor => 'Use rain sensor';

  @override
  String get rainSensorNO => 'Sensor normally open';

  @override
  String get individualDurations => 'Individual duration per station';

  @override
  String get logging => 'Keep watering log';

  @override
  String get expansionBoards => 'Expansion boards (8 stations each)';

  @override
  String get stationsSection => 'Stations';

  @override
  String get ignoreRain => 'Ignore rain';

  @override
  String get usesMaster => 'Uses master';

  @override
  String get backupSection => 'Configuration backup';

  @override
  String lastBackup(String date) {
    return 'Copy saved on this phone: $date';
  }

  @override
  String get noBackup => 'No copy saved on this phone yet';

  @override
  String get exportConfig => 'Export configuration file';

  @override
  String get applyConfig => 'Apply configuration file…';

  @override
  String applyConfigQ(String name) {
    return 'Replace the options, stations and programs of \"$name\" with the ones in this file?';
  }

  @override
  String get configApplied => 'Configuration applied';

  @override
  String get invalidConfigFile => 'This is not a SIP configuration file.';

  @override
  String otherController(String name) {
    return 'The file comes from another controller ($name).';
  }

  @override
  String get securitySection => 'Security';

  @override
  String get changePassphrase => 'Change SIP passphrase';

  @override
  String get currentPassphrase => 'Current passphrase';

  @override
  String get newPassphrase => 'New passphrase';

  @override
  String get requirePassphrase => 'Require passphrase';

  @override
  String get saved => 'Saved';

  @override
  String get connectionSection => 'Connection';

  @override
  String get firmware => 'SIP version';

  @override
  String errJoinWifi(String ssid) {
    return 'Could not join the Wi-Fi \"$ssid\". Connect to it from the phone settings and tap Retry.';
  }

  @override
  String get demoController => 'Demo controller';

  @override
  String get tryDemo => 'Try demo mode';

  @override
  String get demoBanner =>
      'DEMO MODE · simulated controller, nothing is watered';

  @override
  String updateAvailable(String version) {
    return 'Version $version is available';
  }

  @override
  String get updateNow => 'Update';

  @override
  String get later => 'Later';

  @override
  String downloading(String percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get installing => 'Opening the installer…';

  @override
  String updateFailed(String detail) {
    return 'Update failed: $detail';
  }

  @override
  String get checkUpdates => 'Check for updates';

  @override
  String upToDate(String version) {
    return 'You have the latest version ($version)';
  }

  @override
  String get updateCheckFailed =>
      'Could not check for updates. Is there an internet connection?';

  @override
  String get about => 'About';

  @override
  String get statusOff => 'System off';

  @override
  String get statusWatering => 'Watering now';

  @override
  String get statusIdle => 'All quiet';

  @override
  String get statusIdleHint => 'No station is watering.';

  @override
  String nWaiting(int count) {
    return '$count waiting';
  }

  @override
  String get stationsHeader => 'Stations';

  @override
  String get systemShort => 'System';

  @override
  String get stateOn => 'On';

  @override
  String get stateOff => 'Off';

  @override
  String get manualShort => 'Manual';

  @override
  String get autoShort => 'Automatic';

  @override
  String get noneShort => 'No delay';

  @override
  String piUpdateAvailable(String version) {
    return 'New controller version: $version';
  }

  @override
  String piUpdateCurrent(String version) {
    return 'It runs $version. The phone already downloaded it, no internet needed.';
  }

  @override
  String get piUpdateNow => 'Update';

  @override
  String piUpdateConfirm(String version) {
    return 'Version $version will be installed and the controller will restart. Any watering in progress stops.';
  }

  @override
  String get piUpdateBleHint => 'Over Bluetooth it takes a few minutes.';

  @override
  String piUploading(String percent) {
    return 'Sending to the controller… $percent%';
  }

  @override
  String get piKeepUsing =>
      'You can keep using the app meanwhile; just do not close it.';

  @override
  String piWifiTaken(String name) {
    return '$name is being updated over Wi-Fi. Wait until it finishes or connect over Bluetooth.';
  }

  @override
  String get errRestarting => 'The controller is restarting. Wait a moment.';

  @override
  String get piInstalling => 'Installing…';

  @override
  String piRestarting(String version) {
    return 'Installing version $version. The controller is restarting…';
  }

  @override
  String piUpdated(String version) {
    return 'Controller updated to version $version';
  }

  @override
  String piUpdateFailed(String error) {
    return 'Could not update the controller: $error';
  }

  @override
  String clockSynced(String diff) {
    return 'Controller clock set from the phone ($diff)';
  }

  @override
  String get checkPiUpdates => 'Check controller version';

  @override
  String piPackageStored(String version) {
    return 'Controller version saved: $version';
  }

  @override
  String get piPackageNone => 'No controller version saved';

  @override
  String piDownloading(String percent) {
    return 'Downloading controller version… $percent%';
  }

  @override
  String piUpToDate(String version) {
    return 'You already have the latest controller version ($version)';
  }

  @override
  String get controllerUpdate => 'Update controller';

  @override
  String get eventsHeader => 'Controller news';

  @override
  String get eventsSeen => 'Got it';

  @override
  String get eventsAll => 'See all';

  @override
  String get eventsTitle => 'Controller notices';

  @override
  String get eventsEmpty => 'No notices yet';

  @override
  String get evPowerOutage => 'Power cut';

  @override
  String evPowerOutageBody(String from, String to, String duration) {
    return 'Off from $from to $to ($duration). Nothing was watered meanwhile.';
  }

  @override
  String get evClockLost => 'The controller lost the time';

  @override
  String get evClockLostBody =>
      'It started with an earlier time. Check the clock (RTC) battery; the phone sets it when it connects.';

  @override
  String evUpdated(String version) {
    return 'Updated to version $version';
  }

  @override
  String evUpdatedBody(String from) {
    return 'It had $from before.';
  }

  @override
  String get evRainStarted => 'Rain started';

  @override
  String get evRainStartedBody => 'The rain sensor pauses the programs.';

  @override
  String get evRainStopped => 'Rain stopped';

  @override
  String get evRainStoppedBody => 'Programs water again.';

  @override
  String get evClockSet => 'Clock corrected from the phone';

  @override
  String evClockSetBody(String diff) {
    return 'Changed by $diff.';
  }

  @override
  String evUnknown(String type) {
    return 'Notice: $type';
  }

  @override
  String get whatsNew => 'What\'s new';

  @override
  String get whatsNewApp => 'What\'s new in the app';

  @override
  String get whatsNewPi => 'What\'s new on the controller';

  @override
  String get seeChanges => 'See changes';

  @override
  String changelogVersion(String version) {
    return 'Version $version';
  }

  @override
  String get changelogEmpty => 'No changes recorded for these versions.';

  @override
  String get changelogUnavailable =>
      'This version did not publish its list of changes.';

  @override
  String get chBreaking => 'Important changes';

  @override
  String get chFeature => 'New';

  @override
  String get chFix => 'Fixes';

  @override
  String get chPerf => 'Faster';

  @override
  String get chOther => 'Other changes';

  @override
  String get gotIt => 'Got it';
}
