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

  Future<void> _showAddTimeSlotDialog() async {
    final startController = TextEditingController();
    final endController = TextEditingController();

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Agregar Franja Horaria'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: startController,
              decoration: const InputDecoration(
                labelText: 'Hora inicio (ej: 09:00)',
                hintText: 'HH:MM',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: endController,
              decoration: const InputDecoration(
                labelText: 'Hora fin (ej: 12:00)',
                hintText: 'HH:MM',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              if (startController.text.isNotEmpty && 
                  endController.text.isNotEmpty) {
                Navigator.pop(context, {
                  'start': startController.text,
                  'end': endController.text,
                });
              }
            },
            child: const Text('Agregar'),
          ),
        ],
      ),
    );

    if (result != null) {
      try {
        await FirebaseFirestore.instance.collection('timeSlots').add({
          'timeSlot': '${result['start']} - ${result['end']}',
          'startTime': result['start'],
          'endTime': result['end'],
          'createdAt': FieldValue.serverTimestamp(),
          'isActive': true,
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Franja horaria agregada')),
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
  }

  Future<void> _editTimeSlot(String slotId, String currentSlot) async {
    final parts = currentSlot.split(' - ');
    final startController = TextEditingController(text: parts[0]);
    final endController = TextEditingController(text: parts.length > 1 ? parts[1] : '');

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar Franja Horaria'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: startController,
              decoration: const InputDecoration(
                labelText: 'Hora inicio (ej: 09:00)',
                hintText: 'HH:MM',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: endController,
              decoration: const InputDecoration(
                labelText: 'Hora fin (ej: 12:00)',
                hintText: 'HH:MM',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              if (startController.text.isNotEmpty && 
                  endController.text.isNotEmpty) {
                Navigator.pop(context, {
                  'start': startController.text,
                  'end': endController.text,
                });
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (result != null) {
      try {
        await FirebaseFirestore.instance.collection('timeSlots').doc(slotId).update({
          'timeSlot': '${result['start']} - ${result['end']}',
          'startTime': result['start'],
          'endTime': result['end'],
          'updatedAt': FieldValue.serverTimestamp(),
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Franja actualizada')),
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
  }

  Future<void> _deleteTimeSlot(String slotId, String timeSlot) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar franja'),
        content: Text('¿Eliminar la franja $timeSlot? Esto afectará futuras reservas.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await FirebaseFirestore.instance.collection('timeSlots').doc(slotId).delete();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Franja eliminada')),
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
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Franjas horarias:',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              ElevatedButton.icon(
                onPressed: _showAddTimeSlotDialog,
                icon: const Icon(Icons.add),
                label: const Text('Agregar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('timeSlots')
                  .where('isActive', isEqualTo: true)
                  .snapshots(),
              builder: (context, timeSlotSnapshot) {
                if (timeSlotSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!timeSlotSnapshot.hasData || 
                    timeSlotSnapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.schedule, size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        Text(
                          'No hay franjas horarias',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Presiona "Agregar" para crear una',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }

                final timeSlots = timeSlotSnapshot.data!.docs;
                
                // Ordenar manualmente por startTime
                timeSlots.sort((a, b) {
                  final startA = a['startTime'] as String;
                  final startB = b['startTime'] as String;
                  return startA.compareTo(startB);
                });

                return ListView.builder(
                  itemCount: timeSlots.length,
                  itemBuilder: (context, index) {
                    final slotDoc = timeSlots[index];
                    final slot = slotDoc['timeSlot'] as String;
                    final slotId = slotDoc.id;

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
                            List<Widget> actions = [];

                            if (hasBooking) {
                              cardColor = Colors.blue.shade50;
                              icon = Icons.event;
                              status = 'Reservado';
                            } else if (isBlocked) {
                              cardColor = Colors.red.shade50;
                              icon = Icons.block;
                              status = 'Bloqueado';
                              actions.add(
                                IconButton(
                                  icon: const Icon(Icons.lock_open, color: Colors.red),
                                  onPressed: () => _unblockSlot(blocks.first.id),
                                  tooltip: 'Desbloquear',
                                ),
                              );
                            } else {
                              cardColor = Colors.green.shade50;
                              icon = Icons.check_circle;
                              status = 'Disponible';
                              actions.add(
                                IconButton(
                                  icon: const Icon(Icons.block, color: Colors.orange),
                                  onPressed: () => _blockSlot(slot),
                                  tooltip: 'Bloquear',
                                ),
                              );
                            }

                            // Botones de acción (siempre visibles)
                            actions.add(
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blue),
                                onPressed: () => _editTimeSlot(slotId, slot),
                                tooltip: 'Editar franja',
                              ),
                            );
                            actions.add(
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.grey),
                                onPressed: () => _deleteTimeSlot(slotId, slot),
                                tooltip: 'Eliminar franja',
                              ),
                            );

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
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: actions,
                                ),
                              ),
                            );
                          },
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