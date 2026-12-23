import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart' as ll;

import '/flutter_flow/flutter_flow_theme.dart';
import '/noc/admin/brazzaville_zones.dart' show cityCenter, kAllZones;
import 'kitunga_map.dart';

/// Carte de la livraison dans le panier : le commerce, la position actuelle du
/// client (elle suit ses déplacements) et le point de livraison choisi, avec
/// la distance qui les sépare.

/// Tests : remplace le GPS du téléphone.
@visibleForTesting
Stream<ll.LatLng> Function()? deliveryMapPositionOverride;

/// Tests : pas de fond de carte (pas de réseau).
@visibleForTesting
bool deliveryMapTestMode = false;

const _red = Color(0xFFE51A1A);
const _blue = Color(0xFF1A73E8);
const _green = Color(0xFF17A35B);

/// Distance à vol d'oiseau en km.
double straightKm(ll.LatLng a, ll.LatLng b) =>
    const ll.Distance().as(ll.LengthUnit.Meter, a, b) / 1000;

String _km(double v) => v < 1
    ? '${(v * 1000).round()} m'
    : '${v.toStringAsFixed(1).replaceAll('.', ',')} km';

class KitungaDeliveryMap extends StatefulWidget {
  const KitungaDeliveryMap({
    super.key,
    required this.shopName,
    this.shopPoint,
    this.shopZone,
    this.deliveryPoint,
    this.deliveryZone,
    this.routeKm,
  });

  final String shopName;

  /// Position exacte du commerce, sinon le centre de son quartier.
  final ll.LatLng? shopPoint;
  final String? shopZone;

  /// Point de livraison enregistré par le client (position exacte).
  final Map<String, double>? deliveryPoint;
  final String? deliveryZone;

  /// Distance par la route calculée par le serveur.
  final double? routeKm;

  @override
  State<KitungaDeliveryMap> createState() => _KitungaDeliveryMapState();
}

class _KitungaDeliveryMapState extends State<KitungaDeliveryMap> {
  StreamSubscription<ll.LatLng>? _sub;
  ll.LatLng? _me;
  String? _note;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      Stream<ll.LatLng> stream;
      if (deliveryMapPositionOverride != null) {
        stream = deliveryMapPositionOverride!();
      } else {
        if (!await Geolocator.isLocationServiceEnabled()) {
          _setNote('Activez la localisation pour voir votre position.');
          return;
        }
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) {
          perm = await Geolocator.requestPermission();
        }
        if (perm == LocationPermission.denied ||
            perm == LocationPermission.deniedForever) {
          _setNote('Autorisez la localisation pour voir votre position.');
          return;
        }
        stream = Geolocator.getPositionStream(
                locationSettings: const LocationSettings(
                    accuracy: LocationAccuracy.high, distanceFilter: 8))
            .map((p) => ll.LatLng(p.latitude, p.longitude));
      }
      _sub = stream.listen((p) {
        if (mounted) setState(() => _me = p);
      }, onError: (_) => _setNote('Position introuvable pour le moment.'));
    } catch (_) {
      _setNote('Position introuvable pour le moment.');
    }
  }

  void _setNote(String n) {
    if (mounted) setState(() => _note = n);
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final shop = widget.shopPoint ?? kAllZones[widget.shopZone ?? ''];
    final dp = widget.deliveryPoint;
    final delivery = dp != null
        ? ll.LatLng(dp['lat']!, dp['lng']!)
        : kAllZones[widget.deliveryZone ?? ''];
    final exactDelivery = dp != null;
    // Le trajet part de la position actuelle du client, sinon du point choisi.
    final from = _me ?? delivery;
    final points = [
      if (shop != null) shop,
      if (_me != null) _me!,
      if (delivery != null) delivery
    ];
    if (points.isEmpty) return const SizedBox.shrink();
    final km = shop != null && from != null ? straightKm(from, shop) : null;
    final label = km == null
        ? null
        : '${_me != null ? 'Vous êtes' : 'Le point choisi est'} à '
            '${_km(km)} de ${widget.shopName.isEmpty ? 'le commerce' : widget.shopName}'
            ' (à vol d\'oiseau)'
            '${widget.routeKm != null ? ' · route ${_km(widget.routeKm!)}' : ''}';
    final Widget map = deliveryMapTestMode
        ? Container(color: theme.alternate)
        : KitungaMapView(
            follow: true,
            fitPoints: points,
            initialCenter: shop ?? delivery ?? cityCenter(null),
            initialZoom: 13,
            lines: [
              if (shop != null && from != null)
                KitungaMapLine(
                    points: [from, shop],
                    color: _red.withValues(alpha: 0.6),
                    width: 3,
                    dashed: true),
            ],
            markers: [
              if (shop != null)
                KitungaMapMarker(
                    id: 'shop',
                    point: shop,
                    icon: Icons.storefront_rounded,
                    color: _red),
              if (delivery != null)
                KitungaMapMarker(
                    id: 'delivery',
                    point: delivery,
                    icon: Icons.location_on_rounded,
                    color: exactDelivery ? _green : Colors.grey),
              if (_me != null)
                KitungaMapMarker(
                    id: 'me',
                    point: _me!,
                    icon: Icons.person_rounded,
                    color: _blue,
                    round: true),
            ],
          );
    return Column(
      key: const ValueKey('delivery-map'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(height: 230, child: map),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 14, runSpacing: 4, children: [
          if (shop != null)
            _legend(Icons.storefront_rounded, _red,
                widget.shopName.isEmpty ? 'Commerce' : widget.shopName),
          _legend(Icons.person_rounded, _blue, 'Vous (en direct)'),
          if (delivery != null)
            _legend(
                Icons.location_on_rounded,
                exactDelivery ? _green : Colors.grey,
                exactDelivery ? 'Point de livraison' : 'Centre du quartier'),
        ]),
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(label,
                key: const ValueKey('delivery-map-distance'),
                style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: theme.primaryText)),
          ),
        if (_me == null && _note != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(_note!,
                style: GoogleFonts.poppins(
                    fontSize: 12, color: theme.secondaryText)),
          ),
      ],
    );
  }

  Widget _legend(IconData icon, Color color, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(text, style: GoogleFonts.poppins(fontSize: 11.5)),
        ],
      );
}
