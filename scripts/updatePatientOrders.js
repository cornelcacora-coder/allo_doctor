const fs = require('fs');
const file = 'lib/patient/order/patient_orders_widget.dart';
let content = fs.readFileSync(file, 'utf8');

// Add import
if (!content.includes('document_download_helper.dart')) {
  content = "import '/components/document_download_helper.dart';\n" + content;
}

const target = `          if (deliveryMode == 'delivery') ...[`;
const replacement = `          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF0F7A63),
                side: const BorderSide(color: Color(0xFF0F7A63)),
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.print_outlined, size: 16),
              label: Text(
                'Imprimer le reçu',
                style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              onPressed: () {
                DocumentDownloadHelper.downloadOrderReceipt(
                  context,
                  orderId: orderId,
                  productName: medicineName,
                  pharmacyName: pharmacyName,
                  totalPrice: totalPrice,
                  quantity: qty,
                  deliveryMode: deliveryMode,
                  paymentMode: (data['payment_mode'] as String?) ?? 'momo',
                  momoNumber: (data['momo_number'] as String?),
                  deliveryAddress: deliveryAddress,
                  clientName: (data['patient_name'] as String?) ?? 'Patient',
                  dateStr: dateStr,
                );
              },
            ),
          ),

          if (deliveryMode == 'delivery') ...[`;

content = content.replace(/\r\n/g, '\n');
const targetLF = target.replace(/\r\n/g, '\n');
if (content.includes(targetLF)) {
  content = content.replace(targetLF, replacement.replace(/\r\n/g, '\n'));
  fs.writeFileSync(file, content, 'utf8');
  console.log('patient_orders_widget updated successfully');
} else {
  console.log('Target not found in patient_orders_widget');
}
