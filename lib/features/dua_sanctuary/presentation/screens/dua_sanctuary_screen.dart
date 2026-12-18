import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/widgets/calm_card.dart';
import '../../../../core/widgets/share_card_sheet.dart';

/// Personal Dua Sanctuary (مساحتي الخاصة):
/// 1) "أدعيتي الخاصة" (Personal Duas)
/// 2) "أشخاص أدعو لهم بظهر الغيب" (Praying For Loved Ones — automatically surfaced in blessed times)
class DuaSanctuaryScreen extends ConsumerStatefulWidget {
  const DuaSanctuaryScreen({super.key});

  @override
  ConsumerState<DuaSanctuaryScreen> createState() => _DuaSanctuaryScreenState();
}

class _DuaSanctuaryScreenState extends ConsumerState<DuaSanctuaryScreen> {
  int _tab = 0; // 0: Personal Duas, 1: Praying For People

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final userDb = ref.watch(userDatabaseProvider);
    ref.watch(userDataRevisionProvider);

    final personalDuas = userDb.getPersonalDuas();
    final people = userDb.getPrayingForPeople();

    return Scaffold(
      appBar: AppBar(
        title: const Text('مساحتي الخاصة للدعاء'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        onPressed: () => _tab == 0
            ? _showAddPersonalDuaDialog(context)
            : _showAddPersonDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(_tab == 0 ? 'إضافة دعاء خاص' : 'إضافة شخص للدعاء'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s24,
                AppSpacing.s8,
                AppSpacing.s24,
                AppSpacing.s16,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('أدعيتي الخاصة')),
                      selected: _tab == 0,
                      onSelected: (_) => setState(() => _tab = 0),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('دعاء بظهر الغيب')),
                      selected: _tab == 1,
                      onSelected: (_) => setState(() => _tab = 1),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _tab == 0
                  ? _buildPersonalDuasList(context, personalDuas, c)
                  : _buildPrayingForPeopleList(context, people, c),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalDuasList(
    BuildContext context,
    List<dynamic> duas,
    TarteelPalette c,
  ) {
    final userDb = ref.read(userDatabaseProvider);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s24,
        0,
        AppSpacing.s24,
        96,
      ),
      itemCount: duas.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final d = duas[idx];
        return CalmCard(
          padding: const EdgeInsets.all(AppSpacing.s24),
          borderColor: d.isPinned ? c.gold.withValues(alpha: 0.45) : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      d.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'تثبيت في الأعلى',
                    onPressed: () {
                      userDb.togglePinPersonalDua(d.id, !d.isPinned);
                      ref.read(userDataRevisionProvider.notifier).bump();
                    },
                    icon: Icon(
                      d.isPinned
                          ? Icons.push_pin_rounded
                          : Icons.push_pin_outlined,
                      size: 18,
                      color: d.isPinned ? c.gold : c.textSecondary,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      ShareCardSheet.show(
                        context,
                        headerLabel: d.title,
                        mainArabicText: d.body,
                        sourceLabel: 'من أدعيتي الخاصة',
                      );
                    },
                    icon: Icon(
                      Icons.ios_share_rounded,
                      size: 18,
                      color: c.textSecondary,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      userDb.deletePersonalDua(d.id);
                      ref.read(userDataRevisionProvider.notifier).bump();
                    },
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                d.body,
                style: AppTypography.dhikrTextStyle(c, fontSize: 21),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPrayingForPeopleList(
    BuildContext context,
    List<dynamic> people,
    TarteelPalette c,
  ) {
    final userDb = ref.read(userDatabaseProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s24,
        0,
        AppSpacing.s24,
        96,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.s16),
          margin: const EdgeInsets.only(bottom: AppSpacing.s16),
          decoration: BoxDecoration(
            color: c.goldSoft,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            '«دعوة المرء المسلم لأخيه بظهر الغيب مستجابة، عند رأسه ملك موكل يقول: آمين ولك بمثل» — تظهر لك هذه القائمة تلقائياً في الثلث الأخير من الليل وساعة الجمعة.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: c.textPrimary,
                ),
          ),
        ),
        ...people.map((p) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: CalmCard(
              padding: const EdgeInsets.all(AppSpacing.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: p.isDeceased ? c.goldSoft : c.accentSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          p.isDeceased ? 'رحمه الله' : 'حفظه الله',
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(
                                color: p.isDeceased ? c.gold : c.accent,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          p.personName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          userDb.deletePrayingForPerson(p.id);
                          ref.read(userDataRevisionProvider.notifier).bump();
                        },
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    p.duaNote,
                    style: AppTypography.dhikrTextStyle(c, fontSize: 20),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  void _showAddPersonalDuaDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('إضافة دعاء خاص'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  hintText: 'عنوان الدعاء (مثل: دعاء لأبنائي / للرزق)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bodyCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'اكتب دعاءك النابع من القلب...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                if (bodyCtrl.text.trim().isEmpty) return;
                ref.read(userDatabaseProvider).addPersonalDua(
                      title: titleCtrl.text.trim().isEmpty
                          ? 'دعاء خاص'
                          : titleCtrl.text,
                      body: bodyCtrl.text,
                      isPinned: true,
                    );
                ref.read(userDataRevisionProvider.notifier).bump();
                Navigator.pop(ctx);
              },
              child: const Text('حفظ الدعاء'),
            ),
          ],
        );
      },
    );
  }

  void _showAddPersonDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final duaCtrl = TextEditingController();
    var isDeceased = false;
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('إضافة شخص للدعاء بظهر الغيب'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      hintText: 'الاسم أو الصفة (مثل: والدي، صديقي أحمد)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: duaCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'بماذا تحب أن تدعو له؟',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('متوفى (رحمه الله)'),
                    value: isDeceased,
                    onChanged: (v) => setDialogState(() => isDeceased = v),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () {
                    if (nameCtrl.text.trim().isEmpty) return;
                    ref.read(userDatabaseProvider).addPrayingForPerson(
                          personName: nameCtrl.text,
                          duaNote: duaCtrl.text.trim().isEmpty
                              ? (isDeceased
                                    ? 'اللهم اغفر له وارحمه وعافه واعف عنه وأكرم نزله.'
                                    : 'اللهم احفظه وبارك في عمره وعافيته وفرّج همّه.')
                              : duaCtrl.text,
                          status: isDeceased ? 'deceased' : 'living',
                        );
                    ref.read(userDataRevisionProvider.notifier).bump();
                    Navigator.pop(ctx);
                  },
                  child: const Text('إضافة للقائمة'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
