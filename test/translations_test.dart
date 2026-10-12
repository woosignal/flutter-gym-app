import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';

import 'package:flutter_app/config/localization.dart';

import 'harness.dart';

/// The translation files.
///
/// `NyLocalization.translate()` returns the raw key when a key is missing - it
/// has no English fallback - so a locale that omits one of the framework's own
/// keys ships a screen with `nylo.collection_view.no_results` printed on it.
void main() {
  NyTest.init();

  nySetUpAll(() async {
    await bootTestApp();
  });

  /// Every key the framework itself looks up, as a flat path.
  const List<String> frameworkKeys = [
    'nylo.confirm_action.cancel',
    'nylo.confirm_action.confirm',
    'nylo.collection_view.no_results',
    'nylo.collection_view.pull_up',
    'nylo.collection_view.failed',
    'nylo.collection_view.release',
    'nylo.page_not_found.title',
    'nylo.page_not_found.message',
    'nylo.page_not_found.go_back',
    'nylo.form_picker.select',
    'nylo.form_picker.clear',
    'nylo.journey.step',
    'nylo.journey.of',
    'nylo.journey.back',
    'nylo.journey.next',
    'nylo.journey.finish',
    'nylo.language_switcher.title',
    'nylo.offline_banner.message',
  ];

  /// The lang/ files that ship with the template.
  List<File> languageFiles() => Directory('lang')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.json'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  Map<String, dynamic> readLanguage(File file) =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  /// Walk a dotted path into a nested map.
  dynamic valueAt(Map<String, dynamic> json, String path) {
    dynamic current = json;
    for (String part in path.split('.')) {
      if (current is! Map || !current.containsKey(part)) return null;
      current = current[part];
    }
    return current;
  }

  /// Every leaf value in the file, keyed by its dotted path.
  Map<String, String> flatten(Map<String, dynamic> json, [String prefix = '']) {
    Map<String, String> flat = {};
    json.forEach((String key, dynamic value) {
      String path = prefix.isEmpty ? key : '$prefix.$key';
      if (value is Map<String, dynamic>) {
        flat.addAll(flatten(value, path));
      } else {
        flat[path] = value.toString();
      }
    });
    return flat;
  }

  nyGroup('lang/', () {
    nyTest('ships a file for every supported locale', () async {
      List<String> shipped = languageFiles()
          .map((f) => f.uri.pathSegments.last.replaceAll('.json', ''))
          .toList();

      for (Locale locale in LocalizationConfig.supportedLocales) {
        expect(shipped, contains(locale.languageCode),
            reason:
                'LocalizationConfig lists ${locale.languageCode} but there is '
                'no lang/${locale.languageCode}.json');
      }
    });

    nyTest('the fallback language has a file', () async {
      expect(File('lang/${LocalizationConfig.fallbackLanguageCode}.json')
          .existsSync(),
          isTrue);
    });

    nyTest('every file is valid json with a nylo block', () async {
      for (File file in languageFiles()) {
        Map<String, dynamic> json = readLanguage(file);
        expect(json['nylo'], isA<Map<String, dynamic>>(),
            reason: '${file.path} has no "nylo" block');
      }
    });

    nyTest('every file carries all 18 framework keys', () async {
      for (File file in languageFiles()) {
        Map<String, dynamic> json = readLanguage(file);

        for (String key in frameworkKeys) {
          expect(valueAt(json, key), isA<String>(),
              reason: '${file.path} is missing "$key" - the framework would '
                  'print the raw key on screen');
        }
      }
      expect(frameworkKeys, hasLength(18));
    });

    nyTest('no translated value is empty', () async {
      for (File file in languageFiles()) {
        flatten(readLanguage(file)).forEach((String path, String value) {
          expect(value.trim(), isNotEmpty,
              reason: '${file.path} has an empty value at "$path"');
        });
      }
    });

    nyTest('every locale keeps the same set of keys', () async {
      List<File> files = languageFiles();
      Set<String> reference = flatten(readLanguage(files.first)).keys.toSet();

      for (File file in files.skip(1)) {
        Set<String> keys = flatten(readLanguage(file)).keys.toSet();

        expect(keys.difference(reference), isEmpty,
            reason: '${file.path} has keys ${files.first.path} does not');
        expect(reference.difference(keys), isEmpty,
            reason: '${file.path} is missing keys ${files.first.path} has');
      }
    });

    nyTest('placeholders survive translation', () async {
      // `.tr(arguments: {...})` substitutes on the {{name}} form, so a locale
      // that drops or renames a placeholder renders the literal token.
      RegExp placeholder = RegExp(r'\{\{(\w+)\}\}');
      List<File> files = languageFiles();
      Map<String, String> reference = flatten(readLanguage(files.first));

      for (File file in files) {
        flatten(readLanguage(file)).forEach((String path, String value) {
          Set<String> expected = placeholder
              .allMatches(reference[path] ?? '')
              .map((m) => m.group(1)!)
              .toSet();
          Set<String> actual =
              placeholder.allMatches(value).map((m) => m.group(1)!).toSet();

          expect(actual, expected,
              reason: '${file.path} "$path" should carry $expected');
        });
      }
    });

    nyTest('the keys the app interpolates are present and correct', () async {
      Map<String, dynamic> en = readLanguage(File('lang/en.json'));

      // landing_page.dart and coupon_page.dart pass these arguments.
      expect(en['Welcome to {{name}}'], contains('{{name}}'));
      expect(en['Spend a minimum of {{minimumAmount}} to redeem'],
          contains('{{minimumAmount}}'));
      expect(en['Spend less than {{maximumAmount}} to redeem'],
          contains('{{maximumAmount}}'));
    });
  });

  nyGroup('Translation at runtime', () {
    nyTest('a known key translates', () async {
      expect('Welcome to {{name}}'.tr(arguments: {"name": "WooGym"}),
          'Welcome to WooGym');
    });

    nyTest('an untranslated string is returned as written', () async {
      // Most of the app's copy has no entry in lang/en.json and relies on this.
      expect('Book class'.tr(), 'Book class');
      expect(trans('Checkout'), 'Checkout');
    });
  });
}
