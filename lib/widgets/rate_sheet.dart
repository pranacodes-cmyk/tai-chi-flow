import 'package:flutter/material.dart';
import '../services/analytics_service.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../logic/logic.dart';
import '../services/app_links.dart';
import '../state/app_state.dart';
import '../theme/text.dart';
import '../theme/tokens.dart';
import 'feedback_sheet.dart';
import 'sheet.dart';
import 'ui.dart';
import '../i18n/i18n.dart';

/// After a completed session: asks for a rating once per day until rated (web `RateSheet`).
Future<void> maybeAskRating(BuildContext context, AppState app) async {
  final today = dateKey(DateTime.now());
  if (!shouldAskRating(app.ratedApp, app.ratePromptDay, today)) return;
  app.markRatePrompted(today);
  await showRateSheet(context, app);
}

/// The rating sheet itself (also opened from the Today card): 4–5 stars go straight to the store's
/// in-app review, 1–3 stars to the private feedback form.
Future<void> showRateSheet(BuildContext context, AppState app) =>
    showEnsoSheet<void>(context, builder: (_) => _RateBody(app: app));

class _RateBody extends StatefulWidget {
  const _RateBody({required this.app});
  final AppState app;
  @override
  State<_RateBody> createState() => _RateBodyState();
}

class _RateBodyState extends State<_RateBody> {
  int stars = 0;

  bool _leaving = false;

  void _pick(int s) {
    if (_leaving) return;
    HapticFeedback.selectionClick();
    setState(() => stars = s);
    if (!ratingGoesToStore(s)) return;
    // no second button: the stars fill, then the store's own review opens
    _leaving = true;
    Future.delayed(const Duration(milliseconds: 450), _toStore);
  }

  Future<void> _toStore() async {
    if (!mounted) return;
    widget.app.setRatedApp();
    AnalyticsService.capture('app_rated', {'stars': stars, 'to_store': true});
    Navigator.of(context).pop();
    final native = await AppLinks.rate();
    AnalyticsService.capture('rate_review_opened', {'native': native});
  }

  void _feedback() {
    final nav = Navigator.of(context);
    widget.app.setRatedApp();
    AnalyticsService.capture('app_rated', {'stars': stars, 'to_store': false});
    nav.pop();
    showFeedbackSheet(nav.context);
  }

  @override
  Widget build(BuildContext context) {
    final low = stars > 0 && !ratingGoesToStore(stars);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(gradient: G.gold, shape: BoxShape.circle, boxShadow: S.glow),
            child: const Icon(LucideIcons.heart, size: 28, color: C.ink),
          ),
          const SizedBox(height: 16),
          Text(tr('rate.enjoyingTaiChiFlow'), style: T.displayMd, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            low ? tr('rate.whatCouldFeelBetter') : tr('rate.quickRatingHelps'),
            style: T.caption.copyWith(fontSize: 15, height: 1.5, color: C.muted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                Semantics(
                  button: true,
                  selected: i == stars,
                  label: tr('rate.starsLabel', {'n': i}),
                  excludeSemantics: true,
                  child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _pick(i),
                  child: AnimatedScale(
                    scale: i <= stars ? 1.15 : 1,
                    duration: Duration(milliseconds: 180 + i * 40),
                    curve: Curves.easeOutBack,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        i <= stars ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 44,
                        color: i <= stars ? C.gold : C.ink.withValues(alpha: 0.2),
                      ),
                    ),
                  ),
                ),
                ),
            ],
          ),
          const SizedBox(height: 26),
          if (low)
            EnsoButton(label: tr('rate.sendFeedback'), variant: BtnVariant.primary, onTap: _feedback)
          else
            Text(
              tr('rate.tapAStarToRate'),
              style: T.caption.copyWith(fontSize: 14, color: C.muted),
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 6),
          EnsoButton(label: tr('rate.notNow'), variant: BtnVariant.ghost, onTap: () => Navigator.of(context).pop()),
        ],
      ),
    );
  }
}

/// Invisible widget that opens the rating sheet shortly after the celebration settles.
class RatePromptTrigger extends StatefulWidget {
  const RatePromptTrigger({super.key, required this.app});
  final AppState app;
  @override
  State<RatePromptTrigger> createState() => _RatePromptTriggerState();
}

class _RatePromptTriggerState extends State<RatePromptTrigger> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted) maybeAskRating(context, widget.app);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
