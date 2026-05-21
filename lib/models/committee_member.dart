
class CommitteeMember {
  final String id;
  final String name;
  final String flatNo;
  final String designation; // 'President', 'Secretary', 'Treasurer', 'Committee Member'
  final String phone;
  final String email;

  CommitteeMember({
    required this.id,
    required this.name,
    required this.flatNo,
    required this.designation,
    required this.phone,
    required this.email,
  });

  CommitteeMember copyWith({
    String? id,
    String? name,
    String? flatNo,
    String? designation,
    String? phone,
    String? email,
  }) {
    return CommitteeMember(
      id: id ?? this.id,
      name: name ?? this.name,
      flatNo: flatNo ?? this.flatNo,
      designation: designation ?? this.designation,
      phone: phone ?? this.phone,
      email: email ?? this.email,
    );
  }
}
