import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';

abstract final class UiText {
  static AppLanguage _language = AppLanguage.es;

  static AppLanguage get language => _language;

  static void applyLanguage(AppLanguage language) {
    _language = language;
  }

  static String _t(String es, String en) =>
      _language == AppLanguage.en ? en : es;

  static String get appName => 'COTAS TV';
  static String get checking =>
      _t('Comprobando el servicio', 'Checking the service');
  static String get apiUp => _t('Servicio conectado', 'Service connected');
  static String get apiDown =>
      _t('Servicio no disponible', 'Service unavailable');
  static String get databaseUp =>
      _t('Servicio disponible', 'Service available');
  static String get databaseDown =>
      _t('Servicio no disponible', 'Service unavailable');
  static String get databaseUnchecked =>
      _t('Servicio sin comprobar', 'Service not checked');
  static String get databaseUnconfirmed =>
      _t('Servicio sin confirmar', 'Service unconfirmed');
  static String get databaseUnknown => _t(
    'No se pudo confirmar el estado del servicio.',
    'Could not confirm the service status.',
  );
  static String get apiDownDetail => _t(
    'No hay conexión con el servicio. Revise la red e intente de nuevo.',
    'No connection to the service. Check your network and try again.',
  );
  static String get databaseDownDetail => _t(
    'El servicio no está disponible por el momento. Intente más tarde.',
    'The service is unavailable right now. Try again later.',
  );
  static String get serviceUnavailable => _t(
    'El servicio no está disponible por el momento. Intente más tarde.',
    'The service is unavailable right now. Try again later.',
  );
  static String get channelMaintenance => _t(
    'El canal está en mantenimiento.',
    'This channel is under maintenance.',
  );
  static String get loginUnavailable => _t(
    'No se pudo iniciar sesión. Verifique sus datos e intente de nuevo.',
    'Could not sign in. Check your details and try again.',
  );
  static String get readyDetail => _t(
    'Puede iniciar sesión con su línea.',
    'You can sign in with your line.',
  );
  static String get username => _t('Usuario de la línea', 'Line username');
  static String get password => _t('Contraseña', 'Password');
  static String get signIn => _t('Ingresar', 'Sign in');
  static String get signOut => _t('Cerrar sesión', 'Sign out');
  static String get confirmSignOutTitle =>
      _t('¿Estás seguro que quieres salir?', 'Are you sure you want to leave?');
  static String get confirmSignOutBody => _t(
    'Se cerrará esta sesión en el teléfono.',
    'This session will close on the phone.',
  );
  static String get cancel => _t('Cancelar', 'Cancel');
  static String get confirm => _t('Confirmar', 'Confirm');
  static String get accountMenu => _t('Cuenta', 'Account');
  static String get accountProfile => _t('Perfil', 'Profile');
  static String get accountSettings => _t('Configuración', 'Settings');
  static String get accountSupport => _t('Soporte', 'Support');
  static String get accountRole => _t('Rol', 'Role');
  static String get accountLine => _t('Línea', 'Line');
  static String get settingsComingSoon => _t(
    'Pronto podrá ajustar calidad, idioma y notificaciones aquí.',
    'You will soon be able to adjust quality, language and notifications here.',
  );
  static String get supportPhone => _t('Llamar a soporte', 'Call support');
  static String get supportWhatsApp => 'WhatsApp';
  static String get supportHint => _t(
    'Nuestro equipo está listo para ayudarle con su línea COTAS.',
    'Our team is ready to help you with your COTAS line.',
  );
  static String get retry => _t('Reintentar', 'Retry');
  static String get invalidCredentials =>
      _t('Credenciales inválidas.', 'Invalid credentials.');
  static String get sessionExpired => _t(
    'La sesión expiró. Vuelva a entrar.',
    'Session expired. Please sign in again.',
  );
  static String get signedInAs => _t('Sesión iniciada', 'Signed in');
  static String get signingIn => _t('Ingresando', 'Signing in');
  static String get restoringSession =>
      _t('Comprobando sesión', 'Checking session');
  static String get tabHome => _t('Inicio', 'Home');
  static String get tabSearch => _t('Buscar', 'Search');
  static String get catalogLive => _t('Canales', 'Channels');
  static String get catalogVod => _t('Películas', 'Movies');
  static String get catalogSeries => _t('Series', 'Series');
  static String get catalogAll => _t('Todas', 'All');
  static String get homeWhatsNew => _t('Lo nuevo', 'New');
  static String get homeNewMovies =>
      _t('Películas nuevas', 'New movies');
  static String get homeNewSeries => _t('Series nuevas', 'New series');
  static String get homeLiveChannels =>
      _t('Canales en vivo', 'Live channels');
  static String get catalogSearchHint => _t(
    'Buscar películas, series o canales',
    'Search movies, series or channels',
  );
  static String get catalogSearchMoviesHint =>
      _t('Buscar películas', 'Search movies');
  static String get catalogSearchSeriesHint =>
      _t('Buscar series', 'Search series');
  static String get catalogSearchChannelsHint =>
      _t('Buscar canales', 'Search channels');
  static String get catalogSearchGlobalHint => _t(
    'Buscar películas, series o canales',
    'Search movies, series or channels',
  );
  static String get catalogSearchEmptyPrompt => _t(
    'Escriba un título para buscar en todo el catálogo.',
    'Type a title to search the whole catalog.',
  );
  static String get catalogSearchProgramsSection =>
      _t('Programas en la guía', 'Programs in the guide');
  static String get settingsTerms =>
      _t('Términos y condiciones de uso', 'Terms and conditions of use');
  static String get contentShowMore => _t('Ver más', 'Show more');
  static String get contentShowLess => _t('Ver menos', 'Show less');
  static String get playbackReplay => _t('Volver a reproducir', 'Play again');
  static String get reminderAgendaDay => _t('Día', 'Day');
  static String get reminderAgendaWeek => _t('Semana', 'Week');
  static String get reminderAgendaMonth => _t('Mes', 'Month');
  static String get reminderToday => _t('Hoy', 'Today');
  static String get reminderAgendaEmptyPeriod => _t(
    'No hay programas agendados en este periodo.',
    'No scheduled programs in this period.',
  );
  static String get reminderNoDate => _t('Sin fecha', 'No date');
  static String get reminderPickLead => _t(
    '¿Con cuánta anticipación desea el aviso?',
    'How far in advance should we remind you?',
  );
  static String get reminderConfirm => _t('Agendar', 'Schedule');
  static String get reminderScheduledSilent =>
      _t('Recordatorio agendado', 'Reminder scheduled');
  static String get reminderScheduledDetail => _t(
    'Recibirá un aviso con sonido a la hora indicada.',
    'You will get a sound alert at the scheduled time.',
  );
  static String get catalogSearchNoResults =>
      _t('No hay resultados para esa búsqueda.', 'No results for that search.');
  static String get catalogSearchMovies => _t('Películas', 'Movies');
  static String get catalogSearchSeries => _t('Series', 'Series');
  static String get catalogSearchChannels => _t('Canales', 'Channels');
  static String get playbackExitFullscreen =>
      _t('Salir de pantalla completa', 'Exit fullscreen');
  static String get catalogResults => _t('resultados', 'results');
  static String get catalogEmpty =>
      _t('No hay contenido en esta sección.', 'No content in this section.');
  static String get catalogError =>
      _t('No se pudo cargar el catálogo.', 'Could not load the catalog.');
  static String get homePreparing =>
      _t('Preparando tu catálogo', 'Preparing your catalog');
  static String get playNow => _t('Reproducir', 'Play');
  static String get contentDescription => _t('Descripción', 'Description');
  static String get contentNoDescription =>
      _t('Sin descripción disponible.', 'No description available.');
  static String get contentGenre => _t('Género', 'Genre');
  static String get contentSeasons => _t('Temporadas', 'Seasons');
  static String get contentEpisodes => _t('episodios', 'episodes');
  static String get channelLiveBadge => _t('EN VIVO', 'LIVE');
  static String get channelGuide => _t('Guía', 'Guide');
  static String get channelNow => _t('Ahora', 'Now');
  static String get channelNext => _t('A continuación', 'Up next');
  static String get channelSchedule => _t('Programación', 'Schedule');
  static String get channelEpgEmpty => _t(
    'No hay guía disponible para este canal.',
    'No guide available for this channel.',
  );
  static String get channelEpgError =>
      _t('No se pudo cargar la guía.', 'Could not load the guide.');
  static String get channelEpgUnavailable =>
      _t('Guía no disponible.', 'Guide unavailable.');
  static String get networkBanner => _t(
    'Sin conexión con el servicio. Revise la red e intente de nuevo.',
    'No connection to the service. Check your network and try again.',
  );
  static String get playbackAuthorizing =>
      _t('Preparando reproducción', 'Preparing playback');
  static String get playbackRejected =>
      _t('No se autorizó la reproducción.', 'Playback was not authorized.');
  static String get playbackOpenFailed => _t(
    'No se pudo reproducir. Inténtelo más tarde.',
    'Could not play. Try again later.',
  );
  static String get playbackUnreachable => _t(
    'Sin conexión de reproducción. Revise la red e intente de nuevo.',
    'Playback connection lost. Check your network and try again.',
  );
  static String get playbackClose => _t('Cerrar', 'Close');
  static String get playbackPlay => _t('Reproducir', 'Play');
  static String get playbackPause => _t('Pausar', 'Pause');
  static String get playbackFullscreen => _t('Pantalla completa', 'Fullscreen');
  static String get playbackVideoLabel =>
      _t('Reproductor de video', 'Video player');
  static String get playbackRewind10 =>
      _t('Retroceder 10 segundos', 'Rewind 10 seconds');
  static String get playbackForward10 =>
      _t('Adelantar 10 segundos', 'Forward 10 seconds');

