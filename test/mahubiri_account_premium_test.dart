import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/screens/mahubiri_account_form.dart';
import 'package:jifunzebiblia/services/mahubiri_account_service.dart';

class FakeAccountService extends MahubiriAccountService {
  int registrations = 0;
  int resends = 0;
  int resets = 0;
  bool failResend = false;

  @override
  Future<void> register(
    String name,
    String email,
    String password, {
    required bool adultConfirmed,
    required bool privacyAcknowledged,
  }) async {
    expect(adultConfirmed && privacyAcknowledged, isTrue);
    registrations++;
  }

  @override
  Future<void> resend(String email) async {
    resends++;
    if (failResend) throw const AccountException('Jaribu tena.');
  }

  @override
  Future<void> forgot(String email) async {
    resets++;
  }
}

Future<void> enter(WidgetTester tester, String label, String text) async {
  final field = find.byKey(ValueKey(label));
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test(
    'Cooldown normalizes email, expires at 60 seconds, separates purposes',
    () {
      var now = DateTime(2026, 12, 30);
      final cooldown = MahubiriCodeCooldown(now: () => now);
      cooldown.start(' Mike@example.com ', reset: false);
      expect(cooldown.remaining('mike@example.com', reset: false), 60);
      expect(cooldown.remaining('mike@example.com', reset: true), 0);
      expect(cooldown.remaining('other@example.com', reset: false), 0);
      now = now.add(const Duration(seconds: 59));
      expect(cooldown.remaining('mike@example.com', reset: false), 1);
      now = now.add(const Duration(seconds: 1));
      expect(cooldown.remaining('mike@example.com', reset: false), 0);
    },
  );

  testWidgets(
    'Register starts cooldown, resend works inline without password',
    (tester) async {
      var now = DateTime(2026, 12, 30);
      final cooldown = MahubiriCodeCooldown(now: () => now);
      final service = FakeAccountService();
      await tester.pumpWidget(
        MaterialApp(
          home: MahubiriAccountForm(
            mode: AccountMode.register,
            service: service,
            cooldown: cooldown,
          ),
        ),
      );
      await enter(tester, 'Jina kamili', 'Test User');
      await enter(tester, 'Barua pepe', 'test@example.com');
      await enter(tester, 'Nenosiri', 'Strong-password-2026');
      await enter(tester, 'Rudia nenosiri', 'Strong-password-2026');
      // Dismiss the keyboard so it cannot cover the submit button.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final submit = find.widgetWithText(FilledButton, 'Fungua akaunti');
      await tester.ensureVisible(submit);
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      await tapVisible(tester, find.byKey(const ValueKey('registrationAdult')));
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('registrationPrivacy')),
      );
      expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
      await tapVisible(tester, submit);
      expect(service.registrations, 1);
      expect(find.text('Msimbo wa tarakimu 5'), findsOneWidget);
      final disabled = find.widgetWithText(
        TextButton,
        'Tuma msimbo tena baada ya 01:00',
      );
      expect(tester.widget<TextButton>(disabled).onPressed, isNull);
      expect(service.resends, 0);
      now = now.add(const Duration(seconds: 60));
      await tester.pump(const Duration(seconds: 1));
      final resend = find.widgetWithText(TextButton, 'Tuma msimbo tena');
      await tapVisible(tester, resend);
      expect(service.resends, 1);
      expect(tester.widget<TextButton>(disabled).onPressed, isNull);
      expect(find.text('Msimbo wa tarakimu 5'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Failed resend permits retry and displays an error', (
    tester,
  ) async {
    final service = FakeAccountService()..failResend = true;
    await tester.pumpWidget(
      MaterialApp(
        home: MahubiriAccountForm(
          mode: AccountMode.verify,
          initialEmail: 'test@example.com',
          service: service,
          cooldown: MahubiriCodeCooldown(),
        ),
      ),
    );
    final resend = find.widgetWithText(TextButton, 'Tuma msimbo tena');
    await tapVisible(tester, resend);
    expect(service.resends, 1);
    expect(find.text('Jaribu tena.'), findsOneWidget);
    expect(tester.widget<TextButton>(resend).onPressed, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Reset resend uses the reset endpoint', (tester) async {
    final service = FakeAccountService();
    await tester.pumpWidget(
      MaterialApp(
        home: MahubiriAccountForm(
          mode: AccountMode.reset,
          initialEmail: 'test@example.com',
          service: service,
          cooldown: MahubiriCodeCooldown(),
        ),
      ),
    );
    await tapVisible(
      tester,
      find.widgetWithText(TextButton, 'Tuma msimbo tena'),
    );
    expect(service.resets, 1);
    expect(service.resends, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Login and register remain scrollable at large text size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final mode in [AccountMode.login, AccountMode.register]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(mode),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.5)),
            child: child!,
          ),
          home: MahubiriAccountForm(mode: mode, service: FakeAccountService()),
        ),
      );
      await tester.pumpAndSettle();
      final action = find.widgetWithText(
        FilledButton,
        mode == AccountMode.login ? 'Ingia' : 'Fungua akaunti',
      );
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
