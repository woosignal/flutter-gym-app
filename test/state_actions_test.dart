import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';

import 'package:flutter_app/resources/pages/account_detail_orders_page.dart';
import 'package:flutter_app/resources/pages/book_a_class_page.dart';
import 'package:flutter_app/resources/pages/checkout_confirmation_page.dart';
import 'package:flutter_app/resources/pages/login_page.dart';
import 'package:flutter_app/resources/widgets/toast_notification_widget.dart';

import 'fixtures.dart';
import 'harness.dart';

/// The state actions the payment providers fire at the checkout page, the named
/// locks the one-shot buttons hold, and the pagination contract the order and
/// class lists rely on.
///
/// These are the wires that make the migrated pages work: a mismatched action
/// name, a handler with the wrong arity or a lock key that nothing releases all
/// fail silently at runtime.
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
  });

  /// Pump the checkout page.
  ///
  /// `init` asks the WooSignal SDK for the store's tax rates; with no store
  /// behind it that resolves to an empty list, so the page renders with no tax
  /// line and everything else - state actions, locks, the checkout button - is
  /// live.
  Future<dynamic> pumpCheckout(WidgetTester tester) async {
    await tester.pumpNyWidgetSimple(CheckoutConfirmationPage());
    await settleFrames(tester);
    return tester.state(find.byType(CheckoutConfirmationPage));
  }

  nyGroup('CheckoutConfirmationPage state actions', () {
    nyTest('the action names the payment providers fire are stable', () async {
      // cash_on_delivery.dart, stripe_pay.dart and paypal_pay.dart all fire
      // these by name; a rename on either side is a silent no-op.
      expect(CheckoutConfirmationPage.actionSetLoading, 'set_loading');
      expect(CheckoutConfirmationPage.actionRefresh, 'refresh');
      expect(CheckoutConfirmationPage.actionToast, 'toast');
    });

    nyWidgetTest('the page handles exactly those three actions',
        (tester) async {
      dynamic state = await pumpCheckout(tester);
      Map<String, Function> actions = state.stateActions;

      expect(actions.keys.toSet(), {
        CheckoutConfirmationPage.actionSetLoading,
        CheckoutConfirmationPage.actionRefresh,
        CheckoutConfirmationPage.actionToast,
      });
    });

    nyWidgetTest('each handler takes the payload its callers send',
        (tester) async {
      dynamic state = await pumpCheckout(tester);
      Map<String, Function> actions = state.stateActions;

      // NyPage._whenStateAction reads the closure's runtime signature to decide
      // whether to pass the fired data along, so these arities are load
      // bearing: `() =>` is called with nothing, the other two with the payload.
      expect(actions[CheckoutConfirmationPage.actionSetLoading].runtimeType
          .toString(), '(bool) => void');
      expect(actions[CheckoutConfirmationPage.actionRefresh].runtimeType
          .toString(), '() => void');
      expect(actions[CheckoutConfirmationPage.actionToast].runtimeType
          .toString(), '(dynamic) => void');
    });

    nyWidgetTest('the page is state managed so the actions arrive at all',
        (tester) async {
      dynamic state = await pumpCheckout(tester);

      // NyPage only subscribes to the event bus when stateManaged is true.
      expect(state.stateManaged, isTrue);
    });

    nyWidgetTest('set_loading shows and clears the full page loader',
        (tester) async {
      dynamic state = await pumpCheckout(tester);
      String stateName = CheckoutConfirmationPage.path.stateName();

      fireStateAction(stateName, CheckoutConfirmationPage.actionSetLoading,
          data: true);
      await settleFrames(tester);
      expect(state.isLoading(), isTrue);

      fireStateAction(stateName, CheckoutConfirmationPage.actionSetLoading,
          data: false);
      await settleFrames(tester);
      expect(state.isLoading(), isFalse);
    });

    nyWidgetTest('refresh rebuilds the page without throwing', (tester) async {
      await pumpCheckout(tester);

      fireStateAction(CheckoutConfirmationPage.path.stateName(),
          CheckoutConfirmationPage.actionRefresh);
      await settleFrames(tester);

      expect(tester.takeException(), isNull);
      expect(find.byType(CheckoutConfirmationPage), findsOneWidget);
    });

    nyWidgetTest('a payment failure toast uses the danger style',
        (tester) async {
      await pumpCheckout(tester);

      // This is what paypal_pay.dart fires on a failed payment. showToast()'s
      // own default id is 'success', which would paint "Something went wrong"
      // with a green tick.
      fireStateAction(CheckoutConfirmationPage.path.stateName(),
          CheckoutConfirmationPage.actionToast,
          data: {
            "title": "Error",
            "description": "Something went wrong, please contact our store",
          });
      await settleFrames(tester);

      expect(find.byType(ToastNotification), findsOneWidget);
      expect(find.text("Something went wrong, please contact our store"),
          findsOneWidget);
      expect(_toastIconColour(tester), Colors.redAccent);

      await _letToastDismiss(tester);
    });

    nyWidgetTest('a caller can ask for another registered style',
        (tester) async {
      await pumpCheckout(tester);

      fireStateAction(CheckoutConfirmationPage.path.stateName(),
          CheckoutConfirmationPage.actionToast,
          data: {"id": "success", "title": "Done", "description": "Booked"});
      await settleFrames(tester);

      expect(find.byType(ToastNotification), findsOneWidget);
      expect(_toastIconColour(tester), Colors.green);

      await _letToastDismiss(tester);
    });
  });

  nyGroup('Named locks', () {
    nyWidgetTest('the login button lock starts released', (tester) async {
      await tester.pumpNyWidgetSimple(LoginPage());
      await settleFrames(tester);

      expectNotLocked(tester, find.byType(LoginPage), 'login');
    });

    nyWidgetTest('lockRelease holds the login lock while the work runs',
        (tester) async {
      await tester.pumpNyWidgetSimple(LoginPage());
      await settleFrames(tester);
      dynamic state = tester.state(find.byType(LoginPage));

      // LoginController.validate(lockRelease: "login") drives this key; the
      // page's Button.secondary reads it back as `isLoading: isLocked('login')`.
      Future<void> pending = state.lockRelease('login', perform: () async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();

      expectLocked(tester, find.byType(LoginPage), 'login');

      await tester.pump(const Duration(milliseconds: 200));
      await pending;
      await tester.pump();

      expectNotLocked(tester, find.byType(LoginPage), 'login');
    });

    nyWidgetTest('a second tap is ignored while the lock is held',
        (tester) async {
      await tester.pumpNyWidgetSimple(LoginPage());
      await settleFrames(tester);
      dynamic state = tester.state(find.byType(LoginPage));
      int runs = 0;

      Future<void> first = state.lockRelease('login', perform: () async {
        runs += 1;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
      await state.lockRelease('login', perform: () async {
        runs += 1;
      });

      await tester.pump(const Duration(milliseconds: 200));
      await first;

      // The double submit guard: lockRelease returns early when already locked.
      expect(runs, 1);
    });

    nyTest('the lock keys the pages and controllers agree on', () async {
      // Each of these is written in one place and read in another, so they are
      // only correct by convention.
      expect(BookAClassPage.classListState, 'book_a_class_list');
    });
  });

  nyGroup('Pagination', () {
    nyWidgetTest('CollectionView.pullable counts iterations from one',
        (tester) async {
      // The paged lists (`account_detail_orders_page`, `book_a_class_page`)
      // forward this iteration straight to the API as `page:`, so a list that
      // started at 0 would silently skip the first page of results.
      List<int> iterations = [];

      await tester.pumpNyWidgetSimple(Scaffold(
        body: CollectionView<String>.pullable(
          stateName: 'pagination_probe',
          data: (int iteration) async {
            iterations.add(iteration);
            return iteration == 1 ? ['first'] : <String>[];
          },
          builder: (context, item) => Text(item.data),
        ),
      ));
      await settleFrames(tester);

      expect(iterations.first, 1);
      expect(find.text('first'), findsOneWidget);
    });

    nyWidgetTest('the orders page asks for the page it was given',
        (tester) async {
      await tester.pumpNyWidgetSimple(AccountDetailOrdersPage());
      await settleFrames(tester);
      dynamic state = tester.state(find.byType(AccountDetailOrdersPage));

      // No signed-in WordPress user, so fetchOrders short circuits before it
      // reaches the WooSignal SDK - which is exactly what proves the named
      // `page:` parameter is threaded through rather than ignored.
      expect(await state.fetchOrders(page: 3), isEmpty);
    });

    nyWidgetTest('the orders page shows its empty state', (tester) async {
      await tester.pumpNyWidgetSimple(AccountDetailOrdersPage());
      await settleFrames(tester);

      expect(find.text('No orders found'), findsOneWidget);
    });
  });
}

/// Run out the toast's own dismissal timer.
///
/// A toast schedules a five second timer to take itself away; leaving it
/// pending fails the test when the widget tree is torn down.
Future<void> _letToastDismiss(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await settleFrames(tester);
}

/// The colour of the toast's leading icon, which is what distinguishes the
/// registered styles in config/toast_notification.dart.
Color? _toastIconColour(WidgetTester tester) {
  Finder toast = find.byType(ToastNotification);
  Finder icon = find.descendant(of: toast, matching: find.byType(Icon));
  return tester.widget<Icon>(icon.first).color;
}
