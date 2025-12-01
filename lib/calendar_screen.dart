import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'booking_detail_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _selectedDate = DateTime.now();
  final List<String> _timeSlots = [
    '09:00 - 12:00',
    '12:00 - 15:00',
    '15:00 - 18:00',
    '18:00 - 21:00',
  ];

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<bool> _isSlotAvailable(String timeSlot) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final bookings = await FirebaseFirestore.instance
        .collection('bookings')
        .where('date', isEqualTo: dateStr)
        .where('timeSlot', isEqualTo: timeSlot)
        .where('status', whereIn: ['confirmed', 'pending']).get();

    final blocks = await FirebaseFirestore.instance
        .collection('blocks')
        .where('date', isEqualTo: dateStr)
        .where('timeSlot', isEqualTo: timeSlot)
        .get();

    return bookings.docs.isEmpty && blocks.docs.isEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            elevation: 4,
            child: ListTile(
              leading: const Icon(Icons.calendar_today, color: Colors.purple),
              title: const Text('Fecha seleccionada'),
              subtitle: Text(DateFormat('EEEE, dd MMMM yyyy', 'es').format(_selectedDate)),
              trailing: const Icon(Icons.edit),
              onTap: () => _selectDate(context),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Franjas horarias disponibles:',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: _timeSlots.length,
              itemBuilder: (context, index) {
                final slot = _timeSlots[index];
                return FutureBuilder<bool>(
                  future: _isSlotAvailable(slot),
                  builder: (context, snapshot) {
                    final isAvailable = snapshot.data ?? false;
                    final isLoading = snapshot.connectionState == ConnectionState.waiting;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      color: isAvailable ? Colors.green.shade50 : Colors.red.shade50,
                      child: ListTile(
                        leading: Icon(
                          isAvailable ? Icons.check_circle : Icons.cancel,
                          color: isAvailable ? Colors.green : Colors.red,
                        ),
                        title: Text(
                          slot,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Text(
                          isAvailable ? 'Disponible' : 'No disponible',
                          style: TextStyle(
                            color: isAvailable ? Colors.green.shade700 : Colors.red.shade700,
                          ),
                        ),
                        trailing: isAvailable
                            ? ElevatedButton(
                                onPressed: isLoading
                                    ? null
                                    : () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => BookingDetailScreen(
                                              date: _selectedDate,
                                              timeSlot: slot,
                                            ),
                                          ),
                                        );
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.purple.shade400,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Reservar'),
                              )
                            : null,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}