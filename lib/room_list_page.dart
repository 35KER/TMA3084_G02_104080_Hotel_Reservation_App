import 'package:flutter/material.dart';

import 'room_type.dart';

class RoomListPage extends StatefulWidget {
  const RoomListPage({
    super.key,
    required this.preferred,
    required this.guests,
    required this.checkIn,
  });

  final RoomPreference preferred;
  final int guests;
  final String checkIn;

  @override
  State<RoomListPage> createState() => _RoomListPageState();
}

class _RoomListPageState extends State<RoomListPage> {
  late final List<RoomType> _rooms;

  @override
  void initState() {
    super.initState();
    _rooms = buildRooms(widget.preferred);
  }

  // Get room preference name for the summary banner
  String get _preferredRoomName {
    switch (widget.preferred) {
      case RoomPreference.single:
        return 'Single Room';
      case RoomPreference.double:
        return 'Double Room';
      case RoomPreference.family:
        return 'Family Room';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose Your Room'),
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // VISUAL CHANGE 3: Room summary banner
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFE5EFE6),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Color(0xFF527A5B),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Booking Summary',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF365B3E),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _summaryRow(Icons.calendar_month, 'Check-in', widget.checkIn),
                  const SizedBox(height: 8),
                  _summaryRow(Icons.people_outline, 'Guests', '${widget.guests} guests'),
                  const SizedBox(height: 8),
                  _summaryRow(Icons.bed_outlined, 'Preferred Room', _preferredRoomName),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Text(
              'Available Rooms',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),

            // VISUAL CHANGE 3: Individual styled room panels
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: ExpansionPanelList(
                elevation: 0,
                expandedHeaderPadding: EdgeInsets.zero,
                dividerColor: const Color(0xFFE1EAE2),
                // ANIMATION 2: Room panels expand and collapse more slowly
                animationDuration: const Duration(milliseconds: 500),
                expansionCallback: (int index, bool isExpanded) {
                  setState(() => _rooms[index].isExpanded = isExpanded);
                },
                children: _rooms.map<ExpansionPanel>((RoomType room) {
                  return ExpansionPanel(
                    isExpanded: room.isExpanded,
                    canTapOnHeader: true,
                    backgroundColor: room.isExpanded
                        ? const Color(0xFFEAF2EB)
                        : Colors.white,
                    headerBuilder: (BuildContext context, bool isExpanded) {
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFDCE9DE),
                          foregroundColor: const Color(0xFF527A5B),
                          child: Icon(room.icon),
                        ),
                        title: Text(
                          room.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      );
                    },
                    // ANIMATION 2: Room description fades in when it appears
                    body: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 500),
                      builder: (context, value, child) => Opacity(
                        opacity: value,
                        child: Transform.translate(
                          offset: Offset(0, 10 * (1 - value)),
                          child: child,
                        ),
                      ),
                      child: ListTile(
                        title: Text(
                          room.description,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: Color(0xFF526456),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Reusable row for the booking summary.
  Widget _summaryRow(IconData icon, String title, String value) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: const Color(0xFF527A5B),
        ),
        const SizedBox(width: 10),
        Text(
          '$title: ',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        Expanded(child: Text(value)),
      ],
    );
  }
}