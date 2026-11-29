import 'dart:io';

import 'package:budget_buddy/services/account_service.dart';
import 'package:budget_buddy/services/db.dart';
import 'package:budget_buddy/services/demo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('bb_public_demo');
    Hive.init(dir.path);
    for (final name in ['transactions', 'budgets', 'badges', 'holdings', 'recurring', 'goals', 'splits', 'settings']) {
      await Hive.openBox(name);
    }
    AccountService.current.value = null;
    AccountService.debugToken = null;
  });

  tearDown(() async {
    AccountService.current.value = null;
    AccountService.debugToken = null;
    await Hive.deleteFromDisk();
    dir.deleteSync(recursive: true);
  });

  test('public credentials are the ones shown on the sign-in screen', () {
    expect(AccountService.publicDemoEmail, 'demo@ahead.app');
    expect(AccountService.publicDemoPassword, 'ahead-demo');
    expect(AccountService.isPublicDemoLogin('  Demo@Ahead.app ', 'ahead-demo'), isTrue);
    expect(AccountService.isPublicDemoLogin('demo@ahead.app', 'wrong'), isFalse);
    expect(AccountService.isPublicDemoLogin('other@ahead.app', 'ahead-demo'), isFalse);
  });

  test('public demo signs in locally with sample data and survives a restart', () async {
    final account = await AccountService.login(
      email: AccountService.publicDemoEmail,
      password: AccountService.publicDemoPassword,
    );

    expect(account.email, AccountService.publicDemoEmail);
    expect(AccountService.current.value?.id, account.id);
    expect(AccountService.isPublicDemo, isTrue);
    expect(AccountService.token, isNull);
    expect(DemoData.active, isTrue);
    expect(DB.getTx(), isNotEmpty);
    expect(DB.getHoldings(), isNotEmpty);
    expect(Hive.box('settings').get('vaultLoadFailed'), isNull);

    AccountService.current.value = null;
    await AccountService.restore();

    expect(AccountService.current.value?.email, AccountService.publicDemoEmail);
    expect(AccountService.token, isNull);
    expect(DB.getTx(), isNotEmpty);

    await AccountService.logout();
    expect(AccountService.current.value, isNull);
    expect(AccountService.isPublicDemo, isFalse);
    expect(DB.getTx(), isEmpty);
  });
}
