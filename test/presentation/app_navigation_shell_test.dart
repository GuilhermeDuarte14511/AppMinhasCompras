import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lista_compras_material/src/presentation/app_navigation_shell.dart';

void main() {
  testWidgets('AppNavigationShell renders 5 destinations on mobile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    int selectedTab = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => AppNavigationShell(
            selectedIndex: selectedTab,
            onSelected: (index) {
              setState(() => selectedTab = index);
            },
            onSettings: () {
              setState(() => selectedTab = 4);
            },
            pages: const [
              Text('Page 0: Início'),
              Text('Page 1: Listas'),
              Text('Page 2: Catálogo'),
              Text('Page 3: Despensa'),
              Text('Page 4: Mais'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Início'), findsOneWidget);
    expect(find.text('Listas'), findsOneWidget);
    expect(find.text('Catálogo'), findsOneWidget);
    expect(find.text('Despensa'), findsOneWidget);
    expect(find.text('Mais'), findsOneWidget);

    expect(find.text('Page 0: Início'), findsOneWidget);

    // Tap on "Mais" destination
    await tester.tap(find.text('Mais'));
    await tester.pumpAndSettle();

    expect(selectedTab, equals(4));
    expect(find.text('Page 4: Mais'), findsOneWidget);
  });

  testWidgets('AppNavigationShell renders 5 destinations on desktop', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    int selectedTab = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => AppNavigationShell(
            selectedIndex: selectedTab,
            onSelected: (index) {
              setState(() => selectedTab = index);
            },
            onSettings: () {
              setState(() => selectedTab = 4);
            },
            pages: const [
              Text('Page 0: Início'),
              Text('Page 1: Listas'),
              Text('Page 2: Catálogo'),
              Text('Page 3: Despensa'),
              Text('Page 4: Mais'),
            ],
          ),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('desktop_navigation')), findsOneWidget);
    expect(find.text('Mais'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('app_tab_4')));
    await tester.pumpAndSettle();

    expect(selectedTab, equals(4));
    expect(find.text('Page 4: Mais'), findsOneWidget);
  });
}
