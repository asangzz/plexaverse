import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/page_tour_controller.dart';
import '../../domain/page_tours.dart';
import 'spotlight_tour.dart';

/// Wraps a page whose first visit plays its tour (the web's `GuideProvider`).
///
/// It starts 700 ms after the page is the one on screen — so its data can
/// land — only once the account's record is read and does not hold the
/// tour, and only once a session. Navigating away closes it unrecorded. A
/// failed read starts nothing. The router already keeps anyone mid-way
/// through onboarding off these pages.
class PageTourHost extends ConsumerStatefulWidget {
  const PageTourHost({required this.tourKey, required this.child, super.key});

  final String tourKey;
  final Widget child;

  @override
  ConsumerState<PageTourHost> createState() => _PageTourHostState();
}

class _PageTourHostState extends ConsumerState<PageTourHost> {
  static const Duration _settle = Duration(milliseconds: 700);

  final OverlayPortalController _portal = OverlayPortalController();
  Timer? _start;
  GoRouter? _router;

  PageTour? get _tour => tourByKey(widget.tourKey);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final GoRouter? router = GoRouter.maybeOf(context);
    if (!identical(router, _router)) {
      _router?.routerDelegate.removeListener(_onRoute);
      _router = router?..routerDelegate.addListener(_onRoute);
    }
    _consider();
  }

  @override
  void dispose() {
    _start?.cancel();
    _router?.routerDelegate.removeListener(_onRoute);
    super.dispose();
  }

  /// This page is the one on screen: the router's path is its route (no
  /// router in a widget test means yes) and its subtree is not offstage.
  bool get _onScreen {
    final PageTour? tour = _tour;
    if (tour == null || !mounted) return false;
    if (!TickerMode.valuesOf(context).enabled) return false;
    final GoRouter? router = _router;
    if (router == null) return true;
    return router.routerDelegate.currentConfiguration.uri.path == tour.route;
  }

  void _onRoute() {
    final ActiveTour? active = ref.read(activeTourProvider);
    if (active != null && active.tour.key == widget.tourKey && !_onScreen) {
      ref.read(activeTourProvider.notifier).close();
    }
    _consider();
  }

  void _consider() {
    if (!_onScreen) {
      _start?.cancel();
      return;
    }
    final Set<String>? seen = ref.read(seenGuidesProvider).value;
    final ActiveTourController tours = ref.read(activeTourProvider.notifier);
    if (seen == null ||
        seen.contains(widget.tourKey) ||
        tours.startedThisSession(widget.tourKey) ||
        ref.read(activeTourProvider) != null ||
        (_start?.isActive ?? false)) {
      return;
    }
    _start = Timer(_settle, () {
      if (_onScreen) tours.start(widget.tourKey);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<Set<String>>>(seenGuidesProvider, (_, _) {
      _consider();
    });
    final bool mine = ref.watch(
      activeTourProvider.select(
        (ActiveTour? a) => a?.tour.key == widget.tourKey,
      ),
    );
    if (mine != _portal.isShowing) {
      // After this frame: the portal attaches its controller as it builds.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final bool now =
            ref.read(activeTourProvider)?.tour.key == widget.tourKey;
        if (now && !_portal.isShowing) _portal.show();
        if (!now && _portal.isShowing) _portal.hide();
      });
    }
    return OverlayPortal(
      overlayLocation: OverlayChildLocation.rootOverlay,
      controller: _portal,
      overlayChildBuilder: (BuildContext context) => const SpotlightTour(),
      child: widget.child,
    );
  }
}
