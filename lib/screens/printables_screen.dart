import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/content.dart';
import '../data/models.dart';
import '../i18n/i18n.dart';
import '../logic/lesson_media.dart';
import '../logic/logic.dart';
import '../services/analytics_service.dart';
import '../state/app_state.dart';
import '../theme/text.dart';
import '../theme/tokens.dart';
import '../widgets/scaffold.dart';
import '../widgets/toast.dart';
import '../widgets/ui.dart';

/// Printable PDF wall guides (web: /printables). Free guides open for everyone; the rest lead to
/// the paywall without Plus. Each PDF is drawn ahead of time per language and opened from the
/// media server in the phone's own PDF viewer, where it can be printed or saved.
class PrintablesScreen extends StatelessWidget {
  const PrintablesScreen({super.key});

  static Future<void> open(BuildContext context, Printable p, bool locked) async {
    AnalyticsService.capture('printable_opened', {'id': p.id, 'locked': locked});
    if (locked) {
      context.push('/paywall?from=printables');
      return;
    }
    var ok = false;
    try {
      ok = await launchUrl(
        Uri.parse(mediaUrl(printablePath(p.id, appLang), '${Content.rev}')),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      ok = false;
    }
    if (!ok) Toast.show(tr('printables.openFailed'));
  }

  @override
  Widget build(BuildContext context) {
    final premium = context.watch<AppState>().premium.active;
    final guides = Content.i.printables;
    return EnsoScaffold(
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.only(
          top: topInset(context) + 10,
          bottom: bottomInset(context) + 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: BackBtn(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 4),
              child: Text(tr('printables.title'), style: T.displayLg),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
              child: Text(
                tr('printables.subtitle'),
                style: T.bodySm.c(C.muted),
              ),
            ),
            for (final p in guides)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: _PrintableCard(
                  guide: p,
                  locked: isPrintableLocked(p, premium),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
              child: Text(
                tr('printables.printHint'),
                style: T.caption.c(C.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrintableCard extends StatelessWidget {
  const _PrintableCard({required this.guide, required this.locked});
  final Printable guide;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final meta = guide.tracker
        ? tr('printables.daysPages', {'days': guide.count, 'pages': guide.pageCount})
        : tr('printables.movesPages', {'moves': guide.count, 'pages': guide.pageCount});
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: C.ivory,
        borderRadius: BorderRadius.circular(28),
        boxShadow: S.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  width: 84,
                  height: 104,
                  child: EImage(img(guide.image)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 2),
                    if (guide.premium)
                      const PremiumBadge()
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: C.jadeSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(tr('common.free'), style: T.tiny.c(C.jadeDeep)),
                      ),
                    const SizedBox(height: 6),
                    Text(guide.title, style: T.title.s(18)),
                    const SizedBox(height: 2),
                    Text(guide.subtitle, style: T.caption.c(C.muted)),
                    const SizedBox(height: 6),
                    Text(meta, style: T.tiny.c(C.jadeDeep)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          EnsoButton(
            label: locked ? tr('common.unlockWithPlus') : tr('printables.download'),
            icon: locked ? LucideIcons.crown : LucideIcons.download,
            variant: locked ? BtnVariant.gold : BtnVariant.primary,
            size: BtnSize.md,
            onTap: () => PrintablesScreen.open(context, guide, locked),
          ),
        ],
      ),
    );
  }
}
