import 'dart:convert';

import 'package:easyexchange_mobile/core/api/api_client.dart';
import 'package:easyexchange_mobile/core/api/token_storage.dart';
import 'package:easyexchange_mobile/core/theme/app_theme.dart';
import 'package:easyexchange_mobile/data/auth/auth_api.dart';
import 'package:easyexchange_mobile/features/auth/login_page.dart';
import 'package:easyexchange_mobile/features/auth/signup_page.dart';
import 'package:easyexchange_mobile/state/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Widget-level cover for the two screens standing between a user and the
/// app. They are the only place in the mobile client where a wrong-but-
/// plausible form can silently block sign-in, so the validation rules are
/// asserted rather than eyeballed.
Future<AuthState> _authState(MockClient client) async {
  SharedPreferences.setMockInitialValues({});
  final tokens = TokenStorage();
  await tokens.load();
  return AuthState(tokens: tokens, api: AuthApi(ApiClient(tokens: tokens, httpClient: client)));
}

Widget _host(AuthState auth, Widget child) {
  return ChangeNotifierProvider<AuthState>.value(
    value: auth,
    child: MaterialApp(theme: AppTheme.light(), home: child),
  );
}

/// A client that fails the test if the app ever calls it.
MockClient get _neverCalled => MockClient((request) async {
      fail('no request expected, got ${request.method} ${request.url}');
    });

