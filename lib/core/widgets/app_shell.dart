import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;
  @override
  Widget build(BuildContext context) => Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppNavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onSelected: (index) => navigationShell.goBranch(index,
              initialLocation: index == navigationShell.currentIndex)));
}

/// Shared on shell screens and the two pushed showcase destinations.
class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar(
      {super.key, required this.selectedIndex, this.onSelected});
  final int selectedIndex;
  final ValueChanged<int>? onSelected;
  static const paths = [
    '/generate',
    '/repurpose',
    '/calendar',
    '/history',
    '/settings'
  ];
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    const labels = ['Generate', 'Repurpose', 'Calendar', 'History', 'Settings'];
    const icons = [
      Icons.auto_awesome_outlined,
      Icons.autorenew_rounded,
      Icons.calendar_month_outlined,
      Icons.history_rounded,
      Icons.settings_outlined
    ];
    return DecoratedBox(
        decoration: BoxDecoration(
            border: Border(top: BorderSide(color: s.outlineVariant))),
        child: SafeArea(
            top: false,
            child: SizedBox(
                height: 64,
                child: Row(children: [
                  for (var i = 0; i < labels.length; i++)
                    Expanded(
                        child: Semantics(
                            selected: i == selectedIndex,
                            button: true,
                            label: labels[i],
                            child: InkWell(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  if (onSelected != null) {
                                    onSelected!(i);
                                  } else {
                                    context.go(paths[i]);
                                  }
                                },
                                child: ExcludeSemantics(
                                    child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                      Icon(icons[i],
                                          size: 23,
                                          color: i == selectedIndex
                                              ? s.primary
                                              : s.onSurfaceVariant),
                                      const SizedBox(height: 5),
                                      Text(labels[i],
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: 10,
                                              color: i == selectedIndex
                                                  ? s.primary
                                                  : s.onSurfaceVariant,
                                              fontWeight: i == selectedIndex
                                                  ? FontWeight.w700
                                                  : FontWeight.w500))
                                    ])))))
                ]))));
  }
}
