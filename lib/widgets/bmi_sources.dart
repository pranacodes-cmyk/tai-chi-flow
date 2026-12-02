import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../i18n/i18n.dart';
import '../theme/text.dart';
import '../theme/tokens.dart';

/// Visible citations next to every BMI figure (App Store guideline 1.4.1): onboarding
/// and Profile. Mirrored by web `BmiSources`.
class BmiSources extends StatelessWidget {
  const BmiSources({super.key});
  static const who = 'https://www.who.int/news-room/fact-sheets/detail/obesity-and-overweight';
  static const cdc = 'https://www.cdc.gov/bmi/adult-calculator/bmi-categories.html';
  @override
  Widget build(BuildContext context) {
    Widget link(String label, String url) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              children: [
                const Icon(LucideIcons.externalLink, size: 14, color: C.jadeDeep),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    style: T.caption.copyWith(
                      fontSize: 13,
                      color: C.jadeDeep,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('onboarding.bmiSourcesNote'), style: T.caption.copyWith(fontSize: 12, height: 1.45)),
        const SizedBox(height: 4),
        Text(tr('onboarding.bmiSourcesTitle'), style: T.caption.copyWith(fontSize: 12, fontWeight: FontWeight.w700, color: C.ink)),
        link(tr('onboarding.bmiSourceWho'), who),
        link(tr('onboarding.bmiSourceCdc'), cdc),
      ],
    );
  }
}
