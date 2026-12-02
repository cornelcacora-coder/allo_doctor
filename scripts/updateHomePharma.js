const fs = require('fs');
const file = 'lib/pharmacy/home_pharmacy/home_pharmacy_widget.dart';
let content = fs.readFileSync(file, 'utf8');

const target = `                              final description = data['description']?.toString() ?? data['notice']?.toString() ?? '';

                              return InkWell(
                                onTap: () async {
                                  context.pushNamed(
                                    ProductViewWidget.routeName,
                                    queryParameters: {
                                      'name': name,
                                      'price': price,
                                      'cover': cover,
                                      'category': category,
                                       'description': description,
                                    },
                                  );
                                },
                                child: ProductCardWidget(
                                  isFavorite: false,
                                  category: category,
                                  name: name,
                                  price: price,
                                  cover: cover,
                                ),
                              );`;

const replacement = `                              final description = data['description']?.toString() ?? data['notice']?.toString() ?? '';
                              final stockNum = data['stock'] is num ? (data['stock'] as num).toInt() : (data['is_in_stock'] == false ? 0 : 10);
                              final availabilityStr = data['availability']?.toString() ?? (stockNum <= 0 ? 'En Rupture' : 'En Stock');

                              return InkWell(
                                onTap: () async {
                                  context.pushNamed(
                                    ProductViewWidget.routeName,
                                    queryParameters: {
                                      'name': name,
                                      'price': price,
                                      'cover': cover,
                                      'category': category,
                                      'description': description,
                                      'stock': stockNum.toString(),
                                      'availability': availabilityStr,
                                    },
                                  );
                                },
                                child: ProductCardWidget(
                                  isFavorite: false,
                                  category: category,
                                  name: name,
                                  price: price,
                                  cover: cover,
                                  stock: stockNum,
                                  availability: availabilityStr,
                                ),
                              );`;

content = content.replace(/\r\n/g, '\n');
const targetLF = target.replace(/\r\n/g, '\n');
if (content.includes(targetLF)) {
  content = content.replace(targetLF, replacement.replace(/\r\n/g, '\n'));
  fs.writeFileSync(file, content, 'utf8');
  console.log('home_pharmacy_widget updated successfully');
} else {
  console.log('Target not found in home_pharmacy_widget');
}
