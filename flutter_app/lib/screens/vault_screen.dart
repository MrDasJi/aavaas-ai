import 'package:flutter/material.dart';
import '../engines/cost_engine.dart';
import '../engines/naksha_engine.dart';
import '../i18n/translations.dart';
import '../models/house_models.dart';
import '../painters/naksha_painter.dart';
import '../theme/app_themes.dart';

class VaultScreen extends StatelessWidget {
  const VaultScreen({
    super.key,
    required this.vault,
    required this.lang,
    required this.isDark,
    required this.onOpen,
    required this.onDelete,
  });

  final List<SavedPlanEntry> vault;
  final String lang;
  final bool isDark;
  final ValueChanged<SavedPlanEntry> onOpen;
  final ValueChanged<String> onDelete;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    if (vault.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bookmarks_outlined, size: 46, color: c.textMuted),
              const SizedBox(height: 12),
              Text(tr(lang, 'vaultEmpty'), textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: c.textSecondary)),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      itemCount: vault.length,
      itemBuilder: (ctx, i) {
        final item = vault[i];
        final preview = generateAllVariants(item.brief).firstWhere(
          (p) => p.id == item.variantId,
          orElse: () => generateAllVariants(item.brief).first,
        );
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 86,
                    height: 108,
                    decoration: BoxDecoration(
                      color: c.blueprintBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.border),
                    ),
                    child: CustomPaint(
                      painter: NakshaPainter(
                        plan: preview,
                        floorIdx: 0,
                        colors: c,
                        lang: lang,
                        isDark: isDark,
                        compact: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.name, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
                        const SizedBox(height: 3),
                        Text('${formatInr(item.cost)} · ${item.totalBuiltUp} sf', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.accent)),
                        Text('Vastu ${item.vastuScore}/100 · ${item.savedAt}', style: TextStyle(fontSize: 11, color: c.textMuted)),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            FilledButton(
                              onPressed: () => onOpen(item),
                              style: FilledButton.styleFrom(
                                backgroundColor: c.accent,
                                foregroundColor: c.accentInk,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: Text(tr(lang, 'open'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () => onDelete(item.id),
                              child: Text(tr(lang, 'delete'), style: TextStyle(fontSize: 12, color: c.risk)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
