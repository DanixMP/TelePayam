import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/main_shell.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/config/app_config.dart';
import 'package:university_messenger/features/television/television_screen.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/admin/admin_screen.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/auth/presentation/auth_controller.dart';
import 'package:university_messenger/features/calls/calls_feature.dart';
import 'package:university_messenger/features/chats/presentation/archived_chats_screen.dart';
import 'package:university_messenger/features/chats/presentation/chat_list_pane.dart';
import 'package:university_messenger/features/chats/presentation/chat_search_screen.dart';
import 'package:university_messenger/features/chats/presentation/home_screen.dart';
import 'package:university_messenger/features/communities/communities.dart';
import 'package:university_messenger/features/onboarding/presentation/otp_screen.dart';
import 'package:university_messenger/features/onboarding/presentation/phone_screen.dart';
import 'package:university_messenger/features/onboarding/presentation/splash_screen.dart';
import 'package:university_messenger/features/people/directory_screen.dart';
import 'package:university_messenger/features/people/profile_screen.dart';
import 'package:university_messenger/features/people/shared_media_api.dart';
import 'package:university_messenger/features/people/shared_media_screen.dart';
import 'package:university_messenger/features/registration/presentation/blocked_screen.dart';
import 'package:university_messenger/features/registration/presentation/pending_screen.dart';
import 'package:university_messenger/features/registration/presentation/professor_profile_screen.dart';
import 'package:university_messenger/features/registration/presentation/registration_review_screen.dart';
import 'package:university_messenger/features/registration/presentation/rejected_screen.dart';
import 'package:university_messenger/features/registration/presentation/student_profile_screen.dart';
import 'package:university_messenger/features/reports/reports.dart';
import 'package:university_messenger/features/services/services.dart';
import 'package:university_messenger/features/settings/appearance_screen.dart';
import 'package:university_messenger/features/settings/chat_background_screen.dart';
import 'package:university_messenger/features/settings/experiments_screen.dart';
import 'package:university_messenger/features/settings/media_data_screen.dart';
import 'package:university_messenger/features/settings/privacy_screen.dart';
import 'package:university_messenger/features/settings/settings_screen.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.read(authControllerProvider);
  final settings = ref.read(settingsControllerProvider);
  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: auth,
    redirect: (context, state) => _redirect(auth.state, state.uri.path),
    errorBuilder: (context, _) => Scaffold(
      appBar: IslandAppBar(title: Text(context.l10n.pageNotFound)),
      body: Center(
        child: shadcn.GhostButton(
          onPressed: () => context.go('/phone'),
          child: Text(context.l10n.continueLabel),
        ),
      ),
    ),
    routes: [
      // Authentication and account-state screens are full-screen flows
      // without the messenger bottom navigation.
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/welcome', redirect: (_, _) => '/phone'),
      GoRoute(path: '/phone', builder: (_, _) => const PhoneScreen()),
      GoRoute(path: '/otp', builder: (_, _) => const OtpScreen()),
      GoRoute(path: AdminScreen.path, builder: (_, _) => const AdminScreen()),
      GoRoute(
        path: '/register/student',
        builder: (_, _) => const StudentProfileScreen(),
      ),
      GoRoute(
        path: '/register/professor',
        builder: (_, _) => const ProfessorProfileScreen(),
      ),
      GoRoute(
        path: '/register/student/review',
        builder: (_, _) =>
            const RegistrationReviewScreen(role: UserRole.student),
      ),
      GoRoute(
        path: '/register/professor/review',
        builder: (_, _) =>
            const RegistrationReviewScreen(role: UserRole.professor),
      ),
      GoRoute(path: '/pending', builder: (_, _) => const PendingScreen()),
      GoRoute(path: '/rejected', builder: (_, _) => const RejectedScreen()),
      GoRoute(path: '/blocked', builder: (_, _) => const BlockedScreen()),
      ShellRoute(
        builder: (context, state, child) {
          // Settings and Contacts can also be pushed from the navigation menu.
          final topMatch = GoRouter.of(context)
              .routerDelegate
              .currentConfiguration
              .last;
          return MainShell(
            navigationPath: topMatch is ImperativeRouteMatch
                ? null
                : state.uri.path,
            isCallScreen: switch (topMatch.matchedLocation) {
              CallRoutes.active ||
              CallRoutes.incoming ||
              CallRoutes.outgoing => true,
              _ => false,
            },
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const HomeScreen(),
            routes: [
              GoRoute(
                path: 'chat/:conversationId',
                builder: (_, state) => HomeScreen(
                  selectedConversationId:
                      state.pathParameters['conversationId'],
                  initialMessageId: state.uri.queryParameters['message'],
                  initialCategory: ChatCategory.values.asNameMap()[state.extra],
                ),
                routes: [
                  GoRoute(
                    path: 'profile',
                    name: PeerProfileScreen.routeName,
                    builder: (_, state) => PeerProfileScreen(
                      conversationId: state.pathParameters['conversationId']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'media',
                        name: SharedMediaScreen.routeName,
                        builder: (_, state) => SharedMediaScreen(
                          conversationId:
                              state.pathParameters['conversationId']!,
                          initialKind: SharedMediaKind.fromId(
                            state.uri.queryParameters['kind'],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          if (AppConfig.tvSample)
            GoRoute(
              path: TelevisionScreen.path,
              builder: (_, _) => const TelevisionScreen(),
            ),
          GoRoute(
            path: SettingsScreen.path,
            builder: (_, _) => const SettingsScreen(),
            routes: [
              GoRoute(
                path: AppearanceScreen.segment,
                builder: (_, _) => const AppearanceScreen(),
                routes: [
                  GoRoute(
                    path: ChatBackgroundScreen.segment,
                    builder: (_, _) => const ChatBackgroundScreen(),
                  ),
                ],
              ),
              GoRoute(
                path: ExperimentsScreen.segment,
                builder: (_, _) => const ExperimentsScreen(),
              ),
              GoRoute(
                path: PrivacyScreen.segment,
                builder: (_, _) => const PrivacyScreen(),
              ),
              GoRoute(
                path: MediaDataScreen.segment,
                builder: (_, _) => const MediaDataScreen(),
              ),
            ],
          ),
          GoRoute(
            path: ProfileScreen.path,
            builder: (_, _) => const ProfileScreen(),
          ),
          GoRoute(
            path: '/home/search',
            builder: (_, _) => const ChatSearchScreen(),
          ),
          GoRoute(
            path: ArchivedChatsScreen.path,
            builder: (_, _) => const ArchivedChatsScreen(),
          ),
          GoRoute(
            path: '/home/find',
            builder: (context, state) => DirectoryScreen(
              initialQuery: state.uri.queryParameters['q'] ?? '',
            ),
          ),
          GoRoute(
            path: '/home/communities',
            builder: (context, _) => CommunityDiscoverScreen(
              onOpenConversation: (id) => context.go('/home/chat/$id'),
            ),
          ),
          GoRoute(
            path: '/home/communities/create',
            builder: (_, state) => CommunityCreateScreen(
              initialKind: state.uri.queryParameters['kind'] == 'group'
                  ? CommunityCreationKind.group
                  : CommunityCreationKind.channel,
            ),
          ),
          GoRoute(
            path: '/home/communities/:conversationId',
            builder: (context, state) => CommunityInfoScreen(
              conversationId: state.pathParameters['conversationId']!,
              onOpenConversation: (id) => context.go('/home/chat/$id'),
            ),
          ),
          GoRoute(
            path: MyReportsScreen.path,
            builder: (_, _) => const MyReportsScreen(),
          ),
          GoRoute(
            path: ModeratorQueueScreen.path,
            builder: (_, _) => const ModeratorQueueScreen(),
          ),
          ...ServiceRoutes.routes,
          GoRoute(
            path: CallRoutes.history,
            name: CallRoutes.historyName,
            builder: (_, _) => const CallHistoryScreen(),
          ),
          GoRoute(
            path: CallRoutes.outgoing,
            name: CallRoutes.outgoingName,
            builder: (_, state) => OutgoingCallScreen(
              conversationId: state.uri.queryParameters['conversationId'] ?? '',
              kind: CallKind.fromJson(state.uri.queryParameters['kind']),
              peerName: state.uri.queryParameters['peerName'],
            ),
          ),
          GoRoute(
            path: CallRoutes.incoming,
            name: CallRoutes.incomingName,
            builder: (_, state) => IncomingCallScreen(
              callId: state.uri.queryParameters['callId'],
              peerName: state.uri.queryParameters['peerName'],
            ),
          ),
          GoRoute(
            path: CallRoutes.active,
            name: CallRoutes.activeName,
            builder: (_, state) => ActiveCallScreen(
              peerName: state.uri.queryParameters['peerName'],
            ),
          ),
        ],
      ),
    ],
  );
  ref.listen(
    settingsControllerProvider.select(
      (settings) => settings.introductionSeen != null,
    ),
    (_, _) => router.refresh(),
  );
  ref.listen(authControllerProvider.select((auth) => auth.state.stage), (
    _,
    stage,
  ) {
    // Sessions from before the tour was added still belong to returning users.
    if (stage == AuthFlowStage.authenticated ||
        stage == AuthFlowStage.codeRequested ||
        (stage == AuthFlowStage.signedOut &&
            auth.state.errorCode == 'session_expired')) {
      settings.markIntroductionSeen();
    }
  });
  ref.onDispose(router.dispose);
  return router;
});

String? _redirect(AuthState auth, String path) {
  if (path == SettingsScreen.path ||
      path == AppearanceScreen.path ||
      path == ChatBackgroundScreen.path ||
      path == ExperimentsScreen.path) {
    return null;
  }
  switch (auth.stage) {
    case AuthFlowStage.booting:
      return path == '/splash' ? null : '/splash';
    case AuthFlowStage.signedOut:
      return path == '/phone' ? null : '/phone';
    case AuthFlowStage.codeRequested:
      return path == '/otp' ? null : '/otp';
    case AuthFlowStage.authenticated:
      break;
  }

  final account = auth.account;
  if (account == null) return '/splash';
  switch (account.status) {
    case AccountStatus.pendingProfile:
      final prefix = switch (account.role) {
        UserRole.professor => '/register/professor',
        UserRole.student => '/register/student',
        _ => '/blocked',
      };
      return path.startsWith(prefix) ? null : prefix;
    case AccountStatus.pendingApproval:
      return path == '/pending' ? null : '/pending';
    case AccountStatus.rejected:
      final prefix = switch (account.role) {
        UserRole.professor => '/register/professor',
        UserRole.student => '/register/student',
        _ => '/blocked',
      };
      if (path == '/rejected' || path.startsWith(prefix)) {
        return null;
      }
      return '/rejected';
    case AccountStatus.suspended:
    case AccountStatus.banned:
      return path == '/blocked' ? null : '/blocked';
    case AccountStatus.active:
      if (path == PrivacyScreen.path || path == MediaDataScreen.path) {
        return null;
      }
      if (path == AdminScreen.path && !account.role.isAdmin) return '/home';
      if (path == '/home/find' && !account.role.canChat) return '/home';
      if (path.startsWith(ModeratorQueueScreen.path) &&
          account.role != UserRole.moderator) {
        return '/home';
      }
      if ((path == ServiceRoutes.root ||
              path.startsWith('${ServiceRoutes.root}/')) &&
          !account.role.canUseUniversityServices) {
        return '/home';
      }
      if (path.startsWith('/home')) return null;
      return account.role.isAdmin ? AdminScreen.path : '/home';
  }
}
