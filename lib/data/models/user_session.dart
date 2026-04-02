class UserSession {
  final String? id;
  final String? name;
  final String? email;
  final String? mobile;
  final String? profilePic;
  final bool isApproved;
  
  // Subscription info
  final bool hasActiveSubscription;
  final DateTime? subscriptionExpiry;

  UserSession({
    this.id,
    this.name,
    this.email,
    this.mobile,
    this.profilePic,
    this.isApproved = false,
    this.hasActiveSubscription = false,
    this.subscriptionExpiry,
  });

  factory UserSession.fromJson(Map<String, dynamic> json) {
    return UserSession(
      id: json['id'] as String?,
      name: json['name'] as String?,
      email: json['email'] as String?,
      mobile: json['mobile'] as String?,
      profilePic: json['profilePic'] as String?,
      isApproved: json['isApproved'] as bool? ?? false,
      hasActiveSubscription: json['hasActiveSubscription'] as bool? ?? false,
      subscriptionExpiry: json['subscriptionExpiry'] != null 
        ? DateTime.tryParse(json['subscriptionExpiry'] as String) 
        : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'mobile': mobile,
      'profilePic': profilePic,
      'isApproved': isApproved,
      'hasActiveSubscription': hasActiveSubscription,
      'subscriptionExpiry': subscriptionExpiry?.toIso8601String(),
    };
  }
}
