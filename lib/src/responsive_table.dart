import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'card_button.dart';
import 'responsive_data.dart';
import 'responsive_extensions.dart';
import 'scalify_provider.dart';
import 'show_focused.dart';

/// Rows with columns: a table on large windows, and a card for each row on small ones.
///
/// ```dart
/// ResponsiveTable(
///   columns: const ['Name', 'Price', 'Status', 'Date'],
///   rows: [for (final p in products) [p.name, p.price, p.status, p.date]],
///   hiddenColumnsOnMobile: const [3],
///   onRowTap: (index, row) => open(products[index]),
/// )
/// ```
///
/// ## Size
///
/// Cards and a table take the whole width of their space. A table that needs less starts where a
/// line of text starts, so on the right in Arabic.
///
/// Where its height is limited, like in the body of a page, in an [Expanded] or a [SizedBox],
/// it scrolls by itself. Where it isn't, like inside another scroll view, it is as high as its
/// rows, and the other one scrolls.
///
/// A dialog asks its content how wide it is, and a list of cards can't answer that. So there,
/// put it into a [SizedBox] with a width.
///
/// ## Many rows
///
/// Cards are built when they get near the visible part, as long as the height is limited.
/// Inside another scroll view all of them are built at once, and a table always builds all its
/// rows, because the widest cell decides about the width of a column. So for thousands of rows,
/// show them in pages.
///
/// ## Uneven rows
///
/// A row with too few values has empty cells at its end. One with too many is an error in debug
/// builds. In release builds the values too many are left out.
///
/// It needs a [ScalifyProvider] above it and follows the nearest one, and a `MaterialApp`. When
/// the window changes between cards and a table, it starts at the first row again.
class ResponsiveTable extends StatelessWidget {
  /// The names of the columns.
  final List<String> columns;

  /// The rows, each with one value for each of the [columns]. A value is shown as the text that
  /// its `toString` returns, and null as an empty text.
  final List<List<dynamic>> rows;

  /// Builds the card of a row. If null, a card shows the first value as its title and the others
  /// below it, each beside the name of its column.
  ///
  /// It gets the values and the names of the columns that cards show, so without those of
  /// [hiddenColumnsOnMobile]. Both lists have the same length. The value of a missing cell is
  /// null.
  final Widget Function(
    BuildContext context,
    List<dynamic> row,
    List<String> headers,
  )?
  mobileCardBuilder;

  /// The columns that cards leave out. The first one is 0.
  final List<int>? hiddenColumnsOnMobile;

  /// Called with the number of a row and its values when it is tapped, or chosen with the
  /// keyboard or a screen reader. If null, rows are no buttons.
  final void Function(int index, List<dynamic> row)? onRowTap;

  /// The largest class of windows that shows cards. The default is [ScreenType.mobile], so there
  /// is a table from [ScreenType.tablet] on.
  final ScreenType tableBreakpoint;

  /// Whether an arrow shows which column is sorted, and in which direction. A screen reader says
  /// it too then. The arrow needs [onSort] as well. Without that, a table has no arrow, and cards
  /// don't show how they are sorted.
  final bool showSortIndicator;

  /// The column that the [rows] are sorted by. The first one is 0.
  ///
  /// This widget sorts nothing itself. It tells [onSort] what the user wants.
  final int? sortColumnIndex;

  /// Whether the [rows] are sorted from the smallest value to the largest one.
  final bool sortAscending;

  /// Called when the user wants the rows sorted by a column. Choosing the sorted column again
  /// turns the direction around.
  ///
  /// A table is sorted with the names of its columns. Cards have chips above the first card, one
  /// for each column that isn't in [hiddenColumnsOnMobile].
  final void Function(int columnIndex, bool ascending)? onSort;

  /// What a screen reader says after the name of the sorted column. The default is English,
  /// `ascending` or `descending`, so an app in another language needs its own words here.
  final String Function(bool ascending) sortSemanticLabel;

  /// Stands above the table and scrolls away with it. Cards don't show it.
  final Widget? tableHeading;

  /// The space around all cards, in logical pixels. The default is 8 on each side.
  final EdgeInsetsGeometry cardListPadding;

  /// The space between two cards, in the size of the design. It is scaled like `context.s()`.
  final double cardSpacing;

  /// Whether a table that is wider than its space can be scrolled sideways. If not, its columns
  /// get narrower and the text in them wraps. The name of a column then can take one line more
  /// than it has, and what is left out has dots. No word is broken, so if the longest words
  /// don't fit beside each other, the last columns are cut off.
  final bool horizontalScroll;

