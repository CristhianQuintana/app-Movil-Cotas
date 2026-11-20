import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/account/domain/device_filters.dart';
import 'package:flutter/material.dart';

Future<DeviceFilters?> showDeviceFiltersSheet(
  BuildContext context, {
  required DeviceFilters initial,
}) {
  return showModalBottomSheet<DeviceFilters>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black54,
    builder: (context) => _DeviceFiltersSheet(initial: initial),
  );
}

class _DeviceFiltersSheet extends StatefulWidget {
  const _DeviceFiltersSheet({required this.initial});

  final DeviceFilters initial;

  @override
  State<_DeviceFiltersSheet> createState() => _DeviceFiltersSheetState();
}

class _DeviceFiltersSheetState extends State<_DeviceFiltersSheet> {
  late DeviceFilters _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        key: const Key('device-filters-sheet'),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        decoration: const BoxDecoration(
          color: CotasColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 8, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            UiText.myDevicesFilters,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 20,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            UiText.myDevicesFiltersSubtitle,
                            style: const TextStyle(
                              color: CotasColors.onSurfaceVariant,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _draft = const DeviceFilters(
                          query: '', // keep query from parent
                        ).copyWith(query: widget.initial.query);
                      }),
                      child: Text(UiText.myDevicesFiltersClear),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 16 + bottom),
                  children: [
                    _SectionCard(
                      title: UiText.myDevicesFilterPlatform,
                      child: GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.05,
                        children: [
                          for (final value in DevicePlatformFilter.values)
                            _PlatformTile(
                              icon: _platformIcon(value),
                              label: _platformLabel(value),
                              selected: _draft.platform == value,
                              onTap: () => setState(() {
                                _draft = _draft.copyWith(platform: value);
                              }),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SectionCard(
                      title: UiText.myDevicesFilterStatus,
                      child: _SegmentedThree(
                        labels: [
                          UiText.myDevicesFilterAll,
                          UiText.myDevicesActive,
                          UiText.myDevicesInactive,
                        ],
                        index: switch (_draft.status) {
                          DeviceStatusFilter.all => 0,
                          DeviceStatusFilter.active => 1,
                          DeviceStatusFilter.inactive => 2,
                        },
                        onChanged: (i) => setState(() {
                          _draft = _draft.copyWith(
                            status: switch (i) {
                              1 => DeviceStatusFilter.active,
                              2 => DeviceStatusFilter.inactive,
                              _ => DeviceStatusFilter.all,
                            },
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SectionCard(
                      title: UiText.myDevicesFilterLastSeen,
                      child: Column(
                        children: [
                          for (final value in DeviceTimeFilter.values)
                            _RadioRow(
                              label: _timeLabel(value),
                              selected: _draft.lastSeen == value,
                              onTap: () => setState(() {
                                _draft = _draft.copyWith(lastSeen: value);
                              }),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SectionCard(
                      title: UiText.myDevicesFilterRegistered,
                      child: Column(
                        children: [
                          for (final value in DeviceTimeFilter.values)
                            _RadioRow(
                              label: _timeLabel(value),
                              selected: _draft.registered == value,
                              onTap: () => setState(() {
                                _draft = _draft.copyWith(registered: value);
                              }),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SectionCard(
                      title: UiText.myDevicesFilterSort,
                      child: DropdownButtonFormField<DeviceSort>(
                        key: const Key('device-filter-sort'),
                        initialValue: _draft.sort,
                        dropdownColor: CotasColors.surfaceHigh,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: CotasColors.surfaceHigh,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        items: [
                          for (final value in DeviceSort.values)
                            DropdownMenuItem(
                              value: value,
                              child: Text(_sortLabel(value)),
                            ),
                        ],
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }
                          setState(() {
                            _draft = _draft.copyWith(sort: value);
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const Key('device-filters-apply'),
                      onPressed: () => Navigator.pop(
                        context,
                        _draft.copyWith(query: widget.initial.query),
                      ),
                      child: Text(UiText.myDevicesFiltersApply),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _platformIcon(DevicePlatformFilter value) {
    return switch (value) {
      DevicePlatformFilter.all => Icons.apps_rounded,
      DevicePlatformFilter.tv => Icons.tv_rounded,
      DevicePlatformFilter.android => Icons.android_rounded,
      DevicePlatformFilter.ios => Icons.phone_iphone_rounded,
      DevicePlatformFilter.web => Icons.laptop_mac_rounded,
      DevicePlatformFilter.other => Icons.devices_other_rounded,
    };
  }

  String _platformLabel(DevicePlatformFilter value) {
    return switch (value) {
      DevicePlatformFilter.all => UiText.myDevicesFilterAll,
      DevicePlatformFilter.tv => 'TV',
      DevicePlatformFilter.android => 'Android',
      DevicePlatformFilter.ios => 'iOS',
      DevicePlatformFilter.web => 'Web',
      DevicePlatformFilter.other => UiText.myDevicesFilterOther,
    };
  }

  String _timeLabel(DeviceTimeFilter value) {
    return switch (value) {
      DeviceTimeFilter.any => UiText.myDevicesFilterAll,
      DeviceTimeFilter.hour => UiText.myDevicesFilterHour,
      DeviceTimeFilter.day => UiText.myDevicesFilterDay,
      DeviceTimeFilter.week => UiText.myDevicesFilterWeek,
      DeviceTimeFilter.month => UiText.myDevicesFilterMonth,
      DeviceTimeFilter.older => UiText.myDevicesFilterOlder,
    };
  }

  String _sortLabel(DeviceSort value) {
    return switch (value) {
      DeviceSort.name => UiText.myDevicesSortName,
      DeviceSort.lastSeen => UiText.myDevicesSortLastSeen,
      DeviceSort.registered => UiText.myDevicesSortRegistered,
    };
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: CotasColors.surfaceHigh,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: CotasColors.onSurfaceVariant,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _PlatformTile extends StatelessWidget {
  const _PlatformTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? CotasColors.brandBlue.withValues(alpha: 0.22)
          : CotasColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? CotasColors.brandBlueBright.withValues(alpha: 0.7)
                  : Colors.white.withValues(alpha: 0.08),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: selected
                    ? CotasColors.brandBlueBright
                    : CotasColors.onSurfaceVariant,
                size: 26,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? CotasColors.brandBlueBright
                      : CotasColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentedThree extends StatelessWidget {
  const _SegmentedThree({
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: CotasColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Material(
                color: index == i
                    ? CotasColors.brandBlue.withValues(alpha: 0.3)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
                child: InkWell(
                  onTap: () => onChanged(i),
                  borderRadius: BorderRadius.circular(11),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: index == i
                            ? CotasColors.brandBlueBright
                            : CotasColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RadioRow extends StatelessWidget {
  const _RadioRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? CotasColors.brandBlueBright
                      : CotasColors.onSurfaceVariant,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: CotasColors.brandBlueBright,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? CotasColors.onSurface
                      : CotasColors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
