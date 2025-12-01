import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'user_home_screen.dart';

class ContractScreen extends StatelessWidget {
  final String bookingId;
  final Map<String, dynamic> bookingData;

  const ContractScreen({
    super.key,
    required this.bookingId,
    required this.bookingData,
  });

  Future<void> _generatePDF(BuildContext context) async {
    final pdf = pw.Document();
    
    // Crear nombre del archivo con fecha y nombre del niño
    final fileName = 'Contrato_${bookingData['childName']}_${bookingData['date']}.pdf'
        .replaceAll(' ', '_')
        .replaceAll('/', '-');

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  'CONTRATO DE RESERVA',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Center(
                child: pw.Text(
                  'FiestaKids',
                  style: pw.TextStyle(fontSize: 18),
                ),
              ),
              pw.Divider(thickness: 2),
              pw.SizedBox(height: 20),
              pw.Text(
                'DATOS DE LA RESERVA',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text('Número de Reserva: $bookingId'),
              pw.Text('Fecha: ${bookingData['date']}'),
              pw.Text('Horario: ${bookingData['timeSlot']}'),
              pw.SizedBox(height: 20),
              pw.Text(
                'DATOS DEL CLIENTE',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text('Nombre: ${bookingData['customerName']}'),
              pw.Text('Teléfono: ${bookingData['phone']}'),
              pw.Text('Nombre del niño/a: ${bookingData['childName']}'),
              pw.Text('Edad: ${bookingData['childAge']} años'),
              pw.SizedBox(height: 20),
              pw.Text(
                'SERVICIOS CONTRATADOS',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text('Alquiler de local: S/ ${bookingData['basePrice'].toStringAsFixed(2)}'),
              if ((bookingData['extras'] as List).isNotEmpty) ...[
                pw.Text('Extras:'),
                ...((bookingData['extras'] as List).map((extra) => pw.Text('  - $extra'))),
              ],
              pw.SizedBox(height: 20),
              pw.Text(
                'DETALLE DE PAGO',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text('Total: S/ ${bookingData['totalPrice'].toStringAsFixed(2)}'),
              pw.Text('Señal pagada: S/ ${bookingData['depositPaid'].toStringAsFixed(2)}'),
              pw.Text('Pendiente: S/ ${(bookingData['totalPrice'] - bookingData['depositPaid']).toStringAsFixed(2)}'),
              pw.SizedBox(height: 20),
              pw.Text(
                'CONDICIONES',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                '1. La señal del 30% se abona al momento de la reserva.',
                style: const pw.TextStyle(fontSize: 10),
              ),
              pw.Text(
                '2. El saldo restante se paga el día del evento.',
                style: const pw.TextStyle(fontSize: 10),
              ),
              pw.Text(
                '3. Cancelaciones con más de 7 días de anticipación: reembolso del 80%.',
                style: const pw.TextStyle(fontSize: 10),
              ),
              pw.Text(
                '4. Cancelaciones con menos de 7 días: sin reembolso.',
                style: const pw.TextStyle(fontSize: 10),
              ),
              pw.Text(
                '5. Se permite reprogramar una sola vez sin cargo adicional.',
                style: const pw.TextStyle(fontSize: 10),
              ),
              pw.SizedBox(height: 30),
              pw.Text(
                'Fecha de emisión: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: fileName,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reserva Confirmada'),
        backgroundColor: Colors.purple.shade400,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 100,
            ),
            const SizedBox(height: 24),
            Text(
              '¡Reserva confirmada!',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.green.shade700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'Su reserva ha sido procesada exitosamente.',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Detalles de la reserva:',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(),
                    Text('ID: $bookingId'),
                    Text('Fecha: ${bookingData['date']}'),
                    Text('Horario: ${bookingData['timeSlot']}'),
                    Text('Cliente: ${bookingData['customerName']}'),
                    Text('Total: S/ ${bookingData['totalPrice'].toStringAsFixed(2)}'),
                    Text(
                      'Señal pagada: S/ ${bookingData['depositPaid'].toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () => _generatePDF(context),
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Descargar contrato PDF'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade400,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const UserHomeScreen()),
                    (route) => false,
                  );
                },
                icon: const Icon(Icons.home),
                label: const Text('Volver al inicio'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple.shade400,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}