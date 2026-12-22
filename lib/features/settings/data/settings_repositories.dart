import 'package:flutter/foundation.dart' show kReleaseMode, visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/platform/web_auth.dart';
// Re-exports `UserPreferences` alongside the Settings entities.
import '../../contest/domain/shoutout_words.dart';
import '../../profile/domain/public_profile_words.dart';
import '../domain/settings_repository.dart';
import 'package:dio/dio.dart';
import '../../../core/consent/notice.dart';
import '../../../core/network/failure.dart';

/// Dio-backed [SettingsRepository].
///
/// [DioClient] unwraps the mobile API's `{data, error, meta}` envelope at its
/// parse seam, so on success `response.data` is already the inner object.
class ApiSettingsRepository implements SettingsRepository {
  const ApiSettingsRepository(this._client, this._webAuth);

  final DioClient _client;
  final WebAuthService _webAuth;

  /// The custom scheme the LinkedIn hand-off returns on.
  ///
  /// The server's `redirect_uri` is the https bridge
  /// (`/api/linkedin/mobile-callback`), which forwards `code`/`state` to
  /// `plexaverse://oauth/linkedin`. That scheme is registered natively, so the
  /// OS hands control back to the app even when LinkedIn's 2FA has bounced the
  /// user into the LinkedIn app mid-flow.
  static const String _callbackScheme = 'plexaverse';

  @override
  Future<bool> setAutoPostEnabled(bool enabled) async {
    final response = await _client.patch<Map<String, dynamic>>(
      ApiPaths.userAutoPostToggle,
      data: <String, dynamic>{'enabled': enabled},
    );
    return (response.data?['autoPostEnabled'] as bool?) ?? enabled;
  }

  @override
  Future<AccountSnapshot> fetchAccount() async {
    try {
      final response = await _client.get<Map<String, dynamic>>(ApiPaths.me);
      final Map<String, dynamic>? data = response.data;
      if (data == null) throw const SettingsUnavailable();
      return AccountSnapshot.fromJson(data);
    } on SettingsUnavailable {
      rethrow;
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<List<LinkedinAccount>> fetchLinkedinAccounts() async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        ApiPaths.linkedInAccounts,
      );
      final List<dynamic>? raw = response.data?['accounts'] as List<dynamic>?;
      if (raw == null) return const <LinkedinAccount>[];
      return raw
          .cast<Map<String, dynamic>>()
          .map(LinkedinAccount.fromJson)
          .toList(growable: false);
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<ConnectOutcome> connectLinkedin({required String type}) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiPaths.linkedInAuthUrl,
        data: <String, dynamic>{'type': type},
      );
      final String? authUrl = response.data?['authUrl'] as String?;
      if (authUrl == null || authUrl.isEmpty) return const ConnectFailed();

      final WebAuthResult result = await _webAuth.authenticate(
        url: authUrl,
        callbackUrlScheme: _callbackScheme,
      );

