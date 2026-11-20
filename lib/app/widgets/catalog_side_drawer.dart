import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:flutter/material.dart';

final class CatalogDrawerDestination {
  const CatalogDrawerDestination({
    required this.key,
    required this.tab,
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final Key key;
  final BrowseTab tab;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Menú lateral izquierdo (sustituye la barra inferior).
class CatalogSideDrawer extends StatelessWidget {
  const CatalogSideDrawer({
    super.key,
    required this.currentTab,
    required this.onSelect,
    required this.destinations,
    required this.onSearch,
  });

  final BrowseTab currentTab;
  final ValueChanged<BrowseTab> onSelect;
  final List<CatalogDrawerDestination> destinations;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      key: const Key('catalog-side-drawer'),
      backgroundColor: CotasColors.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 16, 12),
              child: Row(
                children: [
                  Image.asset(
                    'assets/branding/logo_cotas.png',
                    height: 32,
                    errorBuilder: (_, _, _) => Text(
                      UiText.appName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0x22FFFFFF)),
            const SizedBox(height: 8),
            _ActionTile(
              tileKey: const Key('tab-search'),
              icon: Icons.search_rounded,
              label: UiText.tabSearch,
              selected: currentTab == BrowseTab.search,
              onTap: () {
                Navigator.of(context).maybePop();
                onSearch();
              },
            ),
            for (final destination in destinations)
              _ActionTile(
                tileKey: destination.key,
                icon: destination.tab == currentTab
                    ? destination.selectedIcon
                    : destination.icon,
                label: destination.label,
                selected: destination.tab == currentTab,
                onTap: () {
                  Navigator.of(context).maybePop();
                  onSelect(destination.tab);
                },
              ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.tileKey,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key tileKey;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: selected
            ? CotasColors.brandBlue.withValues(alpha: 0.22)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          key: tileKey,
          selected: selected,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          leading: Icon(
            icon,
            color: selected ? CotasColors.brandBlueBright : CotasColors.onSurface,
          ),
          title: Text(
            label,
            style: TextStyle(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? Colors.white : CotasColors.onSurface,
            ),
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
