//  WooGym
//
//  Created by Anthony Gordon.
//  2026, WooSignal Ltd. All rights reserved.
//

//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.

/// Places booked on a class for a day, from the WooGym plugin
/// (`GET woogym/v1/classes/{id}/bookings`).
class ClassBookings {
  final int booked;

  /// Null when the class has no maximum set.
  final int? maxParticipants;

  ClassBookings({required this.booked, this.maxParticipants});

  ClassBookings.fromJson(Map<String, dynamic> json)
      : booked = _toInt(json['booked']) ?? 0,
        maxParticipants = _toInt(json['max_participants']);

  bool get isFull => maxParticipants != null && booked >= maxParticipants!;
}

/// A customer booked on a class, for app admins
/// (`GET woogym/v1/classes/{id}/participants`).
class ClassParticipant {
  final int? orderId;
  final String? status;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;

  ClassParticipant.fromJson(Map<String, dynamic> json)
      : orderId = _toInt(json['order_id']),
        status = json['status']?.toString(),
        firstName = json['first_name']?.toString() ?? "",
        lastName = json['last_name']?.toString() ?? "",
        email = json['email']?.toString() ?? "",
        phone = json['phone']?.toString() ?? "";

  String get name => "$firstName $lastName".trim();
}

int? _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? "");
}
