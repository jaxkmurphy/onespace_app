import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onespace_app/l10n/app_localizations.dart';
import 'package:onespace_app/login_screen.dart';

Widget _loginApp({Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: const LoginScreen(),
  );
}

Finder _textFieldWithLabel(String label) {
  return find.byWidgetPredicate(
    (widget) => widget is TextField && widget.decoration?.labelText == label,
    description: 'TextField labelled $label',
  );
}

void main() {
  testWidgets('login screen shows BunúsNua branding and admin form', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_loginApp());
    await tester.pumpAndSettle();

    expect(find.text('BunúsNua'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Classroom'), findsOneWidget);
    expect(_textFieldWithLabel('Admin Email'), findsOneWidget);
    expect(_textFieldWithLabel('Password'), findsOneWidget);

    final logo = tester.widget<Image>(find.byType(Image));
    expect(
      (logo.image as AssetImage).assetName,
      'assets/branding/bunusnua_symbol.png',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('classroom tab reveals classroom login fields', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_loginApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Classroom'));
    await tester.pumpAndSettle();

    expect(_textFieldWithLabel('School Code'), findsOneWidget);
    expect(_textFieldWithLabel('Classroom Code'), findsOneWidget);
    expect(_textFieldWithLabel('Classroom PIN'), findsOneWidget);
    expect(find.text('Enter Classroom'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Irish login copy loads with BunúsNua branding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_loginApp(locale: const Locale('ga')));
    await tester.pumpAndSettle();

    expect(find.text('BunúsNua'), findsOneWidget);
    expect(find.text('Riarthóir'), findsOneWidget);
    expect(find.text('Seomra Ranga'), findsOneWidget);
    expect(_textFieldWithLabel('Ríomhphost an Riarthóra'), findsOneWidget);
    expect(_textFieldWithLabel('Focal Faire'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login screen fits an iPad-sized viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 1366);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_loginApp());
    await tester.pumpAndSettle();

    expect(find.text('BunúsNua'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