  /// The decoration of the table. Cards don't use it.
  final Decoration? tableDecoration;

  /// Whether the list of cards is only as high as its cards, up to the height that the parent
  /// allows. If false, it always fills that height.
  ///
  /// This makes no difference where the parent demands a height, and where it has no limit.
  final bool cardShrinkWrap;

  /// How the list of cards reacts to scrolling, like [ScrollView.physics].
  ///
  /// If null, it scrolls like the platform does where its height is limited. Where it isn't, or
  /// where all cards fit, it leaves scrolling to the scroll view around it. To pull only a few
  /// cards down in a [RefreshIndicator], use [AlwaysScrollableScrollPhysics]. A table doesn't
  /// use this. If all its rows fit, it can't be pulled down.
  final ScrollPhysics? cardPhysics;

  /// Creates a [ResponsiveTable].
  const ResponsiveTable({
    super.key,
    required this.columns,
    required this.rows,
    this.mobileCardBuilder,
    this.hiddenColumnsOnMobile,
    this.onRowTap,
    this.tableBreakpoint = ScreenType.mobile,
    this.showSortIndicator = false,
    this.sortColumnIndex,
    this.sortAscending = true,
    this.onSort,
    this.sortSemanticLabel = _inEnglish,
    this.tableHeading,
    this.cardListPadding = const EdgeInsets.all(8),
    this.cardSpacing = 8.0,
    this.horizontalScroll = true,
    this.tableDecoration,
    this.cardShrinkWrap = true,
    this.cardPhysics,
  });

  static String _inEnglish(bool ascending) =>
      ascending ? 'ascending' : 'descending';

  @override
  Widget build(BuildContext context) {
    assert(_debugCheckRows());
    final type = ScalifyProvider.of(
      context,
      aspect: ScalifyAspect.type,
    ).screenType;
    return ShowFocused(
      child: type.index <= tableBreakpoint.index ? _Cards(this) : _Table(this),
    );
  }

  bool _debugCheckRows() {
    for (final (index, row) in rows.indexed) {
      if (row.length > columns.length) {
        throw FlutterError(
          'Row $index of this ResponsiveTable has ${row.length} cells, but there are only '
          '${columns.length} columns: $row',
        );
      }
    }
    return true;
  }

  /// The value of a cell, or null if the row is too short.
  Object? _valueAt(int row, int column) =>
      column < rows[row].length ? rows[row][column] as Object? : null;

  bool _isSorted(int column) => showSortIndicator && column == sortColumnIndex;

  /// The name of a column, and how it is sorted.
  Text _headerText(int column, {required TextStyle style, int maxLines = 1}) =>
      Text(
        maxLines > 1 ? columns[column] : columns[column].replaceAll('\n', ' '),
        style: style,
        maxLines: maxLines,
        softWrap: maxLines > 1,
        overflow: TextOverflow.ellipsis,
        semanticsLabel: _isSorted(column)
            ? '${columns[column]}, ${sortSemanticLabel(sortAscending)}'
            : null,
      );

  void _sortBy(int column) =>
      onSort!(column, column != sortColumnIndex || !sortAscending);
}

String _textOf(Object? value) => value?.toString() ?? '';

/// All rows as one table of Flutter.
class _Table extends StatefulWidget {
  const _Table(this.table);

  final ResponsiveTable table;

  @override
  State<_Table> createState() => _TableState();
}

class _TableState extends State<_Table> {
  /// Moves the columns. It keeps nothing for later: with a [PageStorageKey] around the table,
  /// Flutter would mix this up with how far the rows are scrolled.
  final _sideways = ScrollController(keepScrollOffset: false);

  @override
  void dispose() {
    _sideways.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final table = widget.table;
    final heading = table.tableHeading;

    // Its own layer, so that scrolling only moves the table and paints no row again.
    Widget content = RepaintBoundary(child: _buildTable(context));
    if (table.horizontalScroll) {
      // A narrow table starts where a line of text does. The scroll view around it still has
      // the whole width, so its bar is at the edge, and a mouse wheel works beside the table.
      content = Align(
        alignment: AlignmentDirectional.topStart,
        heightFactor: 1,
        child: SingleChildScrollView(
          controller: _sideways,
          scrollDirection: Axis.horizontal,
          child: content,
        ),
      );
    }
    if (heading != null) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [heading, content],
      );
    }
    // Without a limit for the height, this is as high as the table and has nothing to scroll.
    content = SingleChildScrollView(child: content);

    return switch (Theme.of(context).platform) {
      // A mouse can't drag the columns, so it needs a bar that is always there. At the end of
      // all rows, where the scroll view for the columns ends, it would be hard to find.
      TargetPlatform.linux ||
      TargetPlatform.macOS ||
      TargetPlatform.windows when table.horizontalScroll => Scrollbar(
        controller: _sideways,
        thumbVisibility: true,
        // Only the columns, and nothing that scrolls in the heading.
        notificationPredicate: (notification) =>
            notification.context
                ?.findAncestorWidgetOfExactType<Scrollable>()
                ?.controller ==
            _sideways,
        child: content,
      ),
      _ => content,
    };
  }

  Widget _buildTable(BuildContext context) {
    final table = widget.table;
    final ResponsiveTable(:columns, :rows, :onRowTap) = table;
    // Flutter's table needs at least one.
    if (columns.isEmpty) return const SizedBox.shrink();

    final fontSize = context.fz(13);
    final style = TextStyle(fontSize: fontSize);
    final theme = DataTableTheme.of(context);
    // Where nobody can scroll sideways, a long name gets one line more.
    final headerLines =
        columns.fold(
          1,
          (lines, name) => math.max(lines, '\n'.allMatches(name).length + 1),
        ) +
        (table.horizontalScroll ? 0 : 1);
    final headerTextHeight =
        MediaQuery.textScalerOf(context).scale(fontSize) * 1.5 * headerLines;

    return DataTable(
      headingRowColor: WidgetStatePropertyAll(
        Theme.of(context).colorScheme.surfaceContainerHighest.withAlpha(80),
      ),
      decoration: table.tableDecoration,
      // Flutter's own heights, but higher where the text needs that. Otherwise large text
      // would be cut off.
      headingRowHeight: math.max(
        theme.headingRowHeight ?? 56,
        headerTextHeight,
      ),
      dataRowMaxHeight: theme.dataRowMaxHeight ?? double.infinity,
      sortColumnIndex: table.showSortIndicator ? table.sortColumnIndex : null,
      sortAscending: table.sortAscending,
      showCheckboxColumn: false,
      columns: [
        for (var column = 0; column < columns.length; column++)
          DataColumn(
            label: Flexible(
              child: table._headerText(
                column,
                style: style.copyWith(fontWeight: FontWeight.bold),
                maxLines: headerLines,
              ),
            ),
            // Flutter only knows the direction of a column with an arrow.
            onSort: table.onSort == null
                ? null
                : (column, ascending) => table._sortBy(column),
          ),
      ],
      rows: [
        for (var row = 0; row < rows.length; row++)
          DataRow(
            onSelectChanged: onRowTap == null
                ? null
                : (_) => onRowTap(row, rows[row]),
            cells: [
              for (var column = 0; column < columns.length; column++)
                DataCell(_cell(row, column, style)),
            ],
          ),
      ],
    );
  }

  Widget _cell(int row, int column, TextStyle style) {
    final ResponsiveTable(:columns, :onRowTap) = widget.table;
    final text = _textOf(widget.table._valueAt(row, column));
    return Text(
      text,
      style: style,
      // Flutter makes every cell of a tappable row a button. One without a text needs a name.
      semanticsLabel: onRowTap != null && text.isEmpty ? columns[column] : null,
    );
  }
}

/// Each row as a card of its own.
class _Cards extends StatelessWidget {
  const _Cards(this.table);

  final ResponsiveTable table;

  @override
  Widget build(BuildContext context) {
    final gap = SizedBox(height: context.s(table.cardSpacing));
    // A keyboard that opens changes the height in every frame. With the same list as before,
    // no card is built for that.
    final lists = <(bool, bool), Widget>{};
    return LayoutBuilder(
      builder: (context, constraints) {
        final hasLimit = constraints.hasBoundedHeight;
        // A list with a free height has to find out how high its cards are. As long as there is
        // a limit, it still only builds those in the visible part.
        final shrinkWrap =
            !hasLimit || table.cardShrinkWrap && !constraints.hasTightHeight;
        return lists[(hasLimit, shrinkWrap)] ??= _buildList(
          gap,
          hasLimit: hasLimit,
          shrinkWrap: shrinkWrap,
        );
      },
    );
  }

