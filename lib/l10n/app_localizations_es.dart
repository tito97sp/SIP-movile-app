// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Riego SIP';

  @override
  String get controllers => 'Controladores';

  @override
  String get noControllers =>
      'Aún no hay controladores. Escanea la etiqueta QR del armario del controlador para añadir uno.';

  @override
  String get addController => 'Añadir controlador';

  @override
  String get scanQr => 'Escanear etiqueta QR';

  @override
  String get enterManually => 'Introducir manualmente';

  @override
  String get scanHint =>
      'Apunta la cámara a la etiqueta QR impresa desde SIP (Plugins › Mobile App Bridge).';

  @override
  String get notSipQr =>
      'Este código QR no es una etiqueta de controlador SIP.';

  @override
  String get name => 'Nombre';

  @override
  String get bluetoothName => 'Nombre Bluetooth';

  @override
  String get pairingPin => 'PIN de emparejamiento';

  @override
  String get hotspotSsid => 'Red Wi-Fi (SSID)';

  @override
  String get hotspotPassword => 'Contraseña Wi-Fi';

  @override
  String get ipAddress => 'Dirección IP';

  @override
  String get port => 'Puerto';

  @override
  String get passphrase => 'Contraseña de SIP';

  @override
  String get passphraseHint => 'Solo si la contraseña está activada en SIP';

  @override
  String get save => 'Guardar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get delete => 'Eliminar';

  @override
  String get edit => 'Editar';

  @override
  String get retry => 'Reintentar';

  @override
  String get ok => 'Aceptar';

  @override
  String get required => 'Obligatorio';

  @override
  String deleteControllerQ(String name) {
    return '¿Quitar \"$name\" de este teléfono?';
  }

  @override
  String get connectVia => 'Conectar por';

  @override
  String get wifi => 'Wi-Fi';

  @override
  String get bluetooth => 'Bluetooth';

  @override
  String get wifiNotConfigured => 'Sin datos Wi-Fi';

  @override
  String get bleNotConfigured => 'Sin datos Bluetooth';

  @override
  String lastUsedVia(String link) {
    return 'Última conexión por $link';
  }

  @override
  String get connecting => 'Conectando…';

  @override
  String connectingWifi(String ssid) {
    return 'Conectando a la Wi-Fi $ssid…';
  }

  @override
  String connectingBle(String name) {
    return 'Buscando $name por Bluetooth…';
  }

  @override
  String get connectionFailed => 'No se pudo conectar';

  @override
  String get disconnected => 'Conexión perdida';

  @override
  String get reconnect => 'Reconectar';

  @override
  String get errUnreachable =>
      'El controlador no responde. ¿Estás cerca y está encendido?';

  @override
  String get errTimeout => 'El controlador tardó demasiado en responder.';

  @override
  String get errBluetoothOff => 'Activa el Bluetooth e inténtalo de nuevo.';

  @override
  String get errDeviceNotFound =>
      'No se encontró el controlador cerca. Acércate e inténtalo de nuevo.';

  @override
  String get errBadPin =>
      'PIN de emparejamiento incorrecto. Vuelve a escanear la etiqueta QR.';

  @override
  String get errPinLocked =>
      'Demasiados PIN incorrectos. Espera un minuto e inténtalo de nuevo.';

  @override
  String errProtocol(String detail) {
    return 'Respuesta inesperada del controlador ($detail). ¿Está instalado y actualizado el plugin Mobile App Bridge?';
  }

  @override
  String get errPermission =>
      'Permiso denegado. Permite Bluetooth y Ubicación para esta app en los ajustes del teléfono.';

  @override
  String get errAuth => 'Falta la contraseña de SIP o es incorrecta.';

  @override
  String errGeneric(String detail) {
    return 'Error: $detail';
  }

  @override
  String get enterPassphrase => 'Introduce la contraseña de SIP';

  @override
  String get noBridgeWarning =>
      'No se encontró el plugin Mobile App Bridge en el controlador: no hay copias de seguridad ni edición de ajustes.';

  @override
  String get tabStatus => 'Estado';

  @override
  String get tabPrograms => 'Programas';

  @override
  String get tabRunOnce => 'Puntual';

  @override
  String get tabLog => 'Historial';

  @override
  String get tabSettings => 'Ajustes';

  @override
  String get systemEnabled => 'Sistema activado';

  @override
  String get systemOffWarn =>
      'El sistema está apagado: no se ejecutará ningún programa.';

  @override
  String get stopAll => 'Parar todo';

  @override
  String get stopAllQ => '¿Parar todas las estaciones en marcha?';

  @override
  String get rainDelay => 'Retraso por lluvia';

  @override
  String rainDelayActive(String time) {
    return 'Retraso por lluvia: quedan $time';
  }

  @override
  String get rainSensed => 'Lluvia detectada';

  @override
  String get setRainDelay => 'Fijar retraso por lluvia';

  @override
  String get hoursLabel => 'Horas';

  @override
  String get cancelRainDelay => 'Cancelar retraso';

  @override
  String get waterLevel => 'Nivel de agua';

  @override
  String get manualMode => 'Modo manual';

  @override
  String get manualModeHint =>
      'Actívalo para encender y apagar estaciones a mano.';

  @override
  String get stationOn => 'Regando';

  @override
  String get stationWaiting => 'En espera';

  @override
  String get stationOff => 'Apagada';

  @override
  String get stationDisabled => 'Desactivada';

  @override
  String get master => 'Maestra';

  @override
  String remaining(String time) {
    return 'quedan $time';
  }

  @override
  String startStation(String name) {
    return 'Encender $name';
  }

  @override
  String get minutesLabel => 'Minutos';

  @override
  String get untilStopped => 'Hasta pararla';

  @override
  String get start => 'Iniciar';

  @override
  String get stop => 'Parar';

  @override
  String get deviceTime => 'Hora del controlador';

  @override
  String get cpuTemp => 'CPU';

  @override
  String get noPrograms => 'Aún no hay programas.';

  @override
  String get newProgram => 'Nuevo programa';

  @override
  String get runNow => 'Ejecutar ahora';

  @override
  String runNowQ(String name) {
    return '¿Ejecutar \"$name\" ahora? Las estaciones en marcha se pararán.';
  }

  @override
  String deleteProgramQ(String name) {
    return '¿Eliminar el programa \"$name\"?';
  }

  @override
  String programUnnamed(String n) {
    return 'Programa $n';
  }

  @override
  String get enabled => 'Activado';

  @override
  String get schedule => 'Días';

  @override
  String get weekly => 'Días de la semana';

  @override
  String get interval => 'Cada N días';

  @override
  String get restriction => 'Restricción';

  @override
  String get noRestriction => 'Ninguna';

  @override
  String get evenDays => 'Días pares';

  @override
  String get oddDays => 'Días impares';

  @override
  String everyNDays(String n) {
    return 'Cada $n días';
  }

  @override
  String get startsIn => 'Próximo riego en (días)';

  @override
  String get intervalDays => 'Intervalo (días)';

  @override
  String get startTime => 'Hora de inicio';

  @override
  String get repeat => 'Repetir durante el día';

  @override
  String get repeatEvery => 'Cada (minutos)';

  @override
  String get endTime => 'Hora de fin';

  @override
  String get stations => 'Estaciones';

  @override
  String get durationEach => 'Duración de cada estación (minutos)';

  @override
  String get daysShort => 'Lun,Mar,Mié,Jue,Vie,Sáb,Dom';

  @override
  String get viewList => 'Lista';

  @override
  String get viewCalendar => 'Calendario';

  @override
  String get calToday => 'Hoy';

  @override
  String get calPrevDay => 'Día anterior';

  @override
  String get calNextDay => 'Día siguiente';

  @override
  String get calDone => 'Regado';

  @override
  String get calPlanned => 'Previsto';

  @override
  String get calNone => 'Sin riegos este día';

  @override
  String get calSystemOff =>
      'El sistema está apagado: los programas no regarán.';

  @override
  String get calManual => 'En modo manual los programas no riegan.';

  @override
  String get calLogOff => 'No se pudo leer lo que ya se ha regado.';

  @override
  String calRain(String time) {
    return 'Retraso por lluvia hasta $time: solo regarán las estaciones que ignoran la lluvia.';
  }

  @override
  String get errEndBeforeStart =>
      'La hora de fin debe ser posterior a la de inicio.';

  @override
  String get errNoStations => 'Selecciona al menos una estación.';

  @override
  String get errBadInterval => 'El intervalo debe ser de al menos 1 día.';

  @override
  String get errNoDays => 'Selecciona al menos un día.';

  @override
  String get errNoDuration => 'Indica una duración.';

  @override
  String summaryAt(String time) {
    return 'a las $time';
  }

  @override
  String summaryRepeat(String start, String end, String n) {
    return '$start–$end cada $n min';
  }

  @override
  String get runOnceHint =>
      'Indica los minutos que debe regar cada estación ahora. Las estaciones riegan en secuencia.';

  @override
  String get runOnceStart => 'Empezar a regar';

  @override
  String get runOnceStarted => 'Riego iniciado';

  @override
  String get runOnceEmpty => 'Indica una duración para al menos una estación.';

  @override
  String get noLogEntries => 'No hay riegos registrados ese día.';

  @override
  String get clearLog => 'Borrar historial';

  @override
  String get clearLogQ => '¿Borrar todo el historial de riego?';

  @override
  String get controllerSection => 'Controlador';

  @override
  String get location => 'Ubicación';

  @override
  String get sequential => 'Secuencial';

  @override
  String get sequentialHint => 'Una estación cada vez';

  @override
  String get stationDelay => 'Retardo entre estaciones (s)';

  @override
  String get masterStation => 'Estación maestra';

  @override
  String get none => 'Ninguna';

  @override
  String get masterOnDelay => 'Retardo encendido maestra (s)';

  @override
  String get masterOffDelay => 'Retardo apagado maestra (s)';

  @override
  String get useRainSensor => 'Usar sensor de lluvia';

  @override
  String get rainSensorNO => 'Sensor normalmente abierto';

  @override
  String get individualDurations => 'Duración individual por estación';

  @override
  String get logging => 'Guardar historial de riego';

  @override
  String get expansionBoards => 'Placas de expansión (8 estaciones cada una)';

  @override
  String get stationsSection => 'Estaciones';

  @override
  String get ignoreRain => 'Ignorar lluvia';

  @override
  String get usesMaster => 'Usa maestra';

  @override
  String get backupSection => 'Copia de la configuración';

  @override
  String lastBackup(String date) {
    return 'Copia guardada en este teléfono: $date';
  }

  @override
  String get noBackup => 'Aún no hay copia en este teléfono';

  @override
  String get exportConfig => 'Exportar archivo de configuración';

  @override
  String get applyConfig => 'Aplicar archivo de configuración…';

  @override
  String applyConfigQ(String name) {
    return '¿Reemplazar las opciones, estaciones y programas de \"$name\" por los de este archivo?';
  }

  @override
  String get configApplied => 'Configuración aplicada';

  @override
  String get invalidConfigFile => 'No es un archivo de configuración de SIP.';

  @override
  String otherController(String name) {
    return 'El archivo es de otro controlador ($name).';
  }

  @override
  String get securitySection => 'Seguridad';

  @override
  String get changePassphrase => 'Cambiar contraseña de SIP';

  @override
  String get currentPassphrase => 'Contraseña actual';

  @override
  String get newPassphrase => 'Nueva contraseña';

  @override
  String get requirePassphrase => 'Requerir contraseña';

  @override
  String get saved => 'Guardado';

  @override
  String get connectionSection => 'Conexión';

  @override
  String get firmware => 'Versión de SIP';

  @override
  String errJoinWifi(String ssid) {
    return 'No se pudo conectar a la Wi-Fi \"$ssid\". Conéctate a ella desde los ajustes del teléfono y pulsa Reintentar.';
  }

  @override
  String get demoController => 'Controlador demo';

  @override
  String get tryDemo => 'Probar modo demo';

  @override
  String get demoBanner => 'MODO DEMO · controlador simulado, no se riega nada';

  @override
  String updateAvailable(String version) {
    return 'Nueva versión $version disponible';
  }

  @override
  String get updateNow => 'Actualizar';

  @override
  String get later => 'Más tarde';

  @override
  String downloading(String percent) {
    return 'Descargando… $percent%';
  }

  @override
  String get installing => 'Abriendo el instalador…';

  @override
  String updateFailed(String detail) {
    return 'Error al actualizar: $detail';
  }

  @override
  String get checkUpdates => 'Buscar actualizaciones';

  @override
  String upToDate(String version) {
    return 'Tienes la última versión ($version)';
  }

  @override
  String get updateCheckFailed =>
      'No se pudo comprobar si hay actualizaciones. ¿Hay conexión a internet?';

  @override
  String get about => 'Acerca de';

  @override
  String get statusOff => 'Sistema apagado';

  @override
  String get statusWatering => 'Regando ahora';

  @override
  String get statusIdle => 'Todo en reposo';

  @override
  String get statusIdleHint => 'Ninguna estación está regando.';

  @override
  String nWaiting(int count) {
    return '$count en espera';
  }

  @override
  String get stationsHeader => 'Estaciones';

  @override
  String get systemShort => 'Sistema';

  @override
  String get stateOn => 'Encendido';

  @override
  String get stateOff => 'Apagado';

  @override
  String get manualShort => 'Manual';

  @override
  String get autoShort => 'Automático';

  @override
  String get noneShort => 'Sin retraso';

  @override
  String piUpdateAvailable(String version) {
    return 'Nueva versión del controlador: $version';
  }

  @override
  String piUpdateCurrent(String version) {
    return 'Ahora tiene la $version. La descargaste en el móvil y se instala sin internet.';
  }

  @override
  String get piUpdateNow => 'Actualizar';

  @override
  String piUpdateConfirm(String version) {
    return 'Se instalará la versión $version y el controlador se reiniciará. Si está regando, el riego se detendrá.';
  }

  @override
  String get piUpdateBleHint => 'Por Bluetooth tarda unos minutos.';

  @override
  String piUploading(String percent) {
    return 'Enviando al controlador… $percent %';
  }

  @override
  String get piKeepUsing =>
      'Puedes seguir usando la app mientras tanto, sin cerrarla.';

  @override
  String piWifiTaken(String name) {
    return '$name se está actualizando por Wi-Fi. Espera a que termine o entra por Bluetooth.';
  }

  @override
  String get errRestarting =>
      'El controlador se está reiniciando. Espera un momento.';

  @override
  String get piInstalling => 'Instalando…';

  @override
  String piRestarting(String version) {
    return 'Instalando la versión $version. El controlador se está reiniciando…';
  }

  @override
  String piUpdated(String version) {
    return 'Controlador actualizado a la versión $version';
  }

  @override
  String piUpdateFailed(String error) {
    return 'No se pudo actualizar el controlador: $error';
  }

  @override
  String clockSynced(String diff) {
    return 'Hora del controlador ajustada con la del móvil ($diff)';
  }

  @override
  String get checkPiUpdates => 'Buscar versión del controlador';

  @override
  String piPackageStored(String version) {
    return 'Versión para el controlador guardada: $version';
  }

  @override
  String get piPackageNone => 'Ninguna versión del controlador guardada';

  @override
  String piDownloading(String percent) {
    return 'Descargando versión del controlador… $percent %';
  }

  @override
  String piUpToDate(String version) {
    return 'Ya tienes la última versión del controlador ($version)';
  }

  @override
  String get controllerUpdate => 'Actualizar controlador';

  @override
  String get eventsHeader => 'Novedades del controlador';

  @override
  String get eventsSeen => 'Entendido';

  @override
  String get eventsAll => 'Ver todos';

  @override
  String get eventsTitle => 'Avisos del controlador';

  @override
  String get eventsEmpty => 'No hay avisos todavía';

  @override
  String get evPowerOutage => 'Corte de luz';

  @override
  String evPowerOutageBody(String from, String to, String duration) {
    return 'Apagado del $from al $to ($duration). No se regó en ese tiempo.';
  }

  @override
  String get evClockLost => 'El controlador perdió la hora';

  @override
  String get evClockLostBody =>
      'Al arrancar marcaba una hora anterior. Revisa la pila del reloj (RTC); el móvil la corrige al conectar.';

  @override
  String evUpdated(String version) {
    return 'Actualizado a la versión $version';
  }

  @override
  String evUpdatedBody(String from) {
    return 'Antes tenía la $from.';
  }

  @override
  String get evRainStarted => 'Empezó a llover';

  @override
  String get evRainStartedBody => 'El sensor de lluvia pausa los programas.';

  @override
  String get evRainStopped => 'Dejó de llover';

  @override
  String get evRainStoppedBody => 'Los programas vuelven a regar.';

  @override
  String get evClockSet => 'Hora corregida desde el móvil';

  @override
  String evClockSetBody(String diff) {
    return 'Ajuste de $diff.';
  }

  @override
  String evUnknown(String type) {
    return 'Aviso: $type';
  }

  @override
  String get whatsNew => 'Novedades';

  @override
  String get whatsNewApp => 'Novedades de la app';

  @override
  String get whatsNewPi => 'Novedades del controlador';

  @override
  String get seeChanges => 'Ver cambios';

  @override
  String changelogVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get changelogEmpty =>
      'No hay cambios registrados para estas versiones.';

  @override
  String get changelogUnavailable =>
      'Esta versión no publicó su lista de cambios.';

  @override
  String get chBreaking => 'Cambios importantes';

  @override
  String get chFeature => 'Novedades';

  @override
  String get chFix => 'Correcciones';

  @override
  String get chPerf => 'Más rápido';

  @override
  String get chOther => 'Otros cambios';

  @override
  String get gotIt => 'Entendido';
}
