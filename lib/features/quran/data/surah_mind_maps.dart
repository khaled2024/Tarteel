import 'package:flutter/material.dart';

import '../../../core/database/models/content_models.dart';

/// A single visual branch/node inside a Surah Mind Map for kids.
class MindMapNode {
  final int stepNumber;
  final String title;
  final String ayahLabel;
  final int startAyah;
  final int endAyah;
  final IconData icon;
  final Color color;

  /// The main phrase from which sub-branches fork (e.g. "لم يكن الذين كفروا")
  final String branchRoot;

  /// Forked keywords/phrases branching out visually below [branchRoot]
  final List<String> subChips;

  /// Kid-friendly story & explanation of this section
  final String explanation;

  const MindMapNode({
    required this.stepNumber,
    required this.title,
    required this.ayahLabel,
    required this.startAyah,
    required this.endAyah,
    required this.icon,
    required this.color,
    required this.branchRoot,
    required this.explanation,
    this.subChips = const [],
  });
}

class SurahMindMapData {
  final int surahId;
  final String surahName;
  final String mainTheme;
  final bool isHandcrafted;
  final List<MindMapNode> nodes;

  const SurahMindMapData({
    required this.surahId,
    required this.surahName,
    required this.mainTheme,
    required this.isHandcrafted,
    required this.nodes,
  });
}

/// Curated kid-friendly visual Mind Maps with story explanations (الفاتحة، البقرة، وسور جزء عمّ)
/// plus automatic Tafsir-powered Mind Maps for all 114 Surahs.
class SurahMindMapRepository {
  SurahMindMapRepository._();

  static const Color _emerald = Color(0xFF1F6F54);
  static const Color _sky = Color(0xFF2B7A9B);
  static const Color _gold = Color(0xFFC28E2B);
  static const Color _rose = Color(0xFFB85450);
  static const Color _indigo = Color(0xFF5A5B9F);

  static const Set<int> handcraftedSurahIds = {
    1,
    2,
    93,
    94,
    95,
    97,
    98,
    99,
    102,
    103,
    105,
    106,
    107,
    108,
    109,
    110,
    111,
    112,
    113,
    114,
  };

  static SurahMindMapData getForSurah(
    SurahEntity surah,
    List<AyahEntity> ayahs,
  ) {
    final curated = _curatedMaps[surah.id];
    if (curated != null) return curated;

    // Automatic mind map with real Tafsir Muyassar for any of the 114 Surahs
    final palette = [_emerald, _sky, _gold, _rose, _indigo];
    final icons = [
      Icons.auto_stories_rounded,
      Icons.lightbulb_outline_rounded,
      Icons.favorite_outline_rounded,
      Icons.explore_outlined,
      Icons.star_outline_rounded,
    ];

    final chunkSize = ayahs.length <= 10
        ? 2
        : ayahs.length <= 30
            ? 4
            : ayahs.length <= 80
                ? 8
                : 15;

    final nodes = <MindMapNode>[];
    var step = 1;
    for (var i = 0; i < ayahs.length; i += chunkSize) {
      final endIdx = (i + chunkSize - 1).clamp(0, ayahs.length - 1);
      final startA = ayahs[i].ayahNumber;
      final endA = ayahs[endIdx].ayahNumber;
      final words = ayahs[i].textUthmani.split(' ');
      final rootPhrase = words.take(4).join(' ');
      final tafsir = ayahs[i].tafsirMuyassar.trim();

      nodes.add(
        MindMapNode(
          stepNumber: step,
          title: startA == endA
              ? 'الآية $startA'
              : 'المقطع $step (الآيات $startA – $endA)',
          ayahLabel: startA == endA ? 'آية $startA' : 'آيات $startA – $endA',
          startAyah: startA,
          endAyah: endA,
          icon: icons[(step - 1) % icons.length],
          color: palette[(step - 1) % palette.length],
          branchRoot: rootPhrase,
          subChips: [
            ayahs[i].textUthmani,
            if (endIdx > i) ayahs[endIdx].textUthmani,
          ],
          explanation: tafsir.isNotEmpty
              ? tafsir
              : 'تدبر معاني الآيات من $startA إلى $endA واستمع لتلاوتها.',
        ),
      );
      step++;
      if (nodes.length >= 12) break;
    }

    return SurahMindMapData(
      surahId: surah.id,
      surahName: surah.nameAr,
      mainTheme: surah.coreThemeSummary.isNotEmpty
          ? surah.coreThemeSummary
          : 'خريطة تدبر وحفظ سورة ${surah.nameAr}',
      isHandcrafted: false,
      nodes: nodes,
    );
  }

