import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:autoride/features/trip_detection/presentation/widgets/trip_map_view.dart';

import '../../../../helpers/widget/pump_app.dart';

// ===========================================================================
// The OSM tile usage policy requires a visible credit on every map, so the
// attribution is asserted here rather than left to a visual check. Tiles are
// network resources the test binding refuses; flutter_map reports that through
// `errorTileCallback` instead of throwing, so nothing else has to be faked.
// ===========================================================================

void main() {
  testWidgets('shows the OpenStreetMap attribution on the live map', (
    tester,
  ) async {
    final controller = MapController();
    addTearDown(controller.dispose);

    await pumpAppWidget(
      tester,
      SizedBox(
        height: 400,
        child: TripMapView(
          controller: controller,
          routePoints: const [],
          followLocation: false,
        ),
      ),
    );

    final credit = find.text('© OpenStreetMap contributors');
    expect(credit, findsOneWidget);

    // The credit has to link back to the OSM copyright page; the tap itself
    // hands off to the browser, which a widget test cannot follow.
    final link = tester.widget<GestureDetector>(
      find.ancestor(of: credit, matching: find.byType(GestureDetector)).first,
    );
    expect(link.onTap, isNotNull);

    // It minimizes on its own, and the info button brings it back.
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(credit, findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(ExpandableAttributionLayer),
        matching: find.byType(GestureDetector),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(credit, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