      switch (result) {
        case WebAuthCancelled():
          return const ConnectCancelled();
        case WebAuthFailure():
          return const ConnectFailed();
        case WebAuthSuccess(:final String callbackUrl):
          final String? code = Uri.parse(callbackUrl).queryParameters['code'];
          // No code on an otherwise-successful redirect means the user backed
          // out at LinkedIn's own consent screen, which is a cancel, not a
          // failure — an error banner there would blame the app for the user's
          // decision.
          if (code == null || code.isEmpty) return const ConnectCancelled();
          await _client.post<Map<String, dynamic>>(
            ApiPaths.linkedInExchange,
            data: <String, dynamic>{'code': code, 'type': type},
          );
          return const ConnectSucceeded();
      }
    } on Object {
      return const ConnectFailed();
    }
  }

  @override
  Future<ConnectOutcome> connectSlack() =>
      _browserConnect(ApiPaths.slackAuthUrl, ApiPaths.slackExchange);

  @override
  Future<ConnectOutcome> connectCalendar() => _browserConnect(
    ApiPaths.googleCalendarAuthUrl,
    ApiPaths.googleCalendarExchange,
  );

  /// The browser hand-off, shared by Slack and Calendar.
  ///
  /// One implementation rather than three: LinkedIn's differs only in that
  /// it carries a `type`, and every extra copy of this dance is another
  /// place to forget that a redirect WITHOUT a code is the user backing out
  /// at the provider's own consent screen — a cancel, not a failure. An
  /// error banner there blames the app for the user's decision.
  Future<ConnectOutcome> _browserConnect(
    String authUrlPath,
    String exchangePath,
  ) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(authUrlPath);
      final String? authUrl = response.data?['authUrl'] as String?;
      if (authUrl == null || authUrl.isEmpty) return const ConnectFailed();

      final WebAuthResult result = await _webAuth.authenticate(
        url: authUrl,
        callbackUrlScheme: _callbackScheme,
      );

      switch (result) {
        case WebAuthCancelled():
          return const ConnectCancelled();
        case WebAuthFailure():
          return const ConnectFailed();
        case WebAuthSuccess(:final String callbackUrl):
          final Map<String, String> params = Uri.parse(
            callbackUrl,
          ).queryParameters;
          if (params['error'] != null) {
            // Slack sends `error=access_denied` when the user declines,
            // which is a decision rather than a fault.
            return params['error'] == 'access_denied'
                ? const ConnectCancelled()
                : ConnectFailed(params['error_description']);
          }
          final String? code = params['code'];
          if (code == null || code.isEmpty) return const ConnectCancelled();
          await _client.post<Map<String, dynamic>>(
            exchangePath,
            data: <String, dynamic>{'code': code},
          );
          return const ConnectSucceeded();
      }
    } on Object {
      return const ConnectFailed();
    }
  }

  @override
  Future<SlackConnection> fetchSlack() async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        ApiPaths.slackStatus,
      );
      final Map<String, dynamic>? data = response.data;
      if (data == null) return const SlackConnection();
      return SlackConnection.fromJson(data);
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<void> disconnectSlack() async {
    try {
      await _client.delete<Map<String, dynamic>>(ApiPaths.slack);
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<WhatsAppConnection> fetchWhatsApp() async {
    try {
      final Response<Map<String, dynamic>> response = await _client
          .get<Map<String, dynamic>>(ApiPaths.userWhatsApp);
      final Map<String, dynamic>? data = response.data;
      // No row and no credentials look the same from here: nothing to offer.
      if (data == null) return const WhatsAppConnection();
      return WhatsAppConnection.fromJson(data);
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<void> sendWhatsAppCode({
    required String phone,
    String? defaultCountryCode,
  }) async {
    try {
      await _client.post<Map<String, dynamic>>(
        ApiPaths.userWhatsAppVerify,
        data: <String, dynamic>{
          'phone': phone,
          'defaultCountryCode': ?defaultCountryCode,
        },
      );
    } on DioException catch (e) {
      throw _whatsAppFailure(e) ?? const SettingsUnavailable();
    }
  }

  @override
  Future<void> confirmWhatsAppCode(String code) async {
    try {
      await _client.put<Map<String, dynamic>>(
        ApiPaths.userWhatsAppVerify,
        data: <String, dynamic>{'code': code},
      );
    } on DioException catch (e) {
      throw _whatsAppFailure(e) ?? const SettingsUnavailable();
    }
  }

  @override
  Future<void> disconnectWhatsApp() async {
    try {
      await _client.delete<Map<String, dynamic>>(ApiPaths.userWhatsApp);
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<void> resumeWhatsApp() async {
    try {
      await _client.patch<Map<String, dynamic>>(
        ApiPaths.userWhatsApp,
        // One direction only. The server refuses anything else: opting OUT
        // from here would be a second, weaker path to what the inbound STOP
        // webhook already does properly.
        data: <String, dynamic>{'optedOut': false},
      );
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  /// The three refusals worth telling apart, by the server's own error code.
  ///
  /// Everything else falls to [SettingsUnavailable], which is what the rest of
  /// this repository does — these three are singled out because each one sends
  /// the user somewhere different: wait, agree, or retype.
  Object? _whatsAppFailure(DioException e) {
    final Failure? failure = e.error is Failure ? e.error as Failure : null;
    final String message = failure?.message ?? '';
    return switch (failure?.errorCode) {
      'COOLDOWN' => WhatsAppCooldown(
        message.isEmpty
            ? 'Wait a moment before asking for another code.'
            : message,
      ),
      'CONSENT_REQUIRED' => WhatsAppConsentRequired(
        message.isEmpty ? 'Agree to WhatsApp messages first.' : message,
      ),
      'WRONG_CODE' => WhatsAppWrongCode(
        message.isEmpty ? 'That code is not right.' : message,
      ),
      // A typed number the server could not read comes back as a plain
      // validation failure carrying a finished sentence; show that rather
      // than "something went wrong".
      'VALIDATION_FAILED' when message.isNotEmpty => WhatsAppRejected(message),
      _ => null,
    };
  }

  @override
  Future<CalendarConnection> fetchCalendar() async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        ApiPaths.googleCalendarStatus,
      );
      final Map<String, dynamic>? data = response.data;
      if (data == null) return const CalendarConnection();
      return CalendarConnection.fromJson(data);
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<void> disconnectCalendar() async {
    try {
      await _client.delete<Map<String, dynamic>>(ApiPaths.googleCalendar);
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<CompanyPageOptions> fetchCompanyPages({
    String? orgId,
    String? vanityName,
  }) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        ApiPaths.linkedInOrganizations,
        queryParameters: <String, dynamic>{
          if (orgId != null && orgId.isNotEmpty) 'orgId': orgId,
          if (vanityName != null && vanityName.isNotEmpty)
            'vanityName': vanityName,
        },
      );
      final Map<String, dynamic>? data = response.data;
      if (data == null) throw const SettingsUnavailable();
      final List<dynamic> raw =
          (data['organizations'] as List<dynamic>?) ?? const <dynamic>[];
      return CompanyPageOptions(
        pages: raw
            .whereType<Map<String, dynamic>>()
            .map(CompanyPage.fromJson)
            .where((CompanyPage p) => p.id.isNotEmpty)
            .toList(growable: false),
        needsManualInput: data['needsManualInput'] == true,
        message: data['message'] as String?,
      );
    } on SettingsUnavailable {
      rethrow;
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<void> setCompanyPage(String orgId) async {
    try {
      await _client.patch<Map<String, dynamic>>(
        ApiPaths.linkedInOrganizations,
        data: <String, dynamic>{'orgId': orgId},
      );
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<void> disconnectLinkedin(String accountId) async {
    try {
      await _client.delete<Map<String, dynamic>>(
        ApiPaths.linkedInAccounts,
        queryParameters: <String, dynamic>{'accountId': accountId},
      );
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<String?> generateBrandTemplate() async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiPaths.studioBrandTemplate,
      );
      final Object? id = response.data?['id'];
      return id is String && id.isNotEmpty ? id : null;
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<String> uploadImage(String dataUri) async {
    try {
      final response = await _client.sendMultipart<Map<String, dynamic>>(
        ApiPaths.uploadImage,
        FormData.fromMap(<String, dynamic>{'base64': dataUri}),
      );
      final String? url = response.data?['url'] as String?;
      if (url == null || url.isEmpty) throw const SettingsUnavailable();
      return url;
    } on SettingsUnavailable {
      rethrow;
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<Nominee?> fetchNomination() async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        ApiPaths.userNomination,
      );
      final Object? raw = response.data?['nomination'];
      return raw is Map<String, dynamic> ? Nominee.fromJson(raw) : null;
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<String?> saveNomination(Nominee nominee) async {
    try {
      await _client.put<Map<String, dynamic>>(
        ApiPaths.userNomination,
        data: <String, dynamic>{
          'nomineeName': nominee.name,
          'nomineeEmail': nominee.email,
          'relationship': ?nominee.relationship,
        },
      );
      return null;
    } on DioException catch (e) {
      // The server validates the email and says why — passing its words on
      // beats "something went wrong" for a field the user can fix.
      final Object? failure = e.error;
      if (failure is Failure) {
        final String? m = failure.message;
        if (m != null && m.isNotEmpty) return m;
      }
      return "We couldn't save that nomination.";
    } on Object {
      return "We couldn't save that nomination.";
    }
  }

  @override
  Future<void> clearNomination() async {
    try {
      await _client.delete<Map<String, dynamic>>(ApiPaths.userNomination);
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<int> raiseGrievance({
    required String category,
    required String message,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiPaths.userGrievance,
      data: <String, dynamic>{'category': category, 'message': message},
    );
    // The deadline comes from the server, never from a constant here — it is
    // stamped onto the row at creation, and the app must report the one the
    // user actually got.
    return (response.data?['responseDays'] as num?)?.toInt() ?? 30;
  }

  @override
  Future<ConsentLedger> fetchConsents() => _readLedger(
    () => _client.get<Map<String, dynamic>>(ApiPaths.userConsent),
  );

  @override
  Future<ConsentLedger> setConsent({
    required String purpose,
    required bool granted,
    bool inContext = false,
  }) => _readLedger(
    () => _client.patch<Map<String, dynamic>>(
      ApiPaths.userConsent,
      data: <String, dynamic>{
        'purpose': purpose,
        'granted': granted,
        if (inContext) 'source': 'in_context',
      },
    ),
  );

  /// Both verbs answer with the whole ledger, so both parse the same way —
  /// and a PATCH therefore returns the server's view rather than the app's
  /// guess at what the toggle did.
  Future<ConsentLedger> _readLedger(
    Future<Response<Map<String, dynamic>>> Function() send,
  ) async {
    try {
      final response = await send();
      final Map<String, dynamic>? data = response.data;
      if (data == null) throw const SettingsUnavailable();
      final List<dynamic> raw =
          (data['consents'] as List<dynamic>?) ?? const <dynamic>[];
      return ConsentLedger(
        privacyRegion: data['privacyRegion'] == 'INTL' ? 'INTL' : 'IN',
        noticeVersion: (data['noticeVersion'] as String?) ?? '',
        purposes: raw
            .whereType<Map<String, dynamic>>()
            .map(ConsentPurposeState.fromJson)
            .toList(growable: false),
      );
    } on SettingsUnavailable {
      rethrow;
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<Map<String, dynamic>> fetchDataExport() async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        ApiPaths.userDataExport,
      );
      final Map<String, dynamic>? data = response.data;
      if (data == null) throw const SettingsUnavailable();
      return data;
    } on SettingsUnavailable {
      rethrow;
    } on Object {
      throw const SettingsUnavailable();
    }
  }

  @override
  Future<List<String>> deleteAccount({required String password}) async {
    final response = await _client.delete<Map<String, dynamic>>(
      ApiPaths.userAccount,
      data: <String, dynamic>{
        // The exact phrase the server demands. Not user-typed here: the app
        // makes the user type it into the confirm dialog, and passing
        // anything else through would turn a deliberate gate into a relay.
        'confirm': 'DELETE MY ACCOUNT',
        if (password.isNotEmpty) 'password': password,
      },
    );
    final List<dynamic> retained =
        (response.data?['retained'] as List<dynamic>?) ?? const <dynamic>[];
    return retained.map((Object? e) => e.toString()).toList(growable: false);
  }

  @override
  Future<GeoPricing> fetchPricing({String? countryCode}) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        ApiPaths.geoPricing,
        queryParameters: countryCode == null
            ? null
            : <String, dynamic>{'country': countryCode},
      );
      final Map<String, dynamic>? data = response.data;
      if (data == null) throw const SettingsUnavailable();
      return GeoPricing.fromJson(data);
    } on SettingsUnavailable {
      rethrow;
    } on Object {
      throw const SettingsUnavailable();
    }
  }
}

/// In-memory [SettingsRepository] for the `mock` flavor.
///
/// Shaped so every state the screens can render is reachable without a
/// backend: a healthy personal LinkedIn account, a company account whose token
/// has expired (the amber "reconnect" row), Slack connected, Calendar not.
///
/// It holds its preferences in a field rather than re-reading a fixture, so a
/// save in the mock flavor actually sticks for the session — a settings screen
/// whose writes silently revert is not testable.
class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository();

  UserPreferences _preferences = const UserPreferences(
    exists: true,
    onboardingCompleted: true,
    brandType: 'personal',
    postsPerWeek: 7,
    preferredDays: <int>[1, 3, 5],
    preferredTime: '09:00',
    timezone: 'Asia/Kolkata',
    profession: 'Mobile Application Developer',
    headline: 'Building next-gen apps 🚀',
    industry: 'Software',
    approvalChannel: 'slack',
    skills: <String>['Flutter', 'Dart', 'Design systems'],
    // IDs, not labels. The server refines postCategories against the
    // closed list and fails the WHOLE PATCH on an unknown value, so a
    // fake seeded with 'Engineering' would have had every preferences
    // write rejected the moment it met a real backend — and the failure
    // would have looked like a save bug, not a fixture bug.
    postCategories: <String>['engineering', 'career'],
  );

  SlackConnection _slack = SlackConnection(
    isConnected: true,
    teamName: 'Plexaverse HQ',
    teamId: 'T0FAKE',
    connectedAt: DateTime(2026, 5, 2),
  );

  CalendarConnection _calendar = const CalendarConnection();

  static const Duration _latency = Duration(milliseconds: 220);

  @override
  Future<bool> setAutoPostEnabled(bool enabled) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    _preferences = _preferences.copyWith(autoPostEnabled: enabled);
    return enabled;
  }

  @override
  Future<AccountSnapshot> fetchAccount() async {
    await Future<void>.delayed(_latency);
    return AccountSnapshot(
      user: const AccountIdentity(
        id: 'user_fake',
        name: 'Asang Borkar',
        email: 'asang@example.com',
      ),
      subscription: SubscriptionState(
        status: 'active',
        paymentMode: 'subscription',
        currentPeriodEnd: DateTime.now().add(const Duration(days: 19)),
      ),
    );
  }

  @override
  Future<List<LinkedinAccount>> fetchLinkedinAccounts() async {
    await Future<void>.delayed(_latency);
    return <LinkedinAccount>[
      LinkedinAccount(
        id: 'li_personal',
        profileId: 'abc123',
        profileName: 'Asang Borkar',
        profileHeadline: 'Building next-gen apps',
        expiresAt: DateTime.now().add(const Duration(days: 40)),
        needsReconnect: false,
      ),
      LinkedinAccount(
        id: 'li_company',
        profileId: 'company_user_fake',
        profileName: 'Plexaverse',
        appType: 'company',
        expiresAt: DateTime.now().subtract(const Duration(days: 2)),
        needsReconnect: true,
      ),
    ];
  }

  @override
  Future<ConnectOutcome> connectLinkedin({required String type}) async {
    await Future<void>.delayed(_latency);
    return const ConnectSucceeded();
  }

  @override
  Future<ConnectOutcome> connectSlack() async {
    await Future<void>.delayed(_latency);
    return const ConnectSucceeded();
  }

  @override
  Future<ConnectOutcome> connectCalendar() async {
    await Future<void>.delayed(_latency);
    return const ConnectSucceeded();
  }

  @override
  Future<SlackConnection> fetchSlack() async {
    await Future<void>.delayed(_latency);
    return _slack;
  }

  @override
  Future<void> disconnectSlack() async {
    await Future<void>.delayed(_latency);
    _slack = const SlackConnection();
  }

  /// WhatsApp, with the states that matter actually reachable.
  ///
  /// The code is `123456` and a wrong one throws, because a fake that accepts
  /// anything cannot show the one screen this flow has that the others do not
  /// — the retry on a bad code. `000000` stands in for the cooldown. Without
  /// these the mock flavor could only ever walk the happy path, which is how
  /// a refusal screen ships unseen.
  WhatsAppConnection _whatsApp = const WhatsAppConnection(available: true);

  @override
  Future<WhatsAppConnection> fetchWhatsApp() async {
    await Future<void>.delayed(_latency);
    return _whatsApp;
  }

  @override
  Future<void> sendWhatsAppCode({
    required String phone,
    String? defaultCountryCode,
  }) async {
    await Future<void>.delayed(_latency);
    if (_whatsApp.optedOut) {
      throw const WhatsAppRejected(
        'You told us to stop. Turn messages back on first.',
      );
    }
    final String digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 8) {
      throw const WhatsAppRejected('That does not look like a phone number.');
    }
    if (digits.endsWith('0000')) {
      throw const WhatsAppCooldown(
        'Wait 45 seconds before asking for another code.',
      );
    }
    _whatsApp = _whatsApp.copyWith(
      awaitingCode: true,
      phoneMasked: _mask(digits),
    );
  }

  @override
  Future<void> confirmWhatsAppCode(String code) async {
    await Future<void>.delayed(_latency);
    if (code.trim() != '123456') throw const WhatsAppWrongCode();
    _whatsApp = _whatsApp.copyWith(connected: true, awaitingCode: false);
  }

  @override
  Future<void> disconnectWhatsApp() async {
    await Future<void>.delayed(_latency);
    // Mirrors the server: an opt-out outlives a disconnect, so the flag stays
    // and only the verification is torn down.
    _whatsApp = WhatsAppConnection(
      available: true,
      optedOut: _whatsApp.optedOut,
      phoneMasked: _whatsApp.optedOut ? _whatsApp.phoneMasked : null,
    );
  }

  @override
  Future<void> resumeWhatsApp() async {
    await Future<void>.delayed(_latency);
    _whatsApp = _whatsApp.copyWith(optedOut: false);
  }

  /// Put the fake into the opted-out state.
  ///
  /// There is no app action that does this — a STOP arrives on WhatsApp and
  /// reaches the server through its webhook — so without a way in, the one
  /// rule worth pinning (a disconnect must not clear it) is unreachable from
  /// a test and unreachable in the mock flavor.
  @visibleForTesting
  Future<void> optOutForTest() async {
    _whatsApp = _whatsApp.copyWith(optedOut: true);
  }

  /// Mirrors the server's maskPhone: +919876543210 → `+91 ••••• 3210`.
  ///
  /// Keeping the country code and the last four is what makes a masked number
  /// recognisable to its owner. An earlier version here bulleted everything
  /// but the last two, which read as `•••••••10` on screen — a shape
  /// production never produces, so the mock was showing something that could
  /// not happen.
  static String _mask(String digits) {
    final String e164 = digits.startsWith('+') ? digits : '+$digits';
    if (e164.length < 8) return '••••';
    final String cc = e164.length > 10
        ? e164.substring(0, e164.length - 10)
        : e164.substring(0, 3);
    return '$cc ••••• ${e164.substring(e164.length - 4)}';
  }

  @override
  Future<CalendarConnection> fetchCalendar() async {
    await Future<void>.delayed(_latency);
    return _calendar;
  }

  @override
  Future<void> disconnectCalendar() async {
    await Future<void>.delayed(_latency);
    _calendar = const CalendarConnection();
  }

  @override
  Future<CompanyPageOptions> fetchCompanyPages({
    String? orgId,
    String? vanityName,
  }) async {
    await Future<void>.delayed(_latency);
    if (vanityName != null && vanityName.isNotEmpty) {
      final String slug = vanityName.trim();
      if (!RegExp(r'^\d+$').hasMatch(slug)) {
        return const CompanyPageOptions(
          needsManualInput: true,
          message: 'Please enter the numeric page ID instead of the URL name.',
        );
      }
      return CompanyPageOptions(
        pages: <CompanyPage>[
          CompanyPage(id: slug, name: 'Company Page ($slug)'),
        ],
      );
    }
    return const CompanyPageOptions(
      pages: <CompanyPage>[
        CompanyPage(id: '1234567', name: 'Plexaverse'),
        CompanyPage(id: '7654321', name: 'Plexaverse Labs'),
      ],
    );
  }

  @override
  Future<void> setCompanyPage(String orgId) async {
    await Future<void>.delayed(_latency);
  }

  @override
  Future<void> disconnectLinkedin(String accountId) async {
    await Future<void>.delayed(_latency);
  }

  @override
  Future<String> uploadImage(String dataUri) async {
    await Future<void>.delayed(_latency);
    return 'https://example.invalid/mock-logo.png';
  }

  /// The mock's brand template: the first sample design, made active.
  @override
  Future<String?> generateBrandTemplate() async {
    await Future<void>.delayed(_latency);
    return 'sample-brand-template';
  }

  /// The nominee named in this session, so the screen's "on file" card
  /// shows what was saved, as the real server would.
  Nominee? _nominee;

  @override
  Future<Nominee?> fetchNomination() async {
    await Future<void>.delayed(_latency);
    return _nominee;
  }

  @override
  Future<String?> saveNomination(Nominee nominee) async {
    await Future<void>.delayed(_latency);
    _nominee = nominee;
    return null;
  }

  @override
  Future<void> clearNomination() async {
    await Future<void>.delayed(_latency);
    _nominee = null;
  }

  @override
  Future<int> raiseGrievance({
    required String category,
    required String message,
  }) async {
    await Future<void>.delayed(_latency);
    return 30;
  }

  @override
  Future<ConsentLedger> fetchConsents() async {
    await Future<void>.delayed(_latency);
    return const ConsentLedger(
      noticeVersion: kNoticeVersion,
      purposes: <ConsentPurposeState>[
        ConsentPurposeState(
          purpose: 'essential',
          label: 'Run your account — sign-in, billing and service messages',
          granted: true,
          required_: true,
          stale: false,
        ),
        ConsentPurposeState(
          purpose: 'style_learning',
          label:
              'Read your existing LinkedIn posts to learn your writing voice',
          granted: true,
          required_: false,
          stale: false,
        ),
        ConsentPurposeState(
          purpose: 'marketing',
          label: 'Send product updates and tips',
          granted: false,
          required_: false,
          stale: false,
        ),
        // The levels' and the public profile's, in the web's PURPOSE_LABELS.
        ConsentPurposeState(
          purpose: 'contest_leaderboard',
          label:
              'Show my name to other learners: your name and photo beside '
              'your rank and XP among the top learners. Leave it off and you '
              'still earn XP and a place — you are shown as "Learner"',
          granted: false,
          required_: false,
          stale: false,
        ),
        ConsentPurposeState(
          purpose: kShoutoutPurpose,
          label: kShoutoutConsentText,
          granted: false,
          required_: false,
          stale: false,
        ),
        ConsentPurposeState(
          purpose: kPublicProfilePurpose,
          label: kPublicProfileConsentText,
          granted: false,
          required_: false,
          stale: false,
        ),
      ],
    );
  }

  @override
  Future<ConsentLedger> setConsent({
    required String purpose,
    required bool granted,
    bool inContext = false,
  }) async {
    await Future<void>.delayed(_latency);
    final ConsentLedger current = await fetchConsents();
    return ConsentLedger(
      noticeVersion: current.noticeVersion,
      purposes: <ConsentPurposeState>[
        for (final ConsentPurposeState p in current.purposes)
          if (p.purpose == purpose)
            ConsentPurposeState(
              purpose: p.purpose,
              label: p.label,
              granted: granted,
              required_: p.required_,
              stale: false,
            )
          else
            p,
      ],
    );
  }

  @override
  Future<Map<String, dynamic>> fetchDataExport() async {
    await Future<void>.delayed(_latency);
    return <String, dynamic>{
      'exportedAt': '2026-09-19T00:00:00.000Z',
      'note': 'Mock export — the real one walks every user-keyed table.',
    };
  }

  @override
  Future<List<String>> deleteAccount({required String password}) async {
    await Future<void>.delayed(_latency);
    // The mock never actually erases; it reports the shape the real one does.
    return const <String>['payment records (statutory retention)'];
  }

  @override
  Future<GeoPricing> fetchPricing({String? countryCode}) async {
    await Future<void>.delayed(_latency);
    return const GeoPricing(personalPrice: 299, companyPrice: 1199);
  }
}

/// Mock ↔ real switch on `useFakeBackend`. A release build can never resolve
/// the fake — the assert mirrors every other slice.
final Provider<SettingsRepository> settingsRepositoryProvider =
    Provider<SettingsRepository>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      assert(
        !(kReleaseMode && useFake),
        'useFakeBackend must be false in release builds.',
      );
      if (useFake && !kReleaseMode) return FakeSettingsRepository();
      return ApiSettingsRepository(
        ref.watch(dioClientProvider),
        ref.watch(webAuthServiceProvider),
      );
    });