  static final Map<int, SurahMindMapData> _curatedMaps = {
    1: const SurahMindMapData(
      surahId: 1,
      surahName: 'الفاتحة',
      mainTheme: 'أم القرآن • الثناء على الله ثم الدعاء بالهداية',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'البدء باسم الله',
          ayahLabel: 'آية ١',
          startAyah: 1,
          endAyah: 1,
          icon: Icons.wb_sunny_outlined,
          color: _emerald,
          branchRoot: 'بِسْمِ اللَّهِ',
          subChips: ['الرَّحْمَٰنِ', 'الرَّحِيمِ'],
          explanation:
              'نبدأ كل عمل جميل بقول «بسم الله» لنستعين بالله، وهو الرحمن الرحيم الذي وسعت رحمته كل شيء.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'حمد الله والثناء عليه',
          ayahLabel: 'آيات ٢ – ٤',
          startAyah: 2,
          endAyah: 4,
          icon: Icons.favorite_outline_rounded,
          color: _gold,
          branchRoot: 'الْحَمْدُ لِلَّهِ',
          subChips: [
            'رَبِّ الْعَالَمِينَ',
            'الرَّحْمَٰنِ الرَّحِيمِ',
            'مَالِكِ يَوْمِ الدِّينِ',
          ],
          explanation:
              'نشكر الله ونحمده على كل نعمه؛ فهو الذي خلقنا ورعانا، وهو وحده مالك يوم الحساب.',
        ),
        MindMapNode(
          stepNumber: 3,
          title: 'العبادة والاستعانة بالله وحده',
          ayahLabel: 'آية ٥',
          startAyah: 5,
          endAyah: 5,
          icon: Icons.handshake_outlined,
          color: _sky,
          branchRoot: 'إِيَّاكَ',
          subChips: ['نَعْبُدُ', 'وَإِيَّاكَ نَسْتَعِينُ'],
          explanation:
              'نُصلي وندعو لله وحده لا شريك له، ونطلب منه العون والمساعدة في أمورنا كلها.',
        ),
        MindMapNode(
          stepNumber: 4,
          title: 'الدعاء بالصراط المستقيم',
          ayahLabel: 'آيات ٦ – ٧',
          startAyah: 6,
          endAyah: 7,
          icon: Icons.route_rounded,
          color: _indigo,
          branchRoot: 'اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ',
          subChips: [
            'صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ',
            'غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ',
          ],
          explanation:
              'ندعو الله أن يثبّتنا على طريق الحق والخير الذي سار عليه الأنبياء والصالحون.',
        ),
      ],
    ),

    2: const SurahMindMapData(
      surahId: 2,
      surahName: 'البقرة (بداية الجزء الأول)',
      mainTheme: 'القرآن كتاب هداية • أصناف الناس الثلاثة',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'القرآن هدى للمتقين وصفاتهم',
          ayahLabel: 'آيات ١ – ٥',
          startAyah: 1,
          endAyah: 5,
          icon: Icons.menu_book_rounded,
          color: _emerald,
          branchRoot: 'هُدًى لِّلْمُتَّقِينَ',
          subChips: [
            'يُؤْمِنُونَ بِالْغَيْبِ',
            'يُقِيمُونَ الصَّلَاةَ',
            'يُنفِقُونَ',
            'أُولَٰئِكَ هُمُ الْمُفْلِحُونَ',
          ],
          explanation:
              'يبدأ القرآن ببيان أنه كتاب هداية ونور للمتقين الذين يؤمنون بالله وملائكته، ويحافظون على الصلاة، ويساعدون المحتاجين.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'حال الكافرين المعاندين',
          ayahLabel: 'آيات ٦ – ٧',
          startAyah: 6,
          endAyah: 7,
          icon: Icons.block_rounded,
          color: _rose,
          branchRoot: 'إِنَّ الَّذِينَ كَفَرُوا',
          subChips: ['خَتَمَ اللَّهُ عَلَىٰ قُلُوبِهِمْ', 'عَذَابٌ عَظِيمٌ'],
          explanation:
              'الفريق الثاني هم الذين أصرّوا على رفض الحق وعناد الرسل، فأُغلقت قلوبهم عن سماع الخير.',
        ),
        MindMapNode(
          stepNumber: 3,
          title: 'صفات المنافقين وأمثالهم',
          ayahLabel: 'آيات ٨ – ٢٠',
          startAyah: 8,
          endAyah: 20,
          icon: Icons.visibility_off_outlined,
          color: _indigo,
          branchRoot: 'وَمِنَ النَّاسِ مَن يَقُولُ آمَنَّا',
          subChips: [
            'وَمَا هُم بِمُؤْمِنِينَ',
            'مَثَلُهُمْ كَمَثَلِ الَّذِي اسْتَوْقَدَ نَارًا',
          ],
          explanation:
              'الفريق الثالث يظهرون الإيمان بألسنتهم ويخفون الكفر في قلوبهم، فضرب الله لهم مثلاً بمن أشعل ناراً ثم انطفأت فبقي في الظلام.',
        ),
        MindMapNode(
          stepNumber: 4,
          title: 'نداء الله للناس بعبادته',
          ayahLabel: 'آيات ٢١ – ٢٥',
          startAyah: 21,
          endAyah: 25,
          icon: Icons.mosque_outlined,
          color: _gold,
          branchRoot: 'يَا أَيُّهَا النَّاسُ اعْبُدُوا رَبَّكُمُ',
          subChips: [
            'الَّذِي خَلَقَكُمْ',
            'بَشِّرِ الَّذِينَ آمَنُوا وَعَمِلُوا الصَّالِحَاتِ',
          ],
          explanation:
              'أول نداء في القرآن للناس جميعاً: اعبدوا الله الذي خلقكم وأنعم عليكم بالأرض والسماء والرزق، وأبشروا بالجنة.',
        ),
      ],
    ),

    93: const SurahMindMapData(
      surahId: 93,
      surahName: 'الضحى',
      mainTheme: 'عناية الله بنبيه ﷺ • والشكر على النعم',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'القسم وبشارة الله للنبي ﷺ',
          ayahLabel: 'آيات ١ – ٥',
          startAyah: 1,
          endAyah: 5,
          icon: Icons.wb_twilight_rounded,
          color: _gold,
          branchRoot: 'وَالضُّحَىٰ وَاللَّيْلِ إِذَا سَجَىٰ',
          subChips: [
            'مَا وَدَّعَكَ رَبُّكَ وَمَا قَلَىٰ',
            'وَلَسَوْفَ يُعْطِيكَ رَبُّكَ فَتَرْضَىٰ',
          ],
          explanation:
              'يطمئن الله نبيه محمداً ﷺ أنه لم يتركه أبداً، وأنه سيعطيه من الخير والنصر والشفاعة حتى يرضى.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'تذكير بنعم الله السابقة',
          ayahLabel: 'آيات ٦ – ٨',
          startAyah: 6,
          endAyah: 8,
          icon: Icons.volunteer_activism_outlined,
          color: _emerald,
          branchRoot: 'أَلَمْ يَجِدْكَ',
          subChips: ['يَتِيمًا فَآوَىٰ', 'ضَالًّا فَهَدَىٰ', 'عَائِلًا فَأَغْنَىٰ'],
          explanation:
              'يذكّر الله نبيه ﷺ كيف رعاه صغيراً وهو يتيم، وهداه للحق، وأغناه بفضله.',
        ),
        MindMapNode(
          stepNumber: 3,
          title: 'شكر النعمة بالرحمة والتحدث بها',
          ayahLabel: 'آيات ٩ – ١١',
          startAyah: 9,
          endAyah: 11,
          icon: Icons.card_giftcard_rounded,
          color: _sky,
          branchRoot: 'فَأَمَّا...',
          subChips: [
            'الْيَتِيمَ فَلَا تَقْهَرْ',
            'السَّائِلَ فَلَا تَنْهَرْ',
            'بِنِعْمَةِ رَبِّكَ فَحَدِّثْ',
          ],
          explanation:
              'تعلّمنا الآيات أن نرحم اليتيم، ونلطف بالمحتاج، ونشكر الله على نعمه ونتحدث بها.',
        ),
      ],
    ),

    94: const SurahMindMapData(
      surahId: 94,
      surahName: 'الشرح',
      mainTheme: 'الفرج بعد الشدة • والتوكل على الله',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'نعم الله على نبيه ﷺ',
          ayahLabel: 'آيات ١ – ٤',
          startAyah: 1,
          endAyah: 4,
          icon: Icons.favorite_rounded,
          color: _emerald,
          branchRoot: 'أَلَمْ نَشْرَحْ لَكَ صَدْرَكَ',
          subChips: ['وَوَضَعْنَا عَنكَ وِزْرَكَ', 'وَرَفَعْنَا لَكَ ذِكْرَكَ'],
          explanation:
              'وسّع الله صدر النبي ﷺ للإيمان والحكمة، ورفع اسمه عالياً في الأذان والصلاة والقرآن.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'وعد الله الأكيد باليسر',
          ayahLabel: 'آيات ٥ – ٦',
          startAyah: 5,
          endAyah: 6,
          icon: Icons.auto_awesome_rounded,
          color: _gold,
          branchRoot: 'مَعَ الْعُسْرِ يُسْرًا',
          subChips: ['فَإِنَّ مَعَ الْعُسْرِ يُسْرًا', 'إِنَّ مَعَ الْعُسْرِ يُسْرًا'],
          explanation:
              'بشارة جميلة من الله: كل صعوبة يلاقيها المؤمن يأتي معها فرج وتيسير مضاعف من الله.',
        ),
        MindMapNode(
          stepNumber: 3,
          title: 'الاجتهاد في العبادة والدعاء',
          ayahLabel: 'آيات ٧ – ٨',
          startAyah: 7,
          endAyah: 8,
          icon: Icons.front_hand_outlined,
          color: _sky,
          branchRoot: 'فَإِذَا فَرَغْتَ',
          subChips: ['فَانصَبْ', 'وَإِلَىٰ رَبِّكَ فَارْغَب'],
          explanation:
              'إذا انتهينا من أعمالنا اليومية نجتهد في ذكر الله وطاعته، ونطلب منه وحده ما نريد.',
        ),
      ],
    ),

    95: const SurahMindMapData(
      surahId: 95,
      surahName: 'التين',
      mainTheme: 'تكريم الله للإنسان • والعدل يوم الحساب',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'القسم بالأماكن المباركة',
          ayahLabel: 'آيات ١ – ٣',
          startAyah: 1,
          endAyah: 3,
          icon: Icons.park_outlined,
          color: _emerald,
          branchRoot: 'أقسم الله بـ',
          subChips: ['وَالتِّينِ وَالزَّيْتُونِ', 'طُورِ سِينِينَ', 'الْبَلَدِ الْأَمِينِ'],
          explanation:
              'أقسم الله بالأماكن المباركة التي بُعث فيها الأنبياء: أرض الشام، وجبل الطور، ومكة المكرمة.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'أحسن تقويم ثم الإيمان والعمل الصالح',
          ayahLabel: 'آيات ٤ – ٦',
          startAyah: 4,
          endAyah: 6,
          icon: Icons.accessibility_new_rounded,
          color: _gold,
          branchRoot: 'خَلَقْنَا الْإِنسَانَ فِي أَحْسَنِ تَقْوِيمٍ',
          subChips: ['إِلَّا الَّذِينَ آمَنُوا وَعَمِلُوا الصَّالِحَاتِ', 'أَجْرٌ غَيْرُ مَمْنُونٍ'],
          explanation:
              'خلقنا الله في أجمل صورة، ومن يؤمن ويعمل الصالحات ينال أجراً عظيماً مستمراً في الجنة.',
        ),
        MindMapNode(
          stepNumber: 3,
          title: 'الله أحكم الحاكمين',
          ayahLabel: 'آيات ٧ – ٨',
          startAyah: 7,
          endAyah: 8,
          icon: Icons.balance_rounded,
          color: _sky,
          branchRoot: 'أَلَيْسَ اللَّهُ',
          subChips: ['بِأَحْكَمِ الْحَاكِمِينَ'],
          explanation:
              'الله أعدل العادلين، يحكم بين الناس بالحق يوم القيامة ويجازي كل إنسان بعمله.',
        ),
      ],
    ),

    97: const SurahMindMapData(
      surahId: 97,
      surahName: 'القدر',
      mainTheme: 'فضل ليلة القدر ونزول القرآن',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'نزول القرآن في ليلة القدر',
          ayahLabel: 'آيات ١ – ٣',
          startAyah: 1,
          endAyah: 3,
          icon: Icons.nights_stay_outlined,
          color: _indigo,
          branchRoot: 'لَيْلَةُ الْقَدْرِ',
          subChips: ['إِنَّا أَنزَلْنَاهُ فِي لَيْلَةِ الْقَدْرِ', 'خَيْرٌ مِّنْ أَلْفِ شَهْرٍ'],
          explanation:
              'أنزل الله القرآن في ليلة مباركة من رمضان، والعبادة فيها أفضل من عبادة أكثر من ٨٣ سنة!',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'نزول الملائكة والسلام حتى الفجر',
          ayahLabel: 'آيات ٤ – ٥',
          startAyah: 4,
          endAyah: 5,
          icon: Icons.auto_awesome_outlined,
          color: _gold,
          branchRoot: 'تَنَزَّلُ الْمَلَائِكَةُ وَالرُّوحُ',
          subChips: ['بِإِذْنِ رَبِّهِم', 'سَلَامٌ هِيَ حَتَّىٰ مَطْلَعِ الْفَجْرِ'],
          explanation:
              'ينزل جبريل عليه السلام والملائكة بالخير والبركة، وتكون ليلة سلام وأمان حتى طلوع الفجر.',
        ),
      ],
    ),

    // سورة البينة — مصممة على غرار الصورتين تماماً!
    98: const SurahMindMapData(
      surahId: 98,
      surahName: 'البينة',
      mainTheme: 'الرسالة الواضحة • وجوهر الدين القيم وجزاء الفريقين',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'أهل الكتاب والمشركون قبل البينة',
          ayahLabel: 'آية ١',
          startAyah: 1,
          endAyah: 1,
          icon: Icons.people_outline_rounded,
          color: _emerald,
          branchRoot: 'لَمْ يَكُنِ الَّذِينَ كَفَرُوا مِنْ:',
          subChips: [
            'أَهْلِ الْكِتَابِ',
            'وَالْمُشْرِكِينَ',
            'مُنفَكِّينَ حَتَّىٰ تَأْتِيَهُمُ الْبَيِّنَةُ',
          ],
          explanation:
              'كان الكفار من أهل الكتاب والمشركين يقولون لن نترك ما نحن عليه حتى يأتينا الدليل الواضح والرسول المنتظر.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'مجيء الرسول ﷺ بالصحف المطهرة',
          ayahLabel: 'آيات ٢ – ٣',
          startAyah: 2,
          endAyah: 3,
          icon: Icons.menu_book_rounded,
          color: _sky,
          branchRoot: 'رَسُولٌ مِّنَ اللَّهِ يَتْلُو صُحُفًا:',
          subChips: ['مُّطَهَّرَةً', 'فِيهَا كُتُبٌ قَيِّمَةٌ'],
          explanation:
              'البينة هي سيدنا محمد ﷺ يقرأ القرآن الكريم المكتوب في صحف طاهرة تحتوي على أخبار صادقة وأوامر عادلة.',
        ),
        MindMapNode(
          stepNumber: 3,
          title: 'تفرّقهم بعد مجيء الحق',
          ayahLabel: 'آية ٤',
          startAyah: 4,
          endAyah: 4,
          icon: Icons.call_split_rounded,
          color: _rose,
          branchRoot: 'وَمَا تَفَرَّقَ الَّذِينَ أُوتُوا الْكِتَابَ:',
          subChips: ['إِلَّا مِن بَعْدِ مَا جَاءَتْهُمُ الْبَيِّنَةُ'],
          explanation:
              'رغم وضوح الأدلة، اختلف أهل الكتاب: فمنهم من آمن بالنبي ﷺ ومنهم من عاند وتفرّق.',
        ),
        MindMapNode(
          stepNumber: 4,
          title: 'جوهر الدين القيم (٤ أوامر واضحة)',
          ayahLabel: 'آية ٥',
          startAyah: 5,
          endAyah: 5,
          icon: Icons.mosque_rounded,
          color: _gold,
          branchRoot: 'وَمَا أُمِرُوا إِلَّا لِيَعْبُدُوا اللَّهَ:',
          subChips: [
            'مُخْلِصِينَ لَهُ الدِّينَ',
            'حُنَفَاءَ',
            'وَيُقِيمُوا الصَّلَاةَ',
            'وَيُؤْتُوا الزَّكَاةَ',
            'وَذَٰلِكَ دِينُ الْقَيِّمَةِ',
          ],
          explanation:
              'الدين المستقيم الذي أمرنا الله به سهل وواضح: نعبد الله بإخلاص، نبتعد عن الشرك، نصلي، ونعطي الزكاة.',
        ),
        MindMapNode(
          stepNumber: 5,
          title: 'مقارنة الفريقين: شر البرية وخير البرية',
          ayahLabel: 'آيات ٦ – ٨',
          startAyah: 6,
          endAyah: 8,
          icon: Icons.park_rounded,
          color: _indigo,
          branchRoot: 'نهاية الفريقين يوم القيامة:',
          subChips: [
            'الكافرون: شَرُّ الْبَرِيَّةِ (في النار)',
            'المؤمنون: خَيْرُ الْبَرِيَّةِ',
            'جَنَّاتُ عَدْنٍ تَجْرِي مِن تَحْتِهَا الْأَنْهَارُ',
            'رَضِيَ اللَّهُ عَنْهُمْ وَرَضُوا عَنْهُ',
          ],
          explanation:
              'من يعاند ويكفر جزاؤه النار، أما من يؤمن ويعمل الصالحات فهم خير الخلق وجزاؤهم جنات عدن ورضا الله عنهم.',
        ),
      ],
    ),

    99: const SurahMindMapData(
      surahId: 99,
      surahName: 'الزلزلة',
      mainTheme: 'أهوال يوم القيامة • والحساب على مثقال الذرة',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'زلزلة الأرض وإخراج أثقالها',
          ayahLabel: 'آيات ١ – ٥',
          startAyah: 1,
          endAyah: 5,
          icon: Icons.public_rounded,
          color: _rose,
          branchRoot: 'إِذَا زُلْزِلَتِ الْأَرْضُ زِلْزَالَهَا',
          subChips: ['وَأَخْرَجَتِ الْأَرْضُ أَثْقَالَهَا', 'يَوْمَئِذٍ تُحَدِّثُ أَخْبَارَهَا'],
          explanation:
              'يوم القيامة تهتز الأرض وتُخبر بكل ما فعله الناس عليها من خير أو شر بأمر الله.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'جزاء كل عمل ولو كان مثقال ذرة',
          ayahLabel: 'آيات ٦ – ٨',
          startAyah: 6,
          endAyah: 8,
          icon: Icons.scale_rounded,
          color: _emerald,
          branchRoot: 'فَمَن يَعْمَلْ مِثْقَالَ ذَرَّةٍ:',
          subChips: ['خَيْرًا يَرَهُ', 'شَرًّا يَرَهُ'],
          explanation:
              'لا يضيع عند الله أي عمل مهما كان صغيراً كحبة الرمل: كل خير تلقاه في ميزانك، وكل شر تحاسب عليه.',
        ),
      ],
    ),

    102: const SurahMindMapData(
      surahId: 102,
      surahName: 'التكاثر',
      mainTheme: 'التحذير من الانشغال بالدنيا عن الآخرة',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'الانشغال بالتكاثر ثم التنبيه',
          ayahLabel: 'آيات ١ – ٥',
          startAyah: 1,
          endAyah: 5,
          icon: Icons.trending_up_rounded,
          color: _rose,
          branchRoot: 'أَلْهَاكُمُ التَّكَاثُرُ',
          subChips: ['حَتَّىٰ زُرْتُمُ الْمَقَابِرَ', 'كَلَّا سَوْفَ تَعْلَمُونَ'],
          explanation:
              'التباهي بجمع المال والأشياء لا ينبغي أن ينسينا طاعة الله والاستعداد للآخرة.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'السؤال عن النعيم يوم القيامة',
          ayahLabel: 'آيات ٦ – ٨',
          startAyah: 6,
          endAyah: 8,
          icon: Icons.help_outline_rounded,
          color: _gold,
          branchRoot: 'ثُمَّ لَتُسْأَلُنَّ يَوْمَئِذٍ',
          subChips: ['عَنِ النَّعِيمِ'],
          explanation:
              'سيسألنا الله يوم القيامة عن النعم التي أعطانا إياها: الصحة والوقت والمال، هل شكرناه عليها؟',
        ),
      ],
    ),

    103: const SurahMindMapData(
      surahId: 103,
      surahName: 'العصر',
      mainTheme: 'أركان النجاة الأربعة في الحياة',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'القسم بالزمن وخطر الخسران',
          ayahLabel: 'آيات ١ – ٢',
          startAyah: 1,
          endAyah: 2,
          icon: Icons.hourglass_bottom_rounded,
          color: _gold,
          branchRoot: 'وَالْعَصْرِ',
          subChips: ['إِنَّ الْإِنسَانَ لَفِي خُسْرٍ'],
          explanation:
              'أقسم الله بالوقت والعمر؛ لأن الإنسان يضيع عمره ويخسر إذا لم يستغله في طاعة الله.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'صفات الناجين الأربعة',
          ayahLabel: 'آية ٣',
          startAyah: 3,
          endAyah: 3,
          icon: Icons.verified_outlined,
          color: _emerald,
          branchRoot: 'إِلَّا الَّذِينَ:',
          subChips: ['آمَنُوا', 'وَعَمِلُوا الصَّالِحَاتِ', 'تَوَاصَوْا بِالْحَقِّ', 'تَوَاصَوْا بِالصَّبْرِ'],
          explanation:
              'الفائزون هم من جمعوا ٤ صفات: الإيمان بالله، العمل الصالح، نُصح الآخرين بالحق، والصبر.',
        ),
      ],
    ),

    105: const SurahMindMapData(
      surahId: 105,
      surahName: 'الفيل',
      mainTheme: 'حماية الله للكعبة من أبرهة وجيش الفيل',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'قصة أصحاب الفيل ومكرهم',
          ayahLabel: 'آيات ١ – ٢',
          startAyah: 1,
          endAyah: 2,
          icon: Icons.shield_outlined,
          color: _sky,
          branchRoot: 'أَصْحَابِ الْفِيلِ',
          subChips: ['أَلَمْ تَرَ كَيْفَ فَعَلَ رَبُّكَ', 'أَلَمْ يَجْعَلْ كَيْدَهُمْ فِي تَضْلِيلٍ'],
          explanation:
              'جاء أبرهة بجيش كبير وفيلة ليهدم الكعبة، فأبطل الله مكرهم وحمى بيته الحرام.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'نصر الله وإرسال الطير الأبابيل',
          ayahLabel: 'آيات ٣ – ٥',
          startAyah: 3,
          endAyah: 5,
          icon: Icons.flutter_dash_rounded,
          color: _emerald,
          branchRoot: 'وَأَرْسَلَ عَلَيْهِمْ طَيْرًا أَبَابِيلَ',
          subChips: ['حِجَارَةٍ مِّن سِجِّيلٍ', 'فَجَعَلَهُمْ كَعَصْفٍ مَّأْكُولٍ'],
          explanation:
              'أرسل الله جماعات من الطيور تحمل حجارة صغيرة من طين متحجر فأهلكت الجيش المعتدي.',
        ),
      ],
    ),

    106: const SurahMindMapData(
      surahId: 106,
      surahName: 'قريش',
      mainTheme: 'شكر الله على نعمتي الطعام والأمان',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'نعمة الألفة ورحلتي الشتاء والصيف',
          ayahLabel: 'آيات ١ – ٢',
          startAyah: 1,
          endAyah: 2,
          icon: Icons.route_outlined,
          color: _gold,
          branchRoot: 'لِإِيلَافِ قُرَيْشٍ',
          subChips: ['رِحْلَةَ الشِّتَاءِ', 'وَالصَّيْفِ'],
          explanation:
              'يذكّر الله أهل مكة بنعمة الأمن في أسفارهم التجارية شتاءً إلى اليمن وصيفاً إلى الشام.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'عبادة رب البيت الذي أطعمهم وآمنهم',
          ayahLabel: 'آيات ٣ – ٤',
          startAyah: 3,
          endAyah: 4,
          icon: Icons.mosque_outlined,
          color: _emerald,
          branchRoot: 'فَلْيَعْبُدُوا رَبَّ هَٰذَا الْبَيْتِ',
          subChips: ['أَطْعَمَهُم مِّن جُوعٍ', 'وَآمَنَهُم مِّنْ خَوْفٍ'],
          explanation:
              'واجبنا تجاه الله الذي رزقنا الطعام والأمان أن نعبده وحده ونشكره على نعمه.',
        ),
      ],
    ),

    107: const SurahMindMapData(
      surahId: 107,
      surahName: 'الماعون',
      mainTheme: 'إخلاص العبادة والإحسان لليتيم والمسكين',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'ترك قسوة القلب على اليتيم والمسكين',
          ayahLabel: 'آيات ١ – ٣',
          startAyah: 1,
          endAyah: 3,
          icon: Icons.volunteer_activism_rounded,
          color: _rose,
          branchRoot: 'أَرَأَيْتَ الَّذِي يُكَذِّبُ بِالدِّينِ',
          subChips: ['يَدُعُّ الْيَتِيمَ', 'لَا يَحُضُّ عَلَىٰ طَعَامِ الْمِسْكِينِ'],
          explanation:
              'الإسلام يرفض قسوة القلب على اليتيم وترك إطعام المحتاجين.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'المحافظة على الصلاة ومساعدة الناس',
          ayahLabel: 'آيات ٤ – ٧',
          startAyah: 4,
          endAyah: 7,
          icon: Icons.mosque_rounded,
          color: _emerald,
          branchRoot: 'صفات يجب الحذر منها:',
          subChips: ['عَن صَلَاتِهِمْ سَاهُونَ', 'يُرَاءُونَ', 'وَيَمْنَعُونَ الْمَاعُونَ'],
          explanation:
              'المسلم الصادق يحافظ على صلاته في وقتها بإخلاص، ويساعد جيرانه والناس.',
        ),
      ],
    ),

    108: const SurahMindMapData(
      surahId: 108,
      surahName: 'الكوثر',
      mainTheme: 'الخير الكثير • وشكر الله بالصلاة',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'عطاء الله العظيم لنبيه ﷺ',
          ayahLabel: 'آية ١',
          startAyah: 1,
          endAyah: 1,
          icon: Icons.water_drop_outlined,
          color: _sky,
          branchRoot: 'إِنَّا أَعْطَيْنَاكَ',
          subChips: ['الْكَوْثَرَ'],
          explanation:
              'أعطى الله نبيه محمداً ﷺ الخير الكثير ونهر الكوثر في الجنة.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'شكر النعمة بالصلاة والنحر',
          ayahLabel: 'آيات ٢ – ٣',
          startAyah: 2,
          endAyah: 3,
          icon: Icons.favorite_rounded,
          color: _emerald,
          branchRoot: 'شكر العطاء:',
          subChips: ['فَصَلِّ لِرَبِّكَ وَانْحَرْ', 'إِنَّ شَانِئَكَ هُوَ الْأَبْتَرُ'],
          explanation:
              'نشكر الله بالصلاة المخلصة والصدقة، والله يدافع عن نبيه ﷺ دائماً.',
        ),
      ],
    ),

    109: const SurahMindMapData(
      surahId: 109,
      surahName: 'الكافرون',
      mainTheme: 'البراءة من الشرك والثبات على التوحيد',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'إعلان التوحيد الخالص',
          ayahLabel: 'آيات ١ – ٥',
          startAyah: 1,
          endAyah: 5,
          icon: Icons.shield_rounded,
          color: _indigo,
          branchRoot: 'قُلْ يَا أَيُّهَا الْكَافِرُونَ',
          subChips: ['لَا أَعْبُدُ مَا تَعْبُدُونَ', 'وَلَا أَنتُمْ عَابِدُونَ مَا أَعْبُدُ'],
          explanation:
              'المؤمن ثابت على دينه، يعبد الله وحده ولا يشرك به أي شيء أبداً.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'لكلٍ دينه وطريقه',
          ayahLabel: 'آية ٦',
          startAyah: 6,
          endAyah: 6,
          icon: Icons.check_circle_outline_rounded,
          color: _emerald,
          branchRoot: 'الختام الحاسم:',
          subChips: ['لَكُمْ دِينُكُمْ', 'وَلِيَ دِينِ'],
          explanation:
              'فصل واضح بين طريق التوحيد وطريق الشرك، والمؤمن يعتز بدين الإسلام.',
        ),
      ],
    ),

    110: const SurahMindMapData(
      surahId: 110,
      surahName: 'النصر',
      mainTheme: 'بشرى الفتح • والتسبيح والاستغفار عند النصر',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'نصر الله ودخول الناس في الإسلام أفواجاً',
          ayahLabel: 'آيات ١ – ٢',
          startAyah: 1,
          endAyah: 2,
          icon: Icons.flag_outlined,
          color: _emerald,
          branchRoot: 'إِذَا جَاءَ نَصْرُ اللَّهِ وَالْفَتْحُ',
          subChips: ['وَرَأَيْتَ النَّاسَ يَدْخُلُونَ', 'فِي دِينِ اللَّهِ أَفْوَاجًا'],
          explanation:
              'بشّر الله نبيه ﷺ بفتح مكة ودخول الناس في الإسلام جماعات كبيرة.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'التسبيح والحمد والاستغفار',
          ayahLabel: 'آية ٣',
          startAyah: 3,
          endAyah: 3,
          icon: Icons.auto_awesome_rounded,
          color: _gold,
          branchRoot: 'عند النصر والنجاح:',
          subChips: ['فَسَبِّحْ بِحَمْدِ رَبِّكَ', 'وَاسْتَغْفِرْهُ', 'إِنَّهُ كَانَ تَوَّابًا'],
          explanation:
              'عند أي نجاح أو نصر نتواضع لله ونكثر من: سبحان الله وبحمده، أستغفر الله.',
        ),
      ],
    ),

    111: const SurahMindMapData(
      surahId: 111,
      surahName: 'المسد',
      mainTheme: 'عاقبة معاداة الحق والنبي ﷺ',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'خسارة أبي لهب وعدم نفع ماله',
          ayahLabel: 'آيات ١ – ٣',
          startAyah: 1,
          endAyah: 3,
          icon: Icons.warning_amber_rounded,
          color: _rose,
          branchRoot: 'تَبَّتْ يَدَا أَبِي لَهَبٍ',
          subChips: ['مَا أَغْنَىٰ عَنْهُ مَالُهُ', 'وَمَا كَسَبَ'],
          explanation:
              'آذى أبو لهب النبي ﷺ كثيراً، فلم ينفعه ماله ولا جاهه أمام عذاب الله.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'عاقبة زوجته التي كانت تؤذي النبي ﷺ',
          ayahLabel: 'آيات ٤ – ٥',
          startAyah: 4,
          endAyah: 5,
          icon: Icons.gavel_rounded,
          color: _indigo,
          branchRoot: 'وَامْرَأَتُهُ',
          subChips: ['حَمَّالَةَ الْحَطَبِ', 'فِي جِيدِهَا حَبْلٌ مِّن مَّسَدٍ'],
          explanation:
              'كانت زوجته تضع الشوك في طريق النبي ﷺ لتؤذيه فنالت جزاء ظلمها.',
        ),
      ],
    ),

    112: const SurahMindMapData(
      surahId: 112,
      surahName: 'الإخلاص',
      mainTheme: 'توحيد الله الخالص • تعدل ثلث القرآن',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'وحدانية الله وصمديته',
          ayahLabel: 'آيات ١ – ٢',
          startAyah: 1,
          endAyah: 2,
          icon: Icons.looks_one_rounded,
          color: _emerald,
          branchRoot: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
          subChips: ['اللَّهُ الصَّمَدُ'],
          explanation:
              'الله واحد لا شريك له، وهو الصمد الذي تلجأ إليه جميع المخلوقات في حوائجها.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'تنزيه الله عن الشبيه والولد',
          ayahLabel: 'آيات ٣ – ٤',
          startAyah: 3,
          endAyah: 4,
          icon: Icons.auto_awesome_rounded,
          color: _gold,
          branchRoot: 'تنزيه الله:',
          subChips: ['لَمْ يَلِدْ وَلَمْ يُولَدْ', 'وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ'],
          explanation:
              'الله ليس له والد ولا ولد، ولا يشبهه أحد في عظمته وكماله.',
        ),
      ],
    ),

    113: const SurahMindMapData(
      surahId: 113,
      surahName: 'الفلق',
      mainTheme: 'الاستعاذة برب الفلق من كل الشرور',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'الالتجاء إلى رب الفلق',
          ayahLabel: 'آيات ١ – ٢',
          startAyah: 1,
          endAyah: 2,
          icon: Icons.wb_sunny_rounded,
          color: _gold,
          branchRoot: 'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ',
          subChips: ['مِن شَرِّ مَا خَلَقَ'],
          explanation:
              'نحتمي بالله الذي يفلق الصبح وينير الكون من شر كل مخلوق مؤذٍ.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'الحماية من الظلام والسحر والحسد',
          ayahLabel: 'آيات ٣ – ٥',
          startAyah: 3,
          endAyah: 5,
          icon: Icons.shield_rounded,
          color: _emerald,
          branchRoot: 'وَمِن شَرِّ:',
          subChips: ['غَاسِقٍ إِذَا وَقَبَ', 'النَّفَّاثَاتِ فِي الْعُقَدِ', 'حَاسِدٍ إِذَا حَسَدَ'],
          explanation:
              'نستعيذ بالله من شر الليل المظلم، والسحر، والحاسد الذي يتمنى زوال النعمة.',
        ),
      ],
    ),

    114: const SurahMindMapData(
      surahId: 114,
      surahName: 'الناس',
      mainTheme: 'الاستعاذة برب الناس من وسوسة الشيطان',
      isHandcrafted: true,
      nodes: [
        MindMapNode(
          stepNumber: 1,
          title: 'الاستعاذة برب الناس وملكهم وإلههم',
          ayahLabel: 'آيات ١ – ٣',
          startAyah: 1,
          endAyah: 3,
          icon: Icons.security_rounded,
          color: _sky,
          branchRoot: 'قُلْ أَعُوذُ بِـ:',
          subChips: ['رَبِّ النَّاسِ', 'مَلِكِ النَّاسِ', 'إِلَٰهِ النَّاسِ'],
          explanation:
              'نحتمي بالله ربنا وملكنا ومعبودنا؛ فهو القادر وحده على حمايتنا.',
        ),
        MindMapNode(
          stepNumber: 2,
          title: 'الحماية من الوسواس الخناس',
          ayahLabel: 'آيات ٤ – ٦',
          startAyah: 4,
          endAyah: 6,
          icon: Icons.psychology_outlined,
          color: _indigo,
          branchRoot: 'مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ',
          subChips: ['الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ', 'مِنَ الْجِنَّةِ وَالنَّاسِ'],
          explanation:
              'الشيطان يوسوس بالشر في الصدور، فإذا ذكرنا الله استغفرنا وهرب الشيطان.',
        ),
      ],
    ),
  };
}
