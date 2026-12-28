class UpdateProfileRequest {
  const UpdateProfileRequest({this.fullName, this.avatarUrl, this.email});

  final String? email;
  final String? fullName;
  final String? avatarUrl;

  Map<String, dynamic> toJson() => {
    if (email != null) 'email': email,
    if (fullName != null) 'fullName': fullName,
    if (avatarUrl != null) 'avatarUrl': avatarUrl,
  };
}
