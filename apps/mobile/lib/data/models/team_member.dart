enum TeamMemberStatus { invited, active }

/// A member of a business account's team — a cashier, an accountant,
/// anyone the owner has invited with their own access.
class TeamMember {
  final String id;
  final String name;
  final String email;
  final String role;
  final String initials;
  final TeamMemberStatus status;
  final DateTime createdAt;

  const TeamMember({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.initials,
    required this.status,
    required this.createdAt,
  });
}