  static String get notAvailable => _t('No disponible', 'Not available');
  static String get profileFullName => _t('Nombre visible', 'Display name');
  static String get profilePlan => _t('Plan contratado', 'Subscribed plan');
  static String get profileStatus => _t('Estado de cuenta', 'Account status');
  static String get profileExpiry =>
      _t('Fecha de vencimiento', 'Expiration date');
  static String get profileMaxDevices =>
      _t('Dispositivos permitidos', 'Allowed devices');
  static String get profileConnectedSessions =>
      _t('Dispositivos con sesión', 'Signed-in devices');
  static String get profileConnectedSessionsHint => _t(
    'Cantidad de dispositivos con sesión iniciada respecto al máximo de su línea. Al llegar al límite no podrá iniciar sesión en otro equipo hasta cerrar una sesión.',
    'Signed-in devices versus your line maximum. At the limit you cannot sign in on another device until a session is closed.',
  );
  static String get profileHeroSubtitle =>
      _t('Su línea COTAS', 'Your COTAS line');
  static String notificationInMinutes(int minutes) =>
      _t('Faltan $minutes min', 'In $minutes min');
  static String notificationInHours(int hours) =>
      _t('Faltan $hours h', 'In $hours h');
  static String notificationInHoursMinutes(int hours, int minutes) =>
      _t('Faltan ${hours}h ${minutes}min', 'In ${hours}h ${minutes}min');
  static String notificationInDays(int days) => _t(
    days == 1 ? 'Falta 1 día' : 'Faltan $days días',
    days == 1 ? 'In 1 day' : 'In $days days',
  );
  static String get notificationStartingNow =>
      _t('Empieza ahora', 'Starting now');
  static String get notificationAlreadyStarted =>
      _t('Ya empezó', 'Already started');
  static String notificationStartedAgo(int minutes) =>
      _t('Empezó hace $minutes min', 'Started $minutes min ago');
  static String get profileConnectionsRemaining =>
      _t('dispositivos disponibles', 'devices available');
  static String get profileConnectionsFull => _t(
    'Límite alcanzado: no podrá iniciar sesión en otro dispositivo hasta cerrar una sesión activa.',
    'Limit reached: you cannot sign in on another device until an active session is closed.',
  );
  static String get profileExpiryUnlimited =>
      _t('Sin fecha de vencimiento', 'No expiration date');
  static String get profileLastVerified =>
      _t('Última verificación', 'Last verified');
  static String get profileDataSource => _t('Origen de datos', 'Data source');
  static String get profileRefreshing =>
      _t('Actualizando perfil…', 'Refreshing profile…');
  static String get settingsAppearance => _t('Apariencia', 'Appearance');
  static String get settingsThemeSystem => _t('Automático', 'System');
  static String get settingsThemeLight => _t('Claro', 'Light');
  static String get settingsThemeDark => _t('Oscuro', 'Dark');
  static String get settingsLanguage => _t('Idioma', 'Language');
  static String get settingsLanguageEs => 'Español';
  static String get settingsLanguageEn => 'English';
  static String get settingsNotifications =>
      _t('Notificaciones', 'Notifications');
  static String get settingsPlayback => _t('Reproducción', 'Playback');
  static String get settingsPerformance =>
      _t('Rendimiento de la aplicación', 'App performance');
  static String get settingsPerformanceAuto =>
      _t('Automático (recomendado)', 'Automatic (recommended)');
  static String get settingsPerformanceVisual =>
      _t('Alto rendimiento visual', 'High visual quality');
  static String get settingsPerformanceBalanced =>
      _t('Equilibrado', 'Balanced');
  static String get settingsPerformanceMax =>
      _t('Máximo rendimiento', 'Maximum performance');
  static String get settingsPerformanceNowFull =>
      _t('En uso: efectos completos', 'In use: full effects');
  static String get settingsPerformanceNowBalanced =>
      _t('En uso: equilibrado', 'In use: balanced');
  static String get settingsPerformanceNowLight =>
      _t('En uso: prioridad a la fluidez', 'In use: smoothness first');
  static String get settingsAutoplayNext => _t(
    'Reproducir automáticamente el siguiente episodio',
    'Automatically play the next episode',
  );
  static String get settingsContinueWatching =>
      _t('Continuar viendo', 'Continue watching');
  static String get settingsAutoQuality =>
      _t('Calidad automática', 'Automatic quality');
  static String get settingsAutoQualityHint => _t(
    'Se aplica solo si el reproductor y la fuente lo permiten.',
    'Applies only if the player and source allow it.',
  );
  static String get settingsConfirmPlay =>
      _t('Confirmar antes de reproducir', 'Confirm before playing');
  static String get settingsLanguageApplied =>
      _t('Idioma actualizado.', 'Language updated.');
  static String get notifNewMovies => _t('Nuevas películas', 'New movies');
  static String get notifNewSeries => _t('Nuevas series', 'New series');
  static String get notifNewEpisodes => _t('Nuevos episodios', 'New episodes');
  static String get notifUpdates => _t('Actualizaciones', 'Updates');
  static String get notifPlanExpiry =>
      _t('Vencimiento del plan', 'Plan expiration');
  static String get notifReminders =>
      _t('Recordatorios de programas', 'Program reminders');
  static String get notifAnnouncements => _t('Comunicados', 'Announcements');
  static String get notificationPermissionSettings => _t(
    'Permitir notificaciones en el dispositivo',
    'Allow notifications on this device',
  );
  static String get notificationPermissionGranted => _t(
    'Permiso de notificaciones activado.',
    'Notification permission enabled.',
  );
  static String get notificationPermissionDenied => _t(
    'Active los avisos desde los ajustes de notificaciones del dispositivo.',
    'Enable notifications in your device settings.',
  );
  static String get catalogNewMovieTitle => _t('Nueva película', 'New movie');
  static String get catalogNewSeriesTitle => _t('Nueva serie', 'New series');
  static String get catalogNewEpisodeTitle =>
      _t('Nuevo episodio', 'New episode');
  static String get catalogNewMovieFallback => _t('Película', 'Movie');
  static String get catalogNewSeriesFallback => _t('Serie', 'Series');
  static String get catalogNewEpisodeFallback => _t('Episodio', 'Episode');
  static String get catalogNotificationSummaryTitle =>
      _t('Novedades del catálogo', 'Catalog updates');
  static String catalogNotificationSummary(String type, int count) {
    final labels = switch (type) {
      'MOVIE' =>
        count == 1
            ? _t('nueva película', 'new movie')
            : _t('nuevas películas', 'new movies'),
      'SERIES' =>
        count == 1
            ? _t('nueva serie', 'new series')
            : _t('nuevas series', 'new series'),
      _ =>
        count == 1
            ? _t('nuevo episodio', 'new episode')
            : _t('nuevos episodios', 'new episodes'),
    };
    return _t(
      'Hay $count $labels. Toca para verlas en Notificaciones.',
      'There are $count $labels. Tap to see them in Notifications.',
    );
  }

