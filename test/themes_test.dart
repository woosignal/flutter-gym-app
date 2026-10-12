import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';

import 'package:flutter_app/bootstrap/theme.dart';
import 'package:flutter_app/resources/themes/color_styles.dart';
import 'package:flutter_app/resources/themes/dark/dark_theme_colors.dart';
import 'package:flutter_app/resources/themes/light/light_theme_colors.dart';

import 'fixtures.dart';
import 'harness.dart';

/// The two themes and the colour styles behind them.
///
/// The light theme's colours come from the WooSignal dashboard at runtime, so
/// they are getters rather than constants - and they have to survive the app
/// config being missing, which is the state the app is in before (or if) the
/// WooSignal boot call succeeds.
void main() {
  NyTest.init();

  nySetUpAll(() async {
    await bootTestApp();
  });

  nyTearDown(() {
    clearAppConfig();
  });

  nyGroup('Registered themes', () {
    nyTest('keeps the theme ids installed apps already store', () async {
      // A customer's stored preference is looked up by id; renaming one would
      // silently reset everyone to the default theme.
      expect(appThemes.map((t) => t.id).toList(),
          ['default_light_theme', 'default_dark_theme']);
    });

    nyTest('registers one light and one dark theme', () async {
      expect(appThemes, hasLength(2));
      expect(appThemes.first.type, NyThemeType.light);
      expect(appThemes.last.type, NyThemeType.dark);
      expect(appThemes.first.colors, isA<LightThemeColors>());
      expect(appThemes.last.colors, isA<DarkThemeColors>());
    });

    nyTest('both themes build a ThemeData', () async {
      seedAppConfig(app: appConfigFixture(themeColors: stubThemeColors()));

      for (BaseThemeConfig<ColorStyles> config in appThemes) {
        // `theme` is a builder that takes the theme's colours, so this is what
        // actually proves the ThemeData assembles.
        expect(config.theme(config.colors), isA<ThemeData>(),
            reason: '${config.id} does not build');
      }
    });

    nyTest('the light theme is the one the app boots into', () async {
      // app_provider.dart passes initialThemeId: 'default_light_theme'.
      expect(appThemes.first.id, 'default_light_theme');
    });
  });

  nyGroup('LightThemeColors', () {
    nyTest('reads the colours the WooSignal dashboard sends', () async {
      seedAppConfig(
          app: appConfigFixture(themeColors: {
        'light': {
          'background': '0xFF102030',
          'primary_text': '0xFF405060',
          'button_background': '0xFF708090',
          'button_text': '0xFFA0B0C0',
          'app_bar_background': '0xFFD0E0F0',
          'app_bar_text': '0xFF010203',
        }
      }));
      LightThemeColors colors = LightThemeColors();

      expect(colors.general.background, const Color(0xFF102030));
      expect(colors.general.content, const Color(0xFF405060));
      expect(colors.buttonBackground, const Color(0xFF708090));
      expect(colors.buttonContent, const Color(0xFFA0B0C0));
      expect(colors.appBar.background, const Color(0xFFD0E0F0));
      expect(colors.appBar.content, const Color(0xFF010203));
    });

    nyTest('accepts an int as well as a hex string', () async {
      seedAppConfig(
          app: appConfigFixture(themeColors: {
        'light': {'background': 0xFF112233}
      }));

      expect(LightThemeColors().general.background, const Color(0xFF112233));
    });

    nyTest('falls back when there is no app config at all', () async {
      // The state the app is in when the WooSignal boot call has not run or has
      // failed. Before the fallback existed this threw and took the theme -
      // and with it every button and app bar - down with it.
      clearAppConfig();
      LightThemeColors colors = LightThemeColors();

      expect(colors.general.background, const Color(0xFFFFFFFF));
      expect(colors.general.content, const Color(0xFF000000));
      expect(colors.buttonBackground, const Color(0xFF529cda));
      expect(colors.buttonContent, const Color(0xFFFFFFFF));
      expect(colors.appBar.background, const Color(0xFFFFFFFF));
      expect(colors.appBar.content, const Color(0xFF3a3d40));
    });

    nyTest('falls back per key when the config is incomplete', () async {
      seedAppConfig(
          app: appConfigFixture(themeColors: {
        'light': {'background': '0xFF102030'}
      }));
      LightThemeColors colors = LightThemeColors();

      expect(colors.general.background, const Color(0xFF102030));
      expect(colors.buttonBackground, const Color(0xFF529cda));
    });

    nyTest('falls back when a value is not a colour', () async {
      seedAppConfig(
          app: appConfigFixture(themeColors: {
        'light': {'background': 'not a colour'}
      }));

      expect(LightThemeColors().general.background, const Color(0xFFFFFFFF));
    });

    nyTest('the fallbacks match what WoosignalProvider seeds', () async {
      // The provider seeds these before the remote call so the app has a theme
      // from the first frame; the fallback map has to agree or the theme would
      // shift once the config arrives.
      seedAppConfig(app: appConfigFixture(themeColors: stubThemeColors()));
      LightThemeColors seeded = LightThemeColors();
      Color seededBackground = seeded.general.background;
      Color seededButton = seeded.buttonBackground;

      clearAppConfig();
      LightThemeColors fallback = LightThemeColors();

      expect(fallback.general.background, seededBackground);
      expect(fallback.buttonBackground, seededButton);
    });

    nyTest('the colours that are not remote stay put', () async {
      clearAppConfig();
      LightThemeColors colors = LightThemeColors();

      expect(colors.general.primaryAccent, const Color(0xFF0045a0));
      expect(colors.buttonSecondaryBackground, Colors.black);
      expect(colors.buttonSecondaryContent, Colors.white);
      expect(colors.toastNotificationBackground, Colors.white);
      expect(colors.bottomTabBar.background, Colors.white);
    });
  });

  nyGroup('DarkThemeColors', () {
    nyTest('is entirely local, so no app config is needed', () async {
      clearAppConfig();
      DarkThemeColors colors = DarkThemeColors();

      expect(colors.general.background, const Color(0xff161c20));
      expect(colors.general.content, const Color(0xFFE1E1E1));
      expect(colors.general.primaryAccent, const Color(0xffa0baff));
      expect(colors.appBar.background, const Color(0xff2a343c));
      expect(colors.appBar.content, Colors.white);
      expect(colors.buttonBackground, const Color(0xffd8d8d8));
      expect(colors.buttonContent, Colors.black87);
      expect(colors.toastNotificationBackground, const Color(0xff3e4447));
      expect(colors.bottomTabBar.background, const Color(0xFF232c33));
    });
  });
}
