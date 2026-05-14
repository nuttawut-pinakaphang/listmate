import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:listmate/theme/listmate_palette.dart';

class DateRangePickerSheet extends StatefulWidget {
  final DateTimeRange? initialRange;

  const DateRangePickerSheet({super.key, this.initialRange});

  @override
  State<DateRangePickerSheet> createState() => _DateRangePickerSheetState();
}

class _DateRangePickerSheetState extends State<DateRangePickerSheet> {
  late DateTime _focusedDay;
  DateTime? _rangeStart;
  DateTime? _rangeEnd;
  bool _showYearMonthPicker = false;

  final DateTime _firstDay = DateTime(2020);
  final DateTime _lastDay = DateTime.now();

  static const _thaiMonths = [
    'ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.',
    'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.',
  ];

  @override
  void initState() {
    super.initState();
    _rangeStart = widget.initialRange?.start;
    _rangeEnd = widget.initialRange?.end;
    _focusedDay = widget.initialRange?.start ?? DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final year = _focusedDay.year;
    final monthLabel = '${_thaiMonths[_focusedDay.month - 1]} $year';

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 4),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  color: ListmatePalette.primary,
                  onPressed: () {
                    final prev = DateTime(_focusedDay.year, _focusedDay.month - 1);
                    if (!prev.isBefore(DateTime(_firstDay.year, _firstDay.month))) {
                      setState(() => _focusedDay = prev);
                    }
                  },
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _showYearMonthPicker = !_showYearMonthPicker),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          monthLabel,
                          style: GoogleFonts.kanit(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: ListmatePalette.primary,
                          ),
                        ),
                        Icon(
                          _showYearMonthPicker ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                          color: ListmatePalette.primary,
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  color: ListmatePalette.primary,
                  onPressed: () {
                    final next = DateTime(_focusedDay.year, _focusedDay.month + 1);
                    if (!next.isAfter(DateTime(_lastDay.year, _lastDay.month))) {
                      setState(() => _focusedDay = next);
                    }
                  },
                ),
              ],
            ),
          ),
          if (_showYearMonthPicker)
            _buildYearMonthPicker()
          else
            TableCalendar(
              firstDay: _firstDay,
              lastDay: _lastDay,
              focusedDay: _focusedDay,
              rangeStartDay: _rangeStart,
              rangeEndDay: _rangeEnd,
              rangeSelectionMode: RangeSelectionMode.enforced,
              headerVisible: false,
              onRangeSelected: (start, end, focused) {
                setState(() {
                  _rangeStart = start;
                  _rangeEnd = end;
                  _focusedDay = focused;
                });
              },
              onPageChanged: (focused) => setState(() => _focusedDay = focused),
              calendarStyle: CalendarStyle(
                rangeHighlightColor: ListmatePalette.primary.withValues(alpha: 0.15),
                rangeStartDecoration: const BoxDecoration(
                  color: ListmatePalette.primary,
                  shape: BoxShape.circle,
                ),
                rangeEndDecoration: const BoxDecoration(
                  color: ListmatePalette.primary,
                  shape: BoxShape.circle,
                ),
                todayDecoration: BoxDecoration(
                  color: ListmatePalette.primary.withValues(alpha: 0.25),
                  shape: BoxShape.circle,
                ),
                defaultTextStyle: GoogleFonts.kanit(fontSize: 13),
                weekendTextStyle: GoogleFonts.kanit(fontSize: 13, color: Colors.red.shade400),
                outsideTextStyle: GoogleFonts.kanit(fontSize: 13, color: Colors.grey.shade400),
                rangeStartTextStyle: GoogleFonts.kanit(fontSize: 13, color: Colors.white),
                rangeEndTextStyle: GoogleFonts.kanit(fontSize: 13, color: Colors.white),
              ),
              daysOfWeekStyle: DaysOfWeekStyle(
                weekdayStyle: GoogleFonts.kanit(fontSize: 12, color: Colors.black54),
                weekendStyle: GoogleFonts.kanit(fontSize: 12, color: Colors.red.shade400),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black87,
                      side: const BorderSide(color: ListmatePalette.border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text('ยกเลิก', style: GoogleFonts.kanit(fontSize: 15)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: (_rangeStart != null && _rangeEnd != null)
                        ? () => Navigator.pop(
                              context,
                              DateTimeRange(start: _rangeStart!, end: _rangeEnd!),
                            )
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ListmatePalette.primary,
                      disabledBackgroundColor: Colors.grey.shade300,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text('ตกลง', style: GoogleFonts.kanit(fontSize: 15, color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYearMonthPicker() {
    final currentYear = DateTime.now().year;
    final years = List.generate(currentYear - 2019, (i) => 2020 + i);

    return SizedBox(
      height: 260,
      child: Column(
        children: [
          SizedBox(
            height: 110,
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                childAspectRatio: 2.2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: years.length,
              itemBuilder: (context, i) {
                final year = years[i];
                final isSelected = year == _focusedDay.year;
                return GestureDetector(
                  onTap: () => setState(() {
                    _focusedDay = DateTime(year, _focusedDay.month);
                  }),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected ? ListmatePalette.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected ? ListmatePalette.primary : ListmatePalette.border,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$year',
                      style: GoogleFonts.kanit(
                        fontSize: 12,
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                childAspectRatio: 2.2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: 12,
              itemBuilder: (context, i) {
                final month = i + 1;
                final isSelected = month == _focusedDay.month;
                final candidate = DateTime(_focusedDay.year, month);
                final isDisabled = candidate.isAfter(DateTime(_lastDay.year, _lastDay.month)) ||
                    candidate.isBefore(DateTime(_firstDay.year, _firstDay.month));
                return GestureDetector(
                  onTap: isDisabled
                      ? null
                      : () => setState(() {
                            _focusedDay = DateTime(_focusedDay.year, month);
                            _showYearMonthPicker = false;
                          }),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected ? ListmatePalette.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isDisabled
                            ? Colors.grey.shade200
                            : isSelected
                                ? ListmatePalette.primary
                                : ListmatePalette.border,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _thaiMonths[i],
                      style: GoogleFonts.kanit(
                        fontSize: 13,
                        color: isDisabled
                            ? Colors.grey.shade400
                            : isSelected
                                ? Colors.white
                                : Colors.black87,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
