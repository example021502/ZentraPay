class SearchAppUser {
  final String userId;
  final String firstName;
  final String lastName;
  final String phoneNumber;
  final String zentag;
  final String countryCode;
  final String userType;

  SearchAppUser({
    required this.userId,
    required this.phoneNumber,
    required this.zentag,
    required this.userType,
    required this.countryCode,
    required this.firstName,
    required this.lastName,
  });

  factory SearchAppUser.fromJson(Map<String, dynamic> json) => SearchAppUser(
    userId: json['userId']?.toString() ?? '',
    phoneNumber: json['phoneNumber']?.toString() ?? '',
    zentag: json['zentag']?.toString() ?? '',
    // Backend UserSearchDTO serializes the discriminator as `type`
    // (Datatypes.UserType); older payloads / recent-contact re-search may
    // surface it as `userType` — accept either so INTERNAL routing never
    // silently drops to the fallback path.
    userType: json['type']?.toString() ?? json['userType']?.toString() ?? '',
    countryCode: json['countryCode']?.toString() ?? '',
    firstName: json['firstName']?.toString() ?? '',
    lastName: json['lastName']?.toString() ?? '',
  );

  String get fullName => "$firstName $lastName".trim();

  /// The raw selected-user object/map sent to the payments endpoint's
  /// `recipient` field, exactly as this contact was surfaced by search.
  Map<String, dynamic> toJson() => {
    'userId': userId,
    'firstName': firstName,
    'lastName': lastName,
    'zentag': zentag,
    'phoneNumber': phoneNumber,
    'countryCode': countryCode,
    'userType': userType,
  };
}

class Provider {
  final String name;
  final String code;
  final String countryCode;
  final String type;
  final String logo;

  Provider({
    required this.name,
    required this.code,
    required this.countryCode,
    required this.type,
    required this.logo,
  });

  factory Provider.fromJson(Map<String, dynamic> json) => Provider(
    name: json['name'] ?? '',
    code: json['code'] ?? '',
    countryCode: json['countryCode'] ?? '',
    type: json['type'] ?? '',
    logo: json['logo'] ?? '',
  );
}

class ContactSearchResult {
  final List<SearchAppUser> appUsers;
  final List<Provider> providers;

  ContactSearchResult({required this.appUsers, required this.providers});

  factory ContactSearchResult.fromJson(
    Map<String, dynamic> json,
  ) => ContactSearchResult(
    // Comment: backend's SearchResponseDTO field is "sender", not "senderDetails".
    appUsers: ((json['users'] as List?) ?? [])
        .map((e) => SearchAppUser.fromJson(e))
        .toList(),
    providers: ((json['providers'] as List?) ?? [])
        .map((e) => Provider.fromJson(e))
        .toList(),
  );

  static ContactSearchResult empty() =>
      ContactSearchResult(appUsers: [], providers: []);
}

/// A bank / mobile-money account confirmed by the payment provider, returned
/// by {@code POST /api/payments/verify-account}.
class VerifiedAccount {
  final bool verified;
  final String gatewayId;
  final String accountName;
  final String accountNumber;
  final String destinationName;
  final String countryCode;

  /// Opaque, encrypted, 15-minute token for this verified destination. It is the ONLY thing the
  /// payment call sends: the server decides bank / number / name from it, so nothing sensitive
  /// is re-posted and nothing can be changed after the name was shown. [accountNumber] is masked.
  final String verificationToken;

  VerifiedAccount({
    required this.verified,
    required this.gatewayId,
    required this.accountName,
    required this.accountNumber,
    required this.destinationName,
    required this.countryCode,
    this.verificationToken = '',
  });

  factory VerifiedAccount.fromJson(Map<String, dynamic> json) =>
      VerifiedAccount(
        verified: json['verified'] == true,
        gatewayId: json['gatewayId']?.toString() ?? '',
        accountName: json['accountName']?.toString() ?? '',
        accountNumber: json['accountNumber']?.toString() ?? '',
        destinationName: json['destinationName']?.toString() ?? '',
        countryCode: json['countryCode']?.toString() ?? '',
        verificationToken: json['verificationToken']?.toString() ?? '',
      );
}
