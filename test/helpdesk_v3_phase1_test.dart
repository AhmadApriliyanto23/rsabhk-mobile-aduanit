import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/auth/session_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('AuthSession menyimpan roleId & isTeknisi untuk pemisahan peran v3', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(authSessionProvider.notifier).signIn(
          username: 'teknisi_01',
          displayName: 'Teknisi 01',
          isAdmin: false,
          userId: 7,
          roleId: 0,
          isTeknisi: 1,
        );

    final session = container.read(authSessionProvider);
    expect(session.roleId, 0);
    expect(session.isTeknisi, 1);
    expect(session.isTechnician, isTrue);
    expect(session.isAdmin, isFalse);

    final promoted = session.copyWith(roleId: 2, isTeknisi: 0);
    expect(promoted.roleId, 2);
    expect(promoted.isTechnician, isFalse);
    expect(promoted.userId, 7);
  });

  test('StoredSession mempertahankan role flags setelah JSON roundtrip', () {
    const stored = StoredSession(
      token: 'token-v3',
      username: 'teknisi_01',
      displayName: 'Teknisi 01',
      isAdmin: false,
      roleId: 0,
      isTeknisi: 1,
      isOnDuty: true,
    );

    final restored = StoredSession.fromJson(stored.toJson());
    expect(restored, isNotNull);
    expect(restored!.roleId, 0);
    expect(restored.isTeknisi, 1);
    expect(restored.isOnDuty, isTrue);
  });
}
