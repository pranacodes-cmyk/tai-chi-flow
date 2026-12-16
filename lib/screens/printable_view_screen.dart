import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:printing/printing.dart';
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

/// A saved printable guide shown inside the app (web: /printables/$id): every page from the file
/// in the app's storage, so it opens offline, with the phone's own print dialog and share sheet
/// below. Nothing here needs a storage permission.
class PrintableViewScreen extends StatefulWidget {
  const PrintableViewScreen({super.key, required this.id});
  final String id;

  @override
  State<PrintableViewScreen> createState() => _PrintableViewScreenState();
}

class _PrintableViewScreenState extends State<PrintableViewScreen> {
  Uint8List? _bytes;
  bool _failed = false;

  Printable? get _guide {
    for (final p in Content.i.printables) {
      if (p.id == widget.id) return p;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final path = printablePath(widget.id, appLang);
    final file = MediaStore.printable(path, '${Content.rev}') ??
        MediaStore.printable(path, '${Content.rev}', anyRev: true);
    Uint8List? bytes;
    try {
      bytes = await file?.readAsBytes();
    } catch (_) {
      bytes = null;
    }
    if (!mounted) return;
    setState(() {
      _bytes = bytes;
      _failed = bytes == null;
    });
  }

  Future<void> _print() async {
    final bytes = _bytes;
    if (bytes == null) return;
    AnalyticsService.capture('printable_printed', {'id': widget.id});
    try {
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: _guide?.title ?? 'TaiChi Flow',
      );
    } catch (_) {
      Toast.show(tr('printables.openFailed'));
    }
  }

  Future<void> _share() async {
    final bytes = _bytes;
    if (bytes == null) return;
    AnalyticsService.capture('printable_shared', {'id': widget.id});
    try {
      await Printing.sharePdf(bytes: bytes, filename: 'taichi-flow-${widget.id}.pdf');
    } catch (_) {
      Toast.show(tr('printables.openFailed'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final guide = _guide;
    final premium = context.watch<AppState>().premium.active;
    final bytes = guide == null || isPrintableLocked(guide, premium) ? null : _bytes;
    return EnsoScaffold(
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, topInset(context) + 10, 20, 10),
            child: Row(
              children: [
                const BackBtn(),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    guide?.title ?? tr('printables.title'),
                    style: T.title.s(18),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: bytes == null
                ? Center(
                    child: _failed || guide == null || _bytes != null
                        ? Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              tr('printables.openFailed'),
                              style: T.bodySm.c(C.muted),
                              textAlign: TextAlign.center,
                            ),
                          )
                        : const CircularProgressIndicator(color: C.jade),
                  )
                : PdfPreview(
                    build: (_) => bytes,
                    useActions: false,
                    allowPrinting: false,
                    allowSharing: false,
                    canChangePageFormat: false,
                    canChangeOrientation: false,
                    canDebug: false,
                    dynamicLayout: false,
                    pdfFileName: 'taichi-flow-${widget.id}.pdf',
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    previewPageMargin: const EdgeInsets.only(bottom: 12),
                    scrollViewDecoration: const BoxDecoration(color: C.cream),
                    pdfPreviewPageDecoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: S.card,
                    ),
                    loadingWidget: const CircularProgressIndicator(color: C.jade),
                    onError: (context, error) => Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          tr('printables.openFailed'),
                          style: T.bodySm.c(C.muted),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
          ),
          if (bytes != null)
            Padding(
              padding: EdgeInsets.fromLTRB(20, 10, 20, bottomInset(context) + 12),
              child: Row(
                children: [
                  Expanded(
                    child: EnsoButton(
                      label: tr('printables.print'),
                      icon: LucideIcons.printer,
                      size: BtnSize.md,
                      onTap: _print,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: EnsoButton(
                      label: tr('printables.share'),
                      icon: LucideIcons.share2,
                      variant: BtnVariant.secondary,
                      size: BtnSize.md,
                      onTap: _share,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
