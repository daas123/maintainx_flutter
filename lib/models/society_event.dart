class SocietyEvent {
  final String id;
  final String title;
  final String date;
  final String time;
  final String location;
  final String description;
  final int attendingCount;
  final String userRSVPStatus; // 'going', 'maybe', 'none'
  final bool isUpcoming;

  SocietyEvent({
    required this.id,
    required this.title,
    required this.date,
    required this.time,
    required this.location,
    required this.description,
    required this.attendingCount,
    required this.userRSVPStatus,
    required this.isUpcoming,
  });

  SocietyEvent copyWith({
    String? id,
    String? title,
    String? date,
    String? time,
    String? location,
    String? description,
    int? attendingCount,
    String? userRSVPStatus,
    bool? isUpcoming,
  }) {
    return SocietyEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      date: date ?? this.date,
      time: time ?? this.time,
      location: location ?? this.location,
      description: description ?? this.description,
      attendingCount: attendingCount ?? this.attendingCount,
      userRSVPStatus: userRSVPStatus ?? this.userRSVPStatus,
      isUpcoming: isUpcoming ?? this.isUpcoming,
    );
  }
}
