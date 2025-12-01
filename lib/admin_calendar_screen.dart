import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AdminCalendarScreen extends StatefulWidget {
  const AdminCalendarScreen({super.key});

  @override
  State<AdminCalendarScreen> createState() => _AdminCalendarScreenState();
}

class _AdminCalendarScreenState extends State<AdminCalendarScreen> {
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

  Future<void> _blockSlot(String timeSlot) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bloquear franja'),
        content: Text('¿Bloquear ${timeSlot} el ${DateFormat('dd/MM/yyyy').format(_selectedDate)}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Bloquear'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      await FirebaseFirestore.instance.collection('blocks').add({
        'date': dateStr,
        'timeSlot': timeSlot,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Franja bloqueada')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _unblockSlot(String blockId) async {
    try {
      await FirebaseFirestore.instance.collection('blocks').doc(blockId).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bloqueo eliminado')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            elevation: 4,
            color: Colors.orange.shade50,
            child: ListTile(
              leading: const Icon(Icons.calendar_today, color: Colors.deepOrange),
              title: const Text('Fecha seleccionada'),
              subtitle: Text(DateFormat('EEEE, dd MMMM yyyy', 'es').format(_selectedDate)),
              trailing: const Icon(Icons.edit),
              onTap: () => _selectDate(context),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Gestión de franjas horarias:',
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
                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('bookings')
                      .where('date', isEqualTo: dateStr)
                      .where('timeSlot', isEqualTo: slot)
                      .where('status', whereIn: ['confirmed', 'pending'])
                      .snapshots(),
                  builder: (context, bookingSnapshot) {
                    final hasBooking = (bookingSnapshot.data?.docs ?? []).isNotEmpty;

                    return StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('blocks')
                          .where('date', isEqualTo: dateStr)
                          .where('timeSlot', isEqualTo: slot)
                          .snapshots(),
                      builder: (context, blockSnapshot) {
                        final blocks = blockSnapshot.data?.docs ?? [];
                        final isBlocked = blocks.isNotEmpty;

                        Color cardColor;
                        IconData icon;
                        String status;
                        Widget? trailing;

                        if (hasBooking) {
                          cardColor = Colors.blue.shade50;
                          icon = Icons.event;
                          status = 'Reservado';
                          trailing = null;
                        } else if (isBlocked) {
                          cardColor = Colors.red.shade50;
                          icon = Icons.block;
                          status = 'Bloqueado';
                          trailing = IconButton(
                            icon: const Icon(Icons.lock_open, color: Colors.red),
                            onPressed: () => _unblockSlot(blocks.first.id),
                          );
                        } else {
                          cardColor = Colors.green.shade50;
                          icon = Icons.check_circle;
                          status = 'Disponible';
                          trailing = IconButton(
                            icon: const Icon(Icons.block, color: Colors.orange),
                            onPressed: () => _blockSlot(slot),
                          );
                        }

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          color: cardColor,
                          child: ListTile(
                            leading: Icon(icon, size: 32),
                            title: Text(
                              slot,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            subtitle: Text(status),
                            trailing: trailing,
                          ),
                        );
                      },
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