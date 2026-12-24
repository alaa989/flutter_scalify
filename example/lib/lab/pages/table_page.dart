import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../app/strings.dart';
import '../../features/shop/sample_data.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const tableFeature = LabFeature(
  title: LocalText(en: 'Table or cards', ar: 'جدول أو بطاقات'),
  names: ['ResponsiveTable'],
  icon: Icons.table_chart_outlined,
  page: TablePage(),
);

class TablePage extends StatefulWidget {
  const TablePage({super.key});

  @override
  State<TablePage> createState() => _TablePageState();
}

class _TablePageState extends State<TablePage> {
  bool _scrollsSideways = true;
  int _sortedBy = 0;
  bool _isAscending = true;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final prints = samplePrints.sublist(0, 4)
      ..sort((a, b) {
        final result = switch (_sortedBy) {
          0 => a.name.of(context).compareTo(b.name.of(context)),
          1 => a.price.compareTo(b.price),
          _ => a.stock.compareTo(b.stock),
        };
        return _isAscending ? result : -result;
      });
    return LabFrame(
      feature: tableFeature,
      lookFor: const LocalText(
        en:
            'On `mobile` there are cards without the last column, with a chip for each column to '
            'sort by. From `tablet` on, it is a table, which always takes the whole width. One row '
            'has no last value: its cell stays empty. Without `horizontalScroll`, the columns get '
            'narrower instead. The orders of this app show the same with 200 rows.',
        ar:
            'في `mobile` تظهر بطاقات بدون العمود الأخير، ولكل عمود زر للترتيب. وابتداءً من `tablet` '
            'يظهر جدول يأخذ العرض كله دائمًا. في أحد الصفوف لا توجد قيمة أخيرة، فتبقى خليته فارغة. '
            'بدون `horizontalScroll` تضيق الأعمدة بدلًا من التمرير. وتعرض طلبات هذا التطبيق الشيء '
            'نفسه مع 200 صف.',
      ),
      demo: ClassPane(
        child: ResponsiveTable(
          columns: [strings.nameLabel, strings.price, strings.inStock],
          rows: [
            for (final print in prints)
              [
                print.name.of(context),
                strings.money(print.price),
                if (print.stock != 3) print.stock,
              ],
          ],
          hiddenColumnsOnMobile: const [2],
          horizontalScroll: _scrollsSideways,
          showSortIndicator: true,
          sortColumnIndex: _sortedBy,
          sortAscending: _isAscending,
          sortSemanticLabel: (isAscending) =>
              isAscending ? strings.ascending : strings.descending,
          onSort: (column, isAscending) => setState(() {
            _sortedBy = column;
            _isAscending = isAscending;
          }),
        ),
      ),
      controls: [
        SwitchLine(
          name: 'horizontalScroll',
          value: _scrollsSideways,
          onChanged: (isOn) => setState(() => _scrollsSideways = isOn),
        ),
      ],
      code:
          'ResponsiveTable(\n  columns: columns,\n  rows: rows,\n'
          '  hiddenColumnsOnMobile: const [2],\n'
          '  horizontalScroll: $_scrollsSideways,\n'
          '  showSortIndicator: true,\n  sortColumnIndex: $_sortedBy,\n'
          '  sortAscending: $_isAscending,\n'
          '  onSort: (column, isAscending) => sort(column, isAscending),\n)',
    );
  }
}