  Widget _buildList(
    Widget gap, {
    required bool hasLimit,
    required bool shrinkWrap,
  }) {
    final hidden = table.hiddenColumnsOnMobile;
    final columns = [
      for (var column = 0; column < table.columns.length; column++)
        if (hidden == null || !hidden.contains(column)) column,
    ];
    // One more item at the top, if there is something to choose.
    final chips = table.onSort == null || columns.isEmpty ? 0 : 1;

    return ListView.separated(
      padding: table.cardListPadding,
      shrinkWrap: shrinkWrap,
      physics:
          table.cardPhysics ??
          // Unlike any other list, it doesn't hold on to a finger if there is nothing to scroll.
          (hasLimit
              ? const ScrollPhysics()
              : const NeverScrollableScrollPhysics()),
      itemCount: table.rows.length + chips,
      separatorBuilder: (context, index) => gap,
      itemBuilder: (context, index) => index < chips
          ? _SortChips(table: table, columns: columns)
          : _CardOfRow(table: table, row: index - chips, columns: columns),
    );
  }
}

/// The card of one row. It has a context of its own, so what a card looks up with it builds
/// only this card again when it changes.
class _CardOfRow extends StatelessWidget {
  const _CardOfRow({
    required this.table,
    required this.row,
    required this.columns,
  });

  final ResponsiveTable table;
  final int row;

  /// The columns that are shown.
  final List<int> columns;

  @override
  Widget build(BuildContext context) {
    final ResponsiveTable(:mobileCardBuilder, :onRowTap) = table;
    final headers = [for (final column in columns) table.columns[column]];
    final values = [for (final column in columns) table._valueAt(row, column)];
    final onTap = onRowTap == null
        ? null
        : () => onRowTap(row, table.rows[row]);

    if (mobileCardBuilder == null) {
      return _DefaultCard(headers: headers, values: values, onTap: onTap);
    }
    final card = mobileCardBuilder(context, values, headers);
    if (onTap == null) return card;
    return CardButton(
      onTap: onTap,
      label: values
          .map(_textOf)
          .firstWhere(
            (text) => text.isNotEmpty,
            orElse: () => headers.isEmpty ? '' : headers.first,
          ),
      focusBorder: Border.all(
        color: Theme.of(context).colorScheme.primary,
        width: 2,
      ),
      child: card,
    );
  }
}

/// The names of the columns above the cards. They do what the names above a table do.
class _SortChips extends StatelessWidget {
  const _SortChips({required this.table, required this.columns});

  final ResponsiveTable table;
  final List<int> columns;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: context.fz(13));
    return Material(
      type: MaterialType.transparency,
      child: Wrap(
        spacing: context.s(8),
        runSpacing: context.s(4),
        children: [
          for (final column in columns)
            ChoiceChip(
              label: table._headerText(column, style: style),
              avatar: table._isSorted(column)
                  ? Icon(
                      table.sortAscending
                          ? Icons.arrow_upward
                          : Icons.arrow_downward,
                    )
                  : null,
              showCheckmark: false,
              selected: table._isSorted(column),
              onSelected: (_) => table._sortBy(column),
              // 48 pixels for a finger, also where the theme wants smaller controls.
              materialTapTargetSize: MaterialTapTargetSize.padded,
              visualDensity: VisualDensity.standard,
            ),
        ],
      ),
    );
  }
}

/// The card of a row without a [ResponsiveTable.mobileCardBuilder].
class _DefaultCard extends StatelessWidget {
  const _DefaultCard({
    required this.headers,
    required this.values,
    required this.onTap,
  });

  final List<String> headers;
  final List<Object?> values;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = context.br(12);
    final headerStyle = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontSize: context.fz(12),
    );
    final valueStyle = TextStyle(fontSize: context.fz(13));

    return Card(
      elevation: 1,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          borderRadius: borderRadius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: onTap == null ? 0 : CardButton.minHeight,
            ),
            child: Padding(
              padding: context.p(14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (values.isNotEmpty)
                    Text(
                      _textOf(values.first),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: context.fz(15),
                      ),
                    ),
                  for (var i = 1; i < values.length; i++)
                    Padding(
                      padding: EdgeInsets.only(top: context.s(i == 1 ? 8 : 4)),
                      // On both sides of one line. If that is too narrow, one below the other.
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: context.s(8),
                        children: [
                          Text(headers[i], style: headerStyle),
                          Text(_textOf(values[i]), style: valueStyle),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
