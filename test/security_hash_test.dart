import 'package:flutter_test/flutter_test.dart';
import 'package:mafqood/core/utils/security_hash.dart';
import 'package:mafqood/data/repositories/mafqood_repository.dart';

void main() {
  test('SecurityHash computes standard SHA-256 hex digest', () {
    expect(
      SecurityHash.sha256Hex('Youssef#123'),
      SecurityHash.defaultAdminPasscodeHash,
    );
    expect(
      SecurityHash.sha256Hex('abc'),
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
  });

  test('FakeMafqoodRepository verifies and updates admin passcode hash', () async {
    final repo = FakeMafqoodRepository();
    expect(await repo.verifyAdminPasscode('Youssef#123'), isTrue);
    expect(await repo.verifyAdminPasscode('wrongpass'), isFalse);

    await repo.updateAdminPasscode('NewAdmin#2026');
    expect(await repo.verifyAdminPasscode('Youssef#123'), isFalse);
    expect(await repo.verifyAdminPasscode('NewAdmin#2026'), isTrue);
  });
}
