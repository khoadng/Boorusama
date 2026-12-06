// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import 'package:boorusama/core/home/src/controllers/home_page_controller.dart';
import 'package:boorusama/core/home/src/pages/home_page_scaffold.dart';
import 'package:boorusama/core/home/src/types/home_destination.dart';
import 'package:boorusama/core/home/src/widgets/core_home_destinations.dart';

HomeDestination _destination(String id) => HomeDestination(
  id: id,
  icon: KurumiIcons.explore,
  label: (_) => id,
  page: (_) => _CounterPage(id),
  open: (_, _) {},
);

void main() {
  testWidgets(
    'hiding an earlier destination keeps the selected one on its own page '
    'with its state',
    (tester) async {
      final controller = HomePageController(
        scaffoldKey: GlobalKey<ScaffoldState>(),
      )..goToDestination('favorites');
      addTearDown(controller.dispose);

      Future<void> pump(List<HomeDestination> destinations) =>
          tester.pumpWidget(
            ProviderScope(
              overrides: [
                homeLibraryDestinationsProvider.overrideWithValue(const []),
              ],
              child: MaterialApp(
                home: InheritedHomePageController(
                  controller: controller,
                  child: HomeContent(destinations: destinations),
                ),
              ),
            ),
          );

      await pump([
        _destination('profile'),
        _destination('favorites'),
        _destination('favorite_groups'),
      ]);
      await tester.tap(find.text('favorites: 0'));
      await tester.pump();

      await pump([
        _destination('favorites'),
        _destination('favorite_groups'),
      ]);

      expect(find.text('favorites: 1'), findsOneWidget);
    },
  );
}

class _CounterPage extends StatefulWidget {
  const _CounterPage(this.id);

  final String id;

  @override
  State<_CounterPage> createState() => _CounterPageState();
}

class _CounterPageState extends State<_CounterPage> {
  var _taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => _taps++),
    child: Text('${widget.id}: $_taps'),
  );
}
