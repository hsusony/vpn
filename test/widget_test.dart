import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vpn/main.dart';
import 'package:vpn/src/providers/vpn_provider.dart';

const _hint = 'Tap Settings ⚙️ to add VPN Config first';
const _config = '[Interface]\nPrivateKey = test-key';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('starts disconnected and asks for a config', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('DISCONNECTED'), findsOneWidget);
    expect(find.text(_hint), findsOneWidget);
  });

  testWidgets('connecting without a config shows an error', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.byIcon(Icons.power_settings_new));
    await tester.pumpAndSettle();

    expect(find.text('ERROR'), findsOneWidget);
    expect(find.text('No Config Found'), findsOneWidget);
  });

  testWidgets('saving a config in settings removes the hint', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), _config);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text(_hint), findsNothing);
  });

  test('the saved config is not stored as plain text', () async {
    final provider = VpnProvider();
    await provider.saveConfig(_config);

    final stored = (await SharedPreferences.getInstance()).getString('vpn_config');
    expect(stored, isNotNull);
    expect(stored, isNot(contains('PrivateKey')));
    expect(provider.hasConfig, isTrue);
  });

  test('the saved config is restored after a restart', () async {
    await VpnProvider().saveConfig(_config);

    final restarted = VpnProvider();
    await restarted.loaded;
    expect(restarted.config, _config);
  });

  test('an unreadable config counts as missing', () async {
    SharedPreferences.setMockInitialValues({'vpn_config': 'bm90LXJlYWRhYmxl'});

    final provider = VpnProvider();
    await provider.loaded;
    expect(provider.hasConfig, isFalse);
  });

  test('an old plain text config still loads', () async {
    SharedPreferences.setMockInitialValues({'vpn_config': _config});

    final provider = VpnProvider();
    await provider.loaded;
    expect(provider.config, _config);
  });
}
