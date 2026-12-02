import fs from 'fs';

// ─── 1. METTRE À JOUR DOCTOR_LIST_WIDGET.DART ───
const docListPath = 'c:/Users/PC/Documents/allo_doctor (1)/lib/patient/doctor_list/doctor_list_widget.dart';
let docList = fs.readFileSync(docListPath, 'utf8');

// Imports
if (!docList.includes('theme_toggle_button.dart')) {
  docList = "import '/components/theme_toggle_button.dart';\nimport '/components/avatar_image_widget.dart';\n" + docList;
}

// Ajouter le bouton de thème dans la barre du haut
const topBarTarget = `NotificationBellWidget(
                          iconColor: FlutterFlowTheme.of(context).onPrimary,
                          size: 22.0,
                        ),`;

const topBarReplacement = `ThemeToggleButton(
                          color: FlutterFlowTheme.of(context).onPrimary,
                          size: 22.0,
                        ),
                        const SizedBox(width: 10.0),
                        NotificationBellWidget(
                          iconColor: FlutterFlowTheme.of(context).onPrimary,
                          size: 22.0,
                        ),`;

if (docList.includes(topBarTarget)) {
  docList = docList.replace(topBarTarget, topBarReplacement);
  console.log('✅ ThemeToggleButton ajouté dans doctor_list_widget top bar');
} else {
  console.log('⚠️ topBarTarget non trouvé');
}

// Remplacer l'avatar CachedNetworkImage par AvatarImageWidget
const avatarOldRegex = /child:\s*ClipRRect\(\s*borderRadius:\s*BorderRadius\.circular\(12\.0\),\s*child:\s*photoUrl\.isNotEmpty[\s\S]*?: _buildAvatarFallback\(docName\),\s*\),\s*\),/m;

const avatarReplacement = `child: ClipRRect(
                                                            borderRadius: BorderRadius.circular(12.0),
                                                            child: AvatarImageWidget(
                                                              imageUrl: photoUrl,
                                                              width: 52.0,
                                                              height: 52.0,
                                                              fit: BoxFit.cover,
                                                              placeholder: _buildAvatarFallback(docName),
                                                            ),
                                                          ),
                                                        ),`;

if (avatarOldRegex.test(docList)) {
  docList = docList.replace(avatarOldRegex, avatarReplacement);
  console.log('✅ AvatarImageWidget intégré dans la carte médecin');
} else {
  console.log('⚠️ avatarOldRegex non trouvé');
}

// Remplacer la ligne de badges avec Spacer par un Wrap anti-débordement
const badgesOldRegex = /Row\(\s*children:\s*\[\s*Icon\(\s*Icons\.location_on_rounded,[\s\S]*?\)\s*,\s*\]\s*,\s*\)\s*,\s*\]\s*,\s*\)\s*,\s*\)\s*,\s*\)\s*,\s*\]\s*,\s*\)\s*,\s*\)\s*,\s*\)\s*;/m;

// Cherchons plus précisément depuis "Row(" contenant "Icons.location_on_rounded" jusqu'au container "Disponible"
const rowBadgesRegex = /Row\(\s*children:\s*\[\s*Icon\(\s*Icons\.location_on_rounded[\s\S]*?Text\(\s*isAvailable\s*\?\s*'Disponible'[\s\S]*?\]\s*,\s*\)\s*,\s*\)\s*,\s*\]\s*,\s*\)/;

