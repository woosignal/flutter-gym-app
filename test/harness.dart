import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nylo_framework/nylo_framework.dart';
import 'package:flutter_app/bootstrap/env.g.dart';

import 'package:woosignal/woosignal.dart' as ws;
import 'package:wp_json_api/wp_json_api.dart' as wp;

import 'test_providers.dart';

/// Shared bootstrap for the WooGym test suite.
///
/// Every test file calls [bootTestApp] from `nySetUpAll`. It registers the
/// encrypted env, blocks the network and boots the three providers a test
/// machine can run (see test/test_providers.dart).
///
/// `lib/bootstrap/env.g.dart` is gitignored, so run
/// `dart run nylo_framework:main make:env` before `flutter test` on a fresh
/// clone.
Future<Nylo> bootTestApp() async {
  NyEnvRegistry.register(getter: Env.get);
  serveTransparentImages();

  // What `Nylo.init()` does before the providers run (nylo.dart:605-609).
  // `main.dart` goes through Nylo.init(); the test suite starts at
  // setupApplication, so these two have to be repeated here. Without the date
  // formatting the `TableCalendar` on the book-a-class page throws a
  // LocaleDataException while building its header.
  Intl.defaultLocale = getEnv('DEFAULT_LOCALE', defaultValue: 'en');
  await initializeDateFormatting();

  // `AppVersionWidget` asks package_info_plus for the build it is running in,
  // which has no answer off a device.
  PackageInfo.setMockInitialValues(
    appName: 'WooGym',
    packageName: 'com.nylo.android',
    version: '2.0.0',
    buildNumber: '1',
    buildSignature: '',
  );

  // Both phases, in the order bootstrap/boot.dart runs them. `setupApplication`
  // alone is not enough: `RouteProvider.boot` is what calls `initRoutes()`, so
  // without `bootFinished` the app has no initial route and
  // `nylo.getInitialRoute()` answers "/" instead of the landing page.
  await _initWooSignalSdk();
  _initWpJsonApi();

  Nylo nylo = await setupApplication(testProviders);
  return await bootFinished(nylo, testProviders);
}

/// Initialise the WooSignal SDK with a throwaway key.
///
/// `WoosignalProvider` is deliberately not booted (it calls `getApp()` over the
/// network), but that leaves `WooSignal.instance` with an uninitialised
/// `_apiProvider`, so any page whose `init` reaches the SDK dies with a
/// `LateInitializationError` before its widgets are testable.
///
/// This gives the SDK a real `ApiProvider` without a real store: every request
/// fails inside `ApiProvider.post`, which swallows the error and returns null,
/// so `getTaxRates`/`getProducts`/`getOrders` answer empty instead of throwing.
/// Nothing leaves the machine - `ApiProvider` has a `FLUTTER_TEST` branch for
/// its device meta, and the HTTP client is stubbed by `flutter_test`.
Future<void> _initWooSignalSdk() async {
  _mockDeviceInfoChannel();
  await ws.WooSignal.instance.init(appKey: "test-app-key", debugMode: false);
}

/// Point the WordPress SDK at a store that does not exist.
///
/// `WoosignalProvider` does this for real when the app config says WP login is
/// on. Without it `WPJsonAPI.instance.api(...)` throws a
/// `LateInitializationError` on its `_baseUrl` - an `Error`, which
/// `NyBaseState.awaitData` does not catch - and any page that fetches the
/// signed-in member dies before it renders. With it the request fails as a
/// `DioException`, which `awaitData` does catch and log.
void _initWpJsonApi() {
  wp.WPJsonAPI.instance.init(
    baseUrl: "https://mywoocommercestore.com",
    wpJsonPath: "wp-json",
    shouldDebug: false,
  );
}

/// Answer `device_info_plus` so `DeviceMeta.init()` can run headless.
///
/// `NyMockChannels` covers secure storage, path provider, timezone,
/// notifications and sqflite, but not this one, and the WooSignal SDK reads it
/// while building its request headers.
void _mockDeviceInfoChannel() {
  const MethodChannel channel =
      MethodChannel('dev.fluttercommunity.plus/device_info');

  // `flutter test` runs on the host, so device_info_plus answers with the
  // desktop implementation for whichever machine the suite runs on. The map
  // below is the union of the macOS and Linux shapes so the suite behaves the
  // same on a laptop and in CI.
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (MethodCall call) async {
    return <String, dynamic>{
      // macOS
      'computerName': 'Test Machine',
      'hostName': 'test-machine',
      'arch': 'x86_64',
      'model': 'TestModel1,1',
      'modelName': 'Test Model',
      'kernelVersion': 'Test Kernel 1.0',
      'osRelease': '14.0',
      'majorVersion': 14,
      'minorVersion': 0,
      'patchVersion': 0,
      'activeCPUs': 1,
      'memorySize': 1,
      'cpuFrequency': 1,
      'systemGUID': '00000000-0000-0000-0000-000000000000',
      // Linux
      'name': 'Test Linux',
      'version': '1.0',
      'id': 'test',
      'idLike': <String>[],
      'versionCodename': 'test',
      'versionId': '1.0',
      'prettyName': 'Test Linux 1.0',
      'buildId': 'test',
      'variant': 'test',
      'variantId': 'test',
      'machineId': '00000000000000000000000000000000',
    };
  });
}

