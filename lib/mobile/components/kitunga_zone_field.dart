import 'package:flutter/material.dart';

import '/noc/admin/brazzaville_zones.dart'
    show cityOfZone, kCities, zonesOfCity;

/// Ville puis quartier du commerce (point de collecte des livreurs). Le
/// quartier sert au calcul des frais de livraison ; la ville s'en déduit et
/// détermine les clients à qui le commerce est présenté en premier.
class KitungaShopZoneField extends StatefulWidget {
  const KitungaShopZoneField({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  /// Quartier choisi (null tant qu'aucun).
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool enabled;

  @override
  State<KitungaShopZoneField> createState() => _KitungaShopZoneFieldState();
}

class _KitungaShopZoneFieldState extends State<KitungaShopZoneField> {
  String? _city;

  @override
  void initState() {
    super.initState();
    _city = cityOfZone(widget.value);
  }

  @override
  void didUpdateWidget(covariant KitungaShopZoneField old) {
    super.didUpdateWidget(old);
    // Quartier fixé de l'extérieur (ex. chargement d'un profil).
    final city = cityOfZone(widget.value);
    if (city != null && city != _city) _city = city;
  }

  @override
  Widget build(BuildContext context) {
    final zones = zonesOfCity(_city);
    final current = zones.contains(widget.value) ? widget.value : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: const ValueKey('shop-city'),
          initialValue: _city,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Ville du commerce',
            prefixIcon: Icon(Icons.location_city_rounded),
          ),
          items: [
            for (final c in kCities) DropdownMenuItem(value: c, child: Text(c)),
          ],
          onChanged: widget.enabled
              ? (c) {
                  if (c == _city) return;
                  setState(() => _city = c);
                  // Le quartier appartenait à l'ancienne ville.
                  widget.onChanged(null);
                }
              : null,
        ),
        const SizedBox(height: 12.0),
        DropdownButtonFormField<String>(
          // Nouvelle liste à chaque ville : la valeur affichée suit.
          key: ValueKey('shop-zone-${_city ?? ''}'),
          initialValue: current,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Quartier du commerce',
            helperText: _city == null
                ? 'Choisissez d\'abord la ville.'
                : 'Point de collecte du livreur ; sert au calcul des frais '
                    'de livraison.',
            helperMaxLines: 2,
            prefixIcon: const Icon(Icons.storefront_rounded),
          ),
          items: [
            for (final z in zones) DropdownMenuItem(value: z, child: Text(z)),
          ],
          onChanged:
              widget.enabled && _city != null ? widget.onChanged : null,
        ),
      ],
    );
  }
}
