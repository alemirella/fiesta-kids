import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'contract_screen.dart';


class BookingDetailScreen extends StatefulWidget {
  final DateTime date;
  final String timeSlot;

  const BookingDetailScreen({
    super.key,
    required this.date,
    required this.timeSlot,
  });

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _childNameController = TextEditingController();
  final _childAgeController = TextEditingController();

  final Map<String, bool> _extras = {
    'Animación': false,
    'Catering': false,
    'Decoración': false,
    'Piñata': false,
    'Sonido': false,
  };

  final Map<String, double> _extraPrices = {
    'Animación': 150.0,
    'Catering': 200.0,
    'Decoración': 100.0,
    'Piñata': 50.0,
    'Sonido': 80.0,
  };

  final double _basePrice = 300.0;
  final double _depositPercentage = 0.3;
  bool _isProcessing = false;

  double get _totalExtras {
    double total = 0;
    _extras.forEach((key, value) {
      if (value) total += _extraPrices[key] ?? 0;
    });
    return total;
  }

  double get _totalPrice => _basePrice + _totalExtras;
  double get _depositAmount => _totalPrice * _depositPercentage;

  Future<void> _processBooking() async {
    if (_nameController.text.isEmpty ||
        _phoneController.text.isEmpty ||
        _childNameController.text.isEmpty ||
        _childAgeController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Complete todos los campos')),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Usuario no autenticado');

      final selectedExtras = _extras.entries
          .where((e) => e.value)
          .map((e) => e.key)
          .toList();

      final bookingData = {
        'userId': user.uid,
        'date': DateFormat('yyyy-MM-dd').format(widget.date),
        'timeSlot': widget.timeSlot,
        'customerName': _nameController.text,
        'phone': _phoneController.text,
        'childName': _childNameController.text,
        'childAge': int.parse(_childAgeController.text),
        'extras': selectedExtras,
        'basePrice': _basePrice,
        'extrasPrice': _totalExtras,
        'totalPrice': _totalPrice,
        'depositPaid': _depositAmount,
        'status': 'confirmed',
        'createdAt': FieldValue.serverTimestamp(),
      };

      final docRef = await FirebaseFirestore.instance
          .collection('bookings')
          .add(bookingData);

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ContractScreen(
              bookingId: docRef.id,
              bookingData: bookingData,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalles de Reserva'),
        backgroundColor: Colors.purple.shade400,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              color: Colors.purple.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.calendar_today, color: Colors.purple),
                        const SizedBox(width: 12),
                        Text(
                          DateFormat('EEEE, dd MMMM yyyy', 'es').format(widget.date),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.access_time, color: Colors.purple),
                        const SizedBox(width: 12),
                        Text(
                          widget.timeSlot,
                          style: const TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Información del cliente',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nombre completo',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Teléfono',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _childNameController,
              decoration: const InputDecoration(
                labelText: 'Nombre del niño/a',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.child_care),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _childAgeController,
              decoration: const InputDecoration(
                labelText: 'Edad del niño/a',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.cake),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 24),
            Text(
              'Servicios extras',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ..._extras.keys.map((extra) {
              return CheckboxListTile(
                title: Text(extra),
                subtitle: Text('S/ ${_extraPrices[extra]?.toStringAsFixed(2)}'),
                value: _extras[extra],
                onChanged: (value) {
                  setState(() => _extras[extra] = value ?? false);
                },
                activeColor: Colors.purple,
              );
            }),
            const SizedBox(height: 24),
            Card(
              color: Colors.green.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Resumen de pago',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Precio base:'),
                        Text('S/ ${_basePrice.toStringAsFixed(2)}'),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Extras:'),
                        Text('S/ ${_totalExtras.toStringAsFixed(2)}'),
                      ],
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'S/ ${_totalPrice.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Señal (${(_depositPercentage * 100).toInt()}%):',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        Text(
                          'S/ ${_depositAmount.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isProcessing ? null : _processBooking,
                icon: _isProcessing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.payment),
                label: Text(
                  _isProcessing
                      ? 'Procesando...'
                      : 'Pagar señal y confirmar',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple.shade400,
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(fontSize: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _childNameController.dispose();
    _childAgeController.dispose();
    super.dispose();
  }
}