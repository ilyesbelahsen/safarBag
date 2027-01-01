import '../trips/trip.dart';

class Booking {
  const Booking({
    required this.id,
    required this.tripId,
    required this.grams,
    required this.declaredValueCents,
    required this.status,
    required this.expiresAt,
    required this.createdAt,
    required this.items,
    this.luggageLines = const [],
    required this.recipient,
    required this.trip,
    this.luggageOptionId,
    this.transportAmountCents,
    this.serviceFeeCents,
    this.totalAmountCents,
    this.sender,
    this.inspectionRefusalReason,
    this.delivery,
  });

  final String id;
  final String tripId;
  final int grams;
  final int declaredValueCents;
  final String status;
  final DateTime? expiresAt;
  final DateTime createdAt;
  final List<BookingParcel> items;
  final List<BookingLuggageLine> luggageLines;
  final BookingRecipient? recipient;
  final BookingTrip trip;
  final String? luggageOptionId;
  final int? transportAmountCents;
  final int? serviceFeeCents;
  final int? totalAmountCents;
  final PublicTraveler? sender;
  final String? inspectionRefusalReason;
  final BookingDelivery? delivery;

  bool get hasUnfinishedTripWork => const {
    'REQUESTED',
    'ACCEPTED',
    'PAID',
    'PICKED_UP',
    'DISPUTED',
  }.contains(status);

  factory Booking.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final tripId = json['tripId'];
    final grams = json['grams'];
    final declaredValueCents = json['declaredValueCents'];
    final status = json['status'];
    final expiresAt = json['expiresAt'];
    final createdAt = json['createdAt'];
    final items = json['parcelItems'];
    final recipient = json['recipient'];
    final trip = json['trip'];
    final delivery = json['delivery'];
    final sender = json['sender'];
    final inspectionRefusalReason = json['inspectionRefusalReason'];
    final transportAmountCents = json['transportAmountCents'];
    final serviceFeeCents = json['serviceFeeCents'];
    final totalAmountCents = json['totalAmountCents'];
    final luggageOptionId = json['luggageOptionId'];
    final luggageLinesValue = json['luggageLines'];
    if (id is! String ||
        tripId is! String ||
        grams is! int ||
        declaredValueCents is! int ||
        status is! String ||
        (expiresAt != null && expiresAt is! String) ||
        createdAt is! String ||
        items is! List<dynamic> ||
        (recipient != null && recipient is! Map<String, dynamic>) ||
        trip is! Map<String, dynamic> ||
        (sender != null && sender is! Map<String, dynamic>) ||
        (inspectionRefusalReason != null &&
            inspectionRefusalReason is! String) ||
        (transportAmountCents != null && transportAmountCents is! int) ||
        (serviceFeeCents != null && serviceFeeCents is! int) ||
        (totalAmountCents != null && totalAmountCents is! int) ||
        (luggageOptionId != null && luggageOptionId is! String) ||
        (luggageLinesValue != null && luggageLinesValue is! List<dynamic>) ||
        (delivery != null && delivery is! Map<String, dynamic>)) {
      throw const FormatException('The server returned an invalid booking.');
    }

    return Booking(
      id: id,
      tripId: tripId,
      grams: grams,
      declaredValueCents: declaredValueCents,
      status: status,
      expiresAt: expiresAt == null ? null : DateTime.parse(expiresAt),
      createdAt: DateTime.parse(createdAt),
      items: items
          .map((item) => BookingParcel.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      luggageLines: luggageLinesValue == null
          ? const []
          : (luggageLinesValue as List<dynamic>)
                .map(
                  (line) =>
                      BookingLuggageLine.fromJson(line as Map<String, dynamic>),
                )
                .toList(growable: false),
      recipient: recipient == null
          ? null
          : BookingRecipient.fromJson(recipient as Map<String, dynamic>),
      trip: BookingTrip.fromJson(trip),
      luggageOptionId: luggageOptionId as String?,
      transportAmountCents: transportAmountCents as int?,
      serviceFeeCents: serviceFeeCents as int?,
      totalAmountCents: totalAmountCents as int?,
      sender: sender == null
          ? null
          : PublicTraveler.fromJson(sender as Map<String, dynamic>),
      inspectionRefusalReason: inspectionRefusalReason as String?,
      delivery: delivery == null
          ? null
          : BookingDelivery.fromJson(delivery as Map<String, dynamic>),
    );
  }
}

