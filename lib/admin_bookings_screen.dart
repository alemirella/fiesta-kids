import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminBookingsScreen extends StatelessWidget {
  const AdminBookingsScreen({super.key});

  Future<void> _processRefund(BuildContext context, String bookingId, Map<String, dynamic> data) async {
    final refundPercentage = data['refundPercentage'] ?? 0;
    final depositPaid = data['depositPaid'] ?? 0.0;
    final refundAmount = depositPaid * refundPercentage / 100;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Procesar reembolso'),
        content: Text(
          'Reembolso: ${refundPercentage}%\nMonto: S/ ${refundAmount.toStringAsFixed(2)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Procesar'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingId)
          .update({
        'refundProcessed': true,
        'refundAmount': refundAmount,
        'refundProcessedAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reembolso procesado')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'confirmed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'confirmed':
        return 'Confirmada';
      case 'pending':
        return 'Pendiente';
      case 'cancelled':
        return 'Cancelada';
      default:
        return 'Desconocido';
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        var bookings = snapshot.data?.docs ?? [];
        
        // Ordenar en memoria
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
                Icon(Icons.event_busy, size: 80, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No hay reservas',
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
            final status = data['status'] ?? 'pending';

            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: ExpansionTile(
                leading: Icon(
                  Icons.celebration,
                  color: _getStatusColor(status),
                  size: 32,
                ),
                title: Text(
                  data['customerName'] ?? 'Sin nombre',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${data['date']} - ${data['timeSlot']}'),
                    Text('Niño/a: ${data['childName']}'),
                    Chip(
                      label: Text(
                        _getStatusText(status),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                      backgroundColor: _getStatusColor(status),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ],
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Información completa',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Divider(),
                        Text('ID: ${booking.id}'),
                        Text('Teléfono: ${data['phone']}'),
                        Text('Edad: ${data['childAge']} años'),
                        const SizedBox(height: 8),
                        if ((data['extras'] as List?)?.isNotEmpty ?? false) ...[
                          const Text(
                            'Extras:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          ...((data['extras'] as List).map((e) => Text('  • $e'))),
                          const SizedBox(height: 8),
                        ],
                        Text('Precio base: S/ ${data['basePrice'].toStringAsFixed(2)}'),
                        Text('Extras: S/ ${data['extrasPrice'].toStringAsFixed(2)}'),
                        Text(
                          'Total: S/ ${data['totalPrice'].toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text('Señal: S/ ${data['depositPaid'].toStringAsFixed(2)}'),
                        const SizedBox(height: 16),
                        if (status == 'cancelled' && 
                            (data['refundPercentage'] ?? 0) > 0 && 
                            !(data['refundProcessed'] ?? false)) ...[
                          ElevatedButton.icon(
                            onPressed: () => _processRefund(context, booking.id, data),
                            icon: const Icon(Icons.payments),
                            label: const Text('Procesar reembolso'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                        if (data['refundProcessed'] ?? false) ...[
                          Card(
                            color: Colors.green.shade50,
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Row(
                                children: [
                                  const Icon(Icons.check_circle, color: Colors.green),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Reembolso procesado: S/ ${data['refundAmount']?.toStringAsFixed(2)}',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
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