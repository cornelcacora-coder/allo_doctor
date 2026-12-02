const fs = require('fs');

// Update pharma_wallet_widget.dart
{
  const file = 'lib/pharmacy/pharma_wallet/pharma_wallet_widget.dart';
  let content = fs.readFileSync(file, 'utf8');

  // Add import
  if (!content.includes('document_download_helper.dart')) {
    content = "import '/components/document_download_helper.dart';\n" + content;
  }

  // Update payment choices in modal
  content = content.replace(
    /\{\s*'label': 'Espèces',\s*'icon': Icons\.money_rounded\s*\},/,
    `{'label': 'Chez le caissier (Espèces)', 'icon': Icons.point_of_sale_rounded},
                      {'label': 'Au livreur (Livraison)', 'icon': Icons.delivery_dining_rounded},`
  );

  // Update sale success action & stock decrement
  const oldSaleAction = `                                await FirebaseFirestore.instance.collection('transactions').add(salePayload);
                                await FirebaseFirestore.instance.collection('orders').add({
                                  ...salePayload,
                                  'order_type': 'comptoir',
                                  'delivery_mode': 'retrait_pharmacie',
                                });

                                if (ctx.mounted) Navigator.pop(modalCtx);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Vente de \${totalPrice.toStringAsFixed(0)} F CFA encaissée avec succès !'),
                                      backgroundColor: const Color(0xFF16CB83),
                                    ),
                                  );
                                }`;

  const newSaleAction = `                                await FirebaseFirestore.instance.collection('transactions').add(salePayload);
                                await FirebaseFirestore.instance.collection('orders').add({
                                  ...salePayload,
                                  'order_type': 'comptoir',
                                  'delivery_mode': 'retrait_pharmacie',
                                });

                                // Décrémenter le stock si produit du catalogue
                                if (selectedProduct != null && selectedProduct!['id'] != null) {
                                  try {
                                    final curSt = _toInt(selectedProduct!['stock'] ?? 10);
                                    final newSt = (curSt - quantity).clamp(0, 999999);
                                    final isAv = newSt > 0;
                                    final av = isAv ? 'En Stock' : 'En Rupture';
                                    await FirebaseFirestore.instance.collection('pharmacies').doc(uid).collection('products').doc(selectedProduct!['id'].toString()).update({
                                      'stock': newSt,
                                      'is_in_stock': isAv,
                                      'availability': av,
                                      'updated_at': FieldValue.serverTimestamp(),
                                    });
                                  } catch (_) {}
                                }

                                if (ctx.mounted) Navigator.pop(modalCtx);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Vente de \${totalPrice.toStringAsFixed(0)} F CFA encaissée avec succès !'),
                                      backgroundColor: const Color(0xFF16CB83),
                                      action: SnackBarAction(
                                        label: 'REÇU',
                                        textColor: Colors.white,
                                        onPressed: () {
                                          DocumentDownloadHelper.downloadOrderReceipt(
                                            context,
                                            orderId: 'VENTE-\${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
                                            productName: (selectedProduct != null ? selectedProduct!['name'] : productCustomController.text.trim()).toString(),
                                            pharmacyName: pharmaName,
                                            totalPrice: totalPrice.toStringAsFixed(0),
                                            quantity: quantity,
                                            deliveryMode: 'Comptoir Officine',
                                            paymentMode: paymentMethod,
                                            clientName: clientName.isNotEmpty ? clientName : 'Client comptoir',
                                          );
                                        },
                                      ),
                                    ),
                                  );
                                }`;

  content = content.replace(/\r\n/g, '\n');
  const oldSaleActionLF = oldSaleAction.replace(/\r\n/g, '\n');
  if (content.includes(oldSaleActionLF)) {
    content = content.replace(oldSaleActionLF, newSaleAction.replace(/\r\n/g, '\n'));
  }

  // Update transaction row to add print button
  const oldTxRowEnd = `          Text(
            isWithdrawal ? '- \${amount.toStringAsFixed(0)} F' : '+ \${amount.toStringAsFixed(0)} F',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: isWithdrawal ? const Color(0xFFE67E22) : const Color(0xFF16CB83),
            ),
          ),
        ],
      ),
    );`;

  const newTxRowEnd = `          Text(
            isWithdrawal ? '- \${amount.toStringAsFixed(0)} F' : '+ \${amount.toStringAsFixed(0)} F',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: isWithdrawal ? const Color(0xFFE67E22) : const Color(0xFF16CB83),
            ),
          ),
          if (!isWithdrawal) ...[
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.print_outlined, size: 20, color: Color(0xFF007560)),
              tooltip: 'Imprimer le reçu',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () {
                DocumentDownloadHelper.downloadOrderReceipt(
                  context,
                  orderId: item['doc_id']?.toString() ?? 'TICKET',
                  productName: title,
                  pharmacyName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Pharmacie',
                  totalPrice: amount.toStringAsFixed(0),
                  quantity: _toInt(item['quantity'] ?? 1),
                  deliveryMode: item['delivery_mode']?.toString() ?? 'Comptoir Pharmacie',
                  paymentMode: paymentMethod,
                  clientName: item['client_name']?.toString() ?? 'Client',
                );
              },
            ),
          ],
        ],
      ),
    );`;

  const oldTxRowEndLF = oldTxRowEnd.replace(/\r\n/g, '\n');
  if (content.includes(oldTxRowEndLF)) {
    content = content.replace(oldTxRowEndLF, newTxRowEnd.replace(/\r\n/g, '\n'));
    console.log('pharma_wallet print button added to rows');
  }

  fs.writeFileSync(file, content, 'utf8');
  console.log('pharma_wallet_widget updated');
}