  static String get notificationEpisodeUnavailable => _t(
    'Este episodio ya no está disponible.',
    'This episode is no longer available.',
  );
  static String get supportEmail => _t('Correo', 'Email');
  static String get supportHours => _t('Horario de atención', 'Support hours');
  static String get supportFaq => _t('Centro de ayuda', 'Help center');
  static String get supportReport =>
      _t('Reportar un problema', 'Report a problem');
  static String get supportReportDescription =>
      _t('Descripción', 'Description');
  static String get supportReportSend => _t('Enviar reporte', 'Send report');
  static String get supportReportCategory => _t('Categoría', 'Category');
  static String get mySchedule => _t('Mi programación', 'My schedule');
  static String get myReminders => _t('Mis recordatorios', 'My reminders');
  static String get notificationsTitle => _t('Notificaciones', 'Notifications');
  static String get notificationsEmpty =>
      _t('No tiene notificaciones.', 'You have no notifications.');
  static String get notificationsMarkAll =>
      _t('Marcar leídas', 'Mark all read');
  static String get searchChannels => _t('Canales', 'Channels');
  static String get searchPrograms => _t('Programas', 'Programs');
  static String get searchProgramsHint =>
      _t('Buscar programa en la guía', 'Search program in the guide');
  static String get tvGuideNow => _t('AHORA', 'NOW');
  static String get tvGuideToday => _t('Hoy', 'Today');
  static String get tvGuideYesterday => _t('Ayer', 'Yesterday');
  static String get tvGuideTomorrow => _t('Mañana', 'Tomorrow');
  static String get tvGuideNoProgram => _t('Sin programación', 'No schedule');
  static String get tvGuideNoChannels => _t(
    'No hay canales para mostrar la guía.',
    'No channels available for the guide.',
  );
  static String get scheduleReminder =>
      _t('Agendar recordatorio', 'Schedule reminder');
  static String get reminderLead => _t('Antelación', 'Lead time');
  static String get reminderCancel =>
      _t('Cancelar recordatorio', 'Cancel reminder');
  static String get reminderEmpty =>
      _t('No tiene programas agendados.', 'You have no scheduled programs.');
  static String get reminderOpenChannel => _t('Ver canal', 'Watch channel');
  static String get programUpcoming => _t('Próximo', 'Upcoming');
  static String get programLive => _t('En emisión', 'On air');
  static String get programEnded => _t('Finalizado', 'Ended');
  static String get watchCompleted => _t('Visto', 'Watched');
  static String get watchInProgress => _t('En progreso', 'In progress');
  static String get watchContinue => _t('Continuar', 'Continue');
  static String get planExpiryBanner7 =>
      _t('Tu plan vence en 7 días.', 'Your plan expires in 7 days.');
  static String get planExpiryBanner1 =>
      _t('Tu plan vence mañana.', 'Your plan expires tomorrow.');

