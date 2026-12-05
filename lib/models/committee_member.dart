class CommitteeMember {
  final String id;
  final String? flatId;
  final String? userId;
  final String name;
  final String flatNo;
  final String wing;
  final String designation; // Display label: 'Chairman', 'Secretary', 'Treasurer', 'Core Committee', 'Building Admin'
  final String committeeRole; // Raw code: 'CHAIRMAN', 'SECRETARY', 'TREASURER', 'COMMITTEE_MEMBER', 'SOCIETY_MEMBER'
  final bool isBuildingAdmin;
  final String phone;
  final String email;

  CommitteeMember({
    required this.id,
    this.flatId,
    this.userId,
    required this.name,
    required this.flatNo,
    this.wing = 'Main',
    required this.designation,
    this.committeeRole = 'COMMITTEE_MEMBER',
    this.isBuildingAdmin = false,
    required this.phone,
    required this.email,
  });

  static String formatRoleLabel(String? role, {bool isBuildingAdmin = false}) {
    switch (role) {
      case 'CHAIRMAN':
        return 'Chairman';
      case 'SECRETARY':
        return 'Secretary';
      case 'TREASURER':
        return 'Treasurer';
      case 'COMMITTEE_MEMBER':
        return 'Core Committee';
      default:
        return isBuildingAdmin ? 'Building Admin' : 'Society Member';
    }
  }

  factory CommitteeMember.fromJson(Map<String, dynamic> json) {
    final roleCode = json['committeeRole']?.toString() ?? 'SOCIETY_MEMBER';
    final isAdmin = json['isBuildingAdmin'] == true;
    final wingStr = json['wing']?.toString() ?? 'Main';
    final flatNum = json['flatNumber']?.toString() ?? 'N/A';

    return CommitteeMember(
      id: json['flatId']?.toString() ?? json['id']?.toString() ?? '',
      flatId: json['flatId']?.toString(),
      userId: json['userId']?.toString(),
      name: json['residentName']?.toString() ?? 'Resident',
      flatNo: wingStr == 'Main' ? flatNum : '$wingStr-$flatNum',
      wing: wingStr,
      designation: formatRoleLabel(roleCode, isBuildingAdmin: isAdmin),
      committeeRole: roleCode,
      isBuildingAdmin: isAdmin,
      phone: json['residentPhone']?.toString() ?? '',
      email: json['residentEmail']?.toString() ?? '',
    );
  }

  CommitteeMember copyWith({
    String? id,
    String? flatId,
    String? userId,
    String? name,
    String? flatNo,
    String? wing,
    String? designation,
    String? committeeRole,
    bool? isBuildingAdmin,
    String? phone,
    String? email,
  }) {
    return CommitteeMember(
      id: id ?? this.id,
      flatId: flatId ?? this.flatId,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      flatNo: flatNo ?? this.flatNo,
      wing: wing ?? this.wing,
      designation: designation ?? this.designation,
      committeeRole: committeeRole ?? this.committeeRole,
      isBuildingAdmin: isBuildingAdmin ?? this.isBuildingAdmin,
      phone: phone ?? this.phone,
      email: email ?? this.email,
    );
  }
}
