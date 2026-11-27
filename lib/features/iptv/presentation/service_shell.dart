import 'package:appcotasiptv/app/app_dependencies.dart';
import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/account/presentation/account_sheet.dart';
import 'package:appcotasiptv/features/catalog/presentation/catalog_home_page.dart';
import 'package:appcotasiptv/features/catalog/presentation/demo_catalog_page.dart';
import 'package:appcotasiptv/features/iptv/domain/iptv_models.dart';
import 'package:appcotasiptv/features/iptv/presentation/iptv_connect_pages.dart';
import 'package:appcotasiptv/features/iptv/presentation/xtream_home_page.dart';
import 'package:flutter/material.dart';

class ServiceShell extends StatelessWidget {
  const ServiceShell({super.key, required this.dependencies});

  final AppDependencies dependencies;

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await confirmSignOutDialog(context);
    if (!confirmed || !context.mounted) {
      return;
    }
    await dependencies.sessionController.logout();
    await dependencies.googleIdentity.signOut();
  }

  void _openConnect(BuildContext context, {bool editXtream = false, bool editCotas = false}) {
    final navigator = Navigator.of(context);
    if (editXtream) {
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => XtreamConnectPage(iptv: dependencies.iptvController),
        ),
      );
      return;
    }
    if (editCotas) {
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => CotasLineConnectPage(iptv: dependencies.iptvController),
        ),
      );
      return;
    }
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => IptvMethodPage(iptv: dependencies.iptvController),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final iptv = dependencies.iptvController;
    return ListenableBuilder(
      listenable: iptv,
      builder: (context, _) {
        if (iptv.isCotasReady) {
          if (iptv.isDemoLine) {
            return DemoCatalogPage(
              key: ValueKey('demo-${dependencies.sessionController.profile?.id}'),
              dependencies: dependencies,
              onSignOut: () => _signOut(context),
            );
          }
          return CatalogHomePage(
            key: ValueKey('cotas-${dependencies.sessionController.profile?.id}'),
            dependencies: dependencies,
          );
        }
        if (iptv.isXtreamReady) {
          return XtreamHomePage(dependencies: dependencies, onSignOut: () => _signOut(context));
        }
        if (iptv.phase == IptvLinkPhase.notConnected || iptv.staysOnSelector) {
          return IptvMethodPage(
            iptv: iptv,
            onOpenAccount: () => showServiceAccountSheet(
              context: context,
              dependencies: dependencies,
              onSignOut: () => _signOut(context),
              showCotasServiceTools: false,
              limitedMenu: true,
            ),
          );
        }
        return _UnconnectedHome(
          dependencies: dependencies,
          onSignOut: () => _signOut(context),
          onConnect: () => _openConnect(context),
          onEdit: () => _openConnect(
            context,
            editXtream: iptv.mode == IptvServiceMode.xtream,
            editCotas: iptv.mode == IptvServiceMode.cotas,
          ),
        );
      },
    );
  }
}

class _UnconnectedHome extends StatelessWidget {
  const _UnconnectedHome({
    required this.dependencies,
    required this.onSignOut,
    required this.onConnect,
    required this.onEdit,
  });

  final AppDependencies dependencies;
  final Future<void> Function() onSignOut;
  final VoidCallback onConnect;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final iptv = dependencies.iptvController;
    final recovering = iptv.phase == IptvLinkPhase.unavailable ||
        iptv.phase == IptvLinkPhase.invalidCredentials ||
        iptv.phase == IptvLinkPhase.responseError;
    final connecting = iptv.phase == IptvLinkPhase.connecting;
    return Scaffold(
      key: const Key('iptv-empty-home'),
      backgroundColor: CotasColors.background,
      appBar: AppBar(
        title: Text(UiText.appName),
        actions: [
          IconButton(
            key: const Key('account-menu'),
            tooltip: UiText.accountMenu,
            onPressed: () => showServiceAccountSheet(
              context: context,
              dependencies: dependencies,
              onSignOut: onSignOut,
              showCotasServiceTools: false,
            ),
            icon: const Icon(Icons.person_outline_rounded),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.connected_tv_outlined, size: 56, color: CotasColors.brandBlueBright),
              const SizedBox(height: 16),
              Text(
                recovering ? (iptv.message ?? UiText.iptvEmptyTitle) : UiText.iptvEmptyTitle,
                key: const Key('iptv-empty-title'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                recovering ? '' : UiText.iptvEmptyBody,
                textAlign: TextAlign.center,
                style: const TextStyle(color: CotasColors.onSurfaceVariant, height: 1.4),
              ),
              const SizedBox(height: 20),
              if (connecting)
                const CircularProgressIndicator()
              else if (recovering) ...[
                FilledButton(
                  key: const Key('iptv-retry'),
                  onPressed: iptv.retry,
                  child: Text(UiText.iptvRetry),
                ),
                TextButton(
                  key: const Key('iptv-edit'),
                  onPressed: onEdit,
                  child: Text(UiText.iptvEdit),
                ),
                OutlinedButton(
                  onPressed: iptv.disconnect,
                  child: Text(
                    iptv.mode == IptvServiceMode.xtream
                        ? UiText.iptvLeave
                        : UiText.iptvDisconnect,
                  ),
                ),
              ] else
                FilledButton(
                  key: const Key('iptv-connect-service'),
                  onPressed: onConnect,
                  child: Text(UiText.iptvConnect),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
