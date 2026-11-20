import 'dart:async';

import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/iptv/application/iptv_connection_controller.dart';
import 'package:appcotasiptv/features/iptv/domain/iptv_models.dart';
import 'package:appcotasiptv/features/onboarding/domain/onboarding_constants.dart';
import 'package:flutter/material.dart';

enum _AccessKind { xtream, cotas }

int _sceneCache(BuildContext context) {
  final ratio = MediaQuery.devicePixelRatioOf(context);
  final scaled = (MediaQuery.sizeOf(context).width * (ratio > 0 ? ratio : 1)).round();
  if (scaled < 360) {
    return 360;
  }
  if (scaled > 720) {
    return 720;
  }
  return scaled;
}

class IptvMethodPage extends StatefulWidget {
  const IptvMethodPage({super.key, required this.iptv, this.onOpenAccount});

  final IptvConnectionController iptv;
  final VoidCallback? onOpenAccount;

  @override
  State<IptvMethodPage> createState() => _IptvMethodPageState();
}

class _IptvMethodPageState extends State<IptvMethodPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  _AccessKind? _open;
  bool _locked = false;
  bool _startOnManage = false;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    if (widget.iptv.consumeOpenXtreamManager()) {
      _open = _AccessKind.xtream;
      _startOnManage = true;
      _motion.value = 1;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (_startOnManage) {
        unawaited(widget.iptv.refreshXtreamServers());
      }
      for (final asset in const [
        OnboardingAssets.streamCard,
        OnboardingAssets.streamAccess,
        OnboardingAssets.cotasCard,
        OnboardingAssets.cotasAccess,
      ]) {
        unawaited(precacheImage(AssetImage(asset), context));
      }
    });
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  Future<void> _select(_AccessKind kind) async {
    if (_locked || _open == kind) {
      return;
    }
    if (kind == _AccessKind.cotas && widget.iptv.hasParkedCotas) {
      setState(() => _locked = true);
      final entered = await widget.iptv.resumeParkedCotas();
      if (!mounted) {
        return;
      }
      setState(() => _locked = false);
      if (entered) {
        return;
      }
    }
    widget.iptv.dismissFailure(
      kind == _AccessKind.xtream
          ? IptvServiceMode.xtream
          : IptvServiceMode.cotas,
    );
    if (!mounted) {
      return;
    }
    if (_open != null) {
      setState(() => _locked = true);
      await _motion.reverse();
      if (!mounted) {
        return;
      }
    }
    setState(() {
      _open = kind;
      _locked = true;
    });
    await _motion.forward();
    if (mounted) {
      setState(() => _locked = false);
    }
  }

  Future<void> _closeCard() async {
    if (_open == null || _locked) {
      return;
    }
    setState(() => _locked = true);
    await _motion.reverse();
    if (!mounted) {
      return;
    }
    setState(() {
      _open = null;
      _locked = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final open = _open;
    return PopScope(
      canPop: open == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _closeCard();
        }
      },
      child: Scaffold(
        key: const Key('iptv-method-page'),
        backgroundColor: const Color(0xFF061426),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              children: [
                SizedBox(
                  height: 64,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.asset(
                        OnboardingAssets.logo,
                        height: 52,
                        cacheHeight: 156,
                        filterQuality: FilterQuality.medium,
                        semanticLabel: 'COTAS TV',
                      ),
                      if (widget.onOpenAccount != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            key: const Key('account-menu'),
                            tooltip: UiText.accountMenu,
                            onPressed: open == null ? widget.onOpenAccount : null,
                            icon: const Icon(
                              Icons.person_outline_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return AnimatedBuilder(
                        animation: _motion,
                        builder: (context, _) {
                          const gap = 14.0;
                          final span = constraints.maxHeight - gap;
                          final half = span / 2;
                          final compact = half < 78 ? half : 78.0;
                          final t = Curves.easeInOutCubic.transform(_motion.value);
                          final room = span - compact;
                          final xtreamH = switch (open) {
                            _AccessKind.xtream => half + (room - half) * t,
                            _AccessKind.cotas => half + (compact - half) * t,
                            null => half,
                          };
                          final cotasH = span - xtreamH;
                          return Column(
                            children: [
                              SizedBox(
                                height: xtreamH,
                                child: _MethodCard(
                                  kind: _AccessKind.xtream,
                                  selected: open == _AccessKind.xtream,
                                  reveal: open == _AccessKind.xtream ? t : 0,
                                  shrunk: open == _AccessKind.cotas ? t : 0,
                                  iptv: widget.iptv,
                                  startOnManage: _startOnManage,
                                  onOpen: () => _select(_AccessKind.xtream),
                                  onBack: _closeCard,
                                ),
                              ),
                              const SizedBox(height: gap),
                              SizedBox(
                                height: cotasH,
                                child: _MethodCard(
                                  kind: _AccessKind.cotas,
                                  selected: open == _AccessKind.cotas,
                                  reveal: open == _AccessKind.cotas ? t : 0,
                                  shrunk: open == _AccessKind.xtream ? t : 0,
                                  iptv: widget.iptv,
                                  onOpen: () => _select(_AccessKind.cotas),
                                  onBack: _closeCard,
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _StreamStep { menu, manage, form }

class _AccessMark extends StatelessWidget {
  const _AccessMark({required this.asset, required this.size});

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF071E30),
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFF4CD6FF),
          width: size > 48 ? 1.8 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4CD6FF).withValues(alpha: 0.45),
            blurRadius: size * 0.28,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Image.asset(
        asset,
        width: size * 0.62,
        height: size * 0.62,
        color: Colors.white,
        colorBlendMode: BlendMode.srcIn,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

class _MethodCard extends StatefulWidget {
  const _MethodCard({
    required this.kind,
    required this.selected,
    required this.reveal,
    required this.shrunk,
    required this.iptv,
    required this.onOpen,
    required this.onBack,
    this.startOnManage = false,
  });

  final _AccessKind kind;
  final bool selected;
  final double reveal;
  final double shrunk;
  final IptvConnectionController iptv;
  final VoidCallback onOpen;
  final VoidCallback onBack;
  final bool startOnManage;

  @override
  State<_MethodCard> createState() => _MethodCardState();
}

class _MethodCardState extends State<_MethodCard> {
  _StreamStep _step = _StreamStep.menu;
  bool _formFromManage = false;

  @override
  void initState() {
    super.initState();
    if (widget.startOnManage) {
      _step = _StreamStep.manage;
    }
  }

  @override
  void didUpdateWidget(covariant _MethodCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.selected && oldWidget.selected) {
      _step = _StreamStep.menu;
      _formFromManage = false;
    }
  }

  void _back() {
    if (widget.kind == _AccessKind.xtream && _step != _StreamStep.menu) {
      setState(() {
        _step = _step == _StreamStep.form && _formFromManage
            ? _StreamStep.manage
            : _StreamStep.menu;
        if (_step != _StreamStep.form) {
          _formFromManage = false;
        }
      });
      return;
    }
    widget.onBack();
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final selected = widget.selected;
    final reveal = widget.reveal;
    final shrunk = widget.shrunk;
    final iptv = widget.iptv;
    final xtream = kind == _AccessKind.xtream;
    final title = xtream ? UiText.iptvStreamCodeTitle : UiText.iptvLoginCotasTitle;
    final hint = xtream ? UiText.iptvStreamCodeHint : UiText.iptvLoginHint;
    final iconAsset = xtream ? OnboardingAssets.streamIcon : OnboardingAssets.loginIcon;
    final card = xtream ? OnboardingAssets.streamCard : OnboardingAssets.cotasCard;
    final access = xtream ? OnboardingAssets.streamAccess : OnboardingAssets.cotasAccess;
    final formOpacity = selected ? ((reveal - 0.42) / 0.58).clamp(0.0, 1.0) : 0.0;
    final titleOpacity = selected ? (1 - reveal).clamp(0.0, 1.0) : 1.0;
    final border = Color.lerp(
      Colors.white.withValues(alpha: 0.14),
      const Color(0xFF4CD6FF),
      selected ? reveal : 0,
    )!;
    return KeyedSubtree(
      key: Key(xtream ? 'iptv-method-xtream' : 'iptv-method-cotas'),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: border, width: selected ? 1.6 : 1),
          boxShadow: [
            if (selected && reveal > 0)
              BoxShadow(
                color: const Color(0xFF4CD6FF).withValues(alpha: 0.18 * reveal),
                blurRadius: 24,
                spreadRadius: -6,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                card,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                cacheWidth: _sceneCache(context),
                filterQuality: FilterQuality.low,
              ),
              if (selected)
                Opacity(
                  opacity: reveal,
                  child: Image.asset(
                    access,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    cacheWidth: _sceneCache(context),
                    filterQuality: FilterQuality.low,
                  ),
                ),
              ColoredBox(
                color: Color.lerp(
                  const Color(0x99061426),
                  const Color(0xC8061426),
                  selected ? reveal : shrunk * 0.35,
                )!,
              ),
              if (titleOpacity > 0.04)
                Opacity(
                  opacity: titleOpacity * (shrunk > 0 ? (1 - shrunk * 0.2) : 1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: shrunk > 0.45
                        ? Row(
                            children: [
                              _AccessMark(asset: iconAsset, size: 32),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _AccessMark(asset: iconAsset, size: 84),
                                const SizedBox(height: 14),
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  hint,
                                  textAlign: TextAlign.center,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFFD5E4F5),
                                    fontSize: 14,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
              if (selected)
                Opacity(
                  opacity: formOpacity,
                  child: IgnorePointer(
                    ignoring: formOpacity < 0.92,
                    child: xtream
                        ? _StreamPanel(
                            iptv: iptv,
                            step: _step,
                            onManage: () {
                              setState(() => _step = _StreamStep.manage);
                              iptv.refreshXtreamServers();
                            },
                            onNew: () => setState(() {
                              _formFromManage = false;
                              _step = _StreamStep.form;
                            }),
                            onAdd: () => setState(() {
                              _formFromManage = true;
                              _step = _StreamStep.form;
                            }),
                          )
                        : CotasLineConnectPage(
                            key: const ValueKey('cotas-form'),
                            iptv: iptv,
                            embedded: true,
                          ),
                  ),
                ),
              if (selected && reveal > 0.55)
                Positioned(
                  left: 4,
                  top: 4,
                  child: BackButton(
                    key: const Key('iptv-access-back'),
                    color: Colors.white,
                    onPressed: _back,
                  ),
                ),
              if (!selected)
                Material(
                  type: MaterialType.transparency,
                  child: InkWell(onTap: widget.onOpen),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StreamPanel extends StatelessWidget {
  const _StreamPanel({
    required this.iptv,
    required this.step,
    required this.onManage,
    required this.onNew,
    required this.onAdd,
  });

  final IptvConnectionController iptv;
  final _StreamStep step;
  final VoidCallback onManage;
  final VoidCallback onNew;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    if (step == _StreamStep.form) {
      return XtreamConnectPage(
        key: const ValueKey('stream-form'),
        iptv: iptv,
        embedded: true,
        fresh: true,
      );
    }
    if (step == _StreamStep.manage) {
      return _SavedServers(iptv: iptv, onAdd: onAdd);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _StreamChoice(
            key: const Key('stream-manage-connections'),
            label: UiText.iptvManageConnections,
            onPressed: onManage,
          ),
          const SizedBox(height: 12),
          _StreamChoice(
            key: const Key('stream-new-connection'),
            label: UiText.iptvNewConnection,
            onPressed: onNew,
          ),
        ],
      ),
    );
  }
}

class _StreamChoice extends StatelessWidget {
  const _StreamChoice({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: const BorderSide(color: Color(0xFF4CD6FF)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.2),
        ),
      ),
    );
  }
}

class _SavedServers extends StatelessWidget {
  const _SavedServers({required this.iptv, required this.onAdd});

  final IptvConnectionController iptv;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: iptv,
      builder: (context, _) {
        final busy = iptv.phase == IptvLinkPhase.connecting;
        final servers = iptv.xtreamServers;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 52, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                UiText.iptvSavedConnections,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  children: [
                    if (servers.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          UiText.iptvNoConnections,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
                    for (final server in servers)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            key: Key('stream-server-${server.id}'),
                            borderRadius: BorderRadius.circular(16),
                            onTap: busy ? null : () => iptv.openSavedXtream(server),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.dns_outlined,
                                    color: Color(0xFF4CD6FF),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          server.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          server.displayName.trim().isEmpty
                                              ? server.username
                                              : '${server.host} · ${server.username}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(color: Colors.white70),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    key: Key('stream-remove-${server.id}'),
                                    onPressed: busy
                                        ? null
                                        : () => _confirmRemoveServer(context, iptv, server),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      color: Colors.white54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    Material(
                      color: Colors.white.withValues(alpha: 0.05),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: Colors.white24),
                      ),
                      child: InkWell(
                        key: const Key('stream-add-connection'),
                        borderRadius: BorderRadius.circular(16),
                        onTap: busy ? null : onAdd,
                        child: const SizedBox(
                          height: 76,
                          child: Icon(Icons.add_rounded, color: Colors.white, size: 36),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

Future<void> _confirmRemoveServer(
  BuildContext context,
  IptvConnectionController iptv,
  SavedXtreamServer server,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: CotasColors.surfaceHigh,
        title: Text(UiText.iptvRemoveConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(UiText.cancel),
          ),
          FilledButton(
            key: const Key('stream-remove-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(UiText.iptvRemoveConnection),
          ),
        ],
      );
    },
  );
  if (confirmed == true) {
    await iptv.removeXtreamServer(server.id);
  }
}

class XtreamConnectPage extends StatefulWidget {
  const XtreamConnectPage({
    super.key,
    required this.iptv,
    this.embedded = false,
    this.fresh = false,
  });

  final IptvConnectionController iptv;
  final bool embedded;
  final bool fresh;

  @override
  State<XtreamConnectPage> createState() => _XtreamConnectPageState();
}

class _XtreamConnectPageState extends State<XtreamConnectPage> {
  late final TextEditingController _name;
  late final TextEditingController _server;
  late final TextEditingController _username;
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.fresh ? '' : _savedName());
    _server = TextEditingController(
      text: widget.fresh ? '' : widget.iptv.savedServerUrl ?? '',
    );
    _username = TextEditingController(
      text: widget.fresh ? '' : widget.iptv.savedUsername ?? '',
    );
  }

  String _savedName() {
    final url = widget.iptv.savedServerUrl;
    final user = widget.iptv.savedUsername;
    if (url == null || user == null) {
      return '';
    }
    final id = xtreamServerId(url, user);
    for (final server in widget.iptv.xtreamServers) {
      if (server.id == id) {
        return server.displayName;
      }
    }
    return '';
  }

  @override
  void dispose() {
    _name.dispose();
    _server.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final ok = await widget.iptv.connectXtream(
      serverUrl: _server.text,
      username: _username.text,
      password: _password.text,
      displayName: _name.text,
      requireName: true,
    );
    _password.clear();
    if (!mounted || !ok || widget.embedded) {
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.iptv,
      builder: (context, _) {
        final busy = widget.iptv.phase == IptvLinkPhase.connecting;
        final form = ListView(
            padding: EdgeInsets.fromLTRB(24, widget.embedded ? 64 : 20, 24, 24),
            children: [
              if (widget.embedded) ...[
                const _AccessMark(asset: OnboardingAssets.streamIcon, size: 56),
                const SizedBox(height: 10),
                Text(
                  UiText.iptvStreamCodeTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                UiText.iptvStreamCodeBody,
                style: const TextStyle(color: Color(0xFFA8BBD2), height: 1.35),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('xtream-display-name'),
                controller: _name,
                enabled: !busy,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: UiText.iptvConnectionName),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('xtream-username'),
                controller: _username,
                enabled: !busy,
                autocorrect: false,
                decoration: InputDecoration(labelText: UiText.iptvConnectionUser),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('xtream-password'),
                controller: _password,
                enabled: !busy,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: UiText.accountLoginPassword,
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('xtream-server-url'),
                controller: _server,
                enabled: !busy,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: InputDecoration(labelText: UiText.iptvConnectionUrl),
              ),
              if (widget.iptv.message != null &&
                  widget.iptv.failureMode != IptvServiceMode.cotas &&
                  widget.iptv.phase != IptvLinkPhase.connected) ...[
                const SizedBox(height: 12),
                Text(
                  widget.iptv.message!,
                  key: const Key('xtream-connect-error'),
                  style: const TextStyle(color: CotasColors.error),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('xtream-connect'),
                onPressed: busy ? null : _connect,
                child: busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : Text(UiText.iptvConnect),
              ),
            ],
        );
        if (widget.embedded) {
          return Material(type: MaterialType.transparency, child: form);
        }
        return Scaffold(
          backgroundColor: CotasColors.background,
          appBar: AppBar(title: Text(UiText.iptvXtreamTitle)),
          body: form,
        );
      },
    );
  }
}

class CotasLineConnectPage extends StatefulWidget {
  const CotasLineConnectPage({super.key, required this.iptv, this.embedded = false});

  final IptvConnectionController iptv;
  final bool embedded;

  @override
  State<CotasLineConnectPage> createState() => _CotasLineConnectPageState();
}

class _CotasLineConnectPageState extends State<CotasLineConnectPage> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final ok = await widget.iptv.connectCotas(
      username: _username.text,
      password: _password.text,
    );
    _password.clear();
    if (!mounted || !ok || widget.embedded) {
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.iptv,
      builder: (context, _) {
        final busy = widget.iptv.phase == IptvLinkPhase.connecting;
        final form = ListView(
            padding: EdgeInsets.fromLTRB(24, widget.embedded ? 64 : 20, 24, 24),
            children: [
              if (widget.embedded) ...[
                const _AccessMark(asset: OnboardingAssets.loginIcon, size: 56),
                const SizedBox(height: 10),
                Text(
                  UiText.iptvLoginCotasTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                UiText.iptvLoginCotasBody,
                style: const TextStyle(color: Color(0xFFA8BBD2), height: 1.35),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('cotas-line-username'),
                controller: _username,
                enabled: !busy,
                autocorrect: false,
                decoration: InputDecoration(labelText: UiText.iptvLineUser),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('cotas-line-password'),
                controller: _password,
                enabled: !busy,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: UiText.accountLoginPassword,
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              if (widget.iptv.message != null &&
                  widget.iptv.failureMode != IptvServiceMode.xtream &&
                  widget.iptv.phase != IptvLinkPhase.connected) ...[
                const SizedBox(height: 12),
                Text(
                  widget.iptv.message!,
                  key: const Key('cotas-line-error'),
                  style: const TextStyle(color: CotasColors.error),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('cotas-line-submit'),
                onPressed: busy ? null : _connect,
                child: busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : Text(UiText.accountLoginTitle),
              ),
            ],
        );
        if (widget.embedded) {
          return Material(type: MaterialType.transparency, child: form);
        }
        return Scaffold(
          backgroundColor: CotasColors.background,
          appBar: AppBar(title: Text(UiText.iptvCotasTitle)),
          body: form,
        );
      },
    );
  }
}
