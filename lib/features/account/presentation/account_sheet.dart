import 'package:appcotasiptv/app/app_dependencies.dart';
import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/account/presentation/account_scope.dart';
import 'package:appcotasiptv/features/account/presentation/devices_page.dart';
import 'package:appcotasiptv/features/account/presentation/profile_page.dart';
import 'package:appcotasiptv/features/downloads/presentation/downloads_page.dart';
import 'package:appcotasiptv/features/iptv/domain/iptv_models.dart';
import 'package:appcotasiptv/features/account/presentation/settings_page.dart';
import 'package:appcotasiptv/features/account/presentation/support_page.dart';
import 'package:appcotasiptv/features/session/domain/user_profile.dart';
import 'package:flutter/material.dart';

Future<void> showAccountSheet({
  required BuildContext context,
  required AppDependencies dependencies,
  required UserProfile? profile,
  required Future<void> Function() onSignOut,
  bool showCotasServiceTools = true,
  bool limitedMenu = false,
  bool disconnectAsButton = false,
  bool lineHome = false,
  bool streamHome = false,
  Future<void> Function()? onDisconnectService,
  Future<void> Function()? onLeaveToSelector,
  Future<void> Function()? onOpenAbout,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black54,
    builder: (sheetContext) {
      Future<void> reopen() async {
        if (!context.mounted) {
          return;
        }
        await showAccountSheet(
          context: context,
          dependencies: dependencies,
          profile: dependencies.sessionController.profile ?? profile,
          onSignOut: onSignOut,
          showCotasServiceTools: showCotasServiceTools,
          limitedMenu: limitedMenu,
          disconnectAsButton: disconnectAsButton,
          lineHome: lineHome,
          streamHome: streamHome,
          onDisconnectService: onDisconnectService,
          onLeaveToSelector: onLeaveToSelector,
          onOpenAbout: onOpenAbout,
        );
      }

      Future<void> openAndReturn(Future<void> Function() open) async {
        Navigator.of(sheetContext).pop();
        await open();
        await reopen();
      }

      return _AccountSheet(
        profile: profile,
        onSignOut: () async {
          Navigator.of(sheetContext).pop();
          await onSignOut();
        },
        onOpenProfile: () {
          openAndReturn(() async {
            await dependencies.iptvController.refreshXtreamServers();
            if (!context.mounted) {
              return;
            }
            await Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => ProfilePage(
                  session: dependencies.sessionController,
                  devices: dependencies.devicesController,
                  initialProfile: profile,
                  showServiceDetails: showCotasServiceTools,
                  serviceUsername: dependencies.iptvController.savedUsername,
                  streamLinks: streamCodeLinks(dependencies),
                  currentAccessLabel: accessLabelFor(dependencies),
                ),
              ),
            );
          });
        },
        onOpenDownloads: () {
          openAndReturn(() async {
            final accountId = dependencies.sessionController.profile?.id;
            if (accountId == null || accountId.isEmpty) {
              return;
            }
            final mode = dependencies.iptvController.mode;
            await Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => DownloadsPage(
                  downloads: dependencies.downloadController,
                  accountUserId: accountId,
                  mode: mode == IptvServiceMode.none ? null : mode.name,
                ),
              ),
            );
          });
        },
        onOpenDevices: () {
          openAndReturn(() async {
            await dependencies.iptvController.refreshXtreamServers();
            if (!context.mounted) {
              return;
            }
            await Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => DevicesPage(
                  devices: dependencies.devicesController,
                  streamLinks: streamCodeLinks(dependencies),
                  currentAccessLabel: accessLabelFor(dependencies),
                ),
              ),
            );
          });
        },
        onOpenSettings: () {
          openAndReturn(() async {
            await Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => AccountScope(
                  preferences: dependencies.preferencesController,
                  progress: dependencies.progressController,
                  schedule: dependencies.scheduleController,
                  support: dependencies.supportController,
                  child: SettingsPage(
                    preferences: dependencies.preferencesController,
                    performance: dependencies.performance,
                    onRequestNotificationPermission:
                        dependencies.notifications.requestCatalogPermission,
                  ),
                ),
              ),
            );
          });
        },
        onOpenSupport: () {
          openAndReturn(() async {
            await Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => SupportPage(
                  support: dependencies.supportController,
                  username: profile?.username ?? '',
                ),
              ),
            );
          });
        },
        showCotasServiceTools: showCotasServiceTools,
        limitedMenu: limitedMenu,
        disconnectAsButton: disconnectAsButton,
        lineHome: lineHome,
        streamHome: streamHome,
        onLeaveToSelector: onLeaveToSelector == null
            ? null
            : () async {
                Navigator.of(sheetContext).pop();
                await onLeaveToSelector();
              },
        onOpenAbout: onOpenAbout == null
            ? null
            : () {
                openAndReturn(onOpenAbout);
              },
        onDisconnectService: onDisconnectService == null
            ? null
            : () async {
                if (streamHome) {
                  final confirmed = await confirmRemoveLinkDialog(sheetContext);
                  if (!confirmed || !sheetContext.mounted) {
                    return;
                  }
                } else if (!lineHome) {
                  final confirmed = await confirmSignOutDialog(sheetContext);
                  if (!confirmed || !sheetContext.mounted) {
                    return;
                  }
                }
                Navigator.of(sheetContext).pop();
                await onDisconnectService();
              },
      );
    },
  );
}

