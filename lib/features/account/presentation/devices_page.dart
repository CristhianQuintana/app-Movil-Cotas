import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/app/widgets/top_banner.dart';
import 'package:appcotasiptv/features/account/application/devices_controller.dart';
import 'package:appcotasiptv/features/account/domain/linked_device.dart';
import 'package:appcotasiptv/features/account/presentation/device_filters_sheet.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Conexión STREAM CODE guardada en este aparato. No incluye la contraseña.
class LinkedStreamCode {
  const LinkedStreamCode({
    required this.id,
    required this.title,
    required this.detail,
  });

  final String id;
  final String title;
  final String detail;
}

class DevicesPage extends StatefulWidget {
  const DevicesPage({
    super.key,
    required this.devices,
    this.streamLinks = const [],
    this.currentAccessLabel,
  });

  final DevicesController devices;
  final List<LinkedStreamCode> streamLinks;

  /// Método con el que este aparato entró: LOGIN o STREAM CODE.
  final String? currentAccessLabel;

  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: widget.devices.filters.query);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.devices.refresh(detectRemovals: true);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openFilters() async {
    final next = await showDeviceFiltersSheet(
      context,
      initial: widget.devices.filters,
    );
    if (next != null && mounted) {
      widget.devices.setFilters(
        next.copyWith(query: _search.text.trim()),
      );
    }
  }

  Future<void> _revoke(LinkedDevice device) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(UiText.myDevicesRevokeConfirmTitle),
        content: Text(UiText.myDevicesRevokeConfirmBody(device.deviceName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(UiText.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(UiText.myDevicesRevoke),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final ok = await widget.devices.revoke(device);
    if (!mounted) {
      return;
    }
    showTopBanner(
      context,
      message: ok
          ? UiText.myDevicesRevoked
          : (widget.devices.message ?? UiText.myDevicesRevoke),
      kind: ok ? TopBannerKind.success : TopBannerKind.error,
    );
  }

  static String _formatDate(DateTime? value) {
    if (value == null) {
      return UiText.notAvailable;
    }
    return DateFormat('dd/MM/yyyy HH:mm').format(value.toLocal());
  }

  static String _relativeSeen(DateTime? value) {
    if (value == null) {
      return UiText.notAvailable;
    }
    final local = value.toLocal();
    final diff = DateTime.now().difference(local);
    if (diff.inMinutes < 2) {
      return 'Ahora';
    }
    if (diff.inMinutes < 60) {
      return 'Hace ${diff.inMinutes} min';
    }
    if (diff.inHours < 24) {
      return 'Hace ${diff.inHours} h';
    }
    if (diff.inDays < 7) {
      return 'Hace ${diff.inDays} d';
    }
    return _formatDate(value);
  }

  List<LinkedStreamCode> _visibleStreams(String query) {
    final term = query.trim().toLowerCase();
    if (term.isEmpty) {
      return widget.streamLinks;
    }
    return widget.streamLinks
        .where(
          (item) =>
              item.title.toLowerCase().contains(term) ||
              item.detail.toLowerCase().contains(term),
        )
        .toList();
  }

  String? _accessText(LinkedDevice device) {
    final code = device.current
        ? (device.access ?? _localAccessCode)
        : device.access;
    return switch (code) {
      'stream' => UiText.linkedByStreamCode,
      'login' => UiText.linkedByLogin,
      _ => device.current ? widget.currentAccessLabel : null,
    };
  }

  String? get _localAccessCode {
    final label = widget.currentAccessLabel;
    if (label == UiText.linkedByStreamCode) {
      return 'stream';
    }
    if (label == UiText.linkedByLogin) {
      return 'login';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.devices,
      builder: (context, _) {
        final devices = widget.devices;
        final loading = devices.phase == DevicesPhase.loading;
        final current = devices.filteredCurrent;
        final others = devices.filteredOthers;
        final hasAny = devices.items.isNotEmpty;
        final streams = _visibleStreams(devices.filters.query);
        final filteredEmpty =
            !loading && hasAny && current == null && others.isEmpty && streams.isEmpty;
        final ratio = (devices.used != null &&
                devices.limit != null &&
                devices.limit! > 0)
            ? (devices.used! / devices.limit!).clamp(0.0, 1.0)
            : null;
        final atLimit = devices.isAtLimit;
        final accent = atLimit ? CotasColors.error : CotasColors.brandBlueBright;
        final filterCount = devices.filters.activeCount;

        return Scaffold(
          key: const Key('devices-page'),
          backgroundColor: CotasColors.background,
          appBar: AppBar(
            title: Text(UiText.myDevicesTitle),
            actions: [
              IconButton(
                tooltip: UiText.retry,
                onPressed: loading
                    ? null
                    : () => devices.refresh(detectRemovals: true),
                icon: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () => devices.refresh(detectRemovals: true),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                _QuotaHero(
                  usageLabel: devices.usageLabel,
                  ratio: ratio,
                  accent: accent,
                  atLimit: atLimit,
                  slotsLeft: devices.slotsLeft,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('devices-search'),
                        controller: _search,
                        onChanged: (value) {
                          devices.setFilters(
                            devices.filters.copyWith(query: value),
                          );
                        },
                        decoration: InputDecoration(
                          hintText: UiText.myDevicesSearchHint,
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: CotasColors.surfaceHigh,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Material(
                      color: CotasColors.surfaceHigh,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        key: const Key('devices-filters-button'),
                        onTap: _openFilters,
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          width: 52,
                          height: 52,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Icon(
                                Icons.tune_rounded,
                                color: filterCount > 0
                                    ? CotasColors.brandBlueBright
                                    : CotasColors.onSurfaceVariant,
                              ),
                              if (filterCount > 0)
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    width: 16,
                                    height: 16,
                                    alignment: Alignment.center,
                                    decoration: const BoxDecoration(
                                      color: CotasColors.secondary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '$filterCount',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (devices.message != null) ...[
                  const SizedBox(height: 12),
                  _TransientBanner(
                    message: devices.message!,
                    onDismiss: devices.clearMessage,
                  ),
                ],
                if (!loading && !hasAny && streams.isEmpty) ...[
                  const SizedBox(height: 48),
                  Icon(
                    Icons.devices_other_rounded,
                    size: 48,
                    color: CotasColors.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    UiText.myDevicesEmpty,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: CotasColors.onSurfaceVariant,
                    ),
                  ),
                ],
                if (filteredEmpty) ...[
                  const SizedBox(height: 36),
                  Text(
                    UiText.myDevicesNoFilterResults,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: CotasColors.onSurfaceVariant,
                    ),
                  ),
                ],
                if (current != null || others.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  _SectionLabel(UiText.myDevicesLinked),
                  const SizedBox(height: 10),
                  if (current != null)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: others.isEmpty ? 0 : 10,
                      ),
                      child: _DeviceCard(
                        device: current,
                        revoking: false,
                        relativeSeen: _relativeSeen(current.lastSeenAt),
                        registered: _formatDate(current.createdAt),
                        accessLabel: _accessText(current),
                        onRevoke: null,
                      ),
                    ),
                  ...others.map((device) {
                    final revoking =
                        devices.approvingDeviceId == device.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _DeviceCard(
                        device: device,
                        revoking: revoking,
                        relativeSeen: _relativeSeen(device.lastSeenAt),
                        registered: _formatDate(device.createdAt),
                        accessLabel: _accessText(device),
                        onRevoke: () => _revoke(device),
                      ),
                    );
                  }),
                ],
                if (streams.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  _SectionLabel(UiText.iptvStreamCodeTitle),
                  const SizedBox(height: 10),
                  ...streams.map(
                    (link) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _StreamLinkCard(link: link),
                    ),
                  ),
                ],
                if (!hasAny && loading) ...[
                  const SizedBox(height: 48),
                  const Center(child: CircularProgressIndicator()),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QuotaHero extends StatelessWidget {
  const _QuotaHero({
    required this.usageLabel,
    required this.ratio,
    required this.accent,
    required this.atLimit,
    required this.slotsLeft,
  });

  final String usageLabel;
  final double? ratio;
  final Color accent;
  final bool atLimit;
  final int? slotsLeft;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.28),
            CotasColors.surfaceHigh,
            CotasColors.surface,
          ],
        ),
        border: Border.all(
          color: atLimit
              ? CotasColors.error.withValues(alpha: 0.45)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.devices_rounded, color: accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      UiText.myDevicesQuota,
                      style: const TextStyle(
                        color: CotasColors.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      usageLabel,
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w900,
                        fontSize: 28,
                        height: 1.05,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (ratio != null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                color: accent,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            atLimit
                ? UiText.myDevicesAtLimit
                : (slotsLeft == null
                      ? UiText.myDevicesQuotaHint
                      : UiText.myDevicesSlotsLeft(slotsLeft!)),
            style: TextStyle(
              color: atLimit
                  ? CotasColors.error.withValues(alpha: 0.95)
                  : CotasColors.onSurfaceVariant,
              fontSize: 12.5,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransientBanner extends StatelessWidget {
  const _TransientBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CotasColors.error.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded, color: CotasColors.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: CotasColors.error,
                  fontSize: 13,
                  height: 1.3,
                ),
              ),
            ),
            IconButton(
              onPressed: onDismiss,
              icon: const Icon(Icons.close_rounded, size: 18),
              color: CotasColors.error,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: const TextStyle(
        color: CotasColors.onSurfaceVariant,
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.8,
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.revoking,
    required this.relativeSeen,
    required this.registered,
    required this.accessLabel,
    required this.onRevoke,
  });

  final LinkedDevice device;
  final bool revoking;
  final String relativeSeen;
  final String registered;
  final String? accessLabel;
  final VoidCallback? onRevoke;

  IconData get _icon {
    switch (device.platform.toUpperCase()) {
      case 'TV':
        return Icons.tv_rounded;
      case 'IOS':
        return Icons.phone_iphone_rounded;
      case 'WEB':
        return Icons.laptop_mac_rounded;
      default:
        return Icons.smartphone_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = device.isActive;
    return Container(
      key: Key('device-item-${device.id}'),
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
      decoration: BoxDecoration(
        color: CotasColors.surfaceHigh,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: device.current
              ? CotasColors.brandBlue.withValues(alpha: 0.5)
              : Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: CotasColors.brandBlue.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_icon, color: CotasColors.brandBlueBright),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.deviceName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      device.platformLabel,
                      style: const TextStyle(
                        color: CotasColors.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                    if (accessLabel != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        accessLabel!,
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: (active
                          ? const Color(0xFF1DB954)
                          : CotasColors.onSurfaceVariant)
                      .withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  active
                      ? UiText.myDevicesActive
                      : UiText.myDevicesInactive,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: active
                        ? const Color(0xFF3DFF8A)
                        : CotasColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetaChip(
                  icon: Icons.schedule_rounded,
                  label: '${UiText.myDevicesLastSeen}: $relativeSeen',
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _MetaChip(
            icon: Icons.event_available_rounded,
            label: '${UiText.myDevicesRegistered}: $registered',
          ),
          if (onRevoke != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: Key('device-revoke-${device.id}'),
                onPressed: revoking ? null : onRevoke,
                icon: revoking
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.logout_rounded, size: 18),
                label: Text(UiText.myDevicesRevoke),
                style: OutlinedButton.styleFrom(
                  foregroundColor: CotasColors.error,
                  side: BorderSide(
                    color: CotasColors.error.withValues(alpha: 0.45),
                  ),
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StreamLinkCard extends StatelessWidget {
  const _StreamLinkCard({required this.link});

  final LinkedStreamCode link;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: Key('stream-link-${link.id}'),
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
      decoration: BoxDecoration(
        color: CotasColors.surfaceHigh,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: CotasColors.brandBlue.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.dns_rounded, color: CotasColors.brandBlueBright),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  link.title,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                if (link.detail.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    link.detail,
                    style: const TextStyle(
                      color: CotasColors.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ],
                const SizedBox(height: 3),
                Text(
                  UiText.linkedByStreamCode,
                  style: const TextStyle(
                    color: CotasColors.brandBlueBright,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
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

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: CotasColors.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: CotasColors.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}