/// Give the test a screen tall enough to lay a whole page out at once.
///
/// The default 800x600 surface cuts long pages off, and a `ListView` does not
/// build what is below the fold - so a finder for the checkout total or the
/// pay button finds nothing.
void useTallScreen(WidgetTester tester, {Size size = const Size(1200, 3000)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// Override individual env values for one test.
///
/// The generated env is read through a getter the suite registers, so swapping
/// that getter is how a test sees a key the shipped `.env` populates as unset -
/// e.g. a gym that has published no phone number.
void overrideEnv(Map<String, dynamic> overrides) {
  NyEnvRegistry.register(getter: (String key, {dynamic defaultValue}) {
    if (overrides.containsKey(key)) {
      return overrides[key];
    }
    return Env.get(key, defaultValue: defaultValue);
  });
}

/// Put the generated env back. Pair this with [overrideEnv] in a tearDown.
void restoreEnv() {
  NyEnvRegistry.register(getter: Env.get);
}

/// Put a signed-in WordPress user in (mocked) secure storage.
///
/// `WPJsonAPI.wpUserId()` / `wpUser()` read this slot directly, and several
/// screens short circuit to an empty list when it is null - `MyClasses` and the
/// account orders page both do. Returns the id that was stored.
///
/// The session is valid for a day; pass a past [expiresAt] (Unix seconds) for
/// an expired one, or `null` for one saved by wp_json_api 4.x.
String signInWordPressUser(
    {int id = 42, String token = 'wp-test-token', int? expiresAt = -1}) {
  if (expiresAt == -1) {
    expiresAt = DateTime.now().add(Duration(days: 1)).millisecondsSinceEpoch ~/
        1000;
  }
  NyMockChannels.setSecureStorageValue(
    wp.WPJsonAPI.storageKey(),
    jsonEncode({
      'id': id,
      'token': token,
      'expires_at': expiresAt,
      'email': 'jane@example.com',
      'username': 'jane',
      'first_name': 'Jane',
      'last_name': 'Doe',
    }),
  );
  return id.toString();
}

/// Set the JSON body every non-GET request is answered with.
///
/// This is the seam the suite uses in place of `NyMockApi`: registering a
/// pattern with `NyMockApi.respond(...)` has no effect, because nothing in
/// nylo_support 7.28.0 ever calls `NyMockApi.matchUrl` - the class is
/// self-contained inside the testing package and the networking layer does not
/// consult it. What actually keeps the suite offline is the fake `HttpClient`
/// installed by [serveTransparentImages], and this is how a test puts an answer
/// behind it.
///
/// Pair with [resetHttpStub] in a tearDown.
void stubHttpJson(dynamic body, {int statusCode = HttpStatus.ok}) {
  _stubbedJson = Uint8List.fromList(utf8.encode(jsonEncode(body)));
  _stubbedStatusCode = statusCode;
}

/// Go back to answering non-GET requests with an empty JSON array.
void resetHttpStub() {
  _stubbedJson = null;
  _stubbedStatusCode = HttpStatus.ok;
}

Uint8List? _stubbedJson;
int _stubbedStatusCode = HttpStatus.ok;

/// Pump the real app router at [initialRoute].
///
/// Unlike `pumpNyWidgetSimple`, this wires Nylo's own navigator key, route
/// generator and unknown-route handler, so route guards, `routeTo(...)` and the
/// `NotFoundPage` fallback all behave as they do on a device.
///
/// Pages whose `init` reaches the WooSignal or WordPress SDKs cannot be pumped
/// this way - see test/TEST_PLAN.md.
Future<void> pumpAppAt(WidgetTester tester, String initialRoute) async {
  Nylo nylo = Backpack.instance.nylo();

  await tester.pumpWidget(MaterialApp(
    navigatorKey: NyNavigator.instance.router.navigatorKey,
    initialRoute: initialRoute,
    onGenerateRoute: nylo.router!.generator(),
    onUnknownRoute: nylo.router!.unknownRoute(),
    theme: NyWidgetTest.simpleTestTheme,
    debugShowCheckedModeBanner: false,
  ));

  await settleFrames(tester);
}

/// Pump a fixed number of frames.
///
/// `pumpAndSettle` never returns on these pages: the landing page runs a
/// `flutter_animate` fade and the video widget retries, so the frame queue is
/// never empty.
Future<void> settleFrames(WidgetTester tester, {int frames = 6}) async {
  for (int i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

/// Serve a 1x1 transparent PNG for every `NetworkImage`.
///
/// `flutter_test` answers real HTTP with a 400, which surfaces as a test
/// failure in any page that paints a remote image (`StoreLogo`,
/// `CachedImageWidget`). Call this at the top of `main()` - it is process wide,
/// so it cannot go in a `setUp`.
void serveTransparentImages() {
  HttpOverrides.global = _TransparentImageHttpOverrides();
}

/// A 1x1 transparent PNG.
final Uint8List _transparentPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

/// An empty JSON array.
///
/// Every WooSignal list endpoint (`getTaxRates`, `getProducts`, `getOrders`)
/// casts the decoded body straight to a `List`, so answering anything else -
/// including nothing at all - throws a `TypeError` the SDK does not catch.
/// "No results" is the honest answer for a store that does not exist.
final Uint8List _emptyJsonArray = Uint8List.fromList(utf8.encode('[]'));

class _TransparentImageHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient();
}

/// Answers every request without touching the network.
///
/// GET is an image load (`StoreLogo`, `CachedImageWidget`) and gets the PNG;
/// anything else is an SDK call and gets an empty JSON array.
class _FakeHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  Duration? connectionTimeout;

  @override
  int? maxConnectionsPerHost;

  @override
  String? userAgent;

  /// A JSON stub set with [stubHttpJson] also answers SDK GETs (the WordPress
  /// register/login flow starts with a GET for the nonce); image loads keep
  /// getting the PNG.
  bool _isSdkCall(Uri url) =>
      _stubbedJson != null &&
      !RegExp(r'\.(png|jpe?g|gif|webp|svg)$', caseSensitive: false)
          .hasMatch(url.path);

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _isSdkCall(url)
      ? _FakeHttpClientRequest(_stubbedJson!, ContentType.json,
          statusCode: _stubbedStatusCode)
      : _FakeHttpClientRequest(_transparentPng, ContentType.parse('image/png'));

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      method.toUpperCase() == 'GET' && !_isSdkCall(url)
          ? _FakeHttpClientRequest(
              _transparentPng, ContentType.parse('image/png'))
          : _FakeHttpClientRequest(
              _stubbedJson ?? _emptyJsonArray, ContentType.json,
              statusCode: _stubbedStatusCode);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClientRequest implements HttpClientRequest {
  _FakeHttpClientRequest(this._body, this._contentType,
      {int statusCode = HttpStatus.ok})
      : _statusCode = statusCode;

  final Uint8List _body;
  final ContentType _contentType;
  final int _statusCode;

  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  @override
  int contentLength = -1;

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  bool persistentConnection = true;

  @override
  bool bufferOutput = true;

  @override
  Encoding encoding = utf8;

  @override
  void add(List<int> data) {}

  @override
  void write(Object? object) {}

  @override
  Future<void> addStream(Stream<List<int>> stream) => stream.drain();

  @override
  Future<void> flush() async {}

  @override
  Future<HttpClientResponse> get done => close();

  @override
  Future<HttpClientResponse> close() async =>
      _FakeHttpClientResponse(_body, _contentType, statusCode: _statusCode);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _FakeHttpClientResponse(this._body, ContentType contentType,
      {int statusCode = HttpStatus.ok})
      : statusCode = statusCode,
        headers = _FakeHttpHeaders(contentType: contentType);

  final Uint8List _body;

  @override
  final int statusCode;

  @override
  int get contentLength => _body.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => false;

  @override
  String get reasonPhrase => 'OK';

  @override
  List<RedirectInfo> get redirects => const <RedirectInfo>[];

  @override
  List<Cookie> get cookies => const <Cookie>[];

  @override
  final HttpHeaders headers;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_body).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpHeaders implements HttpHeaders {
  _FakeHttpHeaders({ContentType? contentType})
      : _values = {
          if (contentType != null)
            HttpHeaders.contentTypeHeader: [contentType.toString()],
        };

  final Map<String, List<String>> _values;

  @override
  ContentType? get contentType {
    List<String>? value = _values[HttpHeaders.contentTypeHeader];
    return value == null ? null : ContentType.parse(value.first);
  }

  @override
  List<String>? operator [](String name) => _values[name.toLowerCase()];

  @override
  String? value(String name) => _values[name.toLowerCase()]?.first;

  @override
  void forEach(void Function(String name, List<String> values) action) =>
      _values.forEach(action);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
