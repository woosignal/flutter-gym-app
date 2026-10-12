import '/app/events/add_to_calendar_event.dart' show AddToCalendarEvent;
import '/app/events/add_to_cart_event.dart' show AddToCartEvent;
import '/app/events/logout_event.dart' show LogoutEvent;
import 'package:nylo_framework/nylo_framework.dart';

/* Events
|--------------------------------------------------------------------------
| Add your "app/events" here.
| Events can be fired using: event<MyEvent>();
|
| Every event fired with event<T>() MUST be registered below. nyEvent<T>()
| guards the lookup with an assert and then force-unwraps appEvents[T] --
| asserts are stripped from release builds, so a missing entry is a silent
| no-op in debug's red screen and a thrown null in production.
|
| Each event file declares its own top-level DefaultListener, so these
| imports use `show` to keep those four classes from colliding here.
|
| Learn more: https://nylo.dev/docs/7.x/events
|-------------------------------------------------------------------------- */

final Map<Type, NyEvent> events = {
  LogoutEvent: LogoutEvent(),
  // Fired by resources/widgets/user_class_list_widget.dart -- the "Book class" action.
  AddToCartEvent: AddToCartEvent(),
  // Fired by resources/widgets/my_classes_widget.dart.
  AddToCalendarEvent: AddToCalendarEvent(),
};
