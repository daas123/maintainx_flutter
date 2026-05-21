import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/models/user_flat.dart';

class AmenitiesScreen extends StatefulWidget {
  const AmenitiesScreen({super.key});

  @override
  State<AmenitiesScreen> createState() => _AmenitiesScreenState();
}

class _AmenitiesScreenState extends State<AmenitiesScreen> {
  late AmenityInfo _selectedAmenity;
  late DateTime _selectedDate;
  String? _selectedSlot;

  final List<AmenityInfo> _amenities = [
    AmenityInfo(
      id: 'clubhouse',
      name: 'Clubhouse Lounge',
      icon: Icons.meeting_room_rounded,
      rate: '₹1,500',
      location: 'Wing A, Ground Floor',
      gradient: const [Colors.indigo, Colors.blue],
      availableSlots: ['09:00 AM - 12:00 PM', '01:00 PM - 04:00 PM', '06:00 PM - 09:00 PM'],
    ),
    AmenityInfo(
      id: 'tennis',
      name: 'Tennis Court',
      icon: Icons.sports_tennis_rounded,
      rate: '₹500',
      location: 'North Recreation Lawn',
      gradient: const [Colors.teal, Color(0xFF10B981)],
      availableSlots: ['07:00 AM - 09:00 AM', '09:00 AM - 11:00 AM', '04:00 PM - 06:00 PM', '06:00 PM - 08:00 PM'],
    ),
    AmenityInfo(
      id: 'bbq',
      name: 'Barbecue Courtyard',
      icon: Icons.local_fire_department_rounded,
      rate: '₹800',
      location: 'Clubhouse Terrace',
      gradient: const [Colors.deepOrange, Colors.orange],
      availableSlots: ['04:00 PM - 07:00 PM', '07:00 PM - 10:00 PM'],
    ),
    AmenityInfo(
      id: 'suites',
      name: 'Society Guest Suites',
      icon: Icons.hotel_rounded,
      rate: '₹2,000',
      location: 'Wing C, 1st Floor',
      gradient: const [Colors.purple, Colors.pink],
      availableSlots: ['12:00 PM - 11:00 AM (Next Day)'],
    ),
    AmenityInfo(
      id: 'gym',
      name: 'Community Gym Hall',
      icon: Icons.fitness_center_rounded,
      rate: 'Free',
      location: 'Wing B, Ground Floor',
      gradient: const [Colors.blueGrey, Colors.grey],
      availableSlots: ['06:00 AM - 08:00 AM', '08:00 AM - 10:00 AM', '04:00 PM - 06:00 PM', '06:00 PM - 08:00 PM'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedAmenity = _amenities[0];
    _selectedDate = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final stateProvider = Provider.of<AppStateProvider>(context);
    final activeFlat = stateProvider.activeFlat;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Amenities Booking'),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              context.go('/dashboard');
            }
          },
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Amenities Horizontal Scroll
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 20, 16, 12),
              child: Text(
                'Select Society Facility',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
              ),
            ),
            SizedBox(
              height: 140,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                itemCount: _amenities.length,
                itemBuilder: (context, index) {
                  final amenity = _amenities[index];
                  final isSelected = _selectedAmenity.id == amenity.id;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedAmenity = amenity;
                        _selectedSlot = null; // Reset selection
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: 180,
                      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: isSelected ? LinearGradient(colors: amenity.gradient, begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
                        color: isSelected ? null : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: isSelected ? Colors.transparent : AppColors.border),
                        boxShadow: isSelected
                            ? [BoxShadow(color: amenity.gradient[0].withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))]
                            : [BoxShadow(color: Colors.black.withValues(alpha: 0.01), blurRadius: 4, offset: const Offset(0, 2))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            amenity.icon,
                            color: isSelected ? Colors.white : AppColors.primary,
                            size: 28,
                          ),
                          const Spacer(),
                          Text(
                            amenity.name,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: isSelected ? Colors.white : AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            amenity.rate == 'Free' ? 'Free Access' : '${amenity.rate} / booking',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? Colors.white.withValues(alpha: 0.8) : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Date Strip
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 24, 16, 12),
              child: Text(
                'Choose Date',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
              ),
            ),
            _buildDateStrip(),

            // Slots Grid
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Available Time Slots',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                  ),
                  Text(
                    'Location: ${_selectedAmenity.location}',
                    style: const TextStyle(fontSize: 10, color: AppColors.textTertiary),
                  ),
                ],
              ),
            ),
            _buildSlotsGrid(),

            // Confirm Booking Action
            if (_selectedSlot != null) _buildBookingSummaryCard(),

            // My Active Bookings Accordion
            _buildActiveBookingsAccordion(activeFlat),

            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildDateStrip() {
    final today = DateTime.now();
    final List<String> weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final List<String> months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

    return SizedBox(
      height: 75,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        scrollDirection: Axis.horizontal,
        itemCount: 7,
        itemBuilder: (context, index) {
          final date = today.add(Duration(days: index));
          final isSelected = date.day == _selectedDate.day && date.month == _selectedDate.month;
          final dayName = weekdays[date.weekday - 1];

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedDate = date;
                _selectedSlot = null; // Reset selection
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 58,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isSelected ? Colors.transparent : AppColors.border),
                boxShadow: isSelected
                    ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.2), blurRadius: 6, offset: const Offset(0, 3))]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    dayName,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? Colors.white.withValues(alpha: 0.8) : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    date.day.toString(),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    months[date.month - 1],
                    style: TextStyle(
                      fontSize: 9,
                      color: isSelected ? Colors.white.withValues(alpha: 0.8) : AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSlotsGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _selectedAmenity.availableSlots.map((slot) {
          final isSelected = _selectedSlot == slot;
          
          // Simulate some pre-booked slot for demonstration (e.g. afternoon slot is booked by B201)
          final isBooked = slot.contains('01:00 PM - 04:00 PM') && _selectedDate.day % 2 == 0;

          Color bgColor = Colors.white;
          Color textColor = AppColors.textPrimary;
          BorderSide borderSide = const BorderSide(color: AppColors.border);

          if (isBooked) {
            bgColor = AppColors.border.withValues(alpha: 0.3);
            textColor = AppColors.textTertiary;
            borderSide = BorderSide.none;
          } else if (isSelected) {
            bgColor = AppColors.primary;
            textColor = Colors.white;
            borderSide = BorderSide.none;
          } else {
            bgColor = Colors.white;
            textColor = const Color(0xFF047857);
            borderSide = const BorderSide(color: Color(0xFF6EE7B7), width: 1);
          }

          return GestureDetector(
            onTap: isBooked
                ? null
                : () {
                    setState(() {
                      _selectedSlot = slot;
                    });
                  },
            child: Opacity(
              opacity: isBooked ? 0.6 : 1.0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(12),
                  border: borderSide == BorderSide.none ? null : Border.fromBorderSide(borderSide),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isBooked
                          ? Icons.block_rounded
                          : (isSelected ? Icons.check_circle_rounded : Icons.radio_button_off_rounded),
                      size: 14,
                      color: isBooked ? AppColors.textTertiary : (isSelected ? Colors.white : const Color(0xFF10B981)),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      slot,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    if (isBooked) ...[
                      const SizedBox(width: 6),
                      Text(
                        '(Booked)',
                        style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: AppColors.textTertiary),
                      ),
                    ]
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBookingSummaryCard() {
    final String dateString = '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}';
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(color: AppColors.primary.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
                  child: const Icon(Icons.bookmark_add_outlined, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 10),
                const Text('Booking Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
              ],
            ),
            const SizedBox(height: 16),
            _buildSummaryRow('Facility', _selectedAmenity.name),
            _buildSummaryRow('Scheduled Date', dateString),
            _buildSummaryRow('Time Slot', _selectedSlot!),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Dues Amount', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textSecondary)),
                Text(
                  _selectedAmenity.rate == 'Free' ? 'Free Access' : _selectedAmenity.rate,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: _selectedAmenity.rate == 'Free' ? AppColors.success : AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                ),
                onPressed: _performBooking,
                child: const Text('Confirm & Book Slot', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  void _performBooking() {
    final stateProvider = Provider.of<AppStateProvider>(context, listen: false);
    final String dateString = '${_selectedDate.day} ${_getMonthName(_selectedDate.month)}, ${_selectedDate.year}';
    
    stateProvider.bookAmenitySlot(
      _selectedAmenity.name,
      dateString,
      _selectedSlot!,
      _selectedAmenity.rate,
    );

    final resId = '#RES-${1000 + DateTime.now().millisecondsSinceEpoch % 9000}';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(color: AppColors.successLight, shape: BoxShape.circle),
                child: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 40),
              ),
              const SizedBox(height: 20),
              const Text(
                'Booking Confirmed!',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                'Your slot at ${_selectedAmenity.name} has been successfully reserved.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _buildSummaryRow('Receipt ID', resId),
                    _buildSummaryRow('Date', dateString),
                    _buildSummaryRow('Slot', _selectedSlot!),
                    _buildSummaryRow('Fee Charged', _selectedAmenity.rate),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    Navigator.pop(dialogCtx);
                    setState(() {
                      _selectedSlot = null; // Clear active slot
                    });
                  },
                  child: const Text('Back to Booking', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveBookingsAccordion(UserFlat activeFlat) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.receipt_long_rounded, color: AppColors.textPrimary, size: 20),
              const SizedBox(width: 8),
              const Text(
                'My Active Reservations',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: const BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.horizontal(left: Radius.circular(10), right: Radius.circular(10))),
                child: Text(
                  '${activeFlat.reservations.length}',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (activeFlat.reservations.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: const Column(
                children: [
                  Icon(Icons.calendar_today_rounded, color: AppColors.textTertiary, size: 28),
                  SizedBox(height: 8),
                  Text('No Reservations Yet', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                  SizedBox(height: 2),
                  Text('Your confirmed bookings will be listed here.', style: TextStyle(fontSize: 11, color: AppColors.textTertiary)),
                ],
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: activeFlat.reservations.length,
              itemBuilder: (context, index) {
                final booking = activeFlat.reservations[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(color: AppColors.successLight, shape: BoxShape.circle),
                        child: const Icon(Icons.bookmark_added_rounded, color: AppColors.success, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              booking.amenityName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${booking.date} | ${booking.slot}',
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                            Text(
                              'ID: ${booking.id}',
                              style: const TextStyle(fontSize: 9, color: AppColors.textTertiary, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            booking.amount == 'Free' ? 'Free' : booking.amount,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: const BoxDecoration(
                              color: AppColors.successLight,
                              borderRadius: BorderRadius.horizontal(left: Radius.circular(6), right: Radius.circular(6)),
                            ),
                            child: const Text(
                              'CONFIRMED',
                              style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: AppColors.success),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  String _getMonthName(int month) {
    const List<String> months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }
}

class AmenityInfo {
  final String id;
  final String name;
  final IconData icon;
  final String rate;
  final String location;
  final List<Color> gradient;
  final List<String> availableSlots;

  AmenityInfo({
    required this.id,
    required this.name,
    required this.icon,
    required this.rate,
    required this.location,
    required this.gradient,
    required this.availableSlots,
  });
}
