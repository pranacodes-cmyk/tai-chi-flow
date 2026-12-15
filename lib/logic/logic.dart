// Pure business rules — 1:1 mirror of src/lib/logic.ts. Any change must be applied to both.
import 'dart:math' as math;

import '../data/content.dart';
import '../data/models.dart';
import '../i18n/i18n.dart';

const restBetweenSec = 10;

/// Tai Chi Foundations: the course every standing newcomer starts with.
/// The flagship 30-Day Tai Chi Journey: Today's main lesson and every standing newcomer's default plan.
const journeyId = 'tai-chi-journey-30';
const defaultPlanId = journeyId;
const baseWeightKg = 70.0;

class Profile {
  String name,
      gender,
      ageGroup,
      bodyType,
      activity,
      flexibilityCheck,
      balanceCheck,
      units,
      style;
  List<String> goals, zones, limitations;
  double heightCm, weightKg, targetWeightKg;
  int stress, dailyMinutes;

  Profile({
    this.name = '',
    this.gender = '',
    this.ageGroup = '',
    this.bodyType = '',
    this.activity = '',
    this.flexibilityCheck = '',
    this.balanceCheck = '',
    this.units = 'metric',
    this.style = '',
    List<String>? goals,
    List<String>? zones,
    List<String>? limitations,
    this.heightCm = 168,
    this.weightKg = 72,
    this.targetWeightKg = 66,
    this.stress = 3,
    this.dailyMinutes = 10,
  }) : goals = goals ?? [],
       zones = zones ?? [],
       limitations = limitations ?? [];

  bool get imperial => units == 'imperial';

  Map<String, dynamic> toJson() => {
    'name': name,
    'gender': gender,
    'ageGroup': ageGroup,
    'goals': goals,
    'bodyType': bodyType,
    'zones': zones,
    'activity': activity,
    'flexibilityCheck': flexibilityCheck,
    'balanceCheck': balanceCheck,
    'limitations': limitations,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'targetWeightKg': targetWeightKg,
    'units': units,
    'style': style,
    'stress': stress,
    'dailyMinutes': dailyMinutes,
  };

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
    name: j['name'] ?? '',
    gender: j['gender'] ?? '',
    ageGroup: j['ageGroup'] ?? '',
    goals: (j['goals'] as List? ?? []).cast<String>().toList(),
    bodyType: j['bodyType'] ?? '',
    zones: (j['zones'] as List? ?? []).cast<String>().toList(),
    activity: j['activity'] ?? '',
    flexibilityCheck: j['flexibilityCheck'] ?? '',
    balanceCheck: j['balanceCheck'] ?? '',
    limitations: (j['limitations'] as List? ?? []).cast<String>().toList(),
    heightCm: (j['heightCm'] as num? ?? 168).toDouble(),
    weightKg: (j['weightKg'] as num? ?? 72).toDouble(),
    targetWeightKg: (j['targetWeightKg'] as num? ?? 66).toDouble(),
    units: j['units'] ?? 'metric',
    style: j['style'] ?? '',
    stress: (j['stress'] as num? ?? 3).toInt(),
    dailyMinutes: (j['dailyMinutes'] as num? ?? 10).toInt(),
  );

  Profile copy() => Profile.fromJson(toJson());

  String getString(String field) => (toJson()[field] ?? '').toString();
  List<String> getList(String field) =>
      (toJson()[field] as List? ?? []).cast<String>();
}

class HistoryEntry {
  final String id, sessionId, title, kind, image;
  final String? planId;
  final int? day;
  final DateTime completedAt;
  final int durationSec, kcal;
  int? feeling;

  /// Calm check-in of a guided lesson (1–10), before and after the practice.
  final int? calmBefore, calmAfter;

  HistoryEntry({
    required this.id,
    required this.sessionId,
    required this.title,
    required this.kind,
    required this.image,
    this.planId,
    this.day,
    required this.completedAt,
    required this.durationSec,
    required this.kcal,
    this.feeling,
    this.calmBefore,
    this.calmAfter,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'sessionId': sessionId,
    'title': title,
    'kind': kind,
    'image': image,
    if (planId != null) 'planId': planId,
    if (day != null) 'day': day,
    'completedAt': completedAt.toIso8601String(),
    'durationSec': durationSec,
    'kcal': kcal,
    if (feeling != null) 'feeling': feeling,
    if (calmBefore != null) 'calmBefore': calmBefore,
    if (calmAfter != null) 'calmAfter': calmAfter,
  };

  factory HistoryEntry.fromJson(Map<String, dynamic> j) => HistoryEntry(
    id: j['id'],
    sessionId: j['sessionId'],
    title: j['title'],
    kind: j['kind'],
    image: j['image'],
    planId: j['planId'],
    day: (j['day'] as num?)?.toInt(),
    completedAt: DateTime.parse(j['completedAt']).toLocal(),
    durationSec: (j['durationSec'] as num).toInt(),
    kcal: (j['kcal'] as num).toInt(),
    feeling: (j['feeling'] as num?)?.toInt(),
    calmBefore: (j['calmBefore'] as num?)?.toInt(),
    calmAfter: (j['calmAfter'] as num?)?.toInt(),
  );
}

class Session {
  final String id, kind, title, subtitle, image;
  final List<SessionItem> items;
  final int restSec, baseKcal;
  final String? planId;
  final int? day;

