/// Signed license payload for MeAxis Premium.
///
/// The payload is stored as JSON inside the license key and is signed with
/// Ed25519. The app only ever embeds the public key, so a key can be verified
/// offline without contacting a server.
class LicensePayload {
  const LicensePayload({
    required this.version,
    required this.id,
    required this.name,
    this.email,
    required this.plan,
    required this.type,
    required this.issuedAt,
    this.expiresAt,
  });

  static const int supportedVersion = 1;
  static const String premiumPlan = 'premium';

  final int version;
  final String id;
  final String name;
  final String? email;
  final String plan;
  final String type;
  final DateTime issuedAt;
  final DateTime? expiresAt;

  bool get isLifetime => expiresAt == null;

  bool isExpiredAt(DateTime now) {
    final expires = expiresAt;
    return expires != null && !expires.isAfter(now);
  }

  String get planLabel => plan == premiumPlan ? 'Premium' : plan;

  String get typeLabel => switch (type) {
        'lifetime' => 'Пожизненная',
        'subscription' => 'Подписка',
        _ => 'Персональная',
      };

  Map<String, Object?> toJson() => <String, Object?>{
        'v': version,
        'id': id,
        'name': name,
        if (email != null) 'email': email,
        'plan': plan,
        'type': type,
        'issued': issuedAt.toUtc().toIso8601String(),
        if (expiresAt != null) 'expires': expiresAt!.toUtc().toIso8601String(),
      };

  static LicensePayload? fromJson(Map<String, dynamic> json) {
    final version = (json['v'] as num?)?.toInt();
    final id = json['id'];
    final name = json['name'];
    final plan = json['plan'];
    final type = json['type'];
    final issuedRaw = json['issued'];
    final expiresRaw = json['expires'];

    if (version == null ||
        id is! String ||
        id.isEmpty ||
        name is! String ||
        name.isEmpty ||
        plan is! String ||
        plan.isEmpty ||
        type is! String ||
        type.isEmpty) {
      return null;
    }

    final issuedAt = issuedRaw is String ? DateTime.tryParse(issuedRaw) : null;
    if (issuedAt == null) return null;

    DateTime? expiresAt;
    if (expiresRaw != null) {
      if (expiresRaw is! String) return null;
      expiresAt = DateTime.tryParse(expiresRaw);
      if (expiresAt == null) return null;
    }

    final email = json['email'];

    return LicensePayload(
      version: version,
      id: id,
      name: name,
      email: email is String && email.isNotEmpty ? email : null,
      plan: plan,
      type: type,
      issuedAt: issuedAt.toUtc(),
      expiresAt: expiresAt?.toUtc(),
    );
  }
}
