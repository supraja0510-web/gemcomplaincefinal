enum BidderCategory { micro, small, medium, startup, largeEnterprise, oem }

extension BidderCategoryLabel on BidderCategory {
  String get label {
    switch (this) {
      case BidderCategory.micro:
        return 'Micro Enterprise';
      case BidderCategory.small:
        return 'Small Enterprise';
      case BidderCategory.medium:
        return 'Medium Enterprise';
      case BidderCategory.startup:
        return 'Startup';
      case BidderCategory.largeEnterprise:
        return 'Large Enterprise';
      case BidderCategory.oem:
        return 'OEM / Authorized Dealer';
    }
  }

  /// Startup India / NSIC / OEM authorization only makes sense for these.
  bool get needsStartupOrOemDoc =>
      this == BidderCategory.startup || this == BidderCategory.oem;
}

/// The "Submit Bid Details" form data.
class BidderProfile {
  String companyName;
  String udyamNumber;
  String gstin;
  String pan;
  BidderCategory category;

  BidderProfile({
    this.companyName = '',
    this.udyamNumber = '',
    this.gstin = '',
    this.pan = '',
    this.category = BidderCategory.small,
  });

  bool get hasBasicDetails =>
      companyName.trim().isNotEmpty &&
      udyamNumber.trim().isNotEmpty &&
      gstin.trim().isNotEmpty &&
      pan.trim().isNotEmpty;
}