  /// Guided lessons: tutor welcome / congratulations films and the calm check-in.
  final LessonTutor? intro, outro;
  final bool check;

  /// Coach voice of the course (Plan.voice), spoken by the player.
  final String? voice;
  const Session({
    required this.id,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.image,
    required this.items,
    required this.restSec,
    required this.baseKcal,
    this.planId,
    this.day,
    this.intro,
    this.outro,
    this.check = false,
    this.voice,
  });
}

// ------------------------------------------------------------ dates

String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime addDays(DateTime d, int n) =>
    DateTime(d.year, d.month, d.day + n, d.hour, d.minute);
int dayOfYear(DateTime d) =>
    DateTime(d.year, d.month, d.day).difference(DateTime(d.year, 1, 1)).inDays +
    1;

// ------------------------------------------------------------ language

/// Languages the app ships in; English is the source language.
const supportedLanguages = ['en', 'es', 'pt', 'de', 'fr', 'it', 'ja'];

/// Each language's own name, shown in the language picker.
const languageNames = {
  'en': 'English',
  'es': 'Español',
  'pt': 'Português',
  'de': 'Deutsch',
  'fr': 'Français',
  'it': 'Italiano',
  'ja': '日本語',
};

/// The app language: the person's saved choice, else the first device language we ship, else English.
String resolveLanguage(String? saved, List<String> deviceLocales) {
  if (saved != null && supportedLanguages.contains(saved)) return saved;
  for (final l in deviceLocales) {
    final primary = l.toLowerCase().split(RegExp('[-_]')).first;
    if (supportedLanguages.contains(primary)) return primary;
  }
  return 'en';
}

/// Device-voice locales for the coach fallback, most preferred first (prefix match on the
/// voice's locale). English stays US/UK only; other languages prefer the accent of the clips.
List<String> fallbackVoiceLocales(String lang) => const {
  'en': ['en-us', 'en-gb'],
  'es': ['es-mx', 'es-us', 'es-419', 'es-es', 'es'],
  'pt': ['pt-br', 'pt'],
  'de': ['de-de', 'de'],
  'fr': ['fr-fr', 'fr'],
  'it': ['it-it', 'it'],
  'ja': ['ja-jp', 'ja'],
}[lang] ?? const ['en-us', 'en-gb'];

/// Rank of a device voice locale for [lang] (lower is better), or null when it must not be used.
int? fallbackVoiceRank(String lang, String locale) {
  final l = locale.toLowerCase().replaceAll('_', '-');
  final prefs = fallbackVoiceLocales(lang);
  for (var i = 0; i < prefs.length; i++) {
    if (l == prefs[i] || l.startsWith('${prefs[i]}-')) return i;
  }
  return null;
}

String greeting(int hour) {
  if (hour < 5) return tr('greet.evening');
  if (hour < 12) return tr('greet.morning');
  if (hour < 17) return tr('greet.afternoon');
  return tr('greet.evening');
}

/// Rating prompt: once per calendar day after a completed session, until the person has rated (4–5 stars sent to the store, or private feedback sent).
bool shouldAskRating(bool rated, String? lastAskedDay, String todayKey) =>
    !rated && lastAskedDay != todayKey;

/// 4–5 stars go to the store review; 1–3 stars open private feedback instead.
bool ratingGoesToStore(int stars) => stars >= 4;

/// Today shows a rating card to people who finished at least two sessions and have not rated yet.
bool shouldShowRateCard(bool rated, int sessionsDone) => !rated && sessionsDone >= 2;

/// Meditate tab's featured card: a free pick for people without Plus, so the first thing they see plays.
String featuredMeditationId(int hour, bool premium) {
  if (hour >= 17) return premium ? 'moonlit-lake' : 'evening-wind-down';
  return 'morning-clarity';
}

/// Free quick session featured on Today for people without Plus: morning wake-up, evening unwind, desk reset in between.
String freePickQuickId(int hour) {
  if (hour >= 5 && hour < 12) return 'morning-energy-boost';
  if (hour >= 17 || hour < 5) return 'evening-relax-stretch';
  return 'desk-break-routine';
}

/// Plus unlocks the Journey; it never replaces it or changes saved progress.
String todayPlanId() => journeyId;

/// A different selected course stays available without duplicating the Journey.
String? todaySecondaryPlanId(String activePlanId) =>
    activePlanId == journeyId ? null : activePlanId;

/// After finishing a plan day: the next day when it exists and is locked for this person (the finish
/// screen previews it with a Plus offer), else null.
int? lockedNextDay(Plan plan, int finishedDay, bool premium) {
  final next = finishedDay + 1;
  return next <= plan.days.length && isDayLocked(plan, next, premium)
      ? next
      : null;
}

// ------------------------------------------------------------ body

double bmi(double heightCm, double weightKg) {
  final m = heightCm / 100;
  if (m <= 0) return 0;
  return (weightKg / (m * m) * 10).round() / 10;
}

String bmiCategory(double v) {
  if (v < 18.5) return 'Underweight';
  if (v < 25) return 'Healthy';
  if (v < 30) return 'Overweight';
  return 'Obese';
}

int kgToLb(double kg) => (kg * 2.20462).round();
double lbToKg(num lb) => (lb / 2.20462 * 10).round() / 10;
({int ft, int inch}) cmToFtIn(double cm) {
  final total = (cm / 2.54).round();
  return (ft: total ~/ 12, inch: total % 12);
}

int ftInToCm(int ft, int inch) => ((ft * 12 + inch) * 2.54).round();

String _trim(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
String formatWeight(double kg, String units) => units == 'imperial'
    ? '${kgToLb(kg)} lb'
    : '${_trim((kg * 10).round() / 10)} kg';
String formatHeight(double cm, String units) {
  if (units == 'imperial') {
    final r = cmToFtIn(cm);
    return '${r.ft}′${r.inch}″';
  }
  return '${cm.round()} cm';
}

int predictWeeks(double currentKg, double targetKg) {
  final diff = (currentKg - targetKg).abs();
  return math.min(26, math.max(4, (diff / 0.5).ceil()));
}

DateTime predictTargetDate(double currentKg, double targetKg, DateTime from) =>
    addDays(from, predictWeeks(currentKg, targetKg) * 7);

List<double> predictionCurve(
  double currentKg,
  double targetKg, [
  int points = 6,
]) {
  return List.generate(points, (i) {
    final t = i / (points - 1);
    final eased = 1 - math.pow(1 - t, 2.2).toDouble();
    return ((currentKg + (targetKg - currentKg) * eased) * 10).round() / 10;
  });
}

// ------------------------------------------------------------ personalization

String recommendPlanId({
  required List<String> goals,
  required String style,
  required List<String> limitations,
  required String ageGroup,
}) {
  final g = goals.toSet();
  final seated = limitations.contains('mobility') || style == 'chair';
  if (seated) {
    return g.contains('weight') ? 'chair-yoga-weight-loss' : 'seated-tai-chi';
  }
  if (g.contains('weight')) return 'weight-loss-walking';
  if (style == 'walking') return 'tai-chi-walking-30';
  if (style == 'qigong') return 'standing-qigong-14';
  return defaultPlanId;
}

/// Which daily practice suits this person: seated for limited mobility or chair lovers, the 30-Day Journey otherwise.
String dailyPlanId({
  required List<String> limitations,
  required String style,
}) => limitations.contains('mobility') || style == 'chair'
    ? 'seated-tai-chi'
    : defaultPlanId;

String recommendFor(Profile p) => recommendPlanId(
  goals: p.goals,
  style: p.style,
  limitations: p.limitations,
  ageGroup: p.ageGroup,
);

// ------------------------------------------------------------ sessions

/// Rest before step [i]: legacy steps rest between movements; a step with a "watch first" demo (`w`, even 0) does not.
int restBefore(List<SessionItem> items, int i, [int restSec = restBetweenSec]) =>
    i > 0 && i < items.length && items[i].w == null ? restSec : 0;

/// Whole lesson length: practice + demos + rests.
int totalSeconds(List<SessionItem> items, [int restSec = restBetweenSec]) {
  var n = 0;
  for (var i = 0; i < items.length; i++) {
    n += items[i].s + (items[i].w ?? 0) + restBefore(items, i, restSec);
  }
  return n;
}

/// Timed cues due at [elapsed] seconds of practice that have not been spoken yet ([spoken] = how many already were).
List<StepCue> dueCues(SessionItem item, double elapsed, int spoken) => [
  for (final c in item.c.skip(spoken))
    if (c.t <= elapsed) c,
];

/// Calm check-in change (after − before), or null unless both answers are on the 1–10 scale.
int? calmChange(int? before, int? after) {
  bool ok(int? n) => n != null && n >= 1 && n <= 10;
  return ok(before) && ok(after) ? after! - before! : null;
}

/// Word for a calm answer: 1–3 restless, 4–6 in between, 7–8 calm, 9–10 deeply calm.
String calmWordKey(int n) => n <= 3
    ? 'player.calmRestless'
    : n <= 6
    ? 'player.calmBetween'
    : n <= 8
    ? 'player.calmCalm'
    : 'player.calmDeep';

/// Highest Yang 24 form number learned in these steps' unlock cards (0 when none).
int formsLearned(List<SessionItem> items) => items.fold(
  0,
  (n, it) => it.u?.k == 'form' && it.u?.n != null ? math.max(n, it.u!.n!) : n,
);

/// The new skills a lesson teaches, once each: guided steps at teaching level 1, else steps that
/// unlock a skill (single-pass lessons; works in every language), else legacy steps labelled
/// "New today" (English content), without repeats.
List<SessionItem> newSkillItems(List<SessionItem> items) {
  final guided = items.where((it) => it.lv?.n == 1).toList();
  final unlocked = items.where((it) => it.u != null).toList();
  final pick = guided.isNotEmpty
      ? guided
      : unlocked.isNotEmpty
          ? unlocked
          : items.where((it) => it.p == 'New today').toList();
  final seen = <String>{};
  return [
    for (final it in pick)
      if (seen.add(it.e)) it,
  ];
}

// ------------------------------------------------------------ player phases

/// What the lesson player shows: tutor welcome, calm check-in, the first-step countdown,
/// the "watch first" demo, the practice, the rest before a legacy step, the celebration card,
/// the closing check-in, the tutor's congratulations, then done (web `PlayerPhase`).
enum PlayerPhase { intro, checkBefore, ready, watch, work, rest, unlock, checkAfter, outro, done }

/// One player phase for step [index]; [seconds] 0 = waits for the person (films, check-ins).
class PlayerStep {
  final PlayerPhase phase;
  final int index, seconds;
  const PlayerStep(this.phase, this.index, this.seconds);
  @override
  bool operator ==(Object other) =>
      other is PlayerStep && other.phase == phase && other.index == index && other.seconds == seconds;
  @override
  int get hashCode => Object.hash(phase, index, seconds);
  @override
  String toString() => 'PlayerStep(${phase.name}, $index, $seconds)';
}

const int readySec = 3;
const int unlockSec = 5;

/// How step [i] begins: its demo, straight into the practice, or (legacy) a countdown/rest first.
PlayerStep stepEntry(Session s, int i) {
  final it = s.items[i];
  if (it.w != null) {
    return it.w! > 0
        ? PlayerStep(PlayerPhase.watch, i, it.w!)
        : PlayerStep(PlayerPhase.work, i, it.s);
  }
  if (i == 0) return const PlayerStep(PlayerPhase.ready, 0, readySec);
  return s.restSec > 0
      ? PlayerStep(PlayerPhase.rest, i, s.restSec)
      : PlayerStep(PlayerPhase.work, i, it.s);
}

PlayerStep _afterPractice(Session s) {
  final last = s.items.length - 1;
  if (s.check) return PlayerStep(PlayerPhase.checkAfter, last, 0);
  if (s.outro != null) return PlayerStep(PlayerPhase.outro, last, 0);
  return PlayerStep(PlayerPhase.done, last, 0);
}

/// Demo steps per lesson on which the coach says "Watch first" / "Your turn" out loud.
const turnAnnouncements = 2;

/// Whether the coach announces "Watch first" / "Your turn" on step [index]: only on the first
/// [turnAnnouncements] demo steps of a lesson (steps with a `w`), because after that the person
/// knows the rhythm and the badges on the film say it silently (web `announcesTurn`).
bool announcesTurn(List<SessionItem> items, int index) {
  var before = 0;
  for (var k = 0; k < index && k < items.length; k++) {
    if (items[k].w != null) before++;
  }
  return before < turnAnnouncements;
}

PlayerStep firstPlayerStep(Session s) {
  if (s.intro != null) return const PlayerStep(PlayerPhase.intro, 0, 0);
  if (s.check) return const PlayerStep(PlayerPhase.checkBefore, 0, 0);
  return stepEntry(s, 0);
}

PlayerStep nextPlayerStep(Session s, PlayerStep cur) {
  final i = cur.index;
  PlayerStep afterStep() =>
      i < s.items.length - 1 ? stepEntry(s, i + 1) : _afterPractice(s);
  switch (cur.phase) {
    case PlayerPhase.intro:
      return s.check
          ? const PlayerStep(PlayerPhase.checkBefore, 0, 0)
          : stepEntry(s, 0);
    case PlayerPhase.checkBefore:
      return stepEntry(s, 0);
    case PlayerPhase.ready:
    case PlayerPhase.watch:
    case PlayerPhase.rest:
      return PlayerStep(PlayerPhase.work, i, s.items[i].s);
    case PlayerPhase.work:
      return s.items[i].u != null
          ? PlayerStep(PlayerPhase.unlock, i, unlockSec)
          : afterStep();
    case PlayerPhase.unlock:
      return afterStep();
    case PlayerPhase.checkAfter:
      return s.outro != null
          ? PlayerStep(PlayerPhase.outro, i, 0)
          : PlayerStep(PlayerPhase.done, i, 0);
    case PlayerPhase.outro:
    case PlayerPhase.done:
      return PlayerStep(PlayerPhase.done, i, 0);
  }
}

/// Skip forward: a demo jumps to its practice; anything else to the next step (or the closing phases).
PlayerStep skipPlayerStep(Session s, PlayerStep cur) {
  if (cur.phase == PlayerPhase.watch) {
    return PlayerStep(PlayerPhase.work, cur.index, s.items[cur.index].s);
  }
  if (cur.phase == PlayerPhase.intro || cur.phase == PlayerPhase.checkBefore) {
    return nextPlayerStep(s, cur);
  }
  return cur.index < s.items.length - 1
      ? stepEntry(s, cur.index + 1)
      : _afterPractice(s);
}

int kcalForWeight(int baseKcal, double weightKg) =>
    math.max(1, (baseKcal * weightKg / baseWeightKg).round());

int itemsKcal(List<SessionItem> items) => items
    .fold<double>(
      0,
      (s, it) => s + (Content.i.exercise(it.e)?.kcalPerMin ?? 3) * (it.s / 60),
    )
    .round();

String planSessionId(String planId, int day) => 'plan:$planId:$day';

Session? resolveSession(String id) {
  final parts = id.split(':');
  final kind = parts[0];
  final a = parts.length > 1 ? parts[1] : null;
  final b = parts.length > 2 ? parts[2] : null;
  final c = Content.i;
  if (kind == 'quick' && a != null) {
    final q = c.quick(a);
    if (q == null) return null;
    return Session(
      id: id,
      kind: 'quick',
      title: q.title,
      subtitle: q.subtitle,
      image: q.image,
      items: q.items,
      restSec: restBetweenSec,
      baseKcal: q.kcal,
    );
  }
  if (kind == 'plan' && a != null && b != null) {
    final plan = c.plan(a);
    final dayNum = int.tryParse(b);
    final day = plan?.days.where((d) => d.day == dayNum).firstOrNull;
    if (plan == null || day == null) return null;
    return Session(
      id: id,
      kind: 'plan',
      title: plan.isSingleSession
          ? plan.title
          : tr('common.dayTitle', {'day': day.day, 'title': day.title}),
      subtitle: plan.isSingleSession ? trTag(plan.group) : plan.title,
      image: plan.image,
      items: day.items,
      restSec: restBetweenSec,
      baseKcal: day.kcal,
      intro: day.intro,
      outro: day.outro,
      voice: plan.voice,
      check: day.check,
      planId: plan.id,
      day: day.day,
    );
  }
  if (kind == 'cat' && a != null) {
    final cat = c.category(a);
    if (cat == null) return null;
    return Session(
      id: id,
      kind: 'category',
      title: cat.name,
      subtitle: cat.tagline,
      image: cat.image,
      items: cat.items,
      restSec: restBetweenSec,
      baseKcal: cat.kcal,
    );
  }
  if (kind == 'ex' && a != null) {
    final ex = c.exercise(a);
    if (ex == null) return null;
    final items = [SessionItem(ex.id, ex.durationSec * 2)];
    return Session(
      id: id,
      kind: 'exercise',
      title: ex.name,
      subtitle: tr('session.singlePractice'),
      image: ex.image,
      items: items,
      restSec: 0,
      baseKcal: itemsKcal(items),
    );
  }
  return null;
}

int nextPlanDay(int totalDays, List<int> completed) {
  final done = completed.toSet();
  for (var d = 1; d <= totalDays; d++) {
    if (!done.contains(d)) return d;
  }
  return totalDays;
}

/// Free programs are fully open; premium programs open their first `freeDays` days.
bool isDayLocked(Plan plan, int day, bool premium) =>
    !premium && plan.premium && day > plan.freeDays;

/// A program that cannot be started at all without TaiChi Flow Plus.
bool isPlanLocked(Plan plan, bool premium) => isDayLocked(plan, 1, premium);

/// A printable guide that needs TaiChi Flow Plus (free guides are open to everyone).
bool isPrintableLocked(Printable p, bool premium) => p.premium && !premium;

bool isMeditationLocked(String id, bool premium) {
  final m = Content.i.meditation(id);
  return m != null && m.premium && !premium;
}

// ------------------------------------------------------------ meditation & breathing timeline

/// Breath phase [sec] whole seconds into a round of [pattern] (`[in, hold, out, rest]`, zero-length
/// phases skipped): phase index 0–3, whole seconds left in it, whether [sec] is its first second
/// (when the cue is spoken) and which cycle it belongs to (web `breathAt`).
({int phase, int left, bool start, int cycle}) breathAt(List<int> pattern, int sec) {
  final cycleLen = pattern.fold<int>(0, (a, b) => a + b);
  if (cycleLen <= 0) return (phase: 0, left: 0, start: false, cycle: 0);
  final s = math.max(0, sec);
  var o = s % cycleLen;
  for (var i = 0; i < 4 && i < pattern.length; i++) {
    final p = pattern[i];
    if (o < p) return (phase: i, left: p - o, start: o == 0, cycle: s ~/ cycleLen);
    o -= p;
  }
  return (phase: 0, left: pattern.first, start: false, cycle: s ~/ cycleLen);
}

/// Whole breath cycles the breathing coach runs for [minutes] (at least one, rounded to the nearest
/// cycle so a session always ends after a full breath out).
int breathingCycles(List<int> pattern, int minutes) {
  final cycleLen = pattern.fold<int>(0, (a, b) => a + b);
  if (cycleLen <= 0) return 0;
  return math.max(1, (minutes * 60 / cycleLen).round());
}

/// Breath rounds of a meditation; breath content without rounds (older content) breathes throughout.
List<BreathRound> meditationRounds(Meditation m) {
  final b = m.breath;
  if (b == null) return const [];
  if (m.rounds != null) return m.rounds!;
  final cycleLen = b.fold<int>(0, (a, x) => a + x);
  return cycleLen <= 0 ? const [] : [BreathRound(0, (m.minutes * 60 / cycleLen).ceil())];
}

/// What a meditation is doing [sec] seconds in (web `meditationAt`): the latest line that has started
/// (its words stay on screen), the line that starts exactly now, the line still being spoken with how
/// far into its clip, and the breath round in progress with its phase.
({
  int shown,
  int starts,
  ({int index, double offset})? speaking,
  ({int round, int phase, int left, bool start, int cycle})? breath,
}) meditationAt(Meditation m, int sec) {
  var shown = -1, starts = -1;
  ({int index, double offset})? speaking;
  for (var i = 0; i < m.script.length; i++) {
    final l = m.script[i];
    if (l.t > sec) break;
    shown = i;
    if (l.t == sec) starts = i;
    if (sec < l.t + l.d) speaking = (index: i, offset: (sec - l.t).toDouble());
  }
  ({int round, int phase, int left, bool start, int cycle})? breath;
  final pattern = m.breath;
  if (pattern != null) {
    final rounds = meditationRounds(m);
    final cycleLen = pattern.fold<int>(0, (a, b) => a + b);
    for (var r = 0; r < rounds.length; r++) {
      final o = sec - rounds[r].t;
      if (o >= 0 && o < rounds[r].n * cycleLen) {
        final at = breathAt(pattern, o);
        breath = (round: r, phase: at.phase, left: at.left, start: at.start, cycle: at.cycle);
        break;
      }
    }
  }
  return (shown: shown, starts: starts, speaking: speaking, breath: breath);
}

/// A line resumed or skipped into is played from its middle only while enough of it is left to follow.
bool resumesLine(({int index, double offset})? speaking, Meditation m) =>
    speaking != null && m.script[speaking.index].d - speaking.offset >= 0.8;

/// Player-entry guard: direct routes obey the same day gate as program screens.
bool isSessionLocked(String sessionId, bool premium) {
  final parts = sessionId.split(':');
  // style sessions and single-movement practice belong to the Plus library
  if (parts[0] == 'cat' || parts[0] == 'ex') return !premium;
  if (parts.length != 3 || parts[0] != 'plan') return false;
  final plan = Content.i.plan(parts[1]);
  final day = int.tryParse(parts[2]);
  return plan != null && day != null && isDayLocked(plan, day, premium);
}

// ------------------------------------------------------------ progress

List<String> uniqueDays(List<HistoryEntry> history) =>
    (history.map((h) => dateKey(h.completedAt)).toSet().toList()..sort());

int currentStreak(List<HistoryEntry> history, DateTime today) {
  final days = uniqueDays(history).toSet();
  var cursor = today;
  if (!days.contains(dateKey(cursor))) {
    cursor = addDays(today, -1);
    if (!days.contains(dateKey(cursor))) return 0;
  }
  var streak = 0;
  while (days.contains(dateKey(cursor))) {
    streak++;
    cursor = addDays(cursor, -1);
  }
  return streak;
}

int bestStreak(List<HistoryEntry> history) {
  final days = uniqueDays(history);
  var best = 0, run = 0;
  DateTime? prev;
  for (final key in days) {
    final p = key.split('-').map(int.parse).toList();
    final date = DateTime(p[0], p[1], p[2]);
    if (prev != null && dateKey(addDays(prev, 1)) == key) {
      run++;
    } else {
      run = 1;
    }
    best = math.max(best, run);
    prev = date;
  }
  return best;
}

class Stats {
  final int sessions,
      workouts,
      meditations,
      minutes,
      kcal,
      streak,
      best,
      plansCompleted,
      earlyBird,
      nightOwl;
  const Stats({
    required this.sessions,
    required this.workouts,
    required this.meditations,
    required this.minutes,
    required this.kcal,
    required this.streak,
    required this.best,
    required this.plansCompleted,
    required this.earlyBird,
    required this.nightOwl,
  });
}

Stats computeStats(
  List<HistoryEntry> history,
  DateTime today,
  int plansCompleted,
) {
  final workouts = history.where((h) => h.kind == 'workout').toList();
  return Stats(
    sessions: history.length,
    workouts: workouts.length,
    meditations: history.length - workouts.length,
    minutes: (history.fold<int>(0, (s, h) => s + h.durationSec) / 60).round(),
    kcal: workouts.fold<int>(0, (s, h) => s + h.kcal),
    streak: currentStreak(history, today),
    best: bestStreak(history),
    plansCompleted: plansCompleted,
    earlyBird: history.where((h) => h.completedAt.hour < 8).length,
    nightOwl: history.where((h) => h.completedAt.hour >= 21).length,
  );
}

int achievementValue(Achievement a, Stats s) {
  switch (a.metric) {
    case 'sessions':
      return s.sessions;
    case 'streak':
      return math.max(s.streak, s.best);
    case 'minutes':
      return s.minutes;
    case 'meditations':
      return s.meditations;
    case 'kcal':
      return s.kcal;
    case 'plansCompleted':
      return s.plansCompleted;
    case 'earlyBird':
      return s.earlyBird;
    case 'nightOwl':
      return s.nightOwl;
    default:
      return 0;
  }
}

List<String> unlockedAchievements(Stats s) => Content.i.achievements
    .where((a) => achievementValue(a, s) >= a.threshold)
    .map((a) => a.id)
    .toList();

class DayMinutes {
  final String key, label;
  final int minutes;
  const DayMinutes(this.key, this.label, this.minutes);
}

/// Weekday initials (Sunday first) in the app language.
List<String> get weekLetters => trList('common.weekdayLetters');

List<DayMinutes> weekMinutes(List<HistoryEntry> history, DateTime today) {
  final letters = weekLetters;
  return List.generate(7, (idx) {
    final i = 6 - idx;
    final d = addDays(today, -i);
    final key = dateKey(d);
    final secs = history
        .where((h) => dateKey(h.completedAt) == key)
        .fold<int>(0, (s, h) => s + h.durationSec);
    return DayMinutes(key, letters[d.weekday % 7], (secs / 60).round());
  });
}

// ------------------------------------------------------------ formatting

String formatMinutes(int sec) =>
    tr('common.minShort', {'n': math.max(1, (sec / 60).round())});

String formatClock(num sec) {
  final s = math.max(0, sec.ceil());
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

T dailyPick<T>(List<T> list, DateTime date, [int salt = 0]) =>
    list[(dayOfYear(date) + salt) % list.length];

// ------------------------------------------------------------ onboarding imagery

/// Gender variant used by onboarding photos: men see "m" imagery, everyone else "f".
String genderVariant(String gender) => gender == 'male' ? 'm' : 'f';

/// Resolves an onboarding image template (`onb-age-{g}-18`) for the person's gender.
String onbImage(String template, String gender) =>
    template.replaceAll('{g}', genderVariant(gender));

/// Option label, using the male wording when one exists and the person identifies as male.
String onbLabel(String label, String? labelM, String gender) =>
    gender == 'male' && labelM != null ? labelM : label;

// ------------------------------------------------------------ ads privacy

/// Version of the privacy notice shown in the consent sheet. Bump it when the
/// notice wording, shared data or recipients change so people are asked again.
const privacyNoticeVersion = 1;

/// Countries where ad measurement needs an explicit opt-in first
/// (EU + EEA, United Kingdom and Switzerland).
const consentCountries = {
  'AT', 'BE', 'BG', 'HR', 'CY', 'CZ', 'DK', 'EE', 'FI', 'FR', 'DE', 'GR', 'HU',
  'IE', 'IT', 'LV', 'LT', 'LU', 'MT', 'NL', 'PL', 'PT', 'RO', 'SK', 'SI', 'ES',
  'SE', 'IS', 'LI', 'NO', 'GB', 'CH',
};

/// The same consent countries as ISO alpha-3 codes (store accounts may report these).
const consentCountriesAlpha3 = {
  'AUT', 'BEL', 'BGR', 'HRV', 'CYP', 'CZE', 'DNK', 'EST', 'FIN', 'FRA', 'DEU', 'GRC', 'HUN',
  'IRL', 'ITA', 'LVA', 'LTU', 'LUX', 'MLT', 'NLD', 'POL', 'PRT', 'ROU', 'SVK', 'SVN', 'ESP',
  'SWE', 'ISL', 'LIE', 'NOR', 'GBR', 'CHE',
};

String? _countryCode(String? country) {
  final c = country?.trim().toUpperCase() ?? '';
  return RegExp(r'^[A-Z]{2,3}$').hasMatch(c) ? c : null;
}

/// Country used for the ad-measurement rule: the Play / App Store account
/// country when the store reports one (the real country), otherwise the
/// phone's region setting.
String? adsCountry(String? storeCountry, String? deviceCountry) =>
    _countryCode(storeCountry) ?? _countryCode(deviceCountry);

/// Consent regions — and unknown regions, to be safe — get the opt-in sheet.
/// Accepts ISO alpha-2 or alpha-3 codes.
bool isConsentRegion(String? country) {
  final c = _countryCode(country);
  if (c == null) return true;
  return c.length == 2
      ? consentCountries.contains(c)
      : consentCountriesAlpha3.contains(c);
}

/// May app activity (installs, onboarding finished, purchases) be shared with
/// Meta for ad measurement? An explicit choice always wins; without one, consent
/// regions stay off and everyone else is on until they opt out in Profile.
/// A choice made on an older notice version counts as no choice.
bool adsMeasurementAllowed(String choice, int noticeVersion, String? country) {
  final decided = noticeVersion == privacyNoticeVersion;
  if (decided && choice == 'denied') return false;
  return true;
}

/// Should the opt-in sheet be shown? Only in consent regions, and only until
/// the person has answered the current notice.
bool needsPrivacyChoice(String choice, int noticeVersion, String? country) =>
    false;

// ------------------------------------------------------------ paywall offer

/// Which paywall variant to show. During onboarding the requested variant is
/// shown (regular → exit / gift); afterwards the app always repeats the last
/// offer the person saw in onboarding, so the in-app price never differs.
String paywallVariant(String from, String requested, String? savedOffer) {
  if (from == 'onboarding') return requested;
  return savedOffer ?? 'standard';
}

/// The "what's holding you back?" question is asked once ever, only when the
/// regular paywall is closed.
bool shouldAskExitSurvey(String variant, bool alreadyAsked) =>
    (variant == 'standard' || variant == 'regular') && !alreadyAsked;

/// Offer reveal only; neither answer grants access or starts a trial. When the store says this
/// person cannot get the free trial (e.g. they subscribed before), "try first" reveals the lower
/// exit offer instead, so an answer is never silently ignored.
String? paywallSurveyOffer(String? reason, {bool trialAvailable = true}) => switch (reason) {
  'price' => 'exit',
  'later' || 'unsure' => trialAvailable ? 'regular' : 'exit',
  _ => null,
};

/// Content file layout version this app build understands; bump only when the shape changes incompatibly (2 = guided lessons, 3 = timed meditations with breath rounds and streamed music, 4 = courses with their own coach voice).
const int kContentSchema = 4;

/// Whether a published remote content update should replace the content the app shipped with:
/// only a strictly newer revision, in a layout this build can read, so an old remote update never
/// overrides newer bundled content and a future layout never crashes an old build.
bool shouldUseRemoteContent(int bundledRev, int? remoteRev, int? remoteSchema,
    [int appSchema = kContentSchema]) {
  if (remoteRev == null || remoteSchema == null) return false;
  return remoteRev > bundledRev && remoteSchema <= appSchema;
}