// Update transaction_widget.dart
{
  const file = 'lib/pharmacy/transaction/transaction_widget.dart';
  let content = fs.readFileSync(file, 'utf8');

  if (!content.includes('document_download_helper.dart')) {
    content = "import '/components/document_download_helper.dart';\n" + content;
  }

  // Update query in _ordersStream to avoid compound index error by querying only by pharmacy_id and sorting in-memory
  content = content.replace(
    /Query<Map<String, dynamic>> q = FirebaseFirestore\.instance\s*\.collection\('orders'\)\s*\.where\('pharmacy_id', isEqualTo: uid\)\s*\.orderBy\('created_at', descending: true\);/,
    `Query<Map<String, dynamic>> q = FirebaseFirestore.instance
        .collection('orders')
        .where('pharmacy_id', isEqualTo: uid);`
  );

  // Add print receipt button to transaction row in transaction_widget.dart
  const targetBtn = `Row(
                                                    mainAxisSize:
                                                        MainAxisSize.max,
                                                    children: [
                                                      Text(
                                                        totalPrice,`;
  const replBtn = `Row(
                                                    mainAxisSize:
                                                        MainAxisSize.max,
                                                    children: [
                                                      IconButton(
                                                        icon: const Icon(Icons.print_outlined, size: 18, color: Color(0xFF165AC5)),
                                                        tooltip: 'Imprimer le reçu',
                                                        padding: EdgeInsets.zero,
                                                        constraints: const BoxConstraints(),
                                                        onPressed: () {
                                                          DocumentDownloadHelper.downloadOrderReceipt(
                                                            context,
                                                            orderId: orderId,
                                                            productName: medicineName.isNotEmpty ? medicineName : 'Médicament',
                                                            pharmacyName: currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Pharmacie',
                                                            totalPrice: totalPrice,
                                                            quantity: (data['quantity'] as num?)?.toInt() ?? 1,
                                                            deliveryMode: (data['delivery_mode'] as String?) ?? 'Retrait en officine',
                                                            paymentMode: paymentMethod,
                                                            clientName: patient,
                                                            dateStr: dateStr,
                                                          );
                                                        },
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        totalPrice,`;

  content = content.replace(/\r\n/g, '\n');
  const targetBtnLF = targetBtn.replace(/\r\n/g, '\n');
  if (content.includes(targetBtnLF)) {
    content = content.replace(targetBtnLF, replBtn.replace(/\r\n/g, '\n'));
    console.log('transaction_widget print button added');
  }

  fs.writeFileSync(file, content, 'utf8');
  console.log('transaction_widget updated');
}
