import 'package:flutter/foundation.dart';

/// Handles deep link parsing for the app_polla invitation scheme.
///
/// Deep link format: `apppolla://invite/{invitationId}`
///
/// This handler parses incoming URIs and extracts the invitation ID
/// so the router can navigate to the invitation acceptance screen.
class DeepLinkHandler {
  /// The custom URL scheme used for deep links.
  static const String scheme = 'apppolla';

  /// The host/path segment for invitation links.
  static const String invitePath = 'invite';

  /// Parses a deep link URI and returns the invitation ID if valid.
  ///
  /// Returns `null` if the URI does not match the expected invitation
  /// deep link format.
  ///
  /// Examples:
  /// - `apppolla://invite/abc123` → returns `abc123`
  /// - `apppolla://invite/` → returns `null` (empty ID)
  /// - `apppolla://other/abc123` → returns `null` (wrong path)
  /// - `https://example.com/invite/abc123` → returns `null` (wrong scheme)
  static String? parseInvitationId(Uri uri) {
    // Validate scheme
    if (uri.scheme != scheme) {
      return null;
    }

    // The URI structure for custom schemes:
    // apppolla://invite/abc123
    //   scheme: apppolla
    //   host: invite
    //   pathSegments: [abc123]
    //
    // OR it could be parsed as:
    //   scheme: apppolla
    //   path: //invite/abc123
    //   pathSegments: ['', '', 'invite', 'abc123']

    // Handle the case where host is 'invite' and path contains the ID
    if (uri.host == invitePath && uri.pathSegments.isNotEmpty) {
      final id = uri.pathSegments.first;
      return id.isNotEmpty ? id : null;
    }

    // Handle the case where the full path includes /invite/{id}
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.length >= 2 && segments[0] == invitePath) {
      final id = segments[1];
      return id.isNotEmpty ? id : null;
    }

    // Handle single segment after host (host is invite, no path segments)
    // e.g., apppolla://invite/some-uuid-here
    if (uri.host == invitePath) {
      final path = uri.path;
      if (path.startsWith('/') && path.length > 1) {
        final id = path.substring(1);
        return id.isNotEmpty ? id : null;
      }
    }

    return null;
  }

  /// Converts an invitation ID into a deep link URI.
  ///
  /// Returns a URI in the format: `apppolla://invite/{invitationId}`
  static Uri createInvitationLink(String invitationId) {
    return Uri(
      scheme: scheme,
      host: invitePath,
      path: '/$invitationId',
    );
  }

  /// Converts a deep link URI to the corresponding router path.
  ///
  /// This is used by go_router to map incoming deep links to
  /// internal route paths.
  ///
  /// Returns `null` if the URI is not a recognized deep link.
  static String? toRouterPath(Uri uri) {
    final invitationId = parseInvitationId(uri);
    if (invitationId != null) {
      return '/invite/$invitationId';
    }
    return null;
  }

  /// Checks whether a URI is a valid app_polla deep link.
  static bool isAppDeepLink(Uri uri) {
    return uri.scheme == scheme;
  }

  /// Logs deep link information for debugging purposes.
  @visibleForTesting
  static Map<String, String?> debugParseUri(Uri uri) {
    return {
      'scheme': uri.scheme,
      'host': uri.host,
      'path': uri.path,
      'pathSegments': uri.pathSegments.join(', '),
      'parsedInvitationId': parseInvitationId(uri),
    };
  }
}