const wrapBadgesReplacement = `Wrap(
                                                                spacing: 5.0,
                                                                runSpacing: 4.0,
                                                                crossAxisAlignment: WrapCrossAlignment.center,
                                                                children: [
                                                                  Row(
                                                                    mainAxisSize: MainAxisSize.min,
                                                                    children: [
                                                                      Icon(
                                                                        Icons.location_on_rounded,
                                                                        color: FlutterFlowTheme.of(context).secondaryText,
                                                                        size: 13.0,
                                                                      ),
                                                                      const SizedBox(width: 2.0),
                                                                      ConstrainedBox(
                                                                        constraints: const BoxConstraints(maxWidth: 90.0),
                                                                        child: Text(
                                                                          city,
                                                                          maxLines: 1,
                                                                          overflow: TextOverflow.ellipsis,
                                                                          style: FlutterFlowTheme.of(context).bodySmall.override(
                                                                                font: GoogleFonts.outfit(),
                                                                                color: FlutterFlowTheme.of(context).secondaryText,
                                                                                fontSize: 11.0,
                                                                              ),
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                  if (offersHome)
                                                                    Container(
                                                                      padding: const EdgeInsets.symmetric(horizontal: 5.0, vertical: 2.0),
                                                                      decoration: BoxDecoration(
                                                                        color: const Color(0xFFEFFBF4),
                                                                        borderRadius: BorderRadius.circular(4.0),
                                                                        border: Border.all(color: const Color(0xFFC7ECDA), width: 0.8),
                                                                      ),
                                                                      child: Text(
                                                                        '🏠 Domicile',
                                                                        style: GoogleFonts.outfit(
                                                                          fontSize: 9.0,
                                                                          fontWeight: FontWeight.w700,
                                                                          color: const Color(0xFF0F7A63),
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  if (offersTele)
                                                                    Container(
                                                                      padding: const EdgeInsets.symmetric(horizontal: 5.0, vertical: 2.0),
                                                                      decoration: BoxDecoration(
                                                                        color: const Color(0xFFF0F7FF),
                                                                        borderRadius: BorderRadius.circular(4.0),
                                                                        border: Border.all(color: const Color(0xFFCCE4FF), width: 0.8),
                                                                      ),
                                                                      child: Text(
                                                                        '📹 Téléconsult',
                                                                        style: GoogleFonts.outfit(
                                                                          fontSize: 9.0,
                                                                          fontWeight: FontWeight.w700,
                                                                          color: const Color(0xFF0084FF),
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  Container(
                                                                    padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.5),
                                                                    decoration: BoxDecoration(
                                                                      color: isAvailable ? const Color(0x2319BF82) : const Color(0x23E53935),
                                                                      borderRadius: BorderRadius.circular(5.0),
                                                                      border: Border.all(
                                                                        color: isAvailable
                                                                            ? const Color(0xFF19BF82).withValues(alpha: 0.4)
                                                                            : const Color(0xFFE53935).withValues(alpha: 0.4),
                                                                        width: 0.8,
                                                                      ),
                                                                    ),
                                                                    child: Row(
                                                                      mainAxisSize: MainAxisSize.min,
                                                                      children: [
                                                                        Container(
                                                                          width: 6.0,
                                                                          height: 6.0,
                                                                          decoration: BoxDecoration(
                                                                            color: isAvailable ? const Color(0xFF19BF82) : const Color(0xFFE53935),
                                                                            shape: BoxShape.circle,
                                                                          ),
                                                                        ),
                                                                        const SizedBox(width: 3.5),
                                                                        Text(
                                                                          isAvailable
                                                                              ? 'Disponible'
                                                                              : (unavailabilityReason.isNotEmpty
                                                                                  ? 'Indisp.'
                                                                                  : 'Indisponible'),
                                                                          style: GoogleFonts.outfit(
                                                                            fontSize: 9.5,
                                                                            fontWeight: FontWeight.w700,
                                                                            color: isAvailable ? const Color(0xFF19BF82) : const Color(0xFFE53935),
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ],
                                                              )`;

if (rowBadgesRegex.test(docList)) {
  docList = docList.replace(rowBadgesRegex, wrapBadgesReplacement);
  console.log('✅ Badges convertis en Wrap anti-débordement');
} else {
  console.log('⚠️ rowBadgesRegex non trouvé');
}

fs.writeFileSync(docListPath, docList, 'utf8');

// ─── 2. METTRE À JOUR DOCTOR_VIEW_WIDGET.DART (pour l'avatar base64) ───
const docViewPath = 'c:/Users/PC/Documents/allo_doctor (1)/lib/patient/doctor_view/doctor_view_widget.dart';
let docView = fs.readFileSync(docViewPath, 'utf8');
if (!docView.includes('avatar_image_widget.dart')) {
  docView = "import '/components/avatar_image_widget.dart';\n" + docView;
}

const docViewAvatarRegex = /child:\s*ClipOval\(\s*child:\s*photoUrl\.isNotEmpty[\s\S]*?: _buildAvatarFallback\(name\),\s*\),/m;
const docViewAvatarReplacement = `child: ClipOval(
                child: AvatarImageWidget(
                  imageUrl: photoUrl,
                  fit: BoxFit.cover,
                  placeholder: _buildAvatarFallback(name),
                ),
              ),`;

if (docViewAvatarRegex.test(docView)) {
  docView = docView.replace(docViewAvatarRegex, docViewAvatarReplacement);
  console.log('✅ AvatarImageWidget intégré dans doctor_view_widget.dart');
} else {
  console.log('⚠️ docViewAvatarRegex non trouvé');
}
fs.writeFileSync(docViewPath, docView, 'utf8');

