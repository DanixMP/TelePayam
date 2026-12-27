import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/network/api_exception.dart';
import 'package:university_messenger/features/auth/domain/account.dart';

Future<void> saveMyProfile(
  WidgetRef ref, {
  String path = '/users/me',
  String method = 'PATCH',
  Map<String, dynamic>? changes,
}) async {
  final auth = ref.read(authControllerProvider);
  final client = ref.read(apiClientProvider);
  final response = await client.dio.request<Map<String, dynamic>>(
    path,
    data: changes,
    options: Options(method: method),
  );
  final data = response.data!;
  if (changes != null) {
    for (final key in const [
      'banner_media_id',
      'banner_preset',
      'banner_pixels',
    ]) {
      if (changes.containsKey(key) &&
          (!data.containsKey(key) || data[key] != changes[key])) {
        throw const ApiException(
          'banner_not_saved',
          'Profile banner was not saved',
        );
      }
    }
  }
  await auth.applyProfile(Account.fromJson(data));
}

final peerProfileProvider = FutureProvider.autoDispose
    .family<PeerProfile, String>((ref, conversationId) async {
      ref.watch(
        authControllerProvider.select((auth) => auth.state.account?.id),
      );
      final response = await ref
          .watch(apiClientProvider)
          .get('/conversations/$conversationId/peer-profile');
      return PeerProfile.fromJson(response.data!);
    });

class PeerProfile {
  PeerProfile.fromJson(Map<String, dynamic> json)
    : avatarId = json['avatar_id'] as String?,
      bannerMediaId = json['banner_media_id'] as String?,
      bannerPreset = json['banner_preset'] as String?,
      bannerPixels = json['banner_pixels'] as String?,
      photoIds = List.unmodifiable(
        (json['profile_photo_ids'] as List?)?.whereType<String>() ?? const [],
      ),
      birthday = switch (json['birthday']) {
        {'month': final int month, 'day': final int day} => DateTime(
          2000,
          month,
          day,
        ),
        _ => null,
      },
      isOnline = json['is_online'] == true,
      lastSeen = DateTime.tryParse(json['last_seen'] as String? ?? '');

  final String? avatarId;
  final String? bannerMediaId;
  final String? bannerPreset;
  final String? bannerPixels;
  final List<String> photoIds;
  final DateTime? birthday;
  final bool isOnline;
  final DateTime? lastSeen;
}
