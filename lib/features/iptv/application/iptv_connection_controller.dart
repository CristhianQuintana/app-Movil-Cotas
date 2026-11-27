import 'package:appcotasiptv/core/config/app_config.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/features/iptv/data/iptv_connection_store.dart';
import 'package:appcotasiptv/features/iptv/data/xtream_client.dart';
import 'package:appcotasiptv/features/iptv/domain/iptv_models.dart';
import 'package:appcotasiptv/features/iptv/domain/xtream_url.dart';
import 'package:appcotasiptv/features/session/data/auth_repository.dart';
import 'package:appcotasiptv/features/session/domain/credential_rules.dart';
import 'package:flutter/foundation.dart';

final class IptvConnectionController extends ChangeNotifier {
  IptvConnectionController({
    required this._auth,
    required this._store,
    required this._line,
    required this._xtream,
  });

  final AuthRepository _auth;
  final IptvConnectionStore _store;
  final StoredLineSession _line;
  final XtreamClient _xtream;

  IptvServiceMode mode = IptvServiceMode.none;
  IptvLinkPhase phase = IptvLinkPhase.notConnected;
  String? message;
  StoredIptvLink? _link;
  int _generation = 0;

  bool get isCotasReady =>
      mode == IptvServiceMode.cotas && phase == IptvLinkPhase.connected;

  /// Sesión de la línea demo. El catálogo sigue saliendo por la API COTAS.
  bool get isDemoLine =>
      isCotasReady && AppConfig.isDemoLineUsername(_link?.username ?? '');

  bool get isXtreamReady =>
      mode == IptvServiceMode.xtream && phase == IptvLinkPhase.connected;

  bool get hasSavedLink => mode != IptvServiceMode.none;

  /// STREAM CODE abierto en Administrar conexiones tras desvincular.
  bool _openXtreamManager = false;

  bool consumeOpenXtreamManager() {
    final open = _openXtreamManager;
    _openXtreamManager = false;
    return open;
  }

  /// LOGIN guardado al salir, sin borrar la línea. Volver a elegirlo entra directo.
  bool get hasParkedCotas {
    final link = _link;
    return link != null &&
        link.mode == IptvServiceMode.cotas &&
        link.lineSession != null &&
        phase != IptvLinkPhase.connected &&
        phase != IptvLinkPhase.connecting;
  }

  /// El alta desde las tarjetas no debe cambiar de pantalla mientras conecta.
  bool staysOnSelector = false;

  /// Formulario que produjo [message]. El otro acceso no lo muestra.
  IptvServiceMode? failureMode;

  List<SavedXtreamServer> xtreamServers = const [];

  String? get savedServerUrl => _link?.serverUrl;

  String? get savedUsername => _link?.username;

  XtreamCredentials? get credentials {
    final link = _link;
    final server = link?.serverUri;
    final username = link?.username;
    final password = link?.password;
    if (link == null ||
        link.mode != IptvServiceMode.xtream ||
        server == null ||
        username == null ||
        password == null) {
      return null;
    }
    return XtreamCredentials(
      server: server,
      username: username,
      password: password,
    );
  }

  Future<void> restore(String accountUserId) async {
    final generation = ++_generation;
    _line.accountUserId = accountUserId;
    _line.active = false;
    final saved = await _store.readXtreams(accountUserId);
    xtreamServers = saved ?? const [];
    final link = await _store.read(accountUserId);
    if (saved == null && link != null) {
      await _ensureXtreamListed(link);
    }
    if (generation != _generation) {
      return;
    }
    if (link == null) {
      if (phase != IptvLinkPhase.notConnected || mode != IptvServiceMode.none) {
        _applyEmpty();
      }
      return;
    }
    phase = IptvLinkPhase.connecting;
    message = null;
    _link = link;
    mode = link.mode;
    notifyListeners();
    if (link.mode == IptvServiceMode.xtream) {
      await _validateXtream(link, generation, persist: false);
      return;
    }
    await _validateLine(link, generation);
  }

  Future<bool> connectXtream({
    required String serverUrl,
    required String username,
    required String password,
    String? displayName,
    bool requireName = false,
  }) async {
    if (phase == IptvLinkPhase.connecting) {
      return false;
    }
    final accountUserId = _line.accountUserId;
    if (accountUserId == null) {
      message = 'Inicia sesión en tu cuenta COTAS antes de conectar.';
      phase = IptvLinkPhase.notConnected;
      notifyListeners();
      return false;
    }
    final server = normalizeXtreamServer(serverUrl);
    final user = username.trim();
    final label = displayName?.trim() ?? '';
    if (requireName && (label.isEmpty || label.length > 80)) {
      message = 'Ingresa un nombre para la conexión.';
      notifyListeners();
      return false;
    }
    if (server == null) {
      message = 'Ingresa una URL de servidor válida.';
      notifyListeners();
      return false;
    }
    if (user.isEmpty || user.length > 128 || password.isEmpty || password.length > 128) {
      message = 'Completa el usuario y la contraseña.';
      notifyListeners();
      return false;
    }
    final generation = _generation;
    staysOnSelector = true;
    phase = IptvLinkPhase.connecting;
    message = null;
    notifyListeners();
    final candidate = StoredIptvLink(
      accountUserId: accountUserId,
      mode: IptvServiceMode.xtream,
      serverUrl: server.toString(),
      username: user,
      password: password,
    );
    return _validateXtream(
      candidate,
      generation,
      persist: true,
      displayName: label,
    );
  }

