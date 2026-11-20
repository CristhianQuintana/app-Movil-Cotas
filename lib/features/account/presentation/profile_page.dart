import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/account/application/devices_controller.dart';
import 'package:appcotasiptv/features/account/presentation/devices_page.dart';
import 'package:appcotasiptv/features/session/application/session_controller.dart';
import 'package:appcotasiptv/features/session/domain/user_profile.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.session,
    required this.devices,
    this.initialProfile,
    this.showServiceDetails = true,
    this.serviceUsername,
    this.streamLinks = const [],
    this.currentAccessLabel,
  });

  final SessionController session;
  final DevicesController devices;
  final UserProfile? initialProfile;
  final String? serviceUsername;
  final List<LinkedStreamCode> streamLinks;
  final String? currentAccessLabel;

  /// En STREAM CODE no se muestran vencimiento ni dispositivos.
  final bool showServiceDetails;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    if (_refreshing) {
      return;
    }
    setState(() => _refreshing = true);
    await Future.wait([
      widget.session.refreshProfile(),
      widget.devices.refresh(),
    ]);
    if (mounted) {
      setState(() => _refreshing = false);
    }
  }

  Future<void> _openDevices() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => DevicesPage(
          devices: widget.devices,
          streamLinks: widget.streamLinks,
          currentAccessLabel: widget.currentAccessLabel,
        ),
      ),
    );
  }

  static String _value(String? raw) {
    final text = raw?.trim();
    if (text == null || text.isEmpty) {
      return UiText.notAvailable;
    }
    return text;
  }

  static String _formatDate(DateTime? value) {
    if (value == null) {
      return UiText.notAvailable;
    }
    return DateFormat('dd/MM/yyyy HH:mm').format(value.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.session,
      builder: (context, _) {
        final profile = widget.session.profile ?? widget.initialProfile;
        final username = profile?.username ?? UiText.notAvailable;
        final display = _value(profile?.fullName);
        final initialSource =
            (profile?.fullName?.trim().isNotEmpty == true
                ? profile!.fullName!
                : username);
        final initial = initialSource == UiText.notAvailable ||
                initialSource.isEmpty
            ? 'C'
            : initialSource.substring(0, 1).toUpperCase();
        final status = profile == null
            ? UiText.notAvailable
            : profile.accountStatus == null
            ? UiText.notAvailable
            : profile.accountStatusLabel;
        final active = profile?.accountStatusLabel.toLowerCase().contains(
              'activ',
            ) ==
            true;
        final email = profile?.email ??
            (profile != null && profile.username.contains('@')
                ? profile.username
                : null);
        final photo = profile?.photoUrl?.trim();
        final hasPhoto = photo != null && photo.isNotEmpty;
        final lineUser = widget.serviceUsername?.trim();

        return Scaffold(
          key: const Key('profile-page'),
          backgroundColor: CotasColors.background,
          appBar: AppBar(
            title: Text(UiText.accountProfile),
            actions: [
              IconButton(
                key: const Key('profile-refresh'),
                tooltip: UiText.retry,
                onPressed: _refreshing ? null : _refresh,
                icon: _refreshing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      CotasColors.brandBlue.withValues(alpha: 0.35),
                      CotasColors.surfaceHigh,
                      CotasColors.surface,
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 42,
                      backgroundColor: CotasColors.brandBlue,
                      backgroundImage: hasPhoto ? NetworkImage(photo) : null,
                      child: hasPhoto
                          ? null
                          : Text(
                              initial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 30,
                              ),
                            ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      display == UiText.notAvailable ? username : display,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                      ),
                    ),
                    if (email != null && email.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        email,
                        key: const Key('profile-email'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: CotasColors.onSurfaceVariant,
                          fontSize: 14,
                        ),
                      ),
                    ],
                    if (widget.showServiceDetails) ...[
                      const SizedBox(height: 6),
                      Text(
                        UiText.profileHeroSubtitle,
                        style: const TextStyle(
                          color: CotasColors.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                    if (widget.showServiceDetails) ...[
                      const SizedBox(height: 14),
                      Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: (active
                                ? const Color(0xFF1DB954)
                                : CotasColors.onSurfaceVariant)
                            .withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          color: active
                              ? const Color(0xFF3DFF8A)
                              : CotasColors.onSurfaceVariant,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _ProfileMetric(
                icon: Icons.badge_outlined,
                label: UiText.iptvLineUser,
                value: lineUser == null || lineUser.isEmpty
                    ? UiText.notAvailable
                    : lineUser,
              ),
              const SizedBox(height: 10),
              _ProfileMetric(
                icon: Icons.mail_outline_rounded,
                label: UiText.accountLoginEmail,
                value: email == null || email.isEmpty
                    ? UiText.notAvailable
                    : email,
              ),
              const SizedBox(height: 10),
              _ProfileMetric(
                icon: Icons.person_outline_rounded,
                label: UiText.profileFullName,
                value: display,
              ),
              if (widget.showServiceDetails) ...[
                const SizedBox(height: 10),
                _ProfileMetric(
                  icon: Icons.event_outlined,
                  label: UiText.profileExpiry,
                  value: profile?.expiresAt == null
                      ? UiText.profileExpiryUnlimited
                      : _formatDate(profile!.expiresAt),
                  accent: CotasColors.brandBlueBright,
                ),
                const SizedBox(height: 10),
                _ConnectionsCard(
                  profile: profile,
                  onOpenDevices: _openDevices,
                ),
                const SizedBox(height: 18),
                _ProfileActionTile(
                  key: const Key('profile-my-devices'),
                  icon: Icons.devices_other_rounded,
                  label: UiText.myDevicesTitle,
                  onTap: _openDevices,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ProfileMetric extends StatelessWidget {
  const _ProfileMetric({
    required this.icon,
    required this.label,
    required this.value,
    this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: CotasColors.surfaceHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: CotasColors.brandBlue.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: CotasColors.brandBlueBright),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: CotasColors.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    color: accent ?? CotasColors.onSurface,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConnectionsCard extends StatelessWidget {
  const _ConnectionsCard({
    required this.profile,
    required this.onOpenDevices,
  });

  final UserProfile? profile;
  final VoidCallback onOpenDevices;

  @override
  Widget build(BuildContext context) {
    final usage = profile?.connectionsUsageLabel ?? UiText.notAvailable;
    final ratio = profile?.connectionsUsageRatio;
    final atLimit = profile?.isAtConnectionLimit == true;
    final remaining = profile?.remainingConnections;
    final accent = atLimit ? CotasColors.error : CotasColors.brandBlueBright;

    String detail = UiText.profileConnectedSessionsHint;
    if (atLimit) {
      detail = UiText.profileConnectionsFull;
    } else if (remaining != null) {
      detail =
          '$remaining ${UiText.profileConnectionsRemaining}. '
          '${UiText.profileConnectedSessionsHint}';
    }

    return Material(
      color: CotasColors.surfaceHigh,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: const Key('profile-connections'),
        onTap: onOpenDevices,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: atLimit
                  ? CotasColors.error.withValues(alpha: 0.45)
                  : Colors.white.withValues(alpha: 0.06),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.devices_rounded, color: accent),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          UiText.profileConnectedSessions,
                          style: const TextStyle(
                            color: CotasColors.onSurfaceVariant,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          usage,
                          style: TextStyle(
                            color: accent,
                            fontWeight: FontWeight.w900,
                            fontSize: 22,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: CotasColors.onSurfaceVariant,
                  ),
                ],
              ),
              if (ratio != null) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 9,
                    color: accent,
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                detail,
                style: TextStyle(
                  color: atLimit
                      ? CotasColors.error.withValues(alpha: 0.9)
                      : CotasColors.onSurfaceVariant,
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileActionTile extends StatelessWidget {
  const _ProfileActionTile({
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
    return Material(
      color: CotasColors.surfaceHigh,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: CotasColors.brandBlue.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: CotasColors.brandBlueBright),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: CotasColors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
