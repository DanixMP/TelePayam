import 'package:university_messenger/features/auth/data/demo_auth_repository.dart';
import 'package:university_messenger/features/auth/domain/account.dart';

class ActiveAccountRepository extends DemoAuthRepository {
  ActiveAccountRepository(this.role, {this.avatarId});

  static const accountId = 'demo-user';

  final UserRole role;
  final String? avatarId;

  @override
  Future<Account> getMe(String accessToken) async => Account(
    id: accountId,
    phone: '+989121234599',
    firstName: 'Mina',
    lastName: 'Karimi',
    avatarId: avatarId,
    role: role,
    status: AccountStatus.active,
    createdAt: DateTime.utc(2025),
  );
}