  Future<bool> connectCotas({
    required String username,
    required String password,
  }) async {
    if (phase == IptvLinkPhase.connecting) {
      return false;
    }
    final accountUserId = _line.accountUserId;
    if (accountUserId == null) {
      message = 'Inicia sesión en tu cuenta COTAS antes de conectar.';
      notifyListeners();
      return false;
    }
    final user = username.trim();
    if (user.contains('@')) {
      message = 'Usa el usuario de tu línea COTAS, no el correo.';
      notifyListeners();
      return false;
    }
    final validation = credentialValidationError(
      username: user,
      password: password,
    );
    if (validation != null) {
      message = validation;
      notifyListeners();
      return false;
    }
    final demo = AppConfig.isDemoLineUsername(user);
    final generation = _generation;
    staysOnSelector = true;
    phase = IptvLinkPhase.connecting;
    message = null;
    notifyListeners();
    try {
      final session = await _auth.openLine(username: user, password: password);
      if (generation != _generation) {
        return false;
      }
      final link = StoredIptvLink(
        accountUserId: accountUserId,
        mode: IptvServiceMode.cotas,
        username: user,
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
        accessExpiresAt: session.accessExpiresAt,
      );
      await _store.write(link);
      _link = link;
      mode = IptvServiceMode.cotas;
      _line.accountUserId = accountUserId;
      _line.active = true;
      staysOnSelector = false;
      phase = IptvLinkPhase.connected;
      message = null;
      failureMode = null;
      notifyListeners();
      return true;
    } on ApiFailure catch (error) {
      if (generation != _generation) {
        return false;
      }
      if (!demo && error.code == 'LOGIN_NETWORK_RESTRICTED') {
        _keepFailure(
          IptvLinkPhase.invalidCredentials,
          'Credenciales incorrectas.',
          owner: IptvServiceMode.cotas,
        );
        return false;
      }
      final rejected = error.statusCode == 401 || error.statusCode == 403;
      final down = error.statusCode >= 500;
      _keepFailure(
        rejected
            ? IptvLinkPhase.invalidCredentials
            : down
            ? IptvLinkPhase.unavailable
            : IptvLinkPhase.responseError,
        rejected
            ? 'No se pudo validar el usuario o la contraseña.'
            : down
            ? 'El servidor no está disponible. Inténtalo nuevamente.'
            : 'No se pudo completar la conexión.',
        owner: IptvServiceMode.cotas,
      );
      return false;
    } on NetworkFailure {
      if (generation == _generation) {
        _keepFailure(
          demo ? IptvLinkPhase.unavailable : IptvLinkPhase.invalidCredentials,
          demo
              ? 'El servidor no está disponible. Inténtalo nuevamente.'
              : 'Credenciales incorrectas.',
          owner: IptvServiceMode.cotas,
        );
      }
      return false;
    } on TimeoutFailure {
      if (generation == _generation) {
        _keepFailure(
          demo ? IptvLinkPhase.unavailable : IptvLinkPhase.invalidCredentials,
          demo
              ? 'El servidor no está disponible. Inténtalo nuevamente.'
              : 'Credenciales incorrectas.',
          owner: IptvServiceMode.cotas,
        );
      }
      return false;
    } on Object {
      if (generation == _generation) {
        _keepFailure(
          IptvLinkPhase.responseError,
          'No se pudo completar la conexión.',
          owner: IptvServiceMode.cotas,
        );
      }
      return false;
    }
  }

  Future<void> retry() async {
    final link = _link;
    if (link == null || phase == IptvLinkPhase.connecting) {
      return;
    }
    final generation = _generation;
    phase = IptvLinkPhase.connecting;
    message = null;
    notifyListeners();
    if (link.mode == IptvServiceMode.xtream) {
      await _validateXtream(link, generation, persist: false);
      return;
    }
    await _validateLine(link, generation);
  }

  /// Vuelve al selector y conserva la línea para el próximo LOGIN.
  Future<void> leaveToSelector() async {
    if (_link?.mode != IptvServiceMode.cotas) {
      _applyEmpty();
      return;
    }
    _generation++;
    _line.active = false;
    staysOnSelector = false;
    mode = IptvServiceMode.none;
    phase = IptvLinkPhase.notConnected;
    message = null;
    failureMode = null;
    notifyListeners();
  }

