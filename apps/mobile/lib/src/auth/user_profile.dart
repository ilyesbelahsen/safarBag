class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.identityStatus,
  });

  final String id;
  final String email;
  final String identityStatus;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final email = json['email'];
    final identityStatus = json['identityStatus'];
    if (id is! String || email is! String || identityStatus is! String) {
      throw const FormatException('The server returned an invalid profile.');
    }
    return UserProfile(id: id, email: email, identityStatus: identityStatus);
  }
}
