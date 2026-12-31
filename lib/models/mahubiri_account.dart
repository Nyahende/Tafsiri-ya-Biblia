class MahubiriAccount {
  const MahubiriAccount({
    required this.id,
    required this.email,
    required this.fullName,
    this.isOfficial = false,
    this.registrationConfirmed = false,
  });

  final int id;
  final String email;
  final String fullName;
  final bool isOfficial;
  final bool registrationConfirmed;
  String get commentName => isOfficial ? "Jifunze Biblia" : fullName;

  factory MahubiriAccount.fromJson(Map<String, dynamic> json) {
    if (json['email_verified'] != true) {
      throw const FormatException('Unverified account');
    }
    return MahubiriAccount(
      id: json['id'] as int,
      email: json['email'] as String,
      fullName: json['full_name'] as String,
      isOfficial: json['is_official'] == true,
      registrationConfirmed: json['registration_confirmed'] == true,
    );
  }
}
