import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final startDateStr = DateFormat('yyyy-MM-dd').format(_startDate);
    final endDateStr = DateFormat('yyyy-MM-dd').format(_endDate);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            elevation: 4,
            color: Colors.blue.shade50,
            child: ListTile(
              leading: const Icon(Icons.date_range, color: Colors.blue),
              title: const Text('Rango de fechas'),
              subtitle: Text(
                '${DateFormat('dd/MM/yy').format(_startDate)} - ${DateFormat('dd/MM/yy').format(_endDate)}',
              ),
              trailing: const Icon(Icons.edit),
              onTap: _selectDateRange,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Estadísticas',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('bookings')
                .where('date', isGreaterThanOrEqualTo: startDateStr)
                .where('date', isLessThanOrEqualTo: endDateStr)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final bookings = snapshot.data?.docs ?? [];
              
              int totalBookings = bookings.length;
              int confirmedBookings = 0;
              int cancelledBookings = 0;
              double totalRevenue = 0;
              double totalDeposits = 0;
              
              Map<String, int> extrasCounts = {};

              for (var doc in bookings) {
                final data = doc.data() as Map<String, dynamic>;
                final status = data['status'];
                
                if (status == 'confirmed') {
                  confirmedBookings++;
                  totalRevenue += (data['totalPrice'] ?? 0).toDouble();
                  totalDeposits += (data['depositPaid'] ?? 0).toDouble();
                  
                  final extras = data['extras'] as List? ?? [];
                  for (var extra in extras) {
                    extrasCounts[extra.toString()] = (extrasCounts[extra.toString()] ?? 0) + 1;
                  }
                } else if (status == 'cancelled') {
                  cancelledBookings++;
                }
              }

              final occupancyRate = totalBookings > 0
                  ? (confirmedBookings / (confirmedBookings + cancelledBookings) * 100)
                  : 0.0;

              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.event,
                          title: 'Total Reservas',
                          value: totalBookings.toString(),
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.check_circle,
                          title: 'Confirmadas',
                          value: confirmedBookings.toString(),
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.cancel,
                          title: 'Canceladas',
                          value: cancelledBookings.toString(),
                          color: Colors.red,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.trending_up,
                          title: 'Ocupación',
                          value: '${occupancyRate.toStringAsFixed(1)}%',
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.attach_money,
                          title: 'Ingresos totales',
                          value: 'S/ ${totalRevenue.toStringAsFixed(2)}',
                          color: Colors.purple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.savings,
                          title: 'Señales',
                          value: 'S/ ${totalDeposits.toStringAsFixed(2)}',
                          color: Colors.teal,
                        ),
                      ),
                    ],
                  ),
                  if (extrasCounts.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Extras más solicitados',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Divider(),
                            ...extrasCounts.entries.map((entry) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(entry.key),
                                    Chip(
                                      label: Text(entry.value.toString()),
                                      backgroundColor: Colors.deepOrange.shade100,
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}