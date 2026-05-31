import 'package:flutter_test/flutter_test.dart';
import 'package:app_polla/core/router/deep_link_handler.dart';

void main() {
  group('DeepLinkHandler', () {
    group('parseInvitationId', () {
      test('parses valid invitation deep link', () {
        final uri = Uri.parse('apppolla://invite/abc123');
        expect(DeepLinkHandler.parseInvitationId(uri), equals('abc123'));
      });

      test('parses invitation deep link with UUID', () {
        final uri = Uri.parse('apppolla://invite/550e8400-e29b-41d4-a716-446655440000');
        expect(
          DeepLinkHandler.parseInvitationId(uri),
          equals('550e8400-e29b-41d4-a716-446655440000'),
        );
      });

      test('returns null for wrong scheme', () {
        final uri = Uri.parse('https://invite/abc123');
        expect(DeepLinkHandler.parseInvitationId(uri), isNull);
      });

      test('returns null for wrong path', () {
        final uri = Uri.parse('apppolla://other/abc123');
        expect(DeepLinkHandler.parseInvitationId(uri), isNull);
      });

      test('returns null for empty invitation ID', () {
        final uri = Uri.parse('apppolla://invite/');
        expect(DeepLinkHandler.parseInvitationId(uri), isNull);
      });

      test('returns null for missing invitation ID', () {
        final uri = Uri.parse('apppolla://invite');
        expect(DeepLinkHandler.parseInvitationId(uri), isNull);
      });
    });

    group('createInvitationLink', () {
      test('creates valid deep link URI', () {
        final uri = DeepLinkHandler.createInvitationLink('abc123');
        expect(uri.scheme, equals('apppolla'));
        expect(uri.host, equals('invite'));
        expect(uri.path, equals('/abc123'));
      });

      test('round-trips with parseInvitationId', () {
        const id = 'test-invitation-id-42';
        final uri = DeepLinkHandler.createInvitationLink(id);
        expect(DeepLinkHandler.parseInvitationId(uri), equals(id));
      });
    });

    group('toRouterPath', () {
      test('converts valid invitation link to router path', () {
        final uri = Uri.parse('apppolla://invite/abc123');
        expect(DeepLinkHandler.toRouterPath(uri), equals('/invite/abc123'));
      });

      test('returns null for non-invitation deep link', () {
        final uri = Uri.parse('apppolla://other/abc123');
        expect(DeepLinkHandler.toRouterPath(uri), isNull);
      });
    });

    group('isAppDeepLink', () {
      test('returns true for apppolla scheme', () {
        final uri = Uri.parse('apppolla://invite/abc123');
        expect(DeepLinkHandler.isAppDeepLink(uri), isTrue);
      });

      test('returns false for other schemes', () {
        final uri = Uri.parse('https://example.com/invite/abc123');
        expect(DeepLinkHandler.isAppDeepLink(uri), isFalse);
      });
    });
  });
}
