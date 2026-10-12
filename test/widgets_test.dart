import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';

import 'package:flutter_app/app/controllers/dashboard_controller.dart';
import 'package:flutter_app/resources/widgets/about_tab_widget.dart';
import 'package:flutter_app/resources/widgets/app_loader_widget.dart';
import 'package:flutter_app/resources/widgets/buttons/buttons.dart';
import 'package:flutter_app/resources/widgets/buttons/partials/accent_button_widget.dart';
import 'package:flutter_app/resources/widgets/buttons/partials/primary_button_widget.dart';
import 'package:flutter_app/resources/widgets/buttons/partials/secondary_button_widget.dart';
import 'package:flutter_app/resources/widgets/buttons/partials/text_only_button_widget.dart';
import 'package:flutter_app/resources/widgets/book_a_class_widget.dart';
import 'package:flutter_app/resources/widgets/my_classes_widget.dart';
import 'package:flutter_app/resources/widgets/ny_tabbed_layout_widget.dart';

import 'fixtures.dart';
import 'harness.dart';

/// The shared widgets: the button system the whole app was migrated onto, and
/// the about tab that fronts the gym's contact details.
void main() {
  NyTest.init();
  serveTransparentImages();

  nySetUpAll(() async {
    await bootTestApp();
  });

  nySetUp(() {
    seedAppConfig();
  });

  nyTearDown(() {
    clearAppConfig();
    restoreEnv();
  });

  /// Wrap [child] so the theme extension the buttons read is available.
  Future<void> pumpWidget(WidgetTester tester, Widget child) async {
    await tester.pumpNyWidgetSimple(
        Scaffold(body: Center(child: SizedBox(width: 400, child: child))));
    await settleFrames(tester);
  }

  nyGroup('Button factories', () {
    nyWidgetTest('primary renders the WooSignal primary button',
        (tester) async {
      await pumpWidget(tester, Button.primary(text: 'GO', onPressed: () {}));

      expect(find.byType(PrimaryButton), findsOneWidget);
      expect(find.text('GO'), findsOneWidget);
    });

    nyWidgetTest('secondary, accent and textOnly each render their partial',
        (tester) async {
      await pumpWidget(
          tester,
          Column(children: [
            Button.secondary(text: 'SECOND', onPressed: () {}),
            Button.accent(text: 'ACCENT', onPressed: () {}),
            Button.textOnly(text: 'LINK', onPressed: () {}),
          ]));

      expect(find.byType(SecondaryButton), findsOneWidget);
      expect(find.byType(AccentButton), findsOneWidget);
      expect(find.byType(TextOnlyButton), findsOneWidget);
      expect(find.text('SECOND'), findsOneWidget);
      expect(find.text('ACCENT'), findsOneWidget);
      expect(find.text('LINK'), findsOneWidget);
    });

    nyWidgetTest('primary keeps the pre-v7 shape and colour', (tester) async {
      await pumpWidget(tester, Button.primary(text: 'GO', onPressed: () {}));

      Container container = tester.widget<Container>(find
          .descendant(of: find.byType(PrimaryButton), matching: find.byType(Container))
          .first);
      BoxDecoration decoration = container.decoration as BoxDecoration;

      // 4pt radius with a 1.5pt white border is what WooSignalButton drew.
      expect(decoration.borderRadius, BorderRadius.circular(4.0));
      expect((decoration.border as Border).top.width, 1.5);
      expect((decoration.border as Border).top.color, Colors.white);
      // The background comes from the theme, which reads the remote config.
      expect(decoration.color, const Color(0xFF529cda));
      // 55pt on a regular width screen.
      expect(container.constraints?.maxHeight, 55.0);
    });

    nyWidgetTest('accent paints the theme accent colour', (tester) async {
      await pumpWidget(tester, Button.accent(text: 'PAY', onPressed: () {}));

      Container container = tester.widget<Container>(find
          .descendant(of: find.byType(AccentButton), matching: find.byType(Container))
          .first);

      expect((container.decoration as BoxDecoration).color,
          const Color(0xFF0045a0));
    });

    nyWidgetTest('a caller can override the colours', (tester) async {
      await pumpWidget(
          tester,
          Button.primary(
              text: 'GO',
              onPressed: () {},
              backgroundColor: Colors.purple,
              contentColor: Colors.yellow));

      Container container = tester.widget<Container>(find
          .descendant(of: find.byType(PrimaryButton), matching: find.byType(Container))
          .first);

      expect((container.decoration as BoxDecoration).color, Colors.purple);
    });

    nyWidgetTest('isLoading swaps the label for the app loader',
        (tester) async {
      await pumpWidget(
          tester, Button.primary(text: 'GO', onPressed: () {}, isLoading: true));

      expect(find.text('GO'), findsNothing);
      expect(find.byType(AppLoaderWidget), findsOneWidget);
    });

    nyWidgetTest('a loading button ignores taps', (tester) async {
      int taps = 0;

      await pumpWidget(
          tester,
          Button.primary(
              text: 'GO', onPressed: () => taps += 1, isLoading: true));
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();

      // StatefulAppButton passes `onSubmit: isLoading ? null : ...`.
      expect(taps, 0);
    });

    nyWidgetTest('a button runs its action once per tap', (tester) async {
      int taps = 0;

      await pumpWidget(
          tester, Button.secondary(text: 'GO', onPressed: () => taps += 1));

      await tester.tap(find.byType(SecondaryButton));
      await settleFrames(tester);
      expect(taps, 1);

      await tester.tap(find.byType(SecondaryButton));
      await settleFrames(tester);
      expect(taps, 2);
    });

    nyWidgetTest('an async action locks the button until it finishes',
        (tester) async {
      int runs = 0;

      await pumpWidget(
          tester,
          Button.secondary(
              text: 'GO',
              onPressed: () async {
                runs += 1;
                await Future<void>.delayed(const Duration(milliseconds: 200));
              }));

      await tester.tap(find.byType(SecondaryButton));
      await tester.pump();
      // Second tap while the first is still running.
      await tester.tap(find.byType(SecondaryButton));
      await tester.pump();

      expect(runs, 1);

      await tester.pump(const Duration(milliseconds: 300));
      await settleFrames(tester);

      // Released again once the future completed.
      await tester.tap(find.byType(SecondaryButton));
      await tester.pump();
      expect(runs, 2);

      await tester.pump(const Duration(milliseconds: 300));
      await settleFrames(tester);
    });

    nyWidgetTest('a button with no action is inert', (tester) async {
      await pumpWidget(tester, Button.primary(text: 'GO'));

      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });

  nyGroup('The rest of the button system', () {
    nyWidgetTest('outlined, icon, gradient, rounded and transparency all build',
        (tester) async {
      // Carried over from the Nylo 7 boilerplate. Nothing in WooGym uses them
      // yet, but a customer reaching for one should not find it broken.
      await pumpWidget(
          tester,
          Column(children: [
            Button.outlined(text: 'OUTLINED', onPressed: () {}),
            Button.icon(
                text: 'ICON',
                icon: const Icon(Icons.star),
                onPressed: () {}),
            Button.gradient(text: 'GRADIENT', onPressed: () {}),
            Button.rounded(text: 'ROUNDED', onPressed: () {}),
            Button.transparency(text: 'TRANSPARENT', onPressed: () {}),
          ]));

      expect(find.text('OUTLINED'), findsOneWidget);
      expect(find.text('ICON'), findsOneWidget);
      expect(find.text('GRADIENT'), findsOneWidget);
      expect(find.text('ROUNDED'), findsOneWidget);
      expect(find.text('TRANSPARENT'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  nyGroup('Dashboard tabs', () {
    nyWidgetTest('the tabbed layout shows the first tab and switches',
        (tester) async {
      await pumpWidget(
          tester,
          NyTabbedLayoutTwo(
            tabs: const ['My Classes', 'About'],
            widgets: const [Text('classes pane'), Text('about pane')],
          ));

      expect(find.text('My Classes'), findsOneWidget);
      expect(find.text('About'), findsOneWidget);
      expect(find.text('classes pane'), findsOneWidget);
      expect(find.text('about pane'), findsNothing);

      await tester.tap(find.text('About'));
      await settleFrames(tester);

      expect(find.text('about pane'), findsOneWidget);
      expect(find.text('classes pane'), findsNothing);
    });

    nyWidgetTest('My Classes lists the member bookings', (tester) async {
      useTallScreen(tester);
      // The widget answers with an empty list unless a WordPress user is
      // signed in, whatever it was handed.
      signInWordPressUser();

      await pumpWidget(
          tester,
          MyClasses(orders: [
            orderFixture(
                id: 1,
                className: 'Morning HIIT',
                classTime: '2026-09-01 07:30:00'),
            orderFixture(
                id: 2,
                className: 'Evening Yoga',
                classTime: '2026-09-02 18:00:00'),
          ]));

      expect(find.textContaining('Morning HIIT'), findsOneWidget);
      expect(find.textContaining('Evening Yoga'), findsOneWidget);
    });

    nyWidgetTest('My Classes shows an empty state with no bookings',
        (tester) async {
      signInWordPressUser();

      await pumpWidget(tester, MyClasses(orders: const []));

      expect(find.text('No classes found'), findsOneWidget);
    });

    nyWidgetTest('My Classes shows nothing to a signed out visitor',
        (tester) async {
      await pumpWidget(tester, MyClasses(orders: [orderFixture()]));

      expect(find.textContaining('Morning HIIT'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    nyWidgetTest('the book a class banner invites a booking', (tester) async {
      await pumpWidget(tester, const BookAClass());

      expect(find.text('Book a class'), findsOneWidget);
    });
  });

  nyGroup('AboutTab', () {
    Future<void> pumpAboutTab(WidgetTester tester) async {
      await tester.pumpNyWidgetSimple(Builder(builder: (BuildContext context) {
        DashboardController controller = DashboardController();
        controller.construct(context);
        return Scaffold(body: AboutTab(controller: controller));
      }));
      await settleFrames(tester);
    }

    nyWidgetTest('offers the location, the website and contact us',
        (tester) async {
      await pumpAboutTab(tester);

      expect(find.text('Location'), findsOneWidget);
      expect(find.text('Find us on Google Maps'), findsOneWidget);
      expect(find.text('Website'), findsOneWidget);
      expect(find.text('Check out our website'), findsOneWidget);
      expect(find.text('Contact us'), findsOneWidget);
      expect(find.text('Got a question? Get in touch'), findsOneWidget);
    });

    nyWidgetTest('shows the app version', (tester) async {
      await pumpAboutTab(tester);

      // package_info_plus is stubbed in the harness, so this is the version the
      // widget reads back rather than the real bundle's.
      expect(find.text('Version: 2.0.0'), findsOneWidget);
    });

    nyWidgetTest('the contact sheet offers both ways to get in touch',
        (tester) async {
      await pumpAboutTab(tester);

      await tester.tap(find.text('Contact us'));
      await settleFrames(tester);

      // Both keys ship populated in .env.
      expect(find.text('Call us'), findsOneWidget);
      expect(find.text('Email us'), findsOneWidget);
    });

    nyWidgetTest('a gym with no published phone number hides the call row',
        (tester) async {
      overrideEnv({'GYM_PHONE_NUMBER': null});
      await pumpAboutTab(tester);

      await tester.tap(find.text('Contact us'));
      await settleFrames(tester);

      expect(find.text('Call us'), findsNothing);
      expect(find.text('Email us'), findsOneWidget);
    });

    nyWidgetTest('a gym with no published email hides the email row',
        (tester) async {
      overrideEnv({'GYM_EMAIL_ADDRESS': null});
      await pumpAboutTab(tester);

      await tester.tap(find.text('Contact us'));
      await settleFrames(tester);

      expect(find.text('Call us'), findsOneWidget);
      expect(find.text('Email us'), findsNothing);
    });

    nyWidgetTest('a gym that publishes neither shows an empty sheet',
        (tester) async {
      overrideEnv({'GYM_PHONE_NUMBER': null, 'GYM_EMAIL_ADDRESS': null});
      await pumpAboutTab(tester);

      await tester.tap(find.text('Contact us'));
      await settleFrames(tester);

      expect(find.text('Call us'), findsNothing);
      expect(find.text('Email us'), findsNothing);
      // The sheet still opens rather than throwing.
      expect(tester.takeException(), isNull);
    });
  });
}
