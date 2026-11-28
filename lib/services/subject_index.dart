import '../models/book.dart';

class SubjectDefinition {
  const SubjectDefinition({
    required this.id,
    required this.title,
    required this.tags,
    required this.keywords,
  });

  final String id;
  final String title;
  final List<String> tags;
  final List<String> keywords;

  bool matches(Book book) {
    final text = '${book.title} ${book.persianTitle ?? ''}'.toLowerCase();
    return keywords.any((word) => text.contains(word.toLowerCase()));
  }
}

/// Controlled subject vocabulary. Matching uses only words present in the
/// catalog title fields; no book is assigned a subject from outside metadata.
const subjectDefinitions = <SubjectDefinition>[
  SubjectDefinition(
    id: 'quran',
    title: 'قرآن و معارف اسلامی',
    tags: ['#قرآن', '#توحید', '#اسلام', '#معارف_اسلامی'],
    keywords: ['قرآن', 'quran', 'qur’an', 'qur an', 'monotheism', 'توحید', 'اسلام', 'islam'],
  ),
  SubjectDefinition(
    id: 'ahl_al_bayt',
    title: 'اهل‌بیت و تاریخ اسلام',
    tags: ['#اهل_بیت', '#پیامبر', '#امام_علی', '#تاریخ_اسلام'],
    keywords: ['اهل بیت', 'ahl al-bayt', 'prophet', 'پیامبر', 'امام علی', 'imam ali', 'حسین', 'حسن', 'history of islam'],
  ),
  SubjectDefinition(
    id: 'leadership',
    title: 'رهبری و اندیشه سیاسی',
    tags: ['#رهبری', '#ولایت', '#اندیشه_سیاسی', '#حکومت'],
    keywords: ['رهبری', 'leadership', 'ولایت', 'حکومت', 'government', 'political thought', 'اندیشه سیاسی'],
  ),
  SubjectDefinition(
    id: 'revolution',
    title: 'انقلاب اسلامی',
    tags: ['#انقلاب_اسلامی', '#امام_خمینی', '#بیداری_اسلامی'],
    keywords: ['انقلاب اسلامی', 'islamic revolution', 'امام خمینی', 'خمینی', 'خمین', 'islamic awakening'],
  ),
  SubjectDefinition(
    id: 'palestine',
    title: 'فلسطین و مقاومت',
    tags: ['#فلسطین', '#قدس', '#مقاومت', '#غزه'],
    keywords: ['فلسطین', 'palestine', 'قدس', 'jerusalem', 'غزه', 'gaza', 'مقاومت', 'resistance', 'الاقصی', 'aqsa'],
  ),
  SubjectDefinition(
    id: 'women_family',
    title: 'زن، خانواده و جامعه',
    tags: ['#زن', '#خانواده', '#حقوق_زن', '#جامعه'],
    keywords: ['زن', 'women', 'woman', 'femme', 'family', 'خانواده', 'حقوق المرأة', 'حقوق زن'],
  ),
  SubjectDefinition(
    id: 'youth_education',
    title: 'جوانان و تربیت',
    tags: ['#جوانان', '#تربیت', '#آموزش', '#دانشجو'],
    keywords: ['جوان', 'youth', 'جوانان', 'تربیت', 'education', 'آموزش', 'دانشجو', 'student'],
  ),
  SubjectDefinition(
    id: 'ethics_spirituality',
    title: 'اخلاق و معنویت',
    tags: ['#اخلاق', '#معنویت', '#عرفان', '#عبادت'],
    keywords: ['اخلاق', 'ethics', 'معنویت', 'spiritual', 'عرفان', 'عبادت', 'worship', 'prayer'],
  ),
  SubjectDefinition(
    id: 'economy_justice',
    title: 'اقتصاد و عدالت',
    tags: ['#اقتصاد', '#عدالت', '#کار', '#پیشرفت'],
    keywords: ['اقتصاد', 'economy', 'عدالت', 'justice', 'کار', 'work', 'پیشرفت', 'development'],
  ),
  SubjectDefinition(
    id: 'international',
    title: 'روابط بین‌الملل و جهان اسلام',
    tags: ['#روابط_بین_الملل', '#جهان_اسلام', '#وحدت'],
    keywords: ['بین الملل', 'international', 'جهان اسلام', 'muslim world', 'وحدت', 'unity', 'foreign policy'],
  ),
];

Map<SubjectDefinition, List<Book>> classifyBooks(List<Book> books) {
  final result = <SubjectDefinition, List<Book>>{};
  for (final subject in subjectDefinitions) {
    final matches = books.where(subject.matches).toList(growable: false);
    if (matches.isNotEmpty) result[subject] = matches;
  }
  return result;
}
