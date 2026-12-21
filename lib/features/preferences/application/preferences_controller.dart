import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/engagement/top_voice_categories.dart';

// The auto-post toggle is not a preferences write — it has side effects and
// its own endpoint — so it stays on the settings repository.
import '../../settings/data/settings_repositories.dart'
    show settingsRepositoryProvider;
import '../data/preferences_repositories.dart';
import '../domain/preferences_repository.dart';
import '../../../core/router/auth_gate.dart';

part 'preferences_controller.g.dart';

/// The preferences row — the app's ONE reader of the keystone state.
///
/// It used to live in `features/settings`, which is where it was first needed.
/// By then home had grown its own `homeUserPreferences` provider and compose
/// was fetching `/user/preferences` inline inside its own repository. Three
/// readers of the state that decides the navigation, which home screen renders
/// and which composer you get is three chances for them to disagree about what
/// brand the user runs — so they are one now, and it lives in the slice that
/// owns the model rather than in the first screen that happened to want it.
///
/// Writes are **partial**: every mutator sends only the keys it changed. The
/// server's schema is `.strict()`, so an unknown key rejects the entire
/// payload with a 400 rather than being dropped, and it strips undefined keys
/// so a small write can never null out an unrelated column.
@riverpod
class PreferencesController extends _$PreferencesController {
  @override
  Future<UserPreferences> build() async {
    // Rebuild whenever the SESSION changes, not just on first read.
    //
    // This is an authenticated call, and the router reads it to decide the
    // onboarding gate — which means it gets initialised while the user is
    // still signed OUT, 401s, and caches that error. Without this watch
    // nothing refetches it after sign-in, so the gate kept falling back to
    // the device-local flag: every user who signed in on a fresh install was
    // sent to onboarding and stayed there, existing account or not.
    //
    // Watching the gate also clears the previous user's preferences on a
    // sign-out, which matters more than the bug that prompted it: the row
    // decides brand type and which dashboard renders, and serving one
    // account's to the next is worse than serving none.
    // AWAITED, not read as an AsyncValue. The gate is itself asynchronous —
    // it reads the token out of the session store — so watching its
    // AsyncValue runs this build twice: once while it is still loading, when
    // there is no answer to branch on, and again when it resolves. That is
    // two fetches per session change, and the first of them is the one made
    // before anyone knows whether there is a session.
    final AuthGate gate = await ref.watch(authGateProvider.future);

    // No session, no call. A 401 here is not a harmless wasted request: it
    // makes AuthInterceptor clear the session and announce a forced
    // sign-out, the router turns that into an auth-gate invalidation, and
    // this controller watches the gate — so the answer to its own failed
    // request is another one. The router no longer subscribes while signed
    // out, which is what broke that loop; this is the same guarantee held
    // one layer lower, where it does not depend on every future caller
    // knowing about it.
    if (!gate.signedIn) return const UserPreferences();

    return ref.watch(preferencesRepositoryProvider).fetch();
  }

  /// Profile Details — the web's first section.
  Future<void> saveProfile({
    required String profession,
    required String headline,
  }) =>
      _patch(<String, dynamic>{'profession': profession, 'headline': headline});

  /// The subjects curated Top Voices posts are drawn from.
  ///
  /// IDS, never labels. The server refines these against the closed list in
  /// `lib/top-voice-categories.ts` and fails the WHOLE PATCH on an unknown
  /// value, so a label here does not degrade to a narrower feed — it silently
  /// loses every other field in the same write.
  ///
  /// An empty list is allowed and means "none chosen": `getDailyTopVoices`
  /// returns an empty day for it rather than charging, which is what the
  /// picker's own empty state is for.
  Future<void> setPostCategories(List<String> categoryIds) {
    assert(
      categoryIds.every(isTopVoiceCategoryId),
      'postCategories must be ids from topVoiceCategories, not labels.',
    );
    return _patch(<String, dynamic>{'postCategories': categoryIds});
  }

  /// The auto-post kill switch.
  ///
  /// Optimistic: the toggle flips immediately and is reconciled from the
  /// server's answer. A switch that waits on a round-trip before moving reads
  /// as broken, and this one is the most consequential control on the screen.
  Future<void> setAutoPost(bool enabled) async {
    final UserPreferences? current = state.value;
    if (current == null) return;

    state = AsyncData<UserPreferences>(
      current.copyWith(autoPostEnabled: enabled),
    );
    try {
      final bool applied = await ref
          .read(settingsRepositoryProvider)
          .setAutoPostEnabled(enabled);
      state = AsyncData<UserPreferences>(
        current.copyWith(autoPostEnabled: applied),
      );
    } on Object {
      // Put the server's truth back. A failed pause that still shows "paused"
      // would have the user believe they stopped spending AI budget.
      ref.invalidateSelf();
    }
  }

  /// Which brand the user runs. Changing it re-shapes navigation, the compose
  /// screen and half of this page, so it is deliberately its own save rather
  /// than a field inside a bigger form.
  Future<void> saveBrandType(String brandType) =>
      _patch(<String, dynamic>{'brandType': brandType});

