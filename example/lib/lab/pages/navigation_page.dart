import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../app/strings.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const navigationFeature = LabFeature(
  title: LocalText(en: 'Navigation', ar: 'التنقل'),
  names: ['ResponsiveNavigation', 'NavDestination'],
  icon: Icons.menu_open,
  page: NavigationPage(),
);

class NavigationPage extends StatefulWidget {
  const NavigationPage({super.key});

  @override
  State<NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends State<NavigationPage> {
  int _selected = 0;
  bool _isExtended = false;
  bool _hasRail = true;
  bool _hasSidebar = true;
  int _elevation = 0;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return LabFrame(
      feature: navigationFeature,
      lookFor: const LocalText(
        en:
            'A bar on `mobile`, a rail from `tablet` on, and a sidebar on `largeDesktop`, '
            'unless `railFrom` or `sidebarFrom` is null. What you type stays through all of them. The whole app stands '
            'in such a navigation, so resizing the window shows the same in real size.',
        ar:
            'شريط سفلي في `mobile`، وشريط جانبي ضيق ابتداءً من `tablet`، وقائمة جانبية في '
            '`largeDesktop` ما لم يكن `railFrom` أو `sidebarFrom` فارغًا. ويبقى ما تكتبه في كل الحالات. التطبيق كله داخل '
            'تنقل كهذا، فتغيير حجم النافذة يُظهر الشيء نفسه بالحجم الحقيقي.',
      ),
      demo: ClassPane(
        height: 300,
        child: ResponsiveNavigation(
          selectedIndex: _selected,
          onChanged: (index) => setState(() => _selected = index),
          railExtended: _isExtended,
          railFrom: _hasRail ? ScreenType.tablet : null,
          sidebarFrom: _hasSidebar ? ScreenType.largeDesktop : null,
          drawerWidth: 170,
          elevation: _elevation.toDouble(),
          destinations: [
            NavDestination(icon: Icons.home_outlined, label: strings.dashboard),
            NavDestination(
              icon: Icons.receipt_long_outlined,
              label: strings.orders,
              badge: 9,
            ),
            NavDestination(icon: Icons.science_outlined, label: strings.lab),
          ],
          body: Padding(
            padding: const EdgeInsets.all(8),
            child: SingleChildScrollView(
              child: TextField(
                decoration: InputDecoration(labelText: strings.noteLabel),
              ),
            ),
          ),
        ),
      ),
      controls: [
        SwitchLine(
          name: 'railFrom: tablet',
          value: _hasRail,
          onChanged: (isOn) => setState(() => _hasRail = isOn),
        ),
        SwitchLine(
          name: 'sidebarFrom: largeDesktop',
          value: _hasSidebar,
          onChanged: (isOn) => setState(() => _hasSidebar = isOn),
        ),
        SwitchLine(
          name: 'railExtended',
          value: _isExtended,
          onChanged: (isOn) => setState(() => _isExtended = isOn),
        ),
        ValueSlider(
          name: 'elevation',
          value: _elevation.toDouble(),
          min: 0,
          max: 12,
          step: 1,
          onChanged: (value) => setState(() => _elevation = value.round()),
        ),
      ],
      code:
          'ResponsiveNavigation(\n  selectedIndex: $_selected,\n'
          '  onChanged: (index) => setState(() => _selected = index),\n'
          '  railExtended: $_isExtended,\n'
          '  railFrom: ${_hasRail ? 'ScreenType.tablet' : 'null'},\n'
          '  sidebarFrom: ${_hasSidebar ? 'ScreenType.largeDesktop' : 'null'},\n'
          '  drawerWidth: 170,\n  elevation: $_elevation,\n'
          '  destinations: destinations,\n  body: body,\n)',
    );
  }
}
