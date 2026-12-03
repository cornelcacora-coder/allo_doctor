import 'package:flutter/material.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import 'package:google_fonts/google_fonts.dart';

import '/backend/establishment_service.dart';

const _teal = Color(0xFF007560);

const kServiceTypes = <String, String>{
  'administration': 'Accueil / Admissions',
  'caisse': 'Caisse / Facturation',
  'urgences': 'Urgences',
  'consultation': 'Consultations',
  'chirurgie': 'Chirurgie / Bloc',
  'maternite': 'Maternité',
  'pediatrie': 'Pédiatrie',
  'hospitalisation': 'Hospitalisation',
  'reanimation': 'Réanimation',
  'laboratoire': 'Laboratoire',
  'imagerie': 'Imagerie',
  'pharmacie': 'Pharmacie interne',
  'autre': 'Autre',
};

void _toast(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(msg),
    backgroundColor: error ? Colors.red.shade700 : _teal,
  ));
}

/// Création (serviceId nul) ou renommage d'un service par le responsable.
Future<void> showServiceEditor(
  BuildContext context, {
  required String clinicId,
  String? serviceId,
  String initialName = '',
}) async {
  final nameCtrl = TextEditingController(text: initialName);
  String type = 'consultation';
  bool is24h = false;
  final isNew = serviceId == null;

  final ok = await showDialog3D<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlg) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text3D(child: Text(isNew ? 'Nouveau service' : 'Renommer le service',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 17))),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Field3D(child: TextField(
                controller: nameCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nom du service', hintText: 'Ex : Cardiologie'),
              )),
              if (isNew) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Type de service'),
                  items: kServiceTypes.entries
                      .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                      .toList(),
                  onChanged: (v) => setDlg(() => type = v ?? type),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: is24h,
                  activeThumbColor: _teal,
                  title: const Text('Ouvert 24h/24'),
                  onChanged: (v) => setDlg(() => is24h = v),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton3D(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(backgroundColor: _teal, foregroundColor: Colors.white),
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: Text(isNew ? 'Créer' : 'Enregistrer'),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) return;

  try {
    if (isNew) {
      await EstablishmentService.addService(
        clinicId: clinicId,
        name: nameCtrl.text,
        type: type,
        is24h: is24h,
      );
    } else {
      await EstablishmentService.renameService(
        clinicId: clinicId,
        serviceId: serviceId,
        newName: nameCtrl.text,
      );
    }
    if (context.mounted) {
      _toast(context, isNew ? 'Service « ${nameCtrl.text.trim()} » créé.' : 'Service renommé.');
    }
  } catch (e) {
    if (context.mounted) _toast(context, 'Erreur : $e', error: true);
  }
}

Future<void> confirmDeleteService(
  BuildContext context, {
  required String clinicId,
  required String serviceId,
  required String serviceName,
}) async {
  final ok = await showDialog3D<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      title: Text3D(child: Text('Supprimer « $serviceName » ?', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
      content: const Text(
        'Le service doit être vide : aucun membre actif, aucune invitation en attente et aucun patient pris en charge.',
      ),
      actions: [
        TextButton3D(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
        ElevatedButton3D(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700, foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Supprimer'),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  try {
    await EstablishmentService.deleteService(clinicId: clinicId, serviceId: serviceId);
    if (context.mounted) _toast(context, 'Service « $serviceName » supprimé.');
  } on StateError catch (e) {
    if (context.mounted) _toast(context, e.message, error: true);
  } catch (e) {
    if (context.mounted) _toast(context, 'Erreur : $e', error: true);
  }
}

Future<void> confirmApplySuggestedServices(BuildContext context, String clinicId) async {
  final names = EstablishmentService.getDefaultServices('clinique').map((s) => '• ${s['name']}').join('\n');
  final ok = await showDialog3D<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      title: Text3D(child: Text('Liste suggérée', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
      content: Text('Les services suivants seront créés. Vous pourrez ensuite les renommer ou supprimer ceux '
          'qui ne correspondent pas à votre établissement :\n\n$names'),
      actions: [
        TextButton3D(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
        ElevatedButton3D(
          style: ElevatedButton.styleFrom(backgroundColor: _teal, foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Créer ces services'),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  try {
    await EstablishmentService.applySuggestedServices(clinicId);
    if (context.mounted) _toast(context, 'Services créés.');
  } catch (e) {
    if (context.mounted) _toast(context, 'Erreur : $e', error: true);
  }
}
