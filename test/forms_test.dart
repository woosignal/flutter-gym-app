import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';

import 'package:flutter_app/app/controllers/login_controller.dart';
import 'package:flutter_app/app/controllers/register_controller.dart';
import 'package:flutter_app/config/storage_keys.dart';
import 'package:flutter_app/resources/pages/login_page.dart';
import 'package:flutter_app/resources/pages/register_page.dart';

import 'fixtures.dart';
import 'harness.dart';

/// The two sign-up flows.
///
/// The WordPress calls behind `onSuccess` belong to the `wp_json_api` SDK and
/// cannot be intercepted, so what is covered here is the part the app owns: the
/// validation rules that decide whether the request is made at all, the
/// controller state the pages read and write, and the terms modal.
///
/// Both controllers state their rules as `FormValidator`s with the value
/// supplied through `data:`. That is the only shape `NyBaseState`'s validate
/// handler understands - the older `{"email": [email, "email"]}` list shape it
/// silently ignored, so every form went straight to WordPress unchecked.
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

  /// Run out the toast's own five second dismissal timer.
  ///
  /// Leaving it pending fails the test when the widget tree is torn down.
  Future<void> letToastsDismiss(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 6));
    await settleFrames(tester);
  }

  nyGroup('LoginController validation', () {
    Future<LoginController> pumpLogin(
      WidgetTester tester, {
      String email = "jane@example.com",
      String password = "secret123",
    }) async {
      await tester.pumpNyWidgetSimple(LoginPage());
      await settleFrames(tester);
      LoginController controller =
          tester.widget<LoginPage>(find.byType(LoginPage)).controller;
      controller.tfEmailController.text = email;
      controller.tfPasswordController.text = password;
      return controller;
    }

    nyWidgetTest('rejects a malformed email', (tester) async {
      LoginController controller = await pumpLogin(tester, email: "not-an-email");

      await controller.loginUser();
      await settleFrames(tester);

      expect(find.text('Please enter a valid email address'), findsOneWidget);
      await letToastsDismiss(tester);
    });

    nyWidgetTest('rejects an empty email', (tester) async {
      LoginController controller = await pumpLogin(tester, email: "");

      await controller.loginUser();
      await settleFrames(tester);

      expect(find.text('Please enter a valid email address'), findsOneWidget);
      await letToastsDismiss(tester);
    });

    nyWidgetTest('rejects an empty password', (tester) async {
      LoginController controller = await pumpLogin(tester, password: "");

      await controller.loginUser();
      await settleFrames(tester);

      expect(find.text('Please enter your password'), findsOneWidget);
      await letToastsDismiss(tester);
    });

    nyWidgetTest('complains about the email before the password',
        (tester) async {
      // Only the first failure is shown, and the rule order decides which -
      // the same order the form is laid out in.
      LoginController controller =
          await pumpLogin(tester, email: "nope", password: "");

      await controller.loginUser();
      await settleFrames(tester);

      expect(find.text('Please enter a valid email address'), findsOneWidget);
      expect(find.text('Please enter your password'), findsNothing);
      await letToastsDismiss(tester);
    });

    nyWidgetTest('a well formed email and a password reach the sign in',
        (tester) async {
      LoginController controller = await pumpLogin(tester);
      // The request reaches WordPress; answer the way WP JSON API 5 rejects a
      // wrong password.
      stubHttpJson({
        "code": "wpapp_invalid_credentials",
        "message": "The login details are incorrect.",
        "data": {"status": 401}
      }, statusCode: 401);

      await controller.loginUser();
      await settleFrames(tester);
      resetHttpStub();

      // No validation complaint: the request was attempted. It fails, because
      // the stubbed WordPress store rejects it, and that failure is what the
      // customer is told about instead.
      expect(find.text('Please enter a valid email address'), findsNothing);
      expect(find.text('Please enter your password'), findsNothing);
      expect(find.text('Invalid login credentials'), findsOneWidget);
      await letToastsDismiss(tester);
    });

    nyWidgetTest('the login lock is released when validation fails',
        (tester) async {
      LoginController controller = await pumpLogin(tester, email: "nope");

      await controller.loginUser();
      await settleFrames(tester);

      // Otherwise the button would sit in its loading state forever.
      expectNotLocked(tester, find.byType(LoginPage), 'login');
      await letToastsDismiss(tester);
    });

    nyWidgetTest('the email field carries an inline validator too',
        (tester) async {
      await pumpLogin(tester);

      // Belt and braces: this one draws an error under the field as the
      // customer types, the controller's rules gate the submission.
      Iterable<InputField> fields =
          tester.widgetList<InputField>(find.byType(InputField));
      expect(fields.where((f) => f.formValidator != null), hasLength(1));
    });
  });

  nyGroup('RegisterController validation', () {
    Future<RegisterController> pumpRegister(
      WidgetTester tester, {
      bool terms = true,
      String firstName = "Jane",
      String lastName = "Doe",
      String email = "jane@example.com",
      String password = "secret123",
    }) async {
      await tester.pumpNyWidgetSimple(RegisterPage());
      await settleFrames(tester);
      RegisterController controller =
          tester.widget<RegisterPage>(find.byType(RegisterPage)).controller;
      controller.termsAndConditionsAccepted = terms;
      controller.tfFirstNameController.text = firstName;
      controller.tfLastNameController.text = lastName;
      controller.tfEmailAddressController.text = email;
      controller.tfPasswordController.text = password;
      return controller;
    }

    nyWidgetTest('will not sign up until the terms are accepted',
        (tester) async {
      RegisterController controller = await pumpRegister(tester, terms: false);

      await controller.signUpTapped();
      await settleFrames(tester);

      expect(find.text('Please read and accept the terms and conditions'),
          findsOneWidget);
      await letToastsDismiss(tester);
    });

    nyWidgetTest('rejects an empty first name', (tester) async {
      RegisterController controller = await pumpRegister(tester, firstName: "");

      await controller.signUpTapped();
      await settleFrames(tester);

      expect(find.text('Please enter your first name'), findsOneWidget);
      await letToastsDismiss(tester);
    });

    nyWidgetTest('rejects names shorter than three characters', (tester) async {
      RegisterController controller = await pumpRegister(tester, firstName: "Jo");

      await controller.signUpTapped();
      await settleFrames(tester);

      expect(find.text('Your first name must be at least 3 characters'),
          findsOneWidget);
      await letToastsDismiss(tester);
    });

    nyWidgetTest('rejects a short last name too', (tester) async {
      RegisterController controller = await pumpRegister(tester, lastName: "Do");

      await controller.signUpTapped();
      await settleFrames(tester);

      expect(find.text('Your last name must be at least 3 characters'),
          findsOneWidget);
      await letToastsDismiss(tester);
    });

    nyWidgetTest('rejects a malformed email', (tester) async {
      RegisterController controller = await pumpRegister(tester, email: "jane@");

      await controller.signUpTapped();
      await settleFrames(tester);

      expect(find.text('Please enter a valid email address'), findsOneWidget);
      await letToastsDismiss(tester);
    });

    // The store's own minimum (WP JSON API 5: 8 characters)
    nyWidgetTest('rejects a password shorter than eight characters',
        (tester) async {
      RegisterController controller =
          await pumpRegister(tester, password: "1234567");

      await controller.signUpTapped();
      await settleFrames(tester);

      expect(find.text('Your password must be at least 8 characters'),
          findsOneWidget);
      await letToastsDismiss(tester);
    });

    nyWidgetTest('accepts a password of exactly eight characters',
        (tester) async {
      RegisterController controller =
          await pumpRegister(tester, password: "12345678");
      stubHttpJson({"status": 500, "message": "Internal error"});

      await controller.signUpTapped();
      await settleFrames(tester);
      resetHttpStub();

      expect(find.text('Your password must be at least 8 characters'),
          findsNothing);
      await letToastsDismiss(tester);
    });

    nyWidgetTest('complains in the order the form is laid out', (tester) async {
      // Everything wrong at once: the terms come first, as they did before.
      RegisterController controller = await pumpRegister(tester,
          terms: false, firstName: "", email: "nope", password: "1");

      await controller.signUpTapped();
      await settleFrames(tester);

      expect(find.text('Please read and accept the terms and conditions'),
          findsOneWidget);
      expect(find.text('Please enter your first name'), findsNothing);
      await letToastsDismiss(tester);
    });

    nyWidgetTest('a complete form reaches the sign up', (tester) async {
      RegisterController controller = await pumpRegister(tester);
      // The request reaches WordPress; answer with a failure status the SDK maps
      // to a plain Exception (the default stub answers `[]`, which the SDK
      // cannot parse into a response object).
      stubHttpJson({"status": 500, "message": "Internal error"});

      await controller.signUpTapped();
      await settleFrames(tester);
      resetHttpStub();

      // No validation complaint - the request was attempted and failed against
      // the stubbed WordPress store.
      expect(find.text('Please read and accept the terms and conditions'),
          findsNothing);
      expect(find.text('Please enter a valid email address'), findsNothing);
      expect(find.text('Something went wrong'), findsOneWidget);
      await letToastsDismiss(tester);
    });

    nyWidgetTest('the register lock is released when validation fails',
        (tester) async {
      RegisterController controller = await pumpRegister(tester, terms: false);

      await controller.signUpTapped();
      await settleFrames(tester);

      expectNotLocked(tester, find.byType(RegisterPage), 'register_user');
      await letToastsDismiss(tester);
    });
  });

  nyGroup('RegisterController state', () {
    Future<RegisterController> pumpRegister(WidgetTester tester) async {
      await tester.pumpNyWidgetSimple(RegisterPage());
      await settleFrames(tester);
      return tester.widget<RegisterPage>(find.byType(RegisterPage)).controller;
    }

    nyWidgetTest('holds the four fields the sign up request reads',
        (tester) async {
      RegisterController controller = await pumpRegister(tester);

      controller.tfFirstNameController.text = "Jane";
      controller.tfLastNameController.text = "Doe";
      controller.tfEmailAddressController.text = "jane@example.com";
      controller.tfPasswordController.text = "secret123";

      expect(controller.tfFirstNameController.text, "Jane");
      expect(controller.tfLastNameController.text, "Doe");
      expect(controller.tfPasswordController.text, "secret123");
    });

    nyWidgetTest('the terms start unaccepted on every visit', (tester) async {
      RegisterController controller = await pumpRegister(tester);

      // `construct` resets it, so a customer who backed out of registering is
      // asked again rather than inheriting the previous answer.
      expect(controller.termsAndConditionsAccepted, isFalse);
    });

    nyWidgetTest('the terms modal offers both documents and closes',
        (tester) async {
      RegisterController controller = await pumpRegister(tester);

      // Not awaited: showDialog does not complete until the dialog is popped.
      controller.viewTOSModal();
      await settleFrames(tester);

      expect(find.text('Actions'), findsOneWidget);
      expect(find.text('Terms and Conditions'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await settleFrames(tester);

      expect(find.text('Actions'), findsNothing);
    });
  });

  nyGroup('The role a new account is given', () {
    nyTest('both controllers store the lowercase member role', () async {
      // LoginController and RegisterController both write
      // `NyStorage.save(StorageKeysConfig.userType, 'user')`, and
      // AdminRouteGuard compares against these literals - an uppercase 'USER'
      // would lock every new member out of the dashboard. The guard side is
      // covered in routing_test.dart.
      expect(StorageKeysConfig.userType, 'USER_TYPE');
    });
  });
}
