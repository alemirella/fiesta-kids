import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AdminStaffScreen extends StatelessWidget {
  const AdminStaffScreen({super.key});

  Future<void> _toggleChecklistItem(
    String bookingId,
    String item,
    bool currentValue,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingId)
          .update({
        'checklist.$item': !currentValue,
      });
    } catch (e) {
      debugPrint('Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final tomorrow = DateFormat('yyyy-MM-dd').format(
      DateTime.now().add(const Duration(days: 1)),
    );

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('status', isEqualTo: 'confirmed')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        // Filtrar en memoria las reservas de hoy y mañana
        final allBookings = snapshot.data?.docs ?? [];
        final bookings = allBookings.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final date = data['date'] ?? '';
          return date == today || date == tomorrow;
        }).toList();
        
        // Ordenar por fecha
        bookings.sort((a, b) {
          final dateA = (a.data() as Map<String, dynamic>)['date'] ?? '';
          final dateB = (b.data() as Map<String, dynamic>)['date'] ?? '';
          return dateA.compareTo(dateB);
        });

        if (bookings.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.event_available, size: 80, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No hay eventos próximos',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: bookings.length,
          itemBuilder: (context, index) {
            final booking = bookings[index];
            final data = booking.data() as Map<String, dynamic>;
            final checklist = data['checklist'] as Map<String, dynamic>? ?? {};

            final checklistItems = [
              'Limpieza del local',
              'Decoración instalada',
              'Mesas y sillas dispuestas',
              'Equipo de sonido probado',
              'Catering verificado',
              'Animación confirmada',
            ];

            final servicesRequested = data['extras'] as List? ?? [];

            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: ExpansionTile(
                leading: const Icon(
                  Icons.assignment,
                  color: Colors.deepOrange,
                  size: 32,
                ),
                title: Text(
                  data['childName'] ?? 'Sin nombre',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${data['date']} - ${data['timeSlot']}'),
                    Text('Cliente: ${data['customerName']}'),
                  ],
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Servicios solicitados:',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (servicesRequested.isEmpty)
                          const Text('Solo alquiler de local')
                        else
                          ...servicesRequested.map((service) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle, 
                                  color: Colors.green, size: 16),
                                const SizedBox(width: 8),
                                Text(service.toString()),
                              ],
                            ),
                          )),
                        const SizedBox(height: 16),
                        Text(
                          'Checklist de preparación:',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...checklistItems.map((item) {
                          final isChecked = checklist[item] ?? false;
                          return CheckboxListTile(
                            title: Text(item),
                            value: isChecked,
                            onChanged: (value) {
                              _toggleChecklistItem(
                                booking.id,
                                item,
                                isChecked,
                              );
                            },
                            activeColor: Colors.green,
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                          );
                        }),
                        const Divider(),
                        Text(
                          'Contacto:',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.phone, size: 16),
                            const SizedBox(width: 8),
                            Text(data['phone'] ?? 'Sin teléfono'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}