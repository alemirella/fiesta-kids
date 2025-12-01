import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class MyBookingsScreen extends StatelessWidget {
  const MyBookingsScreen({super.key});

  void _showMessage(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _cancelBooking(BuildContext context, String bookingId, String date) async {
    final eventDate = DateFormat('yyyy-MM-dd').parse(date);
    final days = eventDate.difference(DateTime.now()).inDays;

    if (days < 0) {
      _showMessage(context, 'No se puede cancelar eventos pasados');
      return;
    }

    final refund = days >= 7 ? 80 : 0;
    final msg = days >= 7
        ? 'Cancelación con más de 7 días. Reembolso del 80%.'
        : 'Cancelación con menos de 7 días. Sin reembolso.';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirmar cancelación'),
        content: Text(msg),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sí, cancelar')),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
        'refundPercentage': refund,
      });
      _showMessage(context, 'Reserva cancelada correctamente');
    } catch (e) {
      _showMessage(context, 'Error al cancelar: $e');
    }
  }

  Future<void> _rescheduleBooking(BuildContext context, DocumentSnapshot booking) async {
    final data = booking.data() as Map<String, dynamic>;

    // ── VALIDACIÓN: solo 1 vez gratis ──
    if (data['rescheduled'] == true) {
      _showMessage(context, 'Ya fue reprogramado. Solo 1 cambio es gratis. Tiene costo extra si deseas cambiar.');
      return;
    }

    // ── Aviso antes de reprogramar (1ra vez) ──
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reprogramación disponible'),
        content: const Text('Puedes reprogramar tu reserva 1 vez sin cargo adicional. Luego tendrá costo extra.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Entendido')),
        ],
      ),
    );

    final newDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (newDate == null) return;

    try {
      await FirebaseFirestore.instance.collection('bookings').doc(booking.id).update({
        'date': DateFormat('yyyy-MM-dd').format(newDate),
        'rescheduled': true,
        'rescheduledAt': FieldValue.serverTimestamp(),
      });
      _showMessage(context, 'Reserva reprogramada correctamente');
    } catch (e) {
      _showMessage(context, 'Error al reprogramar: $e');
    }
  }

  Color _getStatusColor(String status) {
    const table = {
      'confirmed': Colors.green,
      'pending': Colors.orange,
      'cancelled': Colors.red,
    };
    return table[status] ?? Colors.grey;
  }

  String _getStatusText(String status) {
    const table = {
      'confirmed': 'Confirmada',
      'pending': 'Pendiente',
      'cancelled': 'Cancelada',
    };
    return table[status] ?? 'Desconocido';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('userId', isEqualTo: user?.uid)
          .snapshots(),
      builder: (_, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('Error al cargar reservas'));
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        var bookings = snapshot.data?.docs ?? [];
        bookings.sort((a, b) => (a['date'] ?? '').compareTo(b['date'] ?? ''));

        if (bookings.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.event_busy, size: 80, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text('No tienes reservas', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: bookings.length,
          itemBuilder: (_, i) {
            final booking = bookings[i];
            final data = booking.data() as Map<String, dynamic>;
            final status = data['status'] ?? 'pending';
            final extras = List<String>.from(data['extras'] ?? []);
            final total = (data['totalPrice'] ?? 0).toDouble();
            final deposit = (data['depositPaid'] ?? 0).toDouble();
            final rescheduled = data['rescheduled'] == true;

            return Stack(
              children: [
                Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ExpansionTile(
                    iconColor: Colors.black,
                    collapsedIconColor: Colors.black,
                    leading: Icon(Icons.celebration, color: _getStatusColor(status), size: 32),
                    title: Text(data['childName'] ?? 'Sin nombre', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(data['date'] ?? ''),
                        Text(data['timeSlot'] ?? ''),
                        const SizedBox(height: 4),
                        Chip(
                          label: Text(_getStatusText(status), style: const TextStyle(color: Colors.white, fontSize: 12)),
                          backgroundColor: _getStatusColor(status),
                        ),
                      ],
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Detalles', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            const Divider(),
                            Text('Cliente: ${data['customerName'] ?? ''}'),
                            Text('Teléfono: ${data['phone'] ?? ''}'),
                            Text('Edad: ${data['childAge'] ?? ''} años'),
                            const SizedBox(height: 8),
                            if (extras.isNotEmpty) ...[
                              const Text('Extras:', style: TextStyle(fontWeight: FontWeight.bold)),
                              for (var e in extras) Text('  • $e'),
                              const SizedBox(height: 8),
                            ],
                            const SizedBox(height: 10),
                            Text('Total: S/ ${total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            Text('Señal: S/ ${deposit.toStringAsFixed(2)}'),
                            const SizedBox(height: 16),
                            if (status == 'confirmed')
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () => _rescheduleBooking(context, booking),
                                      icon: const Icon(Icons.update),
                                      label: const Text('Reprogramar'),
                                      style: ElevatedButton.styleFrom(
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        backgroundColor: Colors.blue,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () => _cancelBooking(context, booking.id, data['date']),
                                      icon: const Icon(Icons.cancel),
                                      label: const Text('Cancelar'),
                                      style: ElevatedButton.styleFrom(
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        backgroundColor: Colors.red,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),

                // ── Indicador visual de REPROGRAMADO ──
                if (rescheduled)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.purple,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'REPROGRAMADO',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
