import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../data/content.dart';
import '../data/models.dart';
import '../logic/logic.dart';
import '../state/app_state.dart';
import '../theme/text.dart';
import '../theme/tokens.dart';
import '../services/purchase_service.dart';
import '../widgets/cards.dart';
import '../widgets/demo_film.dart';
import '../widgets/feedback_sheet.dart';
import '../widgets/rate_sheet.dart';
import '../widgets/scaffold.dart';
import '../widgets/tab_shell.dart';
import '../widgets/ui.dart';
import '../i18n/i18n.dart';

/// Today, kept to three things: today's lesson, journey progress and short practice.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final c = Content.i;
    final now = DateTime.now();
    final today = dateKey(now);
    final stats = app.stats;
    final name = app.profile.name;
    final premium = app.premium.active;
    final showRate = shouldShowRateCard(app.ratedApp, app.history.length);

    // Journey stays primary; a different selected plan has its own compact slot.
    final active = app.activePlan;
    final plan = c.plan(todayPlanId()) ?? active;
    final secondaryId = todaySecondaryPlanId(active.id);
    final secondary = secondaryId == null ? null : c.plan(secondaryId);
    final warrior = c.plan('tai-chi-warrior-30');
    final secondaryDone = secondary == null
        ? const <int>[]
        : app.planProgress[secondary.id]?.completedDays ?? const <int>[];
    final completed =
        app.planProgress[plan.id]?.completedDays ?? const <int>[];
    final dayNumber = nextPlanDay(plan.days.length, completed);
    final day = plan.days[dayNumber - 1];
    final planDone = completed.length >= plan.days.length;
    final locked = !planDone && isDayLocked(plan, dayNumber, premium);
    final todayDone =
        completed.contains(dayNumber) ||
        app.history.any(
          (h) =>
              h.planId == plan.id &&
              h.day == dayNumber &&
              dateKey(h.completedAt) == today,
        );
    final freeDay = !premium && plan.premium && dayNumber <= plan.freeDays;

    final pick = freePickQuickId(now.hour);
    final quick = [
      ...c.quickSessions.where((q) => q.id == pick),
      ...c.quickSessions.where((q) => q.id != pick),
    ];
    final med =
        c.meditation(featuredMeditationId(now.hour, premium)) ??
        c.meditations.first;

    return EnsoScaffold(
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.only(
          top: topInset(context) + 18,
          bottom: tabBarSpace(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(now: now, name: name, streak: stats.streak),
            const SizedBox(height: 24),
            Reveal(
              delay: 0.05,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _LessonHero(
                  plan: plan,
                  day: day,
                  dayNumber: dayNumber,
                  completedCount: completed.length,
                  planDone: planDone,
                  locked: locked,
                  todayDone: todayDone,
                  freeDay: freeDay,
                  weightKg: app.profile.weightKg,
                  onStart: () => planDone
                      ? context.go('/courses')
                      : locked
                      ? context.push('/paywall?from=plan')
                      : context.push(
                          '/session/${planSessionId(plan.id, dayNumber)}',
                        ),
                  onOpen: () => context.push('/plan/${plan.id}'),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Reveal(
              delay: 0.1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _JourneyProgress(
                  done: completed.length,
                  total: plan.days.length,
                  streak: stats.streak,
                  onOpen: () => context.push('/plan/${plan.id}'),
                ),
              ),
            ),
            // Printable wall guides: the way to practise away from the screen.
            if (c.printables.isNotEmpty) ...[
              const SizedBox(height: 14),
              Reveal(
                delay: 0.11,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _CompactCard(
                    icon: LucideIcons.printer,
                    title: tr('printables.homeTitle'),
                    body: tr('printables.homeBody'),
                    onOpen: () => context.push('/printables'),
                  ),
                ),
              ),
            ],
            // Warrior as the personal pick uses its big film card below instead.
            if (secondary != null && secondary.id != warrior?.id) ...[
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(tr('planReady.personalized'), color: C.jade),
                    const SizedBox(height: 8),
                    Pressable(
                      onTap: () => context.push('/plan/${secondary.id}'),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: C.ivory, borderRadius: BorderRadius.circular(24), boxShadow: S.card),
                        child: Row(children: [
                          ClipRRect(borderRadius: BorderRadius.circular(16), child: SizedBox(width: 76, height: 88, child: EImage(img(secondary.image)))),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(secondary.title, style: T.label, maxLines: 2, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            Text(tr('home.doneOfTotalDays', {'done': secondaryDone.length, 'total': secondary.days.length}), style: T.caption.c(C.muted)),
                            const SizedBox(height: 4),
                            Text(secondaryDone.length >= secondary.days.length ? tr('courses.completed') : tr('courses.nextDayOfTotal', {'day': nextPlanDay(secondary.days.length, secondaryDone), 'total': secondary.days.length}), style: T.tiny.c(C.jadeDeep)),
                          ])),
                          const SizedBox(width: 8),
                          const Icon(LucideIcons.chevronRight, size: 20, color: C.jadeDeep),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (warrior != null) ...[
              const SizedBox(height: 20),
              if (secondary?.id == warrior.id) ...[
                Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Eyebrow(tr('planReady.personalized'), color: C.jade)),
                const SizedBox(height: 8),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Pressable(
                  onTap: () => context.push('/plan/${warrior.id}'),
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(color: C.forest, borderRadius: BorderRadius.circular(30), boxShadow: S.float),
                    child: AspectRatio(
                      aspectRatio: 4 / 5,
                      child: Stack(children: [
                        Positioned.fill(child: DemoFilm.lesson(film: 'lf-master-welcome-showcase')),
                        Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: G.scrim))),
                        Positioned(
                          left: 16,
                          top: 16,
                          right: 16,
                          child: Row(children: [
                            Flexible(
                              child: Glass(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  const Icon(LucideIcons.crown, size: 14, color: C.gold),
                                  const SizedBox(width: 6),
                                  Flexible(child: Text(trTag(warrior.level), overflow: TextOverflow.ellipsis, style: T.label.c(C.ivory))),
                                ]),
                              ),
                            ),
                          ]),
                        ),
                        Positioned(
                          left: 20,
                          right: 20,
                          bottom: 20,
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(warrior.title, style: T.displayMd.c(C.ivory)),
                            const SizedBox(height: 6),
                            Text(warrior.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.body.c(C.ivory.withValues(alpha: .85))),
                            const SizedBox(height: 16),
                            Container(
                              height: 52,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              decoration: BoxDecoration(gradient: G.gold, borderRadius: BorderRadius.circular(999)),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                const Icon(LucideIcons.play, size: 18, color: C.ink),
                                const SizedBox(width: 8),
                                Flexible(child: Text(tr('home.startDay', {'day': nextPlanDay(warrior.days.length, app.planProgress[warrior.id]?.completedDays ?? const <int>[])}), overflow: TextOverflow.ellipsis, style: T.label.c(C.ink))),
                              ]),
                            ),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ],
            if (!premium) ...[
              const SizedBox(height: 14),
              Reveal(
                delay: 0.13,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _PlusOfferCard(
                    variant: paywallVariant('home', 'standard', app.paywallOffer),
                    onOpen: () => context.push('/paywall?from=home'),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 36),
            Reveal(
              delay: 0.16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    tr('home.shortPractice'),
                    action: tr('common.seeAll'),
                    onAction: () => context.go('/courses?view=classes'),
                  ),
                  HScroll(children: [for (final q in quick) QuickCard(q)]),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _MeditationCard(
                      med: med,
                      evening: now.hour >= 17 || now.hour < 5,
                      onTap: () => context.push('/meditation/${med.id}'),
                    ),
                  ),
                ],
              ),
            ),
            // Rating card for people who already practised twice and have not rated yet.
            if (showRate) ...[
              const SizedBox(height: 28),
              Reveal(
                delay: 0.18,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _CompactCard(
                    icon: LucideIcons.star,
                    title: tr('rate.enjoyingTaiChiFlow'),
                    body: tr('rate.quickRatingHelps'),
                    onOpen: () => showRateSheet(context, app),
                  ),
                ),
              ),
            ],
            // Feedback at the end of Today, because few people open Profile to find it.
            SizedBox(height: showRate ? 12 : 28),
            Reveal(
              delay: 0.18,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _CompactCard(
                  icon: LucideIcons.messagesSquare,
                  title: tr('feedback.whatWouldMakeBetter'),
                  body: tr('feedback.shareIdea'),
                  onOpen: () => showFeedbackSheet(context),
                ),
              ),
            ),
            const SizedBox(height: 40),
            Center(
              child: Reveal(
                delay: 0.4,
                dy: 0,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    tr('home.notAWorkout'),
                    textAlign: TextAlign.center,
                    style: T.serifAccent.copyWith(
                      fontSize: 18.4,
                      color: C.muted,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.now, required this.name, required this.streak});
  final DateTime now;
  final String name;
  final int streak;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(DateFormat('EEEE, MMM d', appLocale).format(now)),
                const SizedBox(height: 6),
                // One line that scales down instead of breaking mid-word (Japanese greetings).
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    tr('home.greetingLine', {
                      'greeting': greeting(now.hour),
                      'hasName': name.isNotEmpty ? 'yes' : 'no',
                    }),
                    style: T.displayMd,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    name.isNotEmpty ? name : tr('home.friendFallback'),
                    maxLines: 1,
                    softWrap: false,
                    style: T.serifAccent.copyWith(
                      fontSize: 30,
                      color: C.jadeDeep,
                      height: 1.1,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Semantics(
                  button: true,
                  label: tr('home.streakSemantics', {'n': streak}),
                  child: Pressable(
                    onTap: () => context.push('/history'),
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: C.ivory,
                        borderRadius: BorderRadius.circular(44),
                        boxShadow: S.soft,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            streak > 0
                                ? Icons.local_fire_department_rounded
                                : LucideIcons.flame,
                            size: 19,
                            color: streak > 0 ? C.terracotta : C.muted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$streak',
                            style: T.label
                                .copyWith(fontWeight: FontWeight.w700)
                                .tab,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: tr('home.profileLabel'),
                  child: Pressable(
                    onTap: () => context.go('/profile'),
                    child: Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: G.jade,
                        shape: BoxShape.circle,
                        boxShadow: S.glow,
                      ),
                      child: Text(
                        (name.isNotEmpty ? name : 'E')[0].toUpperCase(),
                        style: T.label.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: C.ivory,
                        ),
                      ),
                    ),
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

/// Compact icon card on Today: the printable wall guides and the feedback form.
class _CompactCard extends StatelessWidget {
  const _CompactCard({required this.icon, required this.title, required this.body, required this.onOpen});
  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
        decoration: BoxDecoration(
          color: C.ivory,
          borderRadius: BorderRadius.circular(30),
          boxShadow: S.card,
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: C.jadeSoft,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, size: 24, color: C.jadeDeep),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: T.label.s(16)),
                  const SizedBox(height: 2),
                  Text(body, style: T.caption.c(C.muted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(LucideIcons.chevronRight, size: 20, color: C.jadeDeep),
          ],
        ),
      ),
    );
  }
}