  /// When the daily mission arrives — `HH:mm` in the user's own timezone.
  ///
  /// One field, where this used to be `saveCadence(postsPerWeek,
  /// preferredDays, preferredTime)`. The other two were removed from the
  /// screen because neither changed anything: `preferredDays` is read by
  /// nothing at all, and `postsPerWeek`'s only reader — maintenance mode in
  /// `generateWeekPlan` — is a no-op at the current week shape. They are still
  /// columns, and `season.service` still writes `postsPerWeek`; what went was
  /// the control that let someone set them and believe it mattered.
  ///
  /// Not re-widened without a reader. A partial-patch helper that accepts
  /// fields nothing acts on is how the inert controls got built in the first
  /// place.
  Future<void> saveMissionTime(String preferredTime) =>
      _patch(<String, dynamic>{'preferredTime': preferredTime});

  /// The account's IANA time zone (the lesson reminder's 7–10 pm, and the
  /// clock posts and the planner are shown on).
  Future<void> saveTimezone(String timezone) =>
      _patch(<String, dynamic>{'timezone': timezone});

  /// Where approval requests are delivered. Wire values are
  /// `slack` | `whatsapp` | `email`; the web offers the first two.
  Future<void> saveApprovalChannel(String channel) =>
      _patch(<String, dynamic>{'approvalChannel': channel});

  /// Company-brand identity. Company users only — these anchor the voice every
  /// company post is written in.
  /// Uploads a company logo and saves it to the brand, as one operation.
  ///
  /// Both halves here rather than on the widget: the upload is only ever
  /// wanted in order to save, and splitting them is what let a sheet hold
  /// half the operation's state — the settings logo picker was reading the
  /// repository itself, which is the inward dependency rule backwards.
  ///
  /// Returns the stored URL. Throws on failure; the caller decides what to
  /// say, because it is the only thing that knows where the user is.
  Future<String> uploadCompanyLogo(String dataUri) async {
    final String url = await ref
        .read(settingsRepositoryProvider)
        .uploadImage(dataUri);
    await saveCompanyBrand(companyLogoUrl: url);
    return url;
  }

  Future<void> saveCompanyBrand({
    String? companyIndustry,
    String? companyWebsite,
    String? companyTagline,
    String? companyDescription,
    List<String>? companyFeatures,
    String? companyLogoUrl,
    String? posterTheme,
    String? posterPrimaryColor,
    String? posterSecondaryColor,
  }) {
    final Map<String, dynamic> patch = <String, dynamic>{};
    if (companyIndustry != null) patch['companyIndustry'] = companyIndustry;
    if (companyWebsite != null) patch['companyWebsite'] = companyWebsite;
    if (companyTagline != null) patch['companyTagline'] = companyTagline;
    if (companyDescription != null) {
      patch['companyDescription'] = companyDescription;
    }
    if (companyFeatures != null) patch['companyFeatures'] = companyFeatures;
    if (companyLogoUrl != null) patch['companyLogoUrl'] = companyLogoUrl;
    if (posterTheme != null) patch['posterTheme'] = posterTheme;
    if (posterPrimaryColor != null) {
      patch['posterPrimaryColor'] = posterPrimaryColor;
    }
    if (posterSecondaryColor != null) {
      patch['posterSecondaryColor'] = posterSecondaryColor;
    }
    return _patch(patch);
  }

  /// A company page's default AI poster style.
  Future<void> savePosterStyle(String style) =>
      _patch(<String, dynamic>{'posterStyle': style});

  /// The Studio design posters are filled into; null clears it (the default
  /// AI hero and overlay).
  Future<void> savePosterTemplate(String? designId) =>
      _patch(<String, dynamic>{'posterTemplateId': designId});

  /// Who the user writes for. Lives on preferences, which is why the Persona
  /// screen's audience block is editable at all — see `features/persona`.
  Future<void> saveAudience({
    String? serveRole,
    String? serveIndustry,
    String? problemSolved,
  }) {
    final Map<String, dynamic> patch = <String, dynamic>{};
    if (serveRole != null) patch['serveRole'] = serveRole;
    if (serveIndustry != null) patch['serveIndustry'] = serveIndustry;
    if (problemSolved != null) patch['problemSolved'] = problemSolved;
    return _patch(patch);
  }

  /// Applies [patch] and publishes the server's row.
  ///
  /// Not optimistic. Every write here is a deliberate "Save" tap with a busy
  /// button attached, so there is no dead-feeling UI to paper over — and a
  /// setting that appears to save and then quietly reverts is worse than one
  /// that takes a beat.
  Future<void> _patch(Map<String, dynamic> patch) async {
    if (patch.isEmpty) return;
    final UserPreferences updated = await ref
        .read(preferencesRepositoryProvider)
        .patch(patch);
    state = AsyncData<UserPreferences>(updated);
  }
}

/// Identity + billing state, from `GET /auth/me`.
