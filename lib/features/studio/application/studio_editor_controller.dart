import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/plan/plan_refusal.dart';
import '../../../core/platform/image_picking.dart';
import '../data/studio_repositories.dart';
import '../domain/ai_designer.dart';
import '../domain/studio_design.dart';
import 'studio_controller.dart';
import 'studio_editor_state.dart';

part 'studio_editor_controller.g.dart';

/// One design, open for light editing.
///
/// **Scope, stated once so it is not re-litigated by accident:** Studio on a
/// phone is VIEW plus LIGHT EDIT. This controller can retype a text layer and
/// swap an image layer, and that is all it can do. There is no move, no
/// resize, no new element and no vector tooling, because there is no canvas
/// editor on this platform — the web's is 4,400 lines of pointer maths against
/// a 280px-panel layout that does not survive a 375px viewport.
///
/// Edits are applied to the in-memory tree immediately and pushed with an
/// explicit [save]. See [StudioEditorState.dirty] for why there is no
/// autosave.
@riverpod
class StudioEditor extends _$StudioEditor {
  @override
  Future<StudioEditorState> build(String designId) async {
    final StudioDesign design = await ref
        .watch(studioRepositoryProvider)
        .fetchDesign(designId);
    return StudioEditorState(design: design);
  }

  /// Retypes a text layer.
  void editText(String elementId, String text) {
    _mutate(
      elementId,
      (StudioElement e) => e.copyWith(text: text),
      (Map<String, dynamic> raw) => <String, dynamic>{...raw, 'text': text},
    );
  }

  /// Points an image layer at a different image.
  ///
  /// [url] may be an `https://` URL or a `data:image/…;base64,…` URI — the
  /// AI-generated path produces the latter, and the renderer handles both.
  void swapImage(String elementId, String url) {
    _mutate(
      elementId,
      (StudioElement e) => e.copyWith(imageUrl: url),
      (Map<String, dynamic> raw) => <String, dynamic>{...raw, 'imageUrl': url},
    );
  }

