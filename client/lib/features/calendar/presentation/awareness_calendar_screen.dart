import 'package:flutter/material.dart';
import '../../../app/app_theme.dart';
import '../../../shared/widgets/wellness_ui.dart';
import '../domain/awareness_dates.dart';

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
String _dateLabel(DateTime date) => '${date.day} ${_months[date.month - 1]}';

class AwarenessCalendarScreen extends StatefulWidget {
  const AwarenessCalendarScreen({this.initialDate, super.key});
  final DateTime? initialDate;
  @override
  State<AwarenessCalendarScreen> createState() =>
      _AwarenessCalendarScreenState();
}

class _AwarenessCalendarScreenState extends State<AwarenessCalendarScreen> {
  late DateTime _month;
  DateTime? _selected;
  String _focus = 'All';
  bool _yearView = false;
  @override
  void initState() {
    super.initState();
    final now = widget.initialDate ?? DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  void _move(int direction) => setState(() {
    _month = _yearView
        ? DateTime(_month.year + direction, _month.month)
        : DateTime(_month.year, _month.month + direction);
    _selected = null;
  });
  @override
  Widget build(BuildContext context) {
    final yearDates = datesForYear(_month.year, focus: _focus);
    final shown = yearDates
        .where(
          (event) =>
              _yearView ||
              (_selected == null
                  ? event.month == _month.month
                  : event.includes(_selected!)),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Awareness calendar')),
      body: WellnessPage(
        children: [
          const PageIntro(
            eyebrow: 'Care throughout the year',
            title: 'Dates that make\nroom for every mind.',
            description:
                'Mental health awareness and related wellbeing observances, with a source for every date.',
          ),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.calendar_month_outlined),
                label: Text('Month'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.view_agenda_outlined),
                label: Text('Year agenda'),
              ),
            ],
            selected: {_yearView},
            onSelectionChanged: (value) => setState(() {
              _yearView = value.first;
              _selected = null;
            }),
          ),
          const SizedBox(height: 20),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children:
                  [
                        'All',
                        'Women & girls',
                        'Men & boys',
                        'Gender diversity',
                        'Young people',
                        'Everyone',
                      ]
                      .map(
                        (focus) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(focus),
                            selected: _focus == focus,
                            selectedColor: AppTheme.lime,
                            showCheckmark: false,
                            onSelected: (_) => setState(() {
                              _focus = focus;
                              _selected = null;
                            }),
                          ),
                        ),
                      )
                      .toList(),
            ),
          ),
          const SizedBox(height: 20),
          SurfaceCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: _yearView ? 'Previous year' : 'Previous month',
                      onPressed: _month.year <= 1900 ? null : () => _move(-1),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Text(
                        _yearView
                            ? '${_month.year}'
                            : '${_months[_month.month - 1]} ${_month.year}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: _yearView ? 'Next year' : 'Next month',
                      onPressed: _month.year >= 2100 ? null : () => _move(1),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                if (!_yearView) ...[
                  const SizedBox(height: 10),
                  _calendarGrid(yearDates),
                ],
                TextButton(
                  onPressed: () => setState(() {
                    final now = DateTime.now();
                    _month = DateTime(now.year, now.month);
                    _selected = null;
                  }),
                  child: const Text('Back to today'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Dots mark observances. Month-long campaigns apply every day. Filters show an observance’s focus, not who may take part.',
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.mutedInk,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          SectionTitle(
            _yearView
                ? 'Your ${_month.year} awareness agenda'
                : _selected == null
                ? 'In ${_months[_month.month - 1]}'
                : 'On ${_dateLabel(_selected!)}',
            action: _selected == null ? null : 'Whole month',
            onAction: () => setState(() => _selected = null),
          ),
          if (shown.isEmpty)
            SurfaceCard(
              color: AppTheme.mint,
              child: Column(
                children: [
                  const Icon(
                    Icons.event_available_outlined,
                    color: AppTheme.forest,
                    size: 34,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No listed observances here.',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Care matters on ordinary days, too. Try another month or explore the year agenda.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => setState(() {
                      _yearView = true;
                      _selected = null;
                    }),
                    child: const Text('See the year agenda'),
                  ),
                ],
              ),
            ),
          for (final event in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _AwarenessCard(event: event, year: _month.year),
            ),
          const SizedBox(height: 12),
          const Text(
            'Curated and checked against organizer sources on 3 December 2026. This is an educational calendar, not a complete list of local events. Campaign themes and local schedules can change; check the linked organizer for current details.',
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.mutedInk,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _calendarGrid(List<AwarenessDate> events) {
    final offset = (_month.weekday - 1) % 7;
    final count = DateTime(_month.year, _month.month + 1, 0).day;
    final cells = ((offset + count) / 7).ceil() * 7;
    final today = DateTime.now();
    return Column(
      children: [
        Row(
          children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
              .map(
                (label) => Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppTheme.mutedInk,
                      fontSize: 12,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cells,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisExtent: 48,
          ),
          itemBuilder: (context, index) {
            final day = index - offset + 1;
            if (day < 1 || day > count) return const SizedBox.shrink();
            final date = DateTime(_month.year, _month.month, day);
            final marked = events.any((event) => event.includes(date));
            final selected = _selected == date;
            final isToday =
                date.year == today.year &&
                date.month == today.month &&
                date.day == today.day;
            return Semantics(
              button: true,
              selected: selected,
              label:
                  '${_dateLabel(date)} ${date.year}${marked ? ', awareness observance' : ''}',
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => _selected = selected ? null : date),
                child: Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppTheme.forest
                        : isToday
                        ? AppTheme.mint
                        : null,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$day',
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 13,
                            color: selected ? Colors.white : AppTheme.ink,
                            fontWeight: selected || isToday
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: marked
                              ? selected
                                    ? Colors.white
                                    : AppTheme.green
                              : Colors.transparent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _AwarenessCard extends StatelessWidget {
  const _AwarenessCard({required this.event, required this.year});
  final AwarenessDate event;
  final int year;
  @override
  Widget build(BuildContext context) => SurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            Eyebrow(
              event.monthLong
                  ? 'All ${_months[event.month - 1]}'
                  : _dateLabel(event.start(year)),
            ),
            Text(
              '· ${event.focus}',
              style: const TextStyle(color: AppTheme.mutedInk, fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(event.title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        Text(event.description),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(
              visualDensity: VisualDensity.compact,
              label: Text(
                event.mentalHealth ? 'Mental health' : 'Related wellbeing',
                style: const TextStyle(fontSize: 10),
              ),
              backgroundColor: AppTheme.mint,
              side: BorderSide.none,
            ),
            Chip(
              visualDensity: VisualDensity.compact,
              label: Text(event.region, style: const TextStyle(fontSize: 10)),
              backgroundColor: AppTheme.paper,
              side: BorderSide.none,
            ),
          ],
        ),
        TextButton.icon(
          onPressed: () => openResource(context, event.url),
          icon: const Icon(Icons.open_in_new_rounded, size: 15),
          label: Text('Source: ${event.source}', softWrap: true),
        ),
      ],
    ),
  );
}
