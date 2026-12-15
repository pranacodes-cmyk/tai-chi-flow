import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/content.dart';
import '../i18n/i18n.dart';

/// Store, support and version links (web `src/lib/app-links.ts`).
class AppLinks {
  AppLinks._();

  static const appStoreId = '6825866994';
  static const androidPackage = 'com.ensoapp.enso';

  static bool get _ios => !kIsWeb && Platform.isIOS;

  /// Name of the store that bills subscriptions on this device.
  static String get storeName =>
      _ios ? tr('links.storeNameAppStore') : tr('links.storeNameGooglePlay');

  static String? _version;

  /// "1.8.0 (1012)" from the installed build.
  static Future<String> version() async {
    if (_version != null) return _version!;
    try {
      final info = await PackageInfo.fromPlatform();
      _version = '${info.version} (${info.buildNumber})';
    } catch (_) {
      _version = '';
    }
    return _version!;
  }

  /// Opens one of our other apps in the store (Play app first, web listing as fallback).
  static Future<void> openOtherApp(String package) async {
    if (!_ios &&
        await _open(Uri.parse('market://details?id=$package'))) {
      return;
    }
    await _open(
      Uri.parse('https://play.google.com/store/apps/details?id=$package'),
    );
  }

  static Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Opens this app's store page to leave a review (Play app first, web listing as fallback).
  static Future<void> openStoreReview() async {
    if (_ios) {
      await _open(Uri.parse('https://apps.apple.com/app/id$appStoreId?action=write-review'));
      return;
    }
    if (await _open(Uri.parse('market://details?id=$androidPackage'))) return;
    await _open(Uri.parse('https://play.google.com/store/apps/details?id=$androidPackage'));
  }

  /// The store's own rating dialog inside the app; when it does not appear (the stores cap how
  /// often it may show and report nothing), the store page opens instead. Returns whether the
  /// in-app dialog was shown. The stores give no signal, so "shown" is inferred: on Android the
  /// call only returns after the dialog closes, so an instant return means nothing appeared; on
  /// iOS the call returns at once and a shown dialog takes the app out of the foreground.
  static Future<bool> rate() async {
    var left = false;
    final watch = AppLifecycleListener(
      onStateChange: (s) {
        if (s != AppLifecycleState.resumed) left = true;
      },
    );
    var shown = false;
    try {
      final review = InAppReview.instance;
      if (await review.isAvailable()) {
        final started = DateTime.now();
        await review.requestReview();
        if (_ios) {
          for (var i = 0; i < 15 && !left; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 100));
          }
          shown = left;
        } else {
          shown = DateTime.now().difference(started) >= const Duration(milliseconds: 1500);
        }
      }
    } catch (_) {
      shown = false;
    } finally {
      watch.dispose();
    }
    if (!shown) await openStoreReview();
    return shown;
  }

  /// Opens the store's subscription management page.
  static Future<bool> manageSubscription() => _open(
    Uri.parse(
      _ios
          ? 'https://apps.apple.com/account/subscriptions'
          : 'https://play.google.com/store/account/subscriptions?package=$androidPackage',
    ),
  );

  /// Email to support with the app version filled in.
  static Future<bool> contact({String? subject}) async {
    final s = subject ?? tr('links.contactSubject');
    final v = await version();
    final to = Content.i.legal.contact;
    return _open(
      Uri(
        scheme: 'mailto',
        path: to,
        query:
            'subject=${Uri.encodeComponent(s)}&body=${Uri.encodeComponent(tr('links.emailSignature', {'version': v, 'device': _ios ? 'iPhone' : 'Android'}))}',
      ),
    );
  }

  /// Public store-listing pages (privacy / terms / support).
  static Future<bool> openSite(String page) =>
      _open(Uri.parse('${Content.i.legal.site}/$page'));
}
