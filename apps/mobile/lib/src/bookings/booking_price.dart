class BookingPriceBreakdown {
  const BookingPriceBreakdown({
    required this.transportAmountCents,
    required this.serviceFeeCents,
    required this.totalAmountCents,
  });

  final int transportAmountCents;
  final int serviceFeeCents;
  final int totalAmountCents;
}

BookingPriceBreakdown? calculateBookingPriceBreakdown({
  required int pricePerKgCents,
  required int grams,
  required int feeRateBasisPoints,
}) {
  if (pricePerKgCents < 0 ||
      grams <= 0 ||
      feeRateBasisPoints < 0 ||
      feeRateBasisPoints > 10_000) {
    return null;
  }

  final transport =
      (BigInt.from(pricePerKgCents) * BigInt.from(grams) + BigInt.from(500)) ~/
      BigInt.from(1_000);
  final fee =
      (transport * BigInt.from(feeRateBasisPoints) + BigInt.from(5_000)) ~/
      BigInt.from(10_000);
  final total = transport + fee;
  if (total > BigInt.from(2_147_483_647)) return null;

  return BookingPriceBreakdown(
    transportAmountCents: transport.toInt(),
    serviceFeeCents: fee.toInt(),
    totalAmountCents: total.toInt(),
  );
}