/// Taps a button after scrolling it into view — the signup form is taller
/// than the default 800x600 test viewport, and a tap outside the viewport
/// hit-tests nothing and silently does nothing.
Future<void> _submit(WidgetTester tester, String label) async {
  final button = find.text(label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  group('login', () {
    testWidgets('rejects an empty form without calling the API', (tester) async {
      final auth = await _authState(_neverCalled);
      await tester.pumpWidget(_host(auth, const LoginPage()));

      await _submit(tester, 'Se connecter');

      expect(find.text('Un email est requis.'), findsOneWidget);
      expect(find.text('Un mot de passe est requis.'), findsOneWidget);
    });

    testWidgets('rejects a malformed email before the round-trip', (tester) async {
      final auth = await _authState(_neverCalled);
      await tester.pumpWidget(_host(auth, const LoginPage()));

      await tester.enterText(find.byType(TextFormField).first, 'pas-un-email');
      await tester.enterText(find.byType(TextFormField).last, 'motdepasse123');
      await _submit(tester, 'Se connecter');

      expect(find.text('Email invalide.'), findsOneWidget);
    });

    testWidgets('shows the API message when credentials are refused', (tester) async {
      final auth = await _authState(MockClient((_) async => http.Response(
            '{"detail":"Identifiants invalides."}',
            401,
            headers: {'content-type': 'application/json'},
          )));
      await tester.pumpWidget(_host(auth, const LoginPage()));

      await tester.enterText(find.byType(TextFormField).first, 'afi@easyexchange.tg');
      await tester.enterText(find.byType(TextFormField).last, 'mauvais');
      await _submit(tester, 'Se connecter');

      expect(find.text('Identifiants invalides.'), findsOneWidget);
      expect(auth.isAuthenticated, isFalse);
    });

    testWidgets('signs in and stores the token pair on success', (tester) async {
      final auth = await _authState(MockClient((_) async => http.Response(
            '{"access":"a.b.c","refresh":"d.e.f"}',
            200,
            headers: {'content-type': 'application/json'},
          )));
      await tester.pumpWidget(_host(auth, const LoginPage()));

      await tester.enterText(find.byType(TextFormField).first, 'afi@easyexchange.tg');
      await tester.enterText(find.byType(TextFormField).last, 'motdepasse123');
      await _submit(tester, 'Se connecter');

      expect(auth.isAuthenticated, isTrue);
      expect(auth.error, isNull);
    });
  });

  group('signup', () {
    testWidgets('enforces the backend @Size(min = 8) rule client-side', (tester) async {
      final auth = await _authState(_neverCalled);
      await tester.pumpWidget(_host(auth, const SignupPage()));

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Afi Koami');
      await tester.enterText(fields.at(1), 'afi@easyexchange.tg');
      await tester.enterText(fields.at(2), '+22890000000');
      await tester.enterText(fields.at(3), 'court');
      await _submit(tester, 'Créer mon compte');

      expect(find.text('Le mot de passe doit contenir au moins 8 caractères.'), findsOneWidget);
    });

    testWidgets('rejects a phone number that is too short', (tester) async {
      final auth = await _authState(_neverCalled);
      await tester.pumpWidget(_host(auth, const SignupPage()));

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Afi Koami');
      await tester.enterText(fields.at(1), 'afi@easyexchange.tg');
      await tester.enterText(fields.at(2), '123');
      await tester.enterText(fields.at(3), 'motdepasse123');
      await _submit(tester, 'Créer mon compte');

      expect(find.text('Numéro invalide.'), findsOneWidget);
    });

    testWidgets('surfaces a duplicate-account error from the API', (tester) async {
      final auth = await _authState(MockClient((_) async => http.Response(
            '{"detail":"Un compte existe déjà avec cet email."}',
            400,
            headers: {'content-type': 'application/json'},
          )));
      await tester.pumpWidget(_host(auth, const SignupPage()));

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Afi Koami');
      await tester.enterText(fields.at(1), 'afi@easyexchange.tg');
      await tester.enterText(fields.at(2), '+22890000000');
      await tester.enterText(fields.at(3), 'motdepasse123');
      await _submit(tester, 'Créer mon compte');

      expect(find.text('Un compte existe déjà avec cet email.'), findsOneWidget);
    });

    testWidgets('sends account_type=personal by default', (tester) async {
      final requests = <http.Request>[];
      final auth = await _authState(MockClient((request) async {
        requests.add(request);
        return http.Response(
          '{"user":{"id":1},"access":"a","refresh":"r"}',
          201,
          headers: {'content-type': 'application/json'},
        );
      }));
      await tester.pumpWidget(_host(auth, const SignupPage()));

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Afi Koami');
      await tester.enterText(fields.at(1), 'afi@easyexchange.tg');
      await tester.enterText(fields.at(2), '+22890000000');
      await tester.enterText(fields.at(3), 'motdepasse123');
      await _submit(tester, 'Créer mon compte');

      final body = jsonDecode(requests.single.body) as Map<String, dynamic>;
      expect(body['account_type'], 'personal');
      expect(body.containsKey('company_name'), isFalse);
    });

    testWidgets('switching to business sends account_type + company_name and requires a name', (tester) async {
      final requests = <http.Request>[];
      final auth = await _authState(MockClient((request) async {
        requests.add(request);
        return http.Response(
          '{"user":{"id":2},"access":"a","refresh":"r"}',
          201,
          headers: {'content-type': 'application/json'},
        );
      }));
      await tester.pumpWidget(_host(auth, const SignupPage()));

      await tester.tap(find.text('Entreprise'));
      await tester.pumpAndSettle();

      // The nom-entreprise field appears; leaving it empty must block submit.
      final fieldsAfter = find.byType(TextFormField);
      expect(fieldsAfter.evaluate().length, 5);
      await tester.enterText(fieldsAfter.at(1), 'Afi Koami'); // Nom du responsable
      await tester.enterText(fieldsAfter.at(2), 'ama@kapi.tg');
      await tester.enterText(fieldsAfter.at(3), '+22890000000');
      await tester.enterText(fieldsAfter.at(4), 'motdepasse123');
      await _submit(tester, 'Créer mon compte');
      expect(find.text("Le nom de l'entreprise est requis."), findsOneWidget);
      expect(requests, isEmpty);

      await tester.enterText(fieldsAfter.at(0), 'Kapi Consult SARL');
      await _submit(tester, 'Créer mon compte');

      final body = jsonDecode(requests.single.body) as Map<String, dynamic>;
      expect(body['account_type'], 'business');
      expect(body['company_name'], 'Kapi Consult SARL');
    });
  });

  group('delete account', () {
    testWidgets('clears the session on success', (tester) async {
      final auth = await _authState(MockClient((request) async {
        expect(request.method, 'DELETE');
        return http.Response('', 204);
      }));
      // Pretend we're signed in first.
      await auth.login(email: 'a@b.tg', password: 'ignored');

      final ok = await auth.deleteAccount(password: 'motdepasse123');
      expect(ok, isTrue);
      expect(auth.isAuthenticated, isFalse);
    });

    testWidgets('a wrong password surfaces the API message and keeps the session', (tester) async {
      final auth = await _authState(MockClient((request) async {
        if (request.method == 'DELETE') {
          return http.Response(
            '{"detail":"Mot de passe incorrect."}',
            400,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{"access":"a","refresh":"r"}', 200, headers: {'content-type': 'application/json'});
      }));
      await auth.login(email: 'a@b.tg', password: 'ignored');
      expect(auth.isAuthenticated, isTrue);

      final ok = await auth.deleteAccount(password: 'mauvais');
      expect(ok, isFalse);
      expect(auth.isAuthenticated, isTrue);
      expect(auth.error, 'Mot de passe incorrect.');
    });
  });

  group('layout', () {
    // A RenderFlex overflow throws inside a widget test, so simply pumping
    // each screen at real handset sizes is the assertion. 320 is the
    // narrowest phone worth supporting; 375 is the common case.
    for (final size in const [Size(320, 640), Size(375, 812), Size(414, 896)]) {
      testWidgets('login and signup fit $size without overflowing', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final auth = await _authState(_neverCalled);

        await tester.pumpWidget(_host(auth, const LoginPage()));
        await tester.pumpAndSettle();
        expect(find.text('Se connecter'), findsOneWidget);

        await tester.pumpWidget(_host(auth, const SignupPage()));
        await tester.pumpAndSettle();
        expect(find.text('Créer mon compte'), findsOneWidget);
      });
    }
  });
}