  /// Points an image layer at a pasted `https://` URL, rejecting anything
  /// else. Returns false when the URL was refused.
  ///
  /// https only, as the server's renderer is (web 92f6aa2): a design's images
  /// are fetched from inside our network, so the renderer takes nothing but
  /// https from a public host. A plain `http://` image used to be accepted
  /// here, saved, and then drawn as an empty placeholder.
  ///
  /// The check is here rather than in the sheet because "is this a thing we
  /// can send" is a decision about the edit, not about the box it was typed
  /// into — the same reason `TemplateCreatorController` validates its
  /// reference URL on the controller and refuses it with this same sentence.
  bool swapImageFromUrl(String elementId, String url) {
    final String trimmed = url.trim();
    final Uri? uri = Uri.tryParse(trimmed);
    if (uri != null && uri.scheme == 'http' && uri.host.isNotEmpty) {
      _setSwapError('Use an https:// link. Images on plain http do not show.');
      return false;
    }
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      _setSwapError('That does not look like an image URL.');
      return false;
    }
    swapImage(elementId, trimmed);
    return true;
  }

  /// Points an image layer at a photo from this phone. Returns true when one
  /// was applied.
  ///
  /// The web's Studio reads the chosen file as a data URL and puts it on the
  /// layer as it is (`readAsDataURL`); this does the same, so a design saved
  /// here and opened on the web draws the same picture. A dismissed picker is
  /// a decision, not a failure, and says nothing.
  Future<bool> swapImageFromPhone(String elementId) async {
    if (state.value == null) return false;
    final ImagePickResult picked = await ref
        .read(imagePickingProvider)
        .pick(ImageSourceKind.gallery);
    if (!ref.mounted) return false;
    switch (picked) {
      case PickedImage(:final String dataUri):
        swapImage(elementId, dataUri);
        return true;
      case ImagePickCancelled():
        return false;
      case ImagePickFailure(:final String? message):
        _setSwapError(message ?? 'Could not open your photos.');
        return false;
    }
  }

  /// Generates a replacement image for [elementId] and applies it. Returns
  /// false when nothing was swapped.
  ///
  /// **The in-flight flag and the failure both live in [state], not in the
  /// swap sheet.** `POST /ai/image` uses the plan and takes tens of seconds,
  /// and
  /// the sheet is dismissible throughout; when the sheet owned this, leaving
  /// it mid-call discarded an image the user had already paid for and left
  /// the design untouched. Here the image lands on the design whether or not
  /// anyone is still looking at the sheet.
  Future<bool> generateImageInto({
    required String elementId,
    required String prompt,
    required String aspectRatio,
  }) async {
    final StudioEditorState? current = state.value;
    if (current == null) return false;

    final String trimmed = prompt.trim();
    if (trimmed.isEmpty) {
      _setSwapError('Say what the image should be.');
      return false;
    }
    // One generation at a time across the whole design. The tapped layer's
    // own button is already closed by [StudioEditorState.isSwapping]; this
    // catches the other way in — dismissing a sheet mid-call and opening a
    // second layer's — and says so rather than doing nothing visible.
    if (current.swappingElementId != null) {
      _setSwapError('An image is still being generated. Give it a moment.');
      return false;
    }

    state = AsyncData<StudioEditorState>(
      current.copyWith(swappingElementId: elementId, clearSwapError: true),
    );
    try {
      final String uri = await ref
          .read(studioRepositoryProvider)
          .generateImage(prompt: trimmed, aspectRatio: aspectRatio);
      if (!ref.mounted) return false;
      swapImage(elementId, uri);
      return true;
    } on Object catch (e) {
      // A plan refusal says why and, for a limit, when it is back — the
      // generic line would invite a retry refused the same way.
      _setSwapError(
        PlanRefusal.fromError(e)?.displayMessage() ??
            'That image did not come back. Try again.',
      );
      return false;
    } finally {
      // The user can pop the design page mid-call, which disposes this
      // autoDispose provider; writing `state` afterwards throws out of the
      // `finally`.
      if (ref.mounted) {
        final StudioEditorState? latest = state.value;
        if (latest != null) {
          state = AsyncData<StudioEditorState>(
            latest.copyWith(clearSwapping: true),
          );
        }
      }
    }
  }

  /// Drops the last swap failure — called when the sheet reopens, so a stale
  /// sentence does not sit under a fresh prompt.
  void clearSwapError() {
    final StudioEditorState? current = state.value;
    if (current == null || current.swapError == null) return;
    state = AsyncData<StudioEditorState>(
      current.copyWith(clearSwapError: true),
    );
  }

  void _setSwapError(String message) {
    if (!ref.mounted) return;
    final StudioEditorState? current = state.value;
    if (current == null) return;
    state = AsyncData<StudioEditorState>(current.copyWith(swapError: message));
  }

  /// Adopts a design the AI Designer proposed, wholesale.
  ///
  /// This is the one edit that discards the raw mirror, because the model
  /// authored a new tree rather than patching the old one — there is nothing
  /// left of the original to preserve unknown fields from.
  void applyDesign(StudioDesignData proposed) {
    final StudioEditorState? current = state.value;
    if (current == null) return;
    state = AsyncData<StudioEditorState>(
      current.copyWith(
        design: current.design.copyWith(data: proposed),
        dirty: true,
        clearSaveError: true,
      ),
    );
  }

  /// Pushes the edits. Reports failure in state rather than throwing: this is
  /// called from a button, and an unhandled rejection there is a silent loss.
  Future<void> save() async {
    final StudioEditorState? current = state.value;
    if (current == null || current.saving) return;

    state = AsyncData<StudioEditorState>(
      current.copyWith(saving: true, clearSaveError: true),
    );
    try {
      final StudioDesign saved = await ref
          .read(studioRepositoryProvider)
          .updateDesign(current.design.id, data: current.data);
      // The PATCH response carries the row, but its `data` may come back
      // as the server re-serialised it; keep the tree we just sent so the
      // preview cannot flicker back to a pre-edit state.
      state = AsyncData<StudioEditorState>(
        StudioEditorState(design: saved.copyWith(data: current.data)),
      );
      // The library row's `updatedAt` just moved.
      ref.invalidate(studioDesignsControllerProvider);
    } on Object catch (error) {
      state = AsyncData<StudioEditorState>(
        current.copyWith(saving: false, saveError: error.toString()),
      );
    }
  }

  void _mutate(
    String elementId,
    StudioElement Function(StudioElement) update,
    Map<String, dynamic> Function(Map<String, dynamic>) rawUpdate,
  ) {
    final StudioEditorState? current = state.value;
    if (current == null) return;
    state = AsyncData<StudioEditorState>(
      current.copyWith(
        design: current.design.copyWith(
          data: current.data.patch(elementId, update, rawUpdate),
        ),
        dirty: true,
        clearSaveError: true,
      ),
    );
  }
}

