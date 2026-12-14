import '../models/book.dart';

class SubjectCategory {
  const SubjectCategory({
    required this.id,
    required this.title,
    required this.description,
  });

  final String id;
  final String title;
  final String description;
}

class SubjectDefinition {
  const SubjectDefinition({
    required this.id,
    required this.categoryId,
    required this.categoryTitle,
    required this.title,
    required this.tags,
    required this.keywords,
  });

  final String id;
  final String categoryId;
  final String categoryTitle;
  final String title;
  final List<String> tags;
  final List<String> keywords;

  @override
  bool operator ==(Object other) =>
      other is SubjectDefinition && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class SubjectIndex {
  const SubjectIndex({
    required this.categories,
    required this.subjectsByCategory,
  });

  final List<SubjectCategory> categories;
  final Map<String, Map<SubjectDefinition, List<Book>>>
      subjectsByCategory;

  List<SubjectDefinition> get allSubjects =>
      subjectsByCategory.values
          .expand((group) => group.keys)
          .toList(growable: false);

  List<String> get allHashtags =>
      allSubjects
          .expand((subject) => subject.tags)
          .toSet()
          .toList(growable: false);

  List<Book> booksForSubject(String subjectId) {
    for (final group in subjectsByCategory.values) {
      for (final entry in group.entries) {
        if (entry.key.id == subjectId) {
          return entry.value;
        }
      }
    }
    return const <Book>[];
  }
}

/// 13 دسته اصلی + یک دسته برای موضوعات ناشناخته.
const List<SubjectCategory> subjectCategories = [
  SubjectCategory(
    id: 'principles_of_faith',
    title: 'اصول دین',
    description: 'توحید، عدل، نبوت، امامت و معاد',
  ),
  SubjectCategory(
    id: 'branches_of_religion',
    title: 'فروع دین',
    description: 'احکام، عبادات و مسائل شرعی',
  ),
  SubjectCategory(
    id: 'quran_and_hadith',
    title: 'قرآن و حدیث',
    description: 'قرآن، تفسیر و روایات',
  ),
  SubjectCategory(
    id: 'philosophy_and_logic',
    title: 'فلسفه و منطق',
    description: 'فلسفه، منطق و کلام',
  ),
  SubjectCategory(
    id: 'politics_and_economics',
    title: 'سیاست و اقتصاد',
    description: 'سیاست، حکومت و اقتصاد',
  ),
  SubjectCategory(
    id: 'culture_arts_music',
    title: 'فرهنگ، هنر و موسیقی',
    description: 'فرهنگ، هنر، سینما، معماری و موسیقی',
  ),
  SubjectCategory(
    id: 'literature_memoirs',
    title: 'شعر، ادبیات و خاطرات',
    description: 'شعر، ادبیات، داستان و زندگی‌نامه',
  ),
  SubjectCategory(
    id: 'books_and_reading',
    title: 'کتاب و کتاب‌خوانی',
    description: 'کتاب‌شناسی و مطالعه',
  ),
  SubjectCategory(
    id: 'family_and_society',
    title: 'خانواده و جامعه',
    description: 'خانواده و مسائل اجتماعی',
  ),
  SubjectCategory(
    id: 'islamic_education',
    title: 'آموزش و تربیت اسلامی',
    description: 'آموزش، اخلاق و تربیت',
  ),
  SubjectCategory(
    id: 'seminaries_universities',
    title: 'حوزه‌ها و دانشگاه‌ها',
    description: 'حوزه‌های علمیه و دانشگاه‌ها',
  ),
  SubjectCategory(
    id: 'science_and_technology',
    title: 'علوم و فناوری',
    description: 'علوم، پزشکی، مهندسی و فناوری',
  ),
  SubjectCategory(
    id: 'law_and_human_rights',
    title: 'حقوق، حقوق بشر و روابط بین‌الملل',
    description: 'حقوق، قوانین، حقوق بشر و روابط بین‌الملل',
  ),
  SubjectCategory(
    id: 'other',
    title: 'سایر',
    description: 'موضوعات خارج از دسته‌های تعریف‌شده',
  ),
];

String _normalize(String value) {
  return value
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll('ۀ', 'ه')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
      .replaceAll(RegExp(r'[\u200c\u200f]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();
}

const Map<String, String> _subjectCategories = {
  // اصول دین
  'توحید': 'principles_of_faith',
  'خداشناسی': 'principles_of_faith',
  'عدل': 'principles_of_faith',
  'عدالت الهی': 'principles_of_faith',
  'نبوت': 'principles_of_faith',
  'امامت': 'principles_of_faith',
  'معاد': 'principles_of_faith',

  // فروع دین
  'احکام': 'branches_of_religion',
  'فقه': 'branches_of_religion',
  'خمس': 'branches_of_religion',
  'زکات': 'branches_of_religion',
  'نماز': 'branches_of_religion',
  'روزه': 'branches_of_religion',
  'حج': 'branches_of_religion',
  'جهاد': 'branches_of_religion',
  'فتوا': 'branches_of_religion',
  'استفتائات': 'branches_of_religion',
  'امر به معروف': 'branches_of_religion',
  'نهی از منکر': 'branches_of_religion',

  // قرآن و حدیث
  'قرآن': 'quran_and_hadith',
  'قرآن کریم': 'quran_and_hadith',
  'تفسیر': 'quran_and_hadith',
  'تفسیر قرآن': 'quran_and_hadith',
  'حدیث': 'quran_and_hadith',
  'احادیث': 'quran_and_hadith',
  'روایات': 'quran_and_hadith',
  'نهج البلاغه': 'quran_and_hadith',
  'صحیفه سجادیه': 'quran_and_hadith',

  // فلسفه و منطق
  'فلسفه': 'philosophy_and_logic',
  'منطق': 'philosophy_and_logic',
  'کلام اسلامی': 'philosophy_and_logic',

  // سیاست و اقتصاد
  'سیاست': 'politics_and_economics',
  'اقتصاد': 'politics_and_economics',
  'حکومت': 'politics_and_economics',
  'سیاست خارجی': 'politics_and_economics',
  'انقلاب اسلامی': 'politics_and_economics',

  // فرهنگ، هنر و موسیقی
  'فرهنگ': 'culture_arts_music',
  'هنر': 'culture_arts_music',
  'موسیقی': 'culture_arts_music',
  'سینما': 'culture_arts_music',
  'معماری': 'culture_arts_music',

  // شعر، ادبیات و خاطرات
  'شعر': 'literature_memoirs',
  'ادبیات': 'literature_memoirs',
  'ادبیات فارسی': 'literature_memoirs',
  'ادبیات عرب': 'literature_memoirs',
  'خاطرات': 'literature_memoirs',
  'زندگی نامه': 'literature_memoirs',
  'داستان': 'literature_memoirs',
  'رمان': 'literature_memoirs',

  // کتاب و کتاب‌خوانی
  'کتاب شناسی': 'books_and_reading',
  'کتابخوانی': 'books_and_reading',
  'کتاب و مطالعه': 'books_and_reading',

  // خانواده و جامعه
  'خانواده': 'family_and_society',
  'جامعه': 'family_and_society',
  'اجتماع': 'family_and_society',
  'زنان': 'family_and_society',
  'جوانان': 'family_and_society',

  // آموزش و تربیت اسلامی
  'آموزش اسلامی': 'islamic_education',
  'تعلیم و تربیت': 'islamic_education',
  'اخلاق': 'islamic_education',
  'سبک زندگی': 'islamic_education',

  // حوزه‌ها و دانشگاه‌ها
  'حوزه': 'seminaries_universities',
  'حوزه علمیه': 'seminaries_universities',
  'دانشگاه': 'seminaries_universities',
  'طلبه': 'seminaries_universities',

  // علوم و فناوری
  'علوم': 'science_and_technology',
  'فناوری': 'science_and_technology',
  'تکنولوژی': 'science_and_technology',
  'پزشکی': 'science_and_technology',
  'مهندسی': 'science_and_technology',

  // حقوق، حقوق بشر و روابط بین‌الملل
  'حقوق': 'law_and_human_rights',
  'حقوق بشر': 'law_and_human_rights',
  'حقوق بین الملل': 'law_and_human_rights',
  'حقوق بین‌الملل': 'law_and_human_rights',
  'روابط بین الملل': 'law_and_human_rights',
  'روابط بین‌الملل': 'law_and_human_rights',
  'حقوق شهروندی': 'law_and_human_rights',
  'حقوق اساسی': 'law_and_human_rights',
  'حقوق اسلامی': 'law_and_human_rights',
  'قانون': 'law_and_human_rights',
  'قوانین': 'law_and_human_rights',
  'قضا': 'law_and_human_rights',
  'قضاوت': 'law_and_human_rights',
};

String _categoryFor(String subject) {
  return _subjectCategories[_normalize(subject)] ?? 'other';
}

String _makeTag(String value) {
  final normalized = _normalize(value);
  return '#${normalized.replaceAll(' ', '_')}';
}

/// Builds the subject index exclusively from imported Excel subjects.
/// Persian titles are never used to infer subjects.
SubjectIndex classifyBooks(List<Book> books) {
  final grouped =
      <String, Map<SubjectDefinition, List<Book>>>{};

  final categoryTitles = {
    for (final category in subjectCategories)
      category.id: category.title,
  };

  for (final book in books) {
    final rawSubjects = book.subjects?.trim() ?? '';

    if (rawSubjects.isEmpty) continue;

    final terms = rawSubjects
        .split(RegExp(r'[,،;؛|\n\r]+'))
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet();

    final importedHashtags = (book.hashtags ?? '')
        .split(RegExp(r'[,،;؛|\n\r]+'))
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty);

    for (final term in terms) {
      final categoryId = _categoryFor(term);
      final categoryTitle =
          categoryTitles[categoryId] ?? categoryTitles['other']!;

      final tags = <String>{
        _makeTag(term),
        ...importedHashtags.map(
          (value) => value.startsWith('#')
              ? value
              : _makeTag(value),
        ),
      }.toList(growable: false);

      final definition = SubjectDefinition(
        id: 'subject:$categoryId:${_normalize(term)}',
        categoryId: categoryId,
        categoryTitle: categoryTitle,
        title: term,
        tags: tags,
        keywords: [term],
      );

      final categorySubjects = grouped.putIfAbsent(
        categoryId,
        () => <SubjectDefinition, List<Book>>{},
      );

      final subjectBooks = categorySubjects.putIfAbsent(
        definition,
        () => <Book>[],
      );

      if (!subjectBooks.any((item) => item.id == book.id)) {
        subjectBooks.add(book);
      }
    }
  }

  final orderedCategories =
      <String, Map<SubjectDefinition, List<Book>>>{};

  for (final category in subjectCategories) {
    final categorySubjects = grouped[category.id];

    if (categorySubjects == null ||
        categorySubjects.isEmpty) {
      continue;
    }

    final sortedEntries = categorySubjects.entries.toList()
      ..sort((a, b) =>
          a.key.title.compareTo(b.key.title));

    orderedCategories[category.id] = {
      for (final entry in sortedEntries)
        entry.key: List<Book>.unmodifiable(entry.value),
    };
  }

  return SubjectIndex(
    categories: subjectCategories,
    subjectsByCategory: orderedCategories,
  );
}
