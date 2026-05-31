import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/home/presentation/pages/home_page.dart';
import '../../features/competition/presentation/bloc/competition_bloc.dart';
import '../../features/competition/presentation/pages/competition_list_page.dart';
import '../../features/competition/presentation/pages/competition_detail_page.dart';
import '../../features/competition/presentation/pages/create_polla_page.dart';
import '../../features/competition/presentation/pages/polla_detail_page.dart';
import '../../features/match/presentation/pages/match_detail_page.dart';
import '../../features/match/presentation/pages/match_list_page.dart';
import '../../features/prediction/presentation/pages/prediction_form_page.dart';

/// Route path constants for the application.
abstract class AppRoutes {
  static const String home = '/';
  static const String competitions = '/competitions';
  static const String competitionDetail = '/competitions/:competitionId';
  static const String createPolla = '/create-polla';
  static const String matches = '/matches/:phaseId';
  static const String matchDetail = '/matches/:phaseId/match/:matchId';
  static const String pollaDetail = '/polla/:pollaId';
  static const String predictionForm = '/polla/:pollaId/prediction/:matchId';
  static const String chat = '/polla/:pollaId/chat';
  static const String ranking = '/polla/:pollaId/ranking';
  static const String settings = '/settings';
  static const String invitationAccept = '/invite/:invitationId';
}

/// Configures the application router with go_router.
///
/// Supports deep linking for invitations via the scheme:
///   apppolla://invite/{invitationId}
///
/// Redirect logic ensures unauthenticated users are sent to a login
/// screen (placeholder until auth module is implemented).
class AppRouter {
  AppRouter({
    this.isAuthenticated = false,
  });

  /// Whether the current user is authenticated.
  /// This will be connected to the auth state in a later task.
  bool isAuthenticated;

  /// The GoRouter instance configured with all application routes.
  late final GoRouter router = GoRouter(
    initialLocation: AppRoutes.home,
    debugLogDiagnostics: true,
    redirect: _globalRedirect,
    routes: _routes,
  );

  /// Global redirect logic.
  ///
  /// Redirects unauthenticated users to the home page when they try
  /// to access protected routes. The invitation deep link is allowed
  /// through so the invitation acceptance flow can handle auth checks.
  String? _globalRedirect(BuildContext context, GoRouterState state) {
    final isGoingToInvite = state.uri.path.startsWith('/invite/');

    // Allow unauthenticated users to access the invitation route
    // (the invitation acceptance screen will handle auth prompts).
    if (!isAuthenticated && isGoingToInvite) {
      return null;
    }

    // For now, allow all navigation. Auth redirect will be fully
    // implemented when the auth module is created.
    return null;
  }

  /// All application routes.
  List<RouteBase> get _routes => [
        GoRoute(
          path: AppRoutes.home,
          name: 'home',
          builder: (context, state) => const HomePage(),
        ),
        GoRoute(
          path: AppRoutes.competitions,
          name: 'competitions',
          builder: (context, state) => const CompetitionListPage(),
        ),
        GoRoute(
          path: AppRoutes.competitionDetail,
          name: 'competitionDetail',
          builder: (context, state) {
            final competitionId = state.pathParameters['competitionId']!;
            final pollaId = state.uri.queryParameters['pollaId'];
            return CompetitionDetailPage(
              competitionId: competitionId,
              pollaId: pollaId,
            );
          },
        ),
        GoRoute(
          path: AppRoutes.createPolla,
          name: 'createPolla',
          builder: (context, state) {
            final competitionState = context.read<CompetitionBloc>().state;
            if (competitionState is CompetitionsLoaded) {
              return CreatePollaPage(
                adminId: 'guest-admin',
                competitions: competitionState.competitions,
              );
            }
            if (competitionState is CompetitionInitial) {
              context.read<CompetitionBloc>().add(const LoadCompetitions());
            }
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.matches,
          name: 'matches',
          builder: (context, state) {
            final phaseId = state.pathParameters['phaseId']!;
            final pollaId = state.uri.queryParameters['pollaId'];
            return MatchListPage(phaseId: phaseId, pollaId: pollaId);
          },
        ),
        GoRoute(
          path: AppRoutes.matchDetail,
          name: 'matchDetail',
          builder: (context, state) {
            final matchId = state.pathParameters['matchId']!;
            final pollaId = state.uri.queryParameters['pollaId'];
            return MatchDetailPage(
              matchId: matchId,
              pollaId: pollaId,
            );
          },
        ),
        GoRoute(
          path: AppRoutes.pollaDetail,
          name: 'pollaDetail',
          builder: (context, state) {
            final pollaId = state.pathParameters['pollaId']!;
            return PollaDetailPage(pollaId: pollaId);
          },
        ),
        GoRoute(
          path: AppRoutes.predictionForm,
          name: 'predictionForm',
          builder: (context, state) {
            final pollaId = state.pathParameters['pollaId']!;
            final matchId = state.pathParameters['matchId']!;
            return PredictionFormPage(
              pollaId: pollaId,
              matchId: matchId,
            );
          },
        ),
        GoRoute(
          path: AppRoutes.chat,
          name: 'chat',
          builder: (context, state) {
            final pollaId = state.pathParameters['pollaId']!;
            return _PlaceholderPage(title: 'Chat: $pollaId');
          },
        ),
        GoRoute(
          path: AppRoutes.ranking,
          name: 'ranking',
          builder: (context, state) {
            final pollaId = state.pathParameters['pollaId']!;
            return _PlaceholderPage(title: 'Ranking: $pollaId');
          },
        ),
        GoRoute(
          path: AppRoutes.settings,
          name: 'settings',
          builder: (context, state) =>
              const _PlaceholderPage(title: 'Settings'),
        ),
        // Deep link route for invitation acceptance.
        // Handles: apppolla://invite/{invitationId}
        GoRoute(
          path: '/invite/:invitationId',
          name: 'invitationAccept',
          builder: (context, state) {
            final invitationId = state.pathParameters['invitationId']!;
            return _InvitationAcceptPage(invitationId: invitationId);
          },
        ),
      ];
}

/// Placeholder page used until real feature pages are implemented.
class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text(title)),
    );
  }
}

/// Invitation acceptance page.
///
/// This page is navigated to when a user opens a deep link with the
/// scheme `apppolla://invite/{invitationId}`. It will be replaced
/// with the full invitation acceptance UI in a later task.
class _InvitationAcceptPage extends StatelessWidget {
  const _InvitationAcceptPage({required this.invitationId});

  final String invitationId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Accept Invitation')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.mail_outline, size: 64),
            const SizedBox(height: 16),
            Text(
              'Invitation: $invitationId',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text('Processing invitation...'),
          ],
        ),
      ),
    );
  }
}