class _AccountSheet extends StatelessWidget {
  const _AccountSheet({
    required this.profile,
    required this.onSignOut,
    required this.onOpenProfile,
    required this.onOpenDownloads,
    required this.onOpenDevices,
    required this.onOpenSettings,
    required this.onOpenSupport,
    required this.showCotasServiceTools,
    required this.limitedMenu,
    required this.disconnectAsButton,
    required this.lineHome,
    required this.streamHome,
    required this.onOpenAbout,
    required this.onDisconnectService,
    required this.onLeaveToSelector,
  });

  final UserProfile? profile;
  final VoidCallback onSignOut;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenDownloads;
  final VoidCallback onOpenDevices;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenSupport;
  final bool showCotasServiceTools;
  final bool limitedMenu;
  final bool disconnectAsButton;
  final bool lineHome;
  final bool streamHome;
  final VoidCallback? onOpenAbout;
  final VoidCallback? onDisconnectService;
  final VoidCallback? onLeaveToSelector;

  @override
  Widget build(BuildContext context) {
    final username = profile?.username;
    final email = profile?.email?.trim();
    final name = profile?.fullName?.trim();
    final title = (name != null && name.isNotEmpty)
        ? name
        : (email != null && email.isNotEmpty)
        ? email
        : (username != null && username.isNotEmpty)
        ? username
        : UiText.accountMenu;
    final subtitle = (email != null && email.isNotEmpty && email != title)
        ? email
        : null;
    final initial = title == UiText.accountMenu
        ? 'C'
        : title.substring(0, 1).toUpperCase();
    final photo = profile?.photoUrl;
    final usage = showCotasServiceTools ? profile?.connectionsUsageLabel : null;

    return Material(
      key: const Key('account-sheet'),
        color: CotasColors.surfaceHigh,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: CotasColors.brandBlue,
                      backgroundImage: photo == null || photo.isEmpty
                          ? null
                          : NetworkImage(photo),
                      child: photo == null || photo.isEmpty
                          ? Text(
                              initial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 22,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            key: const Key('catalog-username'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: Colors.white,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              key: const Key('account-email'),
                              style: const TextStyle(
                                color: CotasColors.onSurfaceVariant,
                                fontSize: 13,
                              ),
                            ),
                          ],
                          if (usage != null &&
                              usage != UiText.notAvailable) ...[
                            const SizedBox(height: 4),
                            Text(
                              '${UiText.myDevicesQuota}: $usage',
                              style: const TextStyle(
                                color: CotasColors.brandBlueBright,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _SheetAction(
                  key: const Key('account-profile'),
                  icon: Icons.person_outline_rounded,
                  label: UiText.accountProfile,
                  onTap: onOpenProfile,
                ),
                if (!limitedMenu)
                  _SheetAction(
                    key: const Key('account-downloads'),
                    icon: Icons.download_rounded,
                    label: UiText.downloadsTitle,
                    onTap: onOpenDownloads,
                  ),
                if (!limitedMenu && showCotasServiceTools)
                  _SheetAction(
                    key: const Key('account-devices'),
                    icon: Icons.devices_other_rounded,
                    label: UiText.myDevicesTitle,
                    onTap: onOpenDevices,
                  ),
                _SheetAction(
                  key: const Key('account-settings'),
                  icon: Icons.settings_outlined,
                  label: UiText.accountSettings,
                  onTap: onOpenSettings,
                ),
                _SheetAction(
                  key: const Key('account-support'),
                  icon: Icons.support_agent_rounded,
                  label: UiText.accountSupport,
                  onTap: onOpenSupport,
                ),
                if (!limitedMenu && onOpenAbout != null)
                  _SheetAction(
                    key: const Key('account-about'),
                    icon: Icons.info_outline_rounded,
                    label: UiText.appAbout,
                    onTap: onOpenAbout!,
                  ),
                if (!limitedMenu && onDisconnectService != null && !disconnectAsButton)
                  _SheetAction(
                    key: const Key('account-disconnect-service'),
                    icon: Icons.link_off_rounded,
                    label: lineHome ? UiText.iptvUnlink : UiText.iptvDisconnect,
                    onTap: onDisconnectService!,
                  ),
                const SizedBox(height: 12),
                const Divider(color: Colors.white12, height: 1),
                const SizedBox(height: 16),
                if (!limitedMenu && streamHome)
                  FilledButton(
                    key: const Key('account-leave-stream'),
                    onPressed: () async {
                      final confirmed = await confirmSignOutDialog(
                        context,
                        confirmLabel: UiText.confirm,
                      );
                      if (!confirmed) {
                        return;
                      }
                      onLeaveToSelector?.call();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: CotasColors.secondary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(UiText.iptvLeave),
                  )
                else if (lineHome)
                  FilledButton(
                    key: const Key('account-leave-login'),
                    onPressed: onLeaveToSelector,
                    style: FilledButton.styleFrom(
                      backgroundColor: CotasColors.secondary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(UiText.iptvLeave),
                  )
                else
                  FilledButton.icon(
                  key: const Key('logout-button'),
                  onPressed: onSignOut,
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(UiText.signOut),
                  style: FilledButton.styleFrom(
                    backgroundColor: CotasColors.secondary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
    );
  }
}

Future<bool> confirmSignOutDialog(
  BuildContext context, {
  String? confirmLabel,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: CotasColors.surfaceHigh,
        title: Text(UiText.confirmSignOutTitle),
        content: Text(UiText.confirmSignOutBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(UiText.cancel),
          ),
          FilledButton(
            key: const Key('logout-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel ?? UiText.signOut),
          ),
        ],
      );
    },
  );
  return confirmed == true;
}

Future<bool> confirmRemoveLinkDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: CotasColors.surfaceHigh,
        title: Text(UiText.iptvRemoveConfirm),
        content: Text(UiText.iptvDisconnectConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(UiText.cancel),
          ),
          FilledButton(
            key: const Key('stream-unlink-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(UiText.confirm),
          ),
        ],
      );
    },
  );
  return confirmed == true;
}

Future<void> showServiceAccountSheet({
  required BuildContext context,
  required AppDependencies dependencies,
  required Future<void> Function() onSignOut,
  required bool showCotasServiceTools,
  bool limitedMenu = false,
}) {
  final iptv = dependencies.iptvController;
  final streamCode = iptv.mode == IptvServiceMode.xtream;
  final lineHome = iptv.mode == IptvServiceMode.cotas && showCotasServiceTools;
  final streamHome = streamCode && !showCotasServiceTools;
  return showAccountSheet(
    context: context,
    dependencies: dependencies,
    profile: dependencies.sessionController.profile,
    onSignOut: onSignOut,
    showCotasServiceTools: showCotasServiceTools,
    limitedMenu: limitedMenu,
    disconnectAsButton: streamCode && !streamHome,
    lineHome: lineHome,
    streamHome: streamHome,
    onLeaveToSelector: lineHome
        ? iptv.leaveToSelector
        : streamHome
            ? iptv.leaveXtream
            : null,
    onDisconnectService: streamHome
        ? iptv.unlinkXtream
        : iptv.hasSavedLink
            ? () => iptv.disconnect()
            : null,
  );
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: CotasColors.brandBlue.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: CotasColors.brandBlueBright),
      ),
      title: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: CotasColors.onSurfaceVariant,
      ),
    );
  }
}

List<LinkedStreamCode> streamCodeLinks(AppDependencies dependencies) {
  return [
    for (final server in dependencies.iptvController.xtreamServers)
      LinkedStreamCode(
        id: server.id,
        title: server.title,
        detail: server.username.trim().isEmpty
            ? server.host
            : '${server.host} · ${server.username}',
      ),
  ];
}

String? accessLabelFor(AppDependencies dependencies) {
  return switch (dependencies.iptvController.mode) {
    IptvServiceMode.xtream => UiText.linkedByStreamCode,
    IptvServiceMode.cotas => UiText.linkedByLogin,
    IptvServiceMode.none => null,
  };
}
