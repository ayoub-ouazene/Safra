/// Only the fields needed by registration leave the scanner. In particular,
/// the card number, MRZ text and photos are never returned to the signup form.
class IdScanResult {
  const IdScanResult({
    required this.firstNameLatin,
    required this.lastNameLatin,
    required this.firstNameArabic,
    required this.lastNameArabic,
    required this.dateOfBirth,
    required this.expiryDate,
    this.residenceWilayaCode,
  });

  final String firstNameLatin;
  final String lastNameLatin;
  final String firstNameArabic;
  final String lastNameArabic;
  final DateTime dateOfBirth;
  final DateTime expiryDate;
  final String? residenceWilayaCode;
}
