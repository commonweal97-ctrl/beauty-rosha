import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:beauty_rosha/widgets/search_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../helpers/pump_app.dart';

class _SpySearch extends SearchProvider {
  _SpySearch() : super(autoLoad: false);

  String lastChanged = '';
  String lastSearched = '';
  String _query = '';
  int changedCalls = 0;
  int searchCalls = 0;
  int resetCalls = 0;

  @override
  String get query => _query;

  @override
  void onSearchChanged(String value) {
    changedCalls++;
    lastChanged = value;
    _query = value;
    // НЕ зовём super.onSearchChanged — он дёргает сеть (SearchService.suggestions)
    notifyListeners();
  }

  @override
  Future<void> performSearch(String query) async {
    searchCalls++;
    lastSearched = query;
  }

  @override
  void resetResults() {
    resetCalls++;
  }
}

Widget _wrap(
  _SpySearch search, {
  bool showCancel = false,
  VoidCallback? onFocus,
  VoidCallback? onCancel,
}) => ChangeNotifierProvider<SearchProvider>.value(
  value: search,
  child: pumpApp(
    Scaffold(
      body: SizedBox(
        width: 400,
        child: AppSearchBar(
          showCancel: showCancel,
          onFocus: onFocus,
          onCancel: onCancel,
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('рендер: hint + иконка поиска', (tester) async {
    final search = _SpySearch();
    await tester.pumpWidget(_wrap(search));
    await tester.pump();

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Поиск по товарам...'), findsOneWidget);
    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(find.text('Отменить'), findsNothing);
  });

  testWidgets('showCancel=true -> кнопка Отменить', (tester) async {
    final search = _SpySearch();
    await tester.pumpWidget(_wrap(search, showCancel: true));
    await tester.pump();

    expect(find.text('Отменить'), findsOneWidget);
  });

  testWidgets('ввод текста -> onSearchChanged', (tester) async {
    final search = _SpySearch();
    await tester.pumpWidget(_wrap(search));
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'гель');
    await tester.pump();

    expect(search.lastChanged, 'гель');
    expect(search.changedCalls, greaterThan(0));
  });

  testWidgets('submit -> performSearch + unfocus', (tester) async {
    final search = _SpySearch();
    await tester.pumpWidget(_wrap(search));
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'топ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(search.lastSearched, 'топ');
    expect(search.searchCalls, 1);
  });

  testWidgets('фокус -> onFocus + resetResults', (tester) async {
    final search = _SpySearch();
    var focused = 0;
    await tester.pumpWidget(_wrap(search, onFocus: () => focused++));
    await tester.pump();

    await tester.tap(find.byType(TextField));
    await tester.pump();

    expect(focused, 1);
    expect(search.resetCalls, greaterThan(0));
  });

  testWidgets('clear (close) -> onSearchChanged("")', (tester) async {
    final search = _SpySearch();
    await tester.pumpWidget(_wrap(search));
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump();
    expect(find.byIcon(Icons.close), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();

    expect(search.lastChanged, '');
  });

  testWidgets('showCancel тап -> onCancel', (tester) async {
    final search = _SpySearch();
    var cancelled = 0;
    await tester.pumpWidget(
      _wrap(search, showCancel: true, onCancel: () => cancelled++),
    );
    await tester.pump();

    await tester.tap(find.text('Отменить'));
    await tester.pump();

    expect(cancelled, 1);
  });
}
