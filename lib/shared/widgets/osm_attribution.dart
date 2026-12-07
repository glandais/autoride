import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

import 'package:autoride/core/constants/app_constants.dart';
import 'package:autoride/core/utils/legal_links.dart';

/// The OpenStreetMap credit every map has to carry, linked to the OSM
/// copyright page.
///
/// Shown expanded when the map opens, then minimized to an info button that
/// brings it back.
class OsmAttribution extends StatelessWidget {
  const OsmAttribution({super.key});

  @override
  Widget build(BuildContext context) {
    return ExpandableAttributionLayer(
      alignment: Alignment.bottomLeft,
      initialExpansionDuration: const Duration(seconds: 5),
      expandedBuilder: (context) => GestureDetector(
        onTap: () => openLegalUrl(context, AppConstants.osmCopyrightUrl),
        child: Text(
          '© OpenStreetMap contributors',
          style: TextStyle(
            decoration: TextDecoration.underline,
            decorationColor: DefaultTextStyle.of(context).style.color,
          ),
        ),
      ),
    );
  }
}
