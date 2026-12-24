import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../shared/app_page.dart';
import 'old_showcase.dart';

/// The way to the pages about single features.
class LabPage extends StatelessWidget {
  const LabPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return AppPage(
      title: strings.lab,
      children: [
        Text(strings.labIntro),
        Card.filled(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: const Icon(Icons.history),
            title: Text(strings.oldShowcase),
            subtitle: Text(strings.oldShowcaseText),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => const OldShowcase(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