class BookingLuggageLine {
  const BookingLuggageLine({
    required this.luggageOptionId,
    required this.luggageType,
    required this.pricingMode,
    required this.grams,
    required this.transportAmountCents,
    required this.serviceFeeCents,
    required this.totalAmountCents,
    required this.items,
  });

  final String luggageOptionId;
  final String luggageType;
  final String pricingMode;
  final int? grams;
  final int transportAmountCents;
  final int serviceFeeCents;
  final int totalAmountCents;
  final List<BookingParcel> items;

  factory BookingLuggageLine.fromJson(Map<String, dynamic> json) {
    final id = json['luggageOptionId'];
    final type = json['luggageType'];
    final mode = json['pricingMode'];
    final grams = json['grams'];
    final transport = json['transportAmountCents'];
    final fee = json['serviceFeeCents'];
    final total = json['totalAmountCents'];
    final items = json['parcelItems'];
    if (id is! String ||
        type is! String ||
        mode is! String ||
        (grams != null && grams is! int) ||
        transport is! int ||
        fee is! int ||
        total is! int ||
        items is! List<dynamic>) {
      throw const FormatException(
        'The server returned an invalid luggage line.',
      );
    }
    return BookingLuggageLine(
      luggageOptionId: id,
      luggageType: type,
      pricingMode: mode,
      grams: grams as int?,
      transportAmountCents: transport,
      serviceFeeCents: fee,
      totalAmountCents: total,
      items: items
          .map((item) => BookingParcel.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

class BookingDelivery {
  const BookingDelivery({
    required this.attemptsRemaining,
    required this.sendsRemaining,
    this.expiresAt,
  });

  final int attemptsRemaining;
  final int sendsRemaining;
  final DateTime? expiresAt;

  factory BookingDelivery.fromJson(Map<String, dynamic> json) {
    final attemptsRemaining = json['attemptsRemaining'];
    final sendsRemaining = json['sendsRemaining'];
    final expiresAt = json['expiresAt'];
    if (attemptsRemaining is! int ||
        sendsRemaining is! int ||
        (expiresAt != null && expiresAt is! String)) {
      throw const FormatException('The server returned invalid delivery data.');
    }
    return BookingDelivery(
      attemptsRemaining: attemptsRemaining,
      sendsRemaining: sendsRemaining,
      expiresAt: expiresAt == null ? null : DateTime.parse(expiresAt),
    );
  }
}

class BookingParcel {
  const BookingParcel({
    required this.description,
    required this.category,
    required this.declaredValueCents,
  });

  final String description;
  final String category;
  final int declaredValueCents;

  factory BookingParcel.fromJson(Map<String, dynamic> json) {
    final description = json['description'];
    final category = json['category'];
    final declaredValueCents = json['declaredValueCents'];
    if (description is! String ||
        category is! String ||
        declaredValueCents is! int) {
      throw const FormatException('The server returned an invalid parcel.');
    }
    return BookingParcel(
      description: description,
      category: category,
      declaredValueCents: declaredValueCents,
    );
  }
}

class BookingRecipient {
  const BookingRecipient({required this.name, this.email, this.phone});

  final String name;
  final String? email;
  final String? phone;

  factory BookingRecipient.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    final email = json['email'];
    final phone = json['phone'];
    if (name is! String ||
        (email != null && email is! String) ||
        (phone != null && phone is! String)) {
      throw const FormatException('The server returned an invalid recipient.');
    }
    return BookingRecipient(
      name: name,
      email: email as String?,
      phone: phone as String?,
    );
  }
}

class BookingTrip {
  const BookingTrip({
    required this.originCity,
    required this.destinationCity,
    this.originCityId,
    this.destinationCityId,
    required this.departureAt,
    required this.luggageType,
    required this.pricePerKgCents,
    this.instantBooking = false,
    this.traveler,
  });

  final String originCity;
  final String destinationCity;
  final int? originCityId;
  final int? destinationCityId;
  final DateTime departureAt;
  final String luggageType;
  final int pricePerKgCents;
  final bool instantBooking;
  final PublicTraveler? traveler;

  factory BookingTrip.fromJson(Map<String, dynamic> json) {
    final originCity = json['originCity'];
    final destinationCity = json['destinationCity'];
    final originCityId = json['originCityId'];
    final destinationCityId = json['destinationCityId'];
    final departureAt = json['departureAt'];
    final luggageType = json['luggageType'];
    final pricePerKgCents = json['pricePerKgCents'];
    final instantBooking = json['instantBooking'];
    final traveler = json['traveler'];
    if (originCity is! String ||
        destinationCity is! String ||
        (originCityId != null && originCityId is! int) ||
        (destinationCityId != null && destinationCityId is! int) ||
        departureAt is! String ||
        luggageType is! String ||
        pricePerKgCents is! int ||
        (instantBooking != null && instantBooking is! bool) ||
        (traveler != null && traveler is! Map<String, dynamic>)) {
      throw const FormatException('The server returned invalid trip details.');
    }
    return BookingTrip(
      originCity: originCity,
      destinationCity: destinationCity,
      originCityId: originCityId as int?,
      destinationCityId: destinationCityId as int?,
      departureAt: DateTime.parse(departureAt),
      luggageType: luggageType,
      pricePerKgCents: pricePerKgCents,
      instantBooking: instantBooking as bool? ?? false,
      traveler: traveler == null
          ? null
          : PublicTraveler.fromJson(traveler as Map<String, dynamic>),
    );
  }
}

class BookingParcelDraft {
  const BookingParcelDraft({
    required this.description,
    required this.category,
    required this.declaredValueCents,
  });

  final String description;
  final String category;
  final int declaredValueCents;

  Map<String, dynamic> toJson() => {
    'description': description,
    'category': category,
    'declaredValueCents': declaredValueCents,
  };
}

class BookingRequestDraft {
  const BookingRequestDraft({
    required this.tripId,
    required this.luggageLines,
    required this.expectedTotalAmountCents,
    required this.recipient,
    this.message,
  });

  final String tripId;
  final List<BookingLuggageLineDraft> luggageLines;
  final int expectedTotalAmountCents;
  final BookingRecipient recipient;
  final String? message;

  BookingRequestDraft withExpectedTotal(int amountCents) => BookingRequestDraft(
    tripId: tripId,
    luggageLines: luggageLines,
    expectedTotalAmountCents: amountCents,
    recipient: recipient,
    message: message,
  );

  Map<String, dynamic> toJson() => {
    'tripId': tripId,
    'luggageLines': luggageLines
        .map((line) => line.toJson())
        .toList(growable: false),
    'expectedTotalAmountCents': expectedTotalAmountCents,
    if (message != null) 'message': message,
    'recipient': {
      'name': recipient.name,
      if (recipient.email != null) 'email': recipient.email,
      if (recipient.phone != null) 'phone': recipient.phone,
    },
  };
}

class BookingLuggageLineDraft {
  const BookingLuggageLineDraft({
    required this.luggageOptionId,
    required this.luggageType,
    required this.pricingMode,
    required this.items,
    this.grams,
  });

  final String luggageOptionId;
  final String luggageType;
  final String pricingMode;
  final int? grams;
  final List<BookingParcelDraft> items;

  Map<String, dynamic> toJson() => {
    'luggageOptionId': luggageOptionId,
    'luggageType': luggageType,
    'pricingMode': pricingMode,
    if (grams != null) 'grams': grams,
    'items': items.map((item) => item.toJson()).toList(growable: false),
  };
}

class BookingPage {
  const BookingPage({
    required this.bookings,
    required this.page,
    required this.totalPages,
  });

  final List<Booking> bookings;
  final int page;
  final int totalPages;

  bool get hasMore => page < totalPages;

  factory BookingPage.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final pagination = json['pagination'];
    if (data is! List<dynamic> || pagination is! Map<String, dynamic>) {
      throw const FormatException('The server returned invalid bookings.');
    }
    final page = pagination['page'];
    final totalPages = pagination['totalPages'];
    if (page is! int || totalPages is! int) {
      throw const FormatException('The server returned invalid pagination.');
    }
    return BookingPage(
      bookings: data
          .map((item) => Booking.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      page: page,
      totalPages: totalPages,
    );
  }
}

class BookingPageKey {
  const BookingPageKey({required this.received, required this.page});

  final bool received;
  final int page;

  @override
  bool operator ==(Object other) =>
      other is BookingPageKey &&
      other.received == received &&
      other.page == page;

  @override
  int get hashCode => Object.hash(received, page);
}
