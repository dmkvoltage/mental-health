/// Curated recurring observances, verified against the linked organizers.
/// Reviewed 3 December 2026. Related wellbeing dates are labeled separately.
class AwarenessDate {
  const AwarenessDate(
    this.id,
    this.title,
    this.month,
    this.day,
    this.focus,
    this.description,
    this.source,
    this.url, {
    this.monthLong = false,
    this.maternalWednesday = false,
    this.mentalHealth = false,
    this.region = 'International',
  });
  final String id, title, focus, description, source, url, region;
  final int month, day;
  final bool monthLong, maternalWednesday, mentalHealth;
  DateTime start(int year) {
    if (maternalWednesday) {
      final first = DateTime(year, 5, 1);
      return DateTime(
        year,
        5,
        1 + (DateTime.wednesday - first.weekday + 7) % 7,
      );
    }
    return DateTime(year, month, day);
  }

  DateTime end(int year) =>
      monthLong ? DateTime(year, month + 1, 0) : start(year);
  bool includes(DateTime date) {
    final dayOnly = DateTime(date.year, date.month, date.day);
    return !dayOnly.isBefore(start(date.year)) &&
        !dayOnly.isAfter(end(date.year));
  }
}

const awarenessDates = [
  AwarenessDate(
    'women',
    'International Women’s Day',
    3,
    8,
    'Women & girls',
    'A related wellbeing observance: dignity, equality, and access to support for women and girls.',
    'United Nations',
    'https://www.un.org/en/observances/international-womens-day',
  ),
  AwarenessDate(
    'bipolar',
    'World Bipolar Day',
    3,
    30,
    'Everyone',
    'A mental health awareness day that challenges stigma around bipolar disorders.',
    'International Society for Bipolar Disorders',
    'https://www.isbd.org/world-bipolar-day/',
    mentalHealth: true,
  ),
  AwarenessDate(
    'visibility',
    'Transgender Day of Visibility',
    3,
    31,
    'Gender diversity',
    'A related wellbeing observance celebrating transgender and nonbinary people, inclusion, and belonging.',
    'GLAAD community calendar',
    'https://glaad.org/reference/calendar/',
  ),
  AwarenessDate(
    'autism',
    'World Autism Awareness Day',
    4,
    2,
    'Everyone',
    'A neurodiversity observance supporting acceptance, inclusion, and the rights of autistic people. Autism is not a mental illness.',
    'United Nations',
    'https://www.un.org/en/observances/autism-day',
  ),
  AwarenessDate(
    'health',
    'World Health Day',
    4,
    7,
    'Everyone',
    'A broader health observance: mental wellbeing is part of taking care of our health.',
    'World Health Organization',
    'https://www.who.int/campaigns/world-health-day',
  ),
  AwarenessDate(
    'mental-month',
    'Mental Health Awareness Month',
    5,
    1,
    'Everyone',
    'A month-long campaign led by Mental Health America to encourage mental health awareness and support.',
    'Mental Health America',
    'https://mhanational.org/mental-health-month/',
    monthLong: true,
    mentalHealth: true,
    region: 'United States',
  ),
  AwarenessDate(
    'maternal',
    'World Maternal Mental Health Day',
    5,
    1,
    'Women & girls',
    'A mental health awareness day focused on support during pregnancy and after birth. Observed on the first Wednesday of May.',
    'World Maternal Mental Health Day organizers',
    'https://wmmhday.org/',
    maternalWednesday: true,
    mentalHealth: true,
  ),
  AwarenessDate(
    'men-month',
    'Men’s Health Month',
    6,
    1,
    'Men & boys',
    'A broader health campaign that includes emotional wellbeing and seeking support for men and boys.',
    'Men’s Health Network',
    'https://menshealthmonth.org/',
    monthLong: true,
    region: 'United States',
  ),
  AwarenessDate(
    'self-care',
    'International Self-Care Day',
    7,
    24,
    'Everyone',
    'A broader wellbeing observance encouraging everyday care and health literacy.',
    'Global Self-Care Federation',
    'https://www.selfcarefederation.org/international-selfcare-day',
  ),
  AwarenessDate(
    'youth',
    'International Youth Day',
    8,
    12,
    'Young people',
    'A related wellbeing observance recognizing young people’s voices, participation, and needs.',
    'United Nations',
    'https://www.un.org/en/observances/international-youth-day',
  ),
  AwarenessDate(
    'prevention',
    'World Suicide Prevention Day',
    9,
    10,
    'Everyone',
    'A mental health awareness day for compassionate conversations, prevention, and access to support.',
    'World Health Organization',
    'https://www.who.int/campaigns/world-suicide-prevention-day',
    mentalHealth: true,
  ),
  AwarenessDate(
    'alzheimers',
    'World Alzheimer’s Day',
    9,
    21,
    'Everyone',
    'A brain health observance raising awareness of dementia and support for people affected and those who care for them.',
    'Alzheimer’s Disease International',
    'https://www.alzint.org/get-involved/world-alzheimers-month/',
  ),
  AwarenessDate(
    'mental-day',
    'World Mental Health Day',
    10,
    10,
    'Everyone',
    'A global day to raise mental health awareness and support access to care.',
    'World Health Organization',
    'https://www.who.int/campaigns/world-mental-health-day',
    mentalHealth: true,
  ),
  AwarenessDate(
    'girl',
    'International Day of the Girl Child',
    10,
    11,
    'Women & girls',
    'A related wellbeing observance supporting girls’ rights, dignity, and opportunities.',
    'United Nations',
    'https://www.un.org/en/civil-society/11-october-international-day-girl-child',
  ),
  AwarenessDate(
    'menopause',
    'World Menopause Day',
    10,
    18,
    'Women & girls',
    'A broader health observance supporting understanding of menopause, including emotional wellbeing during this life stage.',
    'International Menopause Society',
    'https://www.imsociety.org/education/world-menopause-day/',
  ),
  AwarenessDate(
    'men',
    'International Men’s Day',
    11,
    19,
    'Men & boys',
    'A related wellbeing observance recognizing men and boys and encouraging conversations about physical, mental, and social health.',
    'International Men’s Day',
    'https://www.internationalmensday.info/about',
  ),
  AwarenessDate(
    'violence',
    'Day for the Elimination of Violence against Women',
    11,
    25,
    'Women & girls',
    'A related wellbeing observance calling for safety, dignity, and support for women and girls affected by violence.',
    'United Nations',
    'https://www.un.org/en/observances/ending-violence-against-women-day',
  ),
  AwarenessDate(
    'disability',
    'International Day of Persons with Disabilities',
    12,
    3,
    'Everyone',
    'A related wellbeing observance supporting inclusion and accessible services, including mental health care.',
    'United Nations',
    'https://www.un.org/en/events/disabilitiesday/',
  ),
];

List<AwarenessDate> datesForYear(int year, {String focus = 'All'}) =>
    awarenessDates
        .where((event) => focus == 'All' || event.focus == focus)
        .toList()
      ..sort((a, b) => a.start(year).compareTo(b.start(year)));
