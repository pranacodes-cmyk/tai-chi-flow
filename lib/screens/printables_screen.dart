import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../data/content.dart';
import '../data/models.dart';
import '../i18n/i18n.dart';
import '../logic/lesson_media.dart';
import '../logic/logic.dart';
import '../services/analytics_service.dart';
import '../services/media_store.dart';
import '../state/app_state.dart';
import '../theme/text.dart';
import '../theme/tokens.dart';
import '../widgets/scaffold.dart';
import '../widgets/toast.dart';
import '../widgets/ui.dart';

/// Printable PDF wall guides (web: /printables). Free guides open for everyone; the rest lead to
/// the paywall without Plus. Each PDF is drawn ahead of time per language, saved into the app's own
/// storage on first open (no permission, works offline afterwards) and shown inside the app, where
/// it can be printed or shared.
class PrintablesScreen extends StatelessWidget {
  const PrintablesScreen({super.key});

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

class _PrintableCard extends StatefulWidget {
  const _PrintableCard({required this.guide, required this.locked});
  final Printable guide;
  final bool locked;

  @override
  State<_PrintableCard> createState() => _PrintableCardState();
}

class _PrintableCardState extends State<_PrintableCard> {
  /// Download progress 0–1 while the guide is being saved, else null.
  double? _progress;

  String get _path => printablePath(widget.guide.id, appLang);
  bool get _saved => MediaStore.printable(_path, '${Content.rev}') != null;

  Future<void> _open() async {
    final guide = widget.guide;
    AnalyticsService.capture('printable_opened', {'id': guide.id, 'locked': widget.locked});
    if (widget.locked) {
      context.push('/paywall?from=printables');
      return;
    }
    if (_progress != null) return;
    final path = _path;
    final rev = '${Content.rev}';
    var file = MediaStore.printable(path, rev);
    if (file == null) {
      setState(() => _progress = 0);
      try {
        file = await MediaStore.savePrintable(
          path,
          rev,
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
        );
      } catch (_) {
        // offline: an older saved copy is better than nothing
        file = MediaStore.printable(path, rev, anyRev: true);
      }
      if (!mounted) return;
      setState(() => _progress = null);
      if (file == null) {
        Toast.show(tr('printables.openFailed'));
        return;
      }
    }
    context.push('/printables/${guide.id}');
  }

  @override
  Widget build(BuildContext context) {
    final guide = widget.guide;
    final locked = widget.locked;
    final saving = _progress != null;
    final saved = !locked && !saving && _saved;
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
                    if (saved) ...[
                      const SizedBox(height: 4),
                      Text(tr('printables.savedOffline'), style: T.tiny.c(C.muted)),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          EnsoButton(
            label: locked
                ? tr('common.unlockWithPlus')
                : saving
                    ? tr('printables.saving', {'pct': ((_progress ?? 0) * 100).round()})
                    : saved
                        ? tr('printables.open')
                        : tr('printables.download'),
            icon: locked
                ? LucideIcons.crown
                : saved
                    ? LucideIcons.fileText
                    : LucideIcons.download,
            variant: locked ? BtnVariant.gold : BtnVariant.primary,
            size: BtnSize.md,
            onTap: _open,
          ),
        ],
      ),
    );
  }
}