  /// Entra de nuevo con la línea que quedó guardada al salir.
  Future<bool> resumeParkedCotas() async {
    if (!hasParkedCotas) {
      return false;
    }
    final link = _link!;
    final generation = ++_generation;
    staysOnSelector = true;
    phase = IptvLinkPhase.connecting;
    message = null;
    failureMode = null;
    notifyListeners();
    await _validateLine(link, generation);
    if (generation != _generation) {
      return false;
    }
    final ok = phase == IptvLinkPhase.connected;
    if (ok) {
      staysOnSelector = false;
      notifyListeners();
    }
    return ok;
  }

  /// Sale de STREAM CODE y deja el servidor en Administrar conexiones.
  Future<void> leaveXtream() async {
    if (_link?.mode != IptvServiceMode.xtream) {
      _applyEmpty();
      return;
    }
    _generation++;
    _line.active = false;
    staysOnSelector = false;
    mode = IptvServiceMode.none;
    phase = IptvLinkPhase.notConnected;
    message = null;
    failureMode = null;
    notifyListeners();
  }

  /// Elimina el servidor activo de la lista y abre Administrar conexiones.
  Future<void> unlinkXtream() async {
    final link = _link;
    final accountId = _line.accountUserId ?? link?.accountUserId;
    if (accountId != null &&
        link != null &&
        link.mode == IptvServiceMode.xtream &&
        link.serverUrl != null &&
        link.username != null) {
      final serverId = xtreamServerId(link.serverUrl!, link.username!);
      final stored = await _store.readXtreams(accountId) ?? xtreamServers;
      xtreamServers = [
        for (final server in stored)
          if (server.id != serverId) server,
      ];
      await _store.writeXtreams(accountId, xtreamServers);
    }
    _openXtreamManager = true;
    await disconnect();
  }

  Future<void> disconnect() async {
    final id = _line.accountUserId ?? _link?.accountUserId;
    _generation++;
    _link = null;
    _line.active = false;
    if (id != null) {
      await _store.clear(id);
    }
    _applyEmpty();
  }

  void handleAccountEnded() {
    _generation++;
    _link = null;
    _line.active = false;
    _line.accountUserId = null;
    _applyEmpty();
  }

  Future<bool> _validateXtream(
    StoredIptvLink link,
    int generation, {
    required bool persist,
    String displayName = '',
  }) async {
    final credentials = _credentialsOf(link);
    if (credentials == null) {
      _keepFailure(
        IptvLinkPhase.responseError,
        'No se pudo leer la conexión guardada.',
        owner: IptvServiceMode.xtream,
      );
      return false;
    }
    final handshake = await _xtream.authenticate(credentials);
    if (generation != _generation) {
      return false;
    }
    if (handshake is XtreamAccepted) {
      if (persist) {
        await _store.write(link);
        await _saveXtreamServer(link, displayName: displayName);
      }
      _link = link;
      mode = IptvServiceMode.xtream;
      _line.active = false;
      staysOnSelector = false;
      phase = IptvLinkPhase.connected;
      message = null;
      failureMode = null;
      notifyListeners();
      return true;
    }
    if (handshake is XtreamRejected) {
      if (!persist) {
        _remember(link);
      }
      _keepFailure(
        IptvLinkPhase.invalidCredentials,
        'No se pudo validar el usuario o la contraseña.',
        owner: IptvServiceMode.xtream,
      );
      return false;
    }
    if (handshake is XtreamUnreachable) {
      if (!persist) {
        _remember(link);
      }
      _keepFailure(
        IptvLinkPhase.unavailable,
        'El servidor no está disponible. Inténtalo nuevamente.',
        owner: IptvServiceMode.xtream,
      );
      return false;
    }
    if (!persist) {
      _remember(link);
    }
    _keepFailure(
      IptvLinkPhase.responseError,
      'El servidor respondió de una forma que no se pudo interpretar.',
      owner: IptvServiceMode.xtream,
    );
    return false;
  }

