const fs = require('fs');

// 1. Update ProductView in nav.dart
{
  const navFile = 'lib/flutter_flow/nav/nav.dart';
  let nav = fs.readFileSync(navFile, 'utf8');
  nav = nav.replace(
    /description: params\.getParam\('description', ParamType\.String\),\s*\),/,
    `description: params.getParam('description', ParamType.String),
            stock: params.getParam('stock', ParamType.int),
            availability: params.getParam('availability', ParamType.String),
            productId: params.getParam('productId', ParamType.String),
          ),`
  );
  fs.writeFileSync(navFile, nav, 'utf8');
  console.log('nav.dart updated');
}

// 2. Update ProductViewWidget
{
  const pvFile = 'lib/patient/product_view/product_view_widget.dart';
  let pv = fs.readFileSync(pvFile, 'utf8');

  // Update constructor & fields
  pv = pv.replace(
    /this\.description,\s*\}\);\s*final String\? name;/,
    `this.description,
    this.stock,
    this.availability,
    this.productId,
  });

  final String? name;`
  );

  pv = pv.replace(
    /final String\? description;\s*static String routeName = 'ProductView';/,
    `final String? description;
  final int? stock;
  final String? availability;
  final String? productId;

  static String routeName = 'ProductView';`
  );

  // Update stock badge in product view
  pv = pv.replace(
    /Text\(\s*widget\.category\?\.isNotEmpty == true\s*\?\s*widget\.category!\s*:\s*'En Stock',/,
    `Text(
                                                  (widget.availability == 'En Rupture' || (widget.stock != null && widget.stock! <= 0))
                                                      ? 'Non disponible'
                                                      : (widget.category?.isNotEmpty == true ? widget.category! : 'En Stock'),`
  );

  // Update badge color
  pv = pv.replace(
    /color:\s*FlutterFlowTheme\.of\(\s*context\)\s*\.success,/,
    `color: (widget.availability == 'En Rupture' || (widget.stock != null && widget.stock! <= 0))
                                                          ? Colors.red
                                                          : FlutterFlowTheme.of(context).success,`
  );

  // Update the bottom purchase button
  const oldBtnTarget = `                  child: Container(
                    width: double.infinity,
                    height: 50.0,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          FlutterFlowTheme.of(context).primary,
                          Color(0xFF16C583)
                        ],
                        stops: [0.0, 1.0],
                        begin: AlignmentDirectional(1.0, -1.0),
                        end: AlignmentDirectional(-1.0, 1.0),
                      ),
                      borderRadius: BorderRadius.circular(24.0),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.max,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Acheter Maintenant',`;

  const newBtnReplacement = `                  child: Builder(builder: (context) {
                    final isOutOfStock = widget.availability == 'En Rupture' || (widget.stock != null && widget.stock! <= 0);
                    return Container(
                      width: double.infinity,
                      height: 50.0,
                      decoration: BoxDecoration(
                        color: isOutOfStock ? Colors.grey.shade400 : null,
                        gradient: isOutOfStock
                            ? null
                            : LinearGradient(
                                colors: [
                                  FlutterFlowTheme.of(context).primary,
                                  const Color(0xFF16C583)
                                ],
                                stops: const [0.0, 1.0],
                                begin: const AlignmentDirectional(1.0, -1.0),
                                end: const AlignmentDirectional(-1.0, 1.0),
                              ),
                        borderRadius: BorderRadius.circular(24.0),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.max,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isOutOfStock ? Icons.block_rounded : Icons.shopping_bag_outlined,
                            color: Colors.white,
                            size: 18.0,
                          ),
                          const SizedBox(width: 8.0),
                          Text(
                            isOutOfStock ? 'Produit Non Disponible' : 'Acheter Maintenant',`;

  if (pv.includes(oldBtnTarget)) {
    pv = pv.replace(oldBtnTarget, newBtnReplacement);
    // Also wrap end of button with Builder closing
    pv = pv.replace(
      /'Acheter Maintenant',\s*style:\s*FlutterFlowTheme\.of\(context\)\.labelSmall\.override\([\s\S]*?\),\s*\),\s*\],\s*\),\s*\),\s*\);/,
      `'Acheter Maintenant',
                          style: FlutterFlowTheme.of(context).labelSmall.override(
                                font: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w600,
                                ),
                                color: Colors.white,
                                fontSize: 14.0,
                              ),
                        ),
                      ],
                    ),
                  );
                }),
              );`
    );
  }

  // Also update onTap handler
  pv = pv.replace(
    /onTap:\s*\(\)\s*async\s*\{\s*await showOrderPlacementSheet\(/,
    `onTap: () async {
                    final isOutOfStock = widget.availability == 'En Rupture' || (widget.stock != null && widget.stock! <= 0);
                    if (isOutOfStock) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Ce produit est actuellement non disponible (rupture de stock).'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }
                    await showOrderPlacementSheet(`
  );

  fs.writeFileSync(pvFile, pv, 'utf8');
  console.log('product_view_widget updated');
}