/// Today's lesson: one big card with the day, what is new today and a single clear action.
class _LessonHero extends StatelessWidget {
  const _LessonHero({
    required this.plan,
    required this.day,
    required this.dayNumber,
    required this.completedCount,
    required this.planDone,
    required this.locked,
    required this.todayDone,
    required this.freeDay,
    required this.weightKg,
    required this.onStart,
    required this.onOpen,
  });
  final Plan plan;
  final PlanDay day;
  final int dayNumber, completedCount;
  final bool planDone, locked, todayDone, freeDay;
  final double weightKg;
  final VoidCallback onStart, onOpen;

  @override
  Widget build(BuildContext context) {
    final total = plan.days.length;
    final pct = completedCount / total;
    final meta = T.caption.copyWith(
      fontSize: 14,
      color: C.ivory.withValues(alpha: 0.8),
    );
    final cta = locked
        ? tr('home.unlockDay', {'day': dayNumber})
        : planDone
        ? tr('home.chooseNextCourse')
        : todayDone
        ? tr('home.doneTapPracticeAgain')
        : tr('home.startDay', {'day': dayNumber});
    // grows past its usual height instead of letting long titles or large text run under the top chips
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 456),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        boxShadow: S.float,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.bottomLeft,
        children: [
          Positioned.fill(child: KenBurns(child: EImage(img(plan.image)))),
          Positioned.fill(
            child: DecoratedBox(decoration: BoxDecoration(gradient: G.scrim)),
          ),
          Positioned(
            left: 16,
            right: 16,
            top: 16,
            child: Row(
              children: [
                Flexible(
                  child: Glass(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Text(
                      planDone ? tr('home.courseComplete') : tr('home.dayOfTotal', {'day': dayNumber, 'total': total}),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T.tiny.c(C.ivory),
                    ),
                  ),
                ),
                if (freeDay) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: C.ivory,
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: Text(tr('common.free'), style: T.tiny.c(C.jadeDeep)),
                  ),
                ],
                const Spacer(),
                Ring(
                  value: pct,
                  size: 46,
                  stroke: 4.5,
                  track: C.ivory.withValues(alpha: 0.25),
                  bar: C.ivory,
                  child: Text(
                    '${(pct * 100).round()}%',
                    style: T.tiny
                        .copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: C.ivory,
                        )
                        .tab,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 78, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(
                  locked ? tr('home.todaysLessonPlus') : tr('home.todaysLesson'),
                  color: C.ivory.withValues(alpha: 0.7),
                ),
                const SizedBox(height: 6),
                Text(
                  plan.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: T.displayLg.copyWith(fontSize: 30, color: C.ivory),
                ),
                const SizedBox(height: 6),
                Text(
                  planDone ? tr('home.youDidIt') : tr('home.dayTitle', {'day': dayNumber, 'title': day.title}),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: T.label.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: C.ivory.withValues(alpha: 0.92),
                  ),
                ),
                const SizedBox(height: 8),
                if (!planDone)
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(formatMinutes(totalSeconds(day.items)), style: meta),
                      const Dot(),
                      Text(tr('common.kcal', {'n': kcalForWeight(day.kcal, weightKg)}), style: meta),
                      const Dot(),
                      Text(tr('home.moves', {'n': day.items.length}), style: meta),
                    ],
                  ),
                if (locked) ...[
                  const SizedBox(height: 10),
                  Text(
                    plan.freeDays > 0
                        ? tr('home.freeDaysDoneUnlock', {'day': dayNumber, 'total': total})
                        : tr('home.coursePartOfPlus'),
                    style: T.caption.copyWith(
                      fontSize: 13.5,
                      color: C.ivory.withValues(alpha: 0.85),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: cta,
                        excludeSemantics: true,
                        child: Pressable(
                          onTap: onStart,
                          child: Container(
                            height: 56,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: locked ? null : C.ivory,
                              gradient: locked ? G.gold : null,
                              borderRadius: BorderRadius.circular(56),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  locked
                                      ? LucideIcons.crown
                                      : planDone
                                      ? LucideIcons.arrowRight
                                      : todayDone
                                      ? LucideIcons.check
                                      : Icons.play_arrow_rounded,
                                  size: locked || planDone || todayDone
                                      ? 20
                                      : 24,
                                  color: C.ink,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    cta,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: T.label.copyWith(fontSize: 17),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    CircleBtn(
                      icon: LucideIcons.arrowRight,
                      tone: Tone.dark,
                      size: 56,
                      label: tr('home.viewAllDays', {'total': total}),
                      onTap: onOpen,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The one Plus offer this person was shown on the paywall (normal, trial, gift or the
/// lower price revealed after closing it) — never a different deal.
class _PlusOfferCard extends StatelessWidget {
  const _PlusOfferCard({required this.variant, required this.onOpen});
  final String variant;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final offer = PurchaseService.localized(switch (variant) {
      'exit' => exitOffer,
      'gift' => giftOffers.first,
      'regular' => regularOffers.first,
      _ => standardOffers.first,
    });
    final title = switch (variant) {
      'exit' => tr('paywall.lowerPriceReady'),
      'regular' => tr('paywall.trialReady'),
      _ => tr('paywall.everyCourseEveryClass'),
    }.replaceAll('\n', ' ');
    final detail = switch (variant) {
      'exit' => tr('paywall.lowerPriceDetail', {'price': offer.price}),
      'regular' => tr('paywall.trialDetail'),
      _ => '${offer.price} ${tr('paywall.perPeriodLower', {'period': offer.period})}',
    };
    final cta = switch (variant) {
      'exit' => tr('paywall.seeLowerPrice'),
      'regular' => tr('paywall.startTrialDays', {'days': offer.trialDays}),
      _ => tr('common.continueWithPlus'),
    };
    return Semantics(
      button: true,
      label: '$title. $detail',
      excludeSemantics: true,
      child: Pressable(
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          decoration: BoxDecoration(gradient: G.jade, borderRadius: BorderRadius.circular(30), boxShadow: S.card),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(LucideIcons.crown, size: 16, color: C.goldSoft),
              const SizedBox(width: 7),
              Expanded(child: Eyebrow(tr('paywall.plusBadge'), color: C.goldSoft)),
              if (offer.strike != null)
                Text(offer.strike!, style: T.caption.copyWith(color: C.ivory.withValues(alpha: 0.6), decoration: TextDecoration.lineThrough, decorationColor: C.ivory)),
            ]),
            const SizedBox(height: 8),
            Text(title, style: T.title.copyWith(fontSize: 20, color: C.ivory)),
            const SizedBox(height: 4),
            Text(detail, style: T.bodySm.copyWith(color: C.ivory.withValues(alpha: 0.85))),
            const SizedBox(height: 14),
            Container(
              height: 48,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(gradient: G.gold, borderRadius: BorderRadius.circular(999)),
              child: Text(cta, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.bodySm.copyWith(fontWeight: FontWeight.w700, color: C.ink)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Compact journey progress: days done, streak and the way into every day of the course.
class _JourneyProgress extends StatelessWidget {
  const _JourneyProgress({
    required this.done,
    required this.total,
    required this.streak,
    required this.onOpen,
  });
  final int done, total, streak;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tr('home.journeyProgressSemantics', {'done': done, 'total': total, 'streak': streak}),
      excludeSemantics: true,
      child: Pressable(
        onTap: onOpen,
        child: ECard(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Eyebrow(tr('home.yourProgress'), color: C.jade),
                  ),
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            tr('home.viewAllDays', {'total': total}),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: T.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: C.jadeDeep,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          LucideIcons.chevronRight,
                          size: 16,
                          color: C.jadeDeep,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 14,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    tr('home.doneOfTotalDays', {'done': done, 'total': total}),
                    style: T.title.copyWith(fontSize: 19),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        streak > 0
                            ? Icons.local_fire_department_rounded
                            : LucideIcons.flame,
                        size: 17,
                        color: streak > 0 ? C.terracotta : C.muted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        tr('home.streakDayStreak', {'n': streak}),
                        style: T.caption.copyWith(
                          fontWeight: FontWeight.w600,
                          color: C.ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Bar(value: total == 0 ? 0 : done / total, height: 6),
            ],
          ),
        ),
      ),
    );
  }
}

class _MeditationCard extends StatelessWidget {
  const _MeditationCard({
    required this.med,
    required this.evening,
    required this.onTap,
  });
  final Meditation med;
  final bool evening;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tr('home.meditationSemantics', {'title': med.title, 'minutes': med.minutes}),
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: Container(
          height: 172,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            boxShadow: S.card,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              EImage(img(med.image)),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF111A15).withValues(alpha: 0.85),
                      const Color(0xFF111A15).withValues(alpha: 0.1),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 20,
                top: 0,
                bottom: 0,
                right: 84,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(
                      evening
                          ? tr('home.windDownMin', {'n': med.minutes})
                          : tr('home.meditateMin', {'n': med.minutes}),
                      color: C.ivory.withValues(alpha: 0.7),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      med.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: T.displayMd.c(C.ivory),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      med.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: T.caption.c(C.ivory.withValues(alpha: 0.75)),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 20,
                bottom: 20,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: C.ivory,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    size: 28,
                    color: C.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
