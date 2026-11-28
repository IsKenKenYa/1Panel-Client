import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/services/passkey_service.dart';
import 'package:passkeys/types.dart';

void main() {
  group('PasskeyService.normalizeRegisterPublicKey', () {
    test('fills missing go-webauthn fields required by RegisterRequestType', () {
      // go-webauthn omits requireResidentKey, residentKey, and transports.
      final goWebAuthnPayload = <String, dynamic>{
        'challenge': 'Y2hhbGxlbmdl',
        'rp': <String, dynamic>{
          'id': 'panel.example.com',
          'name': '',
        },
        'user': <String, dynamic>{
          'id': 'dXNlci0x',
          'name': 'admin',
          'displayName': '',
        },
        'pubKeyCredParams': <Map<String, dynamic>>[
          <String, dynamic>{'type': 'public-key', 'alg': -7},
          <String, dynamic>{'type': 'public-key', 'alg': -257},
        ],
        'authenticatorSelection': <String, dynamic>{
          'userVerification': 'required',
        },
        'excludeCredentials': <Map<String, dynamic>>[
          <String, dynamic>{
            'type': 'public-key',
            'id': 'ZXhpc3Rpbmc',
          },
        ],
      };

      final normalized =
          PasskeyService.normalizeRegisterPublicKey(goWebAuthnPayload);
      final parsed = RegisterRequestType.fromJson(normalized);

      expect(parsed.relyingParty.id, 'panel.example.com');
      expect(parsed.relyingParty.name, 'panel.example.com');
      expect(parsed.user.name, 'admin');
      expect(parsed.user.displayName, 'admin');
      expect(parsed.authSelectionType?.userVerification, 'required');
      expect(parsed.authSelectionType?.requireResidentKey, isFalse);
      expect(parsed.authSelectionType?.residentKey, 'preferred');
      expect(parsed.excludeCredentials, hasLength(1));
      expect(parsed.excludeCredentials.first.id, 'ZXhpc3Rpbmc');
      expect(parsed.excludeCredentials.first.transports, isEmpty);
    });
  });

  group('PasskeyService RP association', () {
    test('blocks Apple platforms unless domain is explicitly associated', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final defaultService = PasskeyService();
      expect(
        defaultService.hasRelyingPartyAssociation('https://panel.example.com'),
        isFalse,
      );

      final associatedService = PasskeyService(
        associatedAppleDomains: const <String>['example.com'],
      );
      expect(
        associatedService.hasRelyingPartyAssociation('https://panel.example.com'),
        isTrue,
      );
    });

    test('blocks Android native origin and non-standard Windows HTTPS ports', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final service = PasskeyService();
      expect(
        service.hasRelyingPartyAssociation('https://panel.example.com'),
        isFalse,
      );

      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(
        service.hasRelyingPartyAssociation('https://panel.example.com'),
        isTrue,
      );
      expect(
        service.hasRelyingPartyAssociation('https://panel.example.com:443'),
        isTrue,
      );
      expect(
        service.hasRelyingPartyAssociation('https://panel.example.com:20196'),
        isFalse,
      );
      expect(
        service.hasRelyingPartyAssociation('http://panel.example.com'),
        isFalse,
      );
    });
  });
}
