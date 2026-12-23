import 'package:flutter/material.dart';

import '/flutter_flow/nav/kitunga_web_frame.dart';

/// Liste d'éléments de l'accueil : défilement horizontal sur téléphone,
/// grille qui passe à la ligne sur ordinateur (au plus [maxWide] éléments ;
/// « Voir plus » donne accès au reste). [center] centre la grille (par défaut sur ordinateur).
Widget kitungaHList(
  BuildContext context, {
  required double height,
  required int count,
  required double gap,
  required IndexedWidgetBuilder itemBuilder,
  double horizontalPadding = 20.0,
  int maxWide = 12,
  bool center = true,
}) {
  if (kitungaWide(context)) {
    final n = count < maxWide ? count : maxWide;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      // Pleine largeur : sans cela la grille se réduit à son contenu et ne se
      // centre pas.
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: center ? WrapAlignment.center : WrapAlignment.start,
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < n; i++)
              SizedBox(height: height, child: itemBuilder(context, i)),
          ],
        ),
      ),
    );
  }
  return SizedBox(
    height: height,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      itemCount: count,
      separatorBuilder: (_, __) => SizedBox(width: gap),
      itemBuilder: itemBuilder,
    ),
  );
}
