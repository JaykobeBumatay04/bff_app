enum UserRole {
  user('user'),
  admin('admin');

  const UserRole(this.value);
  final String value;

  static UserRole fromDb(String v) =>
      UserRole.values.firstWhere((e) => e.value == v, orElse: () => UserRole.user);
}

enum SubmissionType {
  priceChange('price_change'),
  menuUpdate('menu_update'),
  newListing('new_listing'),
  businessInfo('business_info');

  const SubmissionType(this.value);
  final String value;

  static SubmissionType fromDb(String v) => SubmissionType.values
      .firstWhere((e) => e.value == v, orElse: () => SubmissionType.businessInfo);
}

enum SubmissionStatus {
  pending('pending'),
  approved('approved'),
  changesRequested('changes_requested'),
  rejected('rejected');

  const SubmissionStatus(this.value);
  final String value;

  static SubmissionStatus fromDb(String v) => SubmissionStatus.values
      .firstWhere((e) => e.value == v, orElse: () => SubmissionStatus.pending);
}

class MealCategory {
  static const riceMeals = 'Rice meals';
  static const ulam = 'Ulam';
  static const silog = 'Silog';
  static const merienda = 'Merienda';
  static const drinks = 'Drinks';
  static const other = 'Other';

  static const all = [riceMeals, ulam, silog, merienda, drinks, other];
}
