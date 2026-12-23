import 'package:flutter/material.dart';

/// Keeps the five workspaces alive while their real routes remain unchanged.
class AppNavigationShell extends StatelessWidget {
  const AppNavigationShell({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.onSettings,
    required this.pages,
    this.statusAction,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onSettings;
  final List<Widget> pages;
  final Widget? statusAction;

  static const labels = ['Início', 'Listas', 'Catálogo', 'Despensa', 'Mais'];
  static const icons = [
    Icons.home_outlined,
    Icons.checklist_rounded,
    Icons.inventory_2_outlined,
    Icons.shopping_basket_outlined,
    Icons.more_horiz_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return PopScope(
      canPop: selectedIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && selectedIndex != 0) onSelected(0);
      },
      child: Scaffold(
        body: Column(
          children: [
            if (wide)
              Material(
                key: const ValueKey('desktop_navigation'),
                color: theme.scaffoldBackgroundColor,
                child: SafeArea(
                  bottom: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1128),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.menu_book_outlined,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Minhas Compras',
                              style: theme.textTheme.titleLarge,
                            ),
                            const Spacer(),
                            for (var index = 0; index < labels.length; index++)
                              TextButton(
                                key: ValueKey('app_tab_$index'),
                                onPressed: () => onSelected(index),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(80, 48),
                                  foregroundColor: selectedIndex == index
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurfaceVariant,
                                  textStyle: TextStyle(
                                    fontWeight: selectedIndex == index
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                                child: Text(labels[index]),
                              ),
                            const SizedBox(width: 16),
                            ?statusAction,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: IndexedStack(index: selectedIndex, children: pages),
            ),
          ],
        ),
        bottomNavigationBar: wide
            ? null
            : DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: .6,
                      ),
                    ),
                  ),
                ),
                child: NavigationBarTheme(
                  data: NavigationBarThemeData(
                    labelTextStyle: WidgetStateProperty.resolveWith(
                      (states) => TextStyle(
                        fontSize: 12,
                        fontFamily: 'MercadoPublicSans',
                        fontWeight: states.contains(WidgetState.selected)
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: states.contains(WidgetState.selected)
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    iconTheme: WidgetStateProperty.resolveWith(
                      (states) => IconThemeData(
                        size: 23,
                        color: states.contains(WidgetState.selected)
                            ? theme.colorScheme.onSecondaryContainer
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  child: NavigationBar(
                    elevation: 0,
                    backgroundColor: theme.colorScheme.surfaceContainerLowest,
                    indicatorColor: theme.colorScheme.secondaryContainer,
                    labelBehavior:
                        NavigationDestinationLabelBehavior.alwaysShow,
                    selectedIndex: selectedIndex,
                    onDestinationSelected: onSelected,
                    destinations: [
                      for (var index = 0; index < labels.length; index++)
                        NavigationDestination(
                          key: ValueKey('app_tab_$index'),
                          icon: Icon(icons[index]),
                          label: labels[index],
                        ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