  static String get myDevicesTitle => _t('Mis dispositivos', 'My devices');
  static String get myDevicesEmpty =>
      _t('No hay dispositivos vinculados.', 'No linked devices.');
  static String get myDevicesCurrent => _t('Este dispositivo', 'This device');
  static String get myDevicesRevoke => _t('Cerrar sesión', 'Sign out');
  static String get myDevicesRevokeConfirmTitle =>
      _t('Cerrar sesión remota', 'Remote sign-out');
  static String myDevicesRevokeConfirmBody(String name) => _t(
    '¿Cerrar la sesión de «$name»? El aparato volverá a la pantalla de inicio.',
    'Sign out «$name»? The device will return to the sign-in screen.',
  );
  static String get myDevicesRevoked =>
      _t('Sesión cerrada.', 'Session closed.');
  static String get myDevicesRegistered => _t('Registrado', 'Registered');
  static String get myDevicesLastSeen => _t('Última conexión', 'Last seen');
  static String get myDevicesQuota =>
      _t('Cupo de dispositivos', 'Device quota');
  static String get myDevicesQuotaHint => _t(
    'Sesiones activas de su cuenta. Cierre un aparato remoto para liberar cupo.',
    'Active sessions on your account. Sign out a remote device to free a slot.',
  );
  static String get myDevicesSectionCurrent =>
      _t('Este dispositivo', 'This device');
  static String get myDevicesSectionOthers =>
      _t('Otros aparatos', 'Other devices');
  static String get myDevicesActive => _t('Conectado', 'Online');
  static String get myDevicesInactive => _t('Inactivo', 'Inactive');
  static String get myDevicesAtLimit => _t(
    'Cupo completo. Cierre una sesión remota para vincular otro aparato.',
    'Quota full. Sign out a remote session to link another device.',
  );
  static String myDevicesSlotsLeft(int n) => _t(
    n == 1 ? 'Queda 1 espacio libre' : 'Quedan $n espacios libres',
    n == 1 ? '1 slot left' : '$n slots left',
  );
  static String get myDevicesSearchHint =>
      _t('Buscar dispositivo…', 'Search device…');
  static String get myDevicesFilters => _t('Filtros', 'Filters');
  static String get myDevicesFiltersSubtitle => _t(
    'Refine la lista por tipo, estado y fechas.',
    'Refine the list by type, status and dates.',
  );
  static String get myDevicesFiltersApply => _t('Aplicar', 'Apply');
  static String get myDevicesFiltersClear =>
      _t('Limpiar filtros', 'Clear filters');
  static String get myDevicesLinked =>
      _t('Dispositivos vinculados', 'Linked devices');
  static String get linkedByStreamCode =>
      _t('Vinculado por STREAM CODE', 'Linked with STREAM CODE');
  static String get linkedByLogin =>
      _t('Vinculado por LOGIN', 'Linked with LOGIN');
  static String get myDevicesFilterPlatform =>
      _t('Tipo de dispositivo', 'Device type');
  static String get myDevicesFilterLastSeen =>
      _t('Última conexión', 'Last seen');
  static String get myDevicesFilterRegistered =>
      _t('Fecha de registro', 'Registration date');
  static String get myDevicesFilterStatus => _t('Estado', 'Status');
  static String get myDevicesFilterSort => _t('Ordenar por', 'Sort by');
  static String get myDevicesFilterAll => _t('Todos', 'All');
  static String get myDevicesFilterHour => _t('Última hora', 'Last hour');
  static String get myDevicesFilterDay => _t('Últimas 24 h', 'Last 24 h');
  static String get myDevicesFilterWeek => _t('Últimos 7 días', 'Last 7 days');
  static String get myDevicesFilterMonth =>
      _t('Últimos 30 días', 'Last 30 days');
  static String get myDevicesFilterOlder => _t('Más antiguos', 'Older');
  static String get myDevicesSortName => _t('Nombre', 'Name');
  static String get myDevicesSortLastSeen => _t('Última conexión', 'Last seen');
  static String get myDevicesSortRegistered => _t('Registro', 'Registered');
  static String get myDevicesNoFilterResults => _t(
    'Ningún dispositivo coincide con la búsqueda o los filtros.',
    'No devices match your search or filters.',
  );
  static String get accountLoginTitle => _t('Iniciar sesión', 'Sign in');
  static String get accountLoginSubtitle =>
      _t('Tu entretenimiento comienza aquí', 'Your entertainment starts here');
  static String get accountLoginEmail => _t('Correo electrónico', 'Email');
  static String get accountLoginPassword => _t('Contraseña', 'Password');
  static String get accountLoginSubmit => _t('Comenzar', 'Start');
  static String get accountLoginGoogle => _t('Google', 'Google');
  static String get accountRegister => _t('Registrarme', 'Create account');
  static String get accountRegisterTitle => _t('Crea tu cuenta', 'Create your account');
  static String get accountRegisterName => _t('Nombre', 'Name');
  static String get accountRegisterSubmit => _t('Crear cuenta', 'Create account');
  static String get accountLoginOr => _t('O', 'Or');
  static String get accountLoginGoogleMissing => _t(
    'Inicio con Google no está configurado en esta compilación.',
    'Google sign-in is not configured in this build.',
  );
  static String get accountLoginGoogleFailed => _t(
    'No fue posible validar Google. Inténtalo de nuevo.',
    'Google could not be validated. Try again.',
  );
  static String get accountLinkTitle => _t(
    'Vincula tu cuenta Google',
    'Link your Google account',
  );
  static String get accountLinkBody => _t(
    'Esta cuenta COTAS ya existe. Ingresa su contraseña para vincular Google.',
    'This COTAS account already exists. Enter its password to link Google.',
  );
  static String get accountLinkSubmit => _t('Vincular', 'Link');
  static String get iptvEmptyTitle =>
      _t('Conecta tu servicio IPTV', 'Connect your IPTV service');
  static String get iptvEmptyBody => _t(
    'Selecciona un método de acceso para comenzar a disfrutar de tu contenido.',
    'Choose an access method to start watching.',
  );
  static String get iptvConnect =>
      _t('Conectar servicio', 'Connect service');
  static String get iptvConnecting => _t(
    'Conectando con el servidor...',
    'Connecting to the server...',
  );
  static String get iptvConnected => _t(
    'Tu servicio se conectó correctamente.',
    'Your service connected successfully.',
  );
  static String get iptvStreamCodeTitle => _t('STREAM CODE', 'STREAM CODE');
  static String get iptvStreamCodeBody => _t(
    'Ingresa tus datos de acceso para conectarte.',
    'Enter your access details to connect.',
  );
  static String get iptvStreamCodeHint => _t(
    'Conecta tus servidores y entra a ver cuando quieras.',
    'Connect your servers and start watching whenever you want.',
  );
  static String get iptvLoginHint => _t(
    'Entra con tu cuenta y continúa desde aquí.',
    'Sign in with your account and continue from here.',
  );
  static String get iptvLoginCotasTitle => _t('LOGIN', 'LOGIN');
  static String get iptvManageConnections =>
      _t('Administrar conexiones', 'Manage connections');
  static String get iptvNewConnection => _t('Nueva conexión', 'New connection');
  static String get iptvSavedConnections =>
      _t('Conexiones guardadas', 'Saved connections');
  static String get iptvNoConnections => _t(
    'Todavía no hay servidores guardados.',
    'There are no saved servers yet.',
  );
  static String get iptvLoginCotasBody => _t(
    'Accede con tu cuenta COTAS y administra tu servicio.',
    'Sign in with your COTAS account and manage your service.',
  );
  static String get iptvXtreamTitle => _t('Xtream Codes', 'Xtream Codes');
  static String get iptvXtreamBody => _t(
    'Conecta con un servidor IPTV mediante URL, usuario y contraseña.',
    'Connect to an IPTV server with a URL, username and password.',
  );
  static String get iptvCotasTitle => _t('LOGIN', 'LOGIN');
  static String get iptvCotasBody => _t(
    'Conecta con tu servicio IPTV COTAS mediante tus credenciales habituales.',
    'Connect to your COTAS IPTV service with your usual credentials.',
  );
  static String get iptvConnectionName => _t('Nombre', 'Name');
  static String get iptvConnectionUser => _t('Usuario', 'Username');
  static String get iptvConnectionUrl => _t('URL', 'URL');
  static String get iptvLeave => _t('Salir', 'Leave');
  static String get iptvUnlink => _t('Desvincular', 'Unlink');
  static String get iptvRemoveConfirm => _t('¿Estás seguro?', 'Are you sure?');
  static String get iptvRemoveConnection => _t('Eliminar', 'Delete');
  static String get iptvServerUrl => _t('URL del servidor', 'Server URL');
  static String get iptvLineUser => _t('Usuario de línea', 'Line username');
  static String get iptvDisconnect =>
      _t('Desconectar servicio', 'Disconnect service');
  static String get iptvDisconnectConfirmBody => _t(
    'Este vínculo se va a eliminar.',
    'This link will be removed.',
  );
  static String get iptvRetry => _t('Reintentar', 'Retry');
  static String get iptvEdit => _t('Editar conexión', 'Edit connection');
  static String get iptvEmptySection => _t(
    'No se encontraron contenidos para esta sección.',
    'No content was found for this section.',
  );
  static String get appAbout =>
      _t('Información de la aplicación', 'App information');
  static String appAboutBody(String version) =>
      _t('COTAS TV versión $version', 'COTAS TV version $version');
  static String get deviceRemoteLogoutTitle =>
      _t('Sesión cerrada', 'Session closed');
  static String deviceRemoteLogout(String name) =>
      _t('Se cerró la sesión en «$name».', 'Signed out on «$name».');
  static String get myDevicesFilterOther => _t('Otros', 'Other');
  static String get downloadsTitle => _t('Descargas', 'Downloads');
  static String get downloadsEmpty => _t(
    'Todavía no hay películas descargadas.',
    'There are no downloaded movies yet.',
  );
  static String get downloadsAction => _t('Descargar', 'Download');
  static String get downloadsCancel => _t('Cancelar descarga', 'Cancel download');
  static String get downloadsDelete => _t('Eliminar', 'Delete');
  static String get downloadsPlay => _t('Reproducir', 'Play');
  static String get downloadsSaved => _t('Descargada', 'Downloaded');
  static String get downloadsRunning => _t('Descargando…', 'Downloading…');
  static String get downloadsPending => _t('En espera', 'Waiting');
  static String get downloadsPaused => _t('En pausa', 'Paused');
  static String get downloadsPause => _t('Pausar', 'Pause');
  static String get downloadsResume => _t('Reanudar', 'Resume');
  static String get downloadsRetry => _t('Reintentar', 'Retry');
  static String downloadsAmount(String done, String? total) => total == null
      ? done
      : _t('$done de $total', '$done of $total');
  static String get downloadsNotAllowed => _t(
    'Esta película no permite descarga.',
    'This movie cannot be downloaded.',
  );
  static String get downloadsNoSpace => _t(
    'No hay espacio suficiente para esta descarga.',
    'There is not enough storage for this download.',
  );
  static String get downloadsFailed => _t(
    'No se pudo completar la descarga.',
    'The download could not be completed.',
  );
  static String downloadsUsed(String size) =>
      _t('Espacio usado: $size', 'Storage used: $size');
  static String downloadsCount(int count) => count == 1
      ? _t('1 descarga', '1 download')
      : _t('$count descargas', '$count downloads');
  static String downloadsCountOf(int shown, int total) =>
      _t('$shown de $total', '$shown of $total');
  static String get downloadsSearchHint =>
      _t('Buscar descargas', 'Search downloads');
  static String get downloadsFiltersSubtitle => _t(
    'Elige qué descargas quieres ver.',
    'Choose which downloads to show.',
  );
  static String get downloadsFilterActive => _t('Descargando', 'Downloading');
  static String get downloadsFilterCompleted => _t('Completadas', 'Completed');
  static String get downloadsFilterFailed => _t('Con error', 'Failed');
  static String get downloadsNoResults => _t(
    'No hay descargas con ese filtro.',
    'No downloads match that filter.',
  );
  static String get downloadsDeleteConfirmTitle =>
      _t('¿Eliminar descarga?', 'Delete download?');
  static String downloadsDeleteConfirmBody(String title) => _t(
    'Se borrará «$title» de este dispositivo.',
    '«$title» will be removed from this device.',
  );
  static String get offlineOnlineBlocked => _t(
    'Sin conexión. El contenido en línea no está disponible. Puedes ver tus descargas.',
    'You are offline. Online content is unavailable. Your downloads are still available.',
  );
}