  Future<void> _validateLine(StoredIptvLink link, int generation) async {
    final session = link.lineSession;
    if (session == null) {
      _keepFailure(
        IptvLinkPhase.invalidCredentials,
        'No se pudo validar el usuario o la contraseña.',
        owner: IptvServiceMode.cotas,
      );
      return;
    }
    _line.accountUserId = link.accountUserId;
    _line.active = true;
    try {
      await _auth.currentAccessToken();
      if (generation != _generation) {
        return;
      }
      _link = link;
      mode = IptvServiceMode.cotas;
      phase = IptvLinkPhase.connected;
      message = null;
      failureMode = null;
      notifyListeners();
    } on ApiFailure catch (error) {
      if (generation != _generation) {
        return;
      }
      _line.active = false;
      _remember(link);
      if (error.statusCode == 401 || error.statusCode == 403) {
        _keepFailure(
          IptvLinkPhase.invalidCredentials,
          'No se pudo validar el usuario o la contraseña.',
          owner: IptvServiceMode.cotas,
        );
        return;
      }
      _keepFailure(
        IptvLinkPhase.unavailable,
        'El servidor no está disponible. Inténtalo nuevamente.',
        owner: IptvServiceMode.cotas,
      );
    } on NetworkFailure {
      if (generation != _generation) {
        return;
      }
      _line.active = false;
      _remember(link);
      _keepFailure(
        IptvLinkPhase.unavailable,
        'El servidor no está disponible. Inténtalo nuevamente.',
        owner: IptvServiceMode.cotas,
      );
    } on Object {
      if (generation != _generation) {
        return;
      }
      _line.active = false;
      _remember(link);
      _keepFailure(
        IptvLinkPhase.responseError,
        'No se pudo completar la conexión.',
        owner: IptvServiceMode.cotas,
      );
    }
  }

  Future<void> refreshXtreamServers() async {
    final id = _line.accountUserId;
    if (id == null) {
      xtreamServers = const [];
      notifyListeners();
      return;
    }
    xtreamServers = await _store.readXtreams(id) ?? const [];
    notifyListeners();
  }

  Future<bool> openSavedXtream(SavedXtreamServer server) {
    return connectXtream(
      serverUrl: server.serverUrl,
      username: server.username,
      password: server.password,
      displayName: server.displayName,
    );
  }

  Future<void> removeXtreamServer(String serverId) async {
    final id = _line.accountUserId;
    if (id == null) {
      return;
    }
    xtreamServers = xtreamServers.where((item) => item.id != serverId).toList();
    await _store.writeXtreams(id, xtreamServers);
    notifyListeners();
  }

  Future<void> _ensureXtreamListed(StoredIptvLink link) async {
    if (link.mode != IptvServiceMode.xtream) {
      return;
    }
    final serverUrl = link.serverUrl;
    final username = link.username;
    final password = link.password;
    if (serverUrl == null || username == null || password == null) {
      return;
    }
    final id = xtreamServerId(serverUrl, username);
    final known = xtreamServers.where((item) => item.id == id);
    if (known.length == 1 &&
        known.first.password == password &&
        known.first.serverUrl == serverUrl) {
      return;
    }
    await _saveXtreamServer(link, displayName: known.isEmpty ? '' : known.first.displayName);
  }

  Future<void> _saveXtreamServer(
    StoredIptvLink link, {
    String displayName = '',
  }) async {
    final serverUrl = link.serverUrl;
    final username = link.username;
    final password = link.password;
    if (serverUrl == null || username == null || password == null) {
      return;
    }
    final id = xtreamServerId(serverUrl, username);
    final previous = xtreamServers.where((item) => item.id == id);
    final label = displayName.trim().isNotEmpty
        ? displayName.trim()
        : (previous.isEmpty ? '' : previous.first.displayName);
    final saved = SavedXtreamServer(
      id: id,
      displayName: label,
      serverUrl: serverUrl,
      username: username,
      password: password,
    );
    final next = [
      saved,
      ...xtreamServers.where((item) => item.id != saved.id),
    ];
    xtreamServers = next;
    await _store.writeXtreams(link.accountUserId, next);
  }

  void _remember(StoredIptvLink link) {
    _link = link;
    mode = link.mode;
  }

  void _keepFailure(
    IptvLinkPhase next,
    String text, {
    required IptvServiceMode owner,
  }) {
    _line.active = false;
    phase = next;
    message = text;
    failureMode = owner;
    notifyListeners();
  }

  /// Al abrir el otro acceso, el error anterior no se arrastra.
  void dismissFailure(IptvServiceMode opening) {
    if (failureMode == null || failureMode == opening) {
      return;
    }
    message = null;
    failureMode = null;
    if (phase != IptvLinkPhase.connecting && phase != IptvLinkPhase.connected) {
      phase = IptvLinkPhase.notConnected;
    }
    notifyListeners();
  }

  void _applyEmpty() {
    mode = IptvServiceMode.none;
    staysOnSelector = false;
    phase = IptvLinkPhase.notConnected;
    message = null;
    failureMode = null;
    notifyListeners();
  }

  XtreamCredentials? _credentialsOf(StoredIptvLink link) {
    final server = link.serverUri;
    final username = link.username;
    final password = link.password;
    if (server == null || username == null || password == null) {
      return null;
    }
    return XtreamCredentials(
      server: server,
      username: username,
      password: password,
    );
  }
}
