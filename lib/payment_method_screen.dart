import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentMethodScreen extends StatelessWidget {
  final String bookingId;

  const PaymentMethodScreen({
    super.key,
    required this.bookingId,
  });

  Future<void> _confirmPayment(BuildContext context, String method) async {
    try {
      await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
        'paymentMethod': method,
        'paidAt': FieldValue.serverTimestamp(),
        'rescheduled': false,
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Pago registrado exitosamente')),
        );
        Navigator.pop(context);
        Navigator.pop(context);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error en pago: $e')),
        );
      }
    }
  }

  void _openYapePayment(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Pagar con Yape'),
        content: const Text('Escanea el QR para pagar al número 999-888-777'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          TextButton(onPressed: () {
            Navigator.pop(context);
            _confirmPayment(context, 'Yape');
          }, child: const Text('Confirmar pago')),
        ],
      ),
    );
  }

  void _openPlinPayment(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Pagar con Plin'),
        content: const Text('Paga al número 999-888-777 desde tu app bancaria'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          TextButton(onPressed: () {
            Navigator.pop(context);
            _confirmPayment(context, 'Plin');
          }, child: const Text('Confirmar pago')),
        ],
      ),
    );
  }

  void _openCardPayment(BuildContext context) {
    final cardController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Pago con tarjeta'),
        content: TextField(
          controller: cardController,
          decoration: const InputDecoration(
            labelText: 'Número de tarjeta',
            border: OutlineInputBorder(),
          ),
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(onPressed: () {
            cardController.dispose();
            Navigator.pop(context);
          }, child: const Text('Cancelar')),
          TextButton(onPressed: () {
            cardController.dispose();
            Navigator.pop(context);
            _confirmPayment(context, 'Tarjeta');
          }, child: const Text('Pagar')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('💳 Método de Pago'),
        backgroundColor: Colors.purple.shade400,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            const SizedBox(height: 20),
            const Text(
              'Selecciona un método de pago:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            ListTile(
              leading: const Icon(Icons.qr_code, color: Colors.purple),
              title: const Text('Yape'),
              onTap: () => _openYapePayment(context),
            ),
            const Divider(),

            ListTile(
              leading: const Icon(Icons.account_balance_wallet, color: Colors.purple),
              title: const Text('Plin'),
              onTap: () => _openPlinPayment(context),
            ),
            const Divider(),

            ListTile(
              leading: const Icon(Icons.credit_card, color: Colors.purple),
              title: const Text('Tarjeta'),
              onTap: () => _openCardPayment(context),
            ),
          ],
        ),
      ),
    );
  }
}