/// The AI Designer conversation for one design.
///
/// Keyed by design id so switching designs does not inherit the previous
/// design's chat — the route is stateless and replays whatever history it is
/// given, so a leaked conversation would actively mislead the model.
@riverpod
class AiDesigner extends _$AiDesigner {
  @override
  List<AiDesignerTurn> build(String designId) => const <AiDesignerTurn>[];

  /// True while a turn is in flight. Derived from the pending bubble rather
  /// than stored, so the two can never disagree.
  ///
  /// The UI reads the same thing off the turn list it already watches — a
  /// getter on the notifier does not rebuild anything.
  bool get isBusy => state.any((AiDesignerTurn t) => t.pending);

  /// Sends one turn.
  ///
  /// The user's bubble and a pending assistant bubble go in immediately; the
  /// pending one is replaced by the reply, or turned into a failed bubble.
  /// A design generation takes tens of seconds, and an empty panel for that
  /// long reads as a broken button.
  Future<void> send(
    String prompt, {
    required StudioCanvas canvas,
    StudioDesignData? currentDesign,
    List<String> images = const <String>[],
  }) async {
    final String typed = prompt.trim();
    if ((typed.isEmpty && images.isEmpty) || isBusy) return;
    // The web's words for a turn that is only a reference image.
    final String trimmed = typed.isEmpty ? '(see attached reference)' : typed;

    final String stamp = DateTime.now().microsecondsSinceEpoch.toString();
    final List<AiDesignerTurn> history = <AiDesignerTurn>[
      ...state,
      AiDesignerTurn(
        id: 'u-$stamp',
        role: AiDesignerRole.user,
        content: trimmed,
        images: images,
      ),
    ];
    state = <AiDesignerTurn>[
      ...history,
      AiDesignerTurn(
        id: 'a-$stamp',
        role: AiDesignerRole.assistant,
        pending: true,
      ),
    ];

    try {
      final AiDesignerReply reply = await ref
          .read(studioRepositoryProvider)
          .askDesigner(
            history: history,
            canvas: canvas,
            currentDesign: currentDesign,
          );
      state = <AiDesignerTurn>[
        ...history,
        AiDesignerTurn(
          id: 'a-$stamp',
          role: AiDesignerRole.assistant,
          content: reply.message,
          design: reply.design,
        ),
      ];
    } on Object catch (e) {
      state = <AiDesignerTurn>[
        ...history,
        AiDesignerTurn(
          id: 'a-$stamp',
          role: AiDesignerRole.assistant,
          content:
              PlanRefusal.fromError(e)?.displayMessage() ??
              'That did not come back. The designer may be busy — try again.',
          failed: true,
        ),
      ];
    }
  }

  void clear() => state = const <AiDesignerTurn>[];
}

/// The reference images waiting to go with the next AI Designer turn — the
/// web panel's `attachments` (at most [maxAttachments]).
///
/// Keyed by design id, like the conversation. Picking is async, so it lives
/// here rather than on the sheet.
@riverpod
class AiDesignerAttachments extends _$AiDesignerAttachments {
  /// The web's soft cap.
  static const int maxAttachments = 4;

  /// The web compresses each reference to 1024px before sending it; every
  /// turn resends the whole conversation, images included, so a larger edge
  /// grows the request fast.
  static const double maxEdge = 1024;

  @override
  List<String> build(String designId) => const <String>[];

  bool get isFull => state.length >= maxAttachments;

  /// Opens the photo library for as many images as there is room for. A
  /// dismissed or failed picker adds nothing.
  Future<void> pick() async {
    if (isFull) return;
    final List<PickedImage> picked = await ref
        .read(imagePickingProvider)
        .pickMany(limit: maxAttachments - state.length, maxEdge: maxEdge);
    if (!ref.mounted || picked.isEmpty) return;
    state = <String>[
      ...state,
      ...picked.map((PickedImage p) => p.dataUri),
    ].take(maxAttachments).toList(growable: false);
  }

  void remove(int index) {
    if (index < 0 || index >= state.length) return;
    state = <String>[...state]..removeAt(index);
  }

  /// Hands the attachments to a send and empties the tray.
  List<String> take() {
    final List<String> images = state;
    state = const <String>[];
    return images;
  }
}
