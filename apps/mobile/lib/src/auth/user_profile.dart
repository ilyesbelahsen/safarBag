class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.identityStatus,
    this.identityReviewReason,
    this.name,
    this.phone,
    this.postalAddress,
    this.description,
    this.emailVerified = false,
    this.phoneVerified = false,
    this.profilePhotoAvailable = false,
    this.emailProductUpdates = false,
    this.emailPromotions = false,
    this.pushMessages = true,
    this.pushBookingUpdates = true,
    this.savingsAvailable = false,
    this.totalTrips = 0,
  });

  final String id;
  final String email;
  final String identityStatus;
  final String? identityReviewReason;
  final String? name;
  final String? phone;
  final String? postalAddress;
  final String? description;
  final bool emailVerified;
  final bool phoneVerified;
  final bool profilePhotoAvailable;
  final bool emailProductUpdates;
  final bool emailPromotions;
  final bool pushMessages;
  final bool pushBookingUpdates;
  final bool savingsAvailable;
  final int totalTrips;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final email = json['email'];
    final identityStatus = json['identityStatus'];
    final totalTrips = json['totalTrips'];
    if (id is! String || email is! String || identityStatus is! String) {
      throw const FormatException('The server returned an invalid profile.');
    }
    if (totalTrips != null && totalTrips is! int) {
      throw const FormatException('The server returned an invalid profile.');
    }
    return UserProfile(
      id: id,
      email: email,
      identityStatus: identityStatus,
      identityReviewReason: _optionalString(json, 'identityReviewReason'),
      name: _optionalString(json, 'name'),
      phone: _optionalString(json, 'phone'),
      postalAddress: _optionalString(json, 'postalAddress'),
      description: _optionalString(json, 'description'),
      emailVerified: _optionalBool(json, 'emailVerified', fallback: false),
      phoneVerified: _optionalBool(json, 'phoneVerified', fallback: false),
      profilePhotoAvailable: _optionalBool(
        json,
        'profilePhotoAvailable',
        fallback: false,
      ),
      emailProductUpdates: _optionalBool(
        json,
        'emailProductUpdates',
        fallback: false,
      ),
      emailPromotions: _optionalBool(json, 'emailPromotions', fallback: false),
      pushMessages: _optionalBool(json, 'pushMessages', fallback: true),
      pushBookingUpdates: _optionalBool(
        json,
        'pushBookingUpdates',
        fallback: true,
      ),
      savingsAvailable: _optionalBool(
        json,
        'savingsAvailable',
        fallback: false,
      ),
      totalTrips: totalTrips as int? ?? 0,
    );
  }

  UserProfile copyWith({
    bool? pushMessages,
    bool? pushBookingUpdates,
  }) => UserProfile(
    id: id,
    email: email,
    identityStatus: identityStatus,
    identityReviewReason: identityReviewReason,
    name: name,
    phone: phone,
    postalAddress: postalAddress,
    description: description,
    emailVerified: emailVerified,
    phoneVerified: phoneVerified,
    profilePhotoAvailable: profilePhotoAvailable,
    emailProductUpdates: emailProductUpdates,
    emailPromotions: emailPromotions,
    pushMessages: pushMessages ?? this.pushMessages,
    pushBookingUpdates: pushBookingUpdates ?? this.pushBookingUpdates,
    savingsAvailable: savingsAvailable,
    totalTrips: totalTrips,
  );

  static String? _optionalString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value != null && value is! String) {
      throw const FormatException('The server returned an invalid profile.');
    }
    return value as String?;
  }

  static bool _optionalBool(
    Map<String, dynamic> json,
    String key, {
    required bool fallback,
  }) {
    final value = json[key];
    if (value == null) return fallback;
    if (value is! bool) {
      throw const FormatException('The server returned an invalid profile.');
    }
    return value;
  }
}
