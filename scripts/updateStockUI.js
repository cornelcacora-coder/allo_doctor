const fs = require('fs');

// 1. Update product_card_widget.dart
{
  const file = 'lib/components/product_card_widget.dart';
  let content = fs.readFileSync(file, 'utf8');
  content = content.replace(
    /color:\s*FlutterFlowTheme\.of\(context\)\.primary,\s*borderRadius:\s*BorderRadius\.circular\(4\.0\),\s*shape:\s*BoxShape\.rectangle,\s*\),\s*child:\s*Padding\(\s*padding:\s*EdgeInsetsDirectional\.fromSTEB\(\s*8\.0,\s*4\.0,\s*8\.0,\s*4\.0\),\s*child:\s*Container\(\s*child:\s*Text\(\s*widget!\.category,/,
    `color: (widget.availability == 'En Rupture' || (widget.stock != null && widget.stock! <= 0))
                              ? const Color(0xFFD32F2F)
                              : FlutterFlowTheme.of(context).primary,
                              borderRadius: BorderRadius.circular(4.0),
                              shape: BoxShape.rectangle,
                            ),
                            child: Padding(
                              padding: EdgeInsetsDirectional.fromSTEB(
                                  8.0, 4.0, 8.0, 4.0),
                              child: Container(
                                child: Text(
                                  (widget.availability == 'En Rupture' || (widget.stock != null && widget.stock! <= 0))
                                      ? 'RUPTURE'
                                      : widget.category,`
  );
  fs.writeFileSync(file, content, 'utf8');
  console.log('product_card_widget updated');
}

// 2. Update pharma_view_widget.dart to pass stock and availability to ProductCardWidget and ProductView
{
  const file = 'lib/patient/pharma_view/pharma_view_widget.dart';
  let content = fs.readFileSync(file, 'utf8');
  content = content.replace(
    /final pCategory = data\['category'\]\?\.toString\(\) \?\?\s*data\['categorie'\]\?\.toString\(\) \?\?\s*'Pharmacie';/,
    `final pCategory = data['category']?.toString() ?? data['categorie']?.toString() ?? 'Pharmacie';
                final pStock = data['stock'] is num ? (data['stock'] as num).toInt() : (data['is_in_stock'] == false ? 0 : 10);
                final pAvailability = data['availability']?.toString() ?? (pStock <= 0 ? 'En Rupture' : 'En Stock');`
  );
  content = content.replace(
    /'description': pDescription,\s*'pharmacyName': widget\.name \?\? '',\s*},/,
    `'description': pDescription,
                        'pharmacyName': widget.name ?? '',
                        'stock': pStock.toString(),
                        'availability': pAvailability,
                      },`
  );
  content = content.replace(
    /ProductCardWidget\(\s*isFavorite: false,\s*category: pCategory,\s*name: pName,\s*price: pPrice,\s*cover: pCover,\s*\),/,
    `ProductCardWidget(
                    isFavorite: false,
                    category: pCategory,
                    name: pName,
                    price: pPrice,
                    cover: pCover,
                    stock: pStock,
                    availability: pAvailability,
                  ),`
  );
  fs.writeFileSync(file, content, 'utf8');
  console.log('pharma_view_widget updated');
}
