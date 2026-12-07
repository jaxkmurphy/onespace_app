import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/child_profile.dart';
import '../models/staff_profile.dart';
import '../services/classroom_session_service.dart';
import '../services/firestore_service.dart';

class StaffRotaPage extends StatefulWidget {
  const StaffRotaPage({
    super.key,
    required this.schoolId,
    required this.classroomId,
    this.staff,
    this.admin = false,
    this.editable = false,
    this.targetStaffId,
  });

  factory StaffRotaPage.forProfile(
    StaffProfile staff, {
    bool editable = false,
    String? targetStaffId,
  }) {
    final session = ClassroomSessionService.instance;
    return StaffRotaPage(
      schoolId: session.requireSchoolId,
      classroomId: session.requireClassroomId,
      staff: staff,
      editable: editable,
      targetStaffId: targetStaffId,
    );
  }

  final String schoolId;
  final String classroomId;
  final StaffProfile? staff;
  final bool admin;
  final bool editable;
  final String? targetStaffId;

  @override
  State<StaffRotaPage> createState() => _StaffRotaPageState();
}

class _StaffRotaPageState extends State<StaffRotaPage> {
  final _service = FirestoreService();
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  String? _staffId;

  late final _classroom = FirebaseFirestore.instance
      .collection('schools')
      .doc(widget.schoolId)
      .collection('classrooms')
      .doc(widget.classroomId);
  late final _staff = _service.getClassroomStaffProfiles(
    schoolId: widget.schoolId,
    classroomId: widget.classroomId,
  );
  late final _children = _service.getClassroomChildProfiles(
    schoolId: widget.schoolId,
    classroomId: widget.classroomId,
  );
  late final _settings = _classroom
      .collection('rota_settings')
      .doc('checklist');
  late final _settingsStream = _settings.snapshots();
  late var _dayStream = _day.snapshots();
  DocumentReference<Map<String, dynamic>> get _day => _classroom
      .collection('rota_days')
      .doc(
        '${_date.year}-${_date.month.toString().padLeft(2, '0')}-'
        '${_date.day.toString().padLeft(2, '0')}',
      );

  Future<void> _save(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseException {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.error)));
      }
    }
  }

  Future<void> _change(
    DocumentReference<Map<String, dynamic>> day,
    String group,
    String id,
    Object? value,
  ) => _save(
    () => day.set({
      group: {id: value ?? FieldValue.delete()},
    }, SetOptions(merge: true)),
  );

  Map<String, dynamic> _map(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : {};

  Future<void> _editSlot(
    StaffProfile staff,
    List<ChildProfile> pupils, {
    String? id,
    Map<String, dynamic>? slot,
    int? initialStart,
    int? initialEnd,
  }) async {
    final day = _day;
    final l10n = context.l10n;
    var title = slot?['title'] as String? ?? '';
    var instruction = slot?['instruction'] as String? ?? '';
    var start = slot?['start'] as int? ?? initialStart ?? 540;
    var end = slot?['end'] as int? ?? initialEnd ?? 570;
    final selected = Set<String>.from(slot?['pupils'] as List? ?? []);
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder: (context, update) {
              Future<void> pick(bool isStart) async {
                final value = isStart ? start : end;
                final time = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(hour: value ~/ 60, minute: value % 60),
                );
                if (time == null || !context.mounted) return;
                update(() {
                  if (isStart) {
                    start = time.hour * 60 + time.minute;
                  } else {
                    end = time.hour * 60 + time.minute;
                  }
                });
              }

              return AlertDialog(
                title: Text(id == null ? l10n.rotaSlot : l10n.edit),
                scrollable: true,
                content: SizedBox(
                  width: 440,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OutlinedButton(
                        onPressed: () => pick(true),
                        child: Text('${l10n.rotaStart}: ${_time(start)}'),
                      ),
                      OutlinedButton(
                        onPressed: () => pick(false),
                        child: Text('${l10n.rotaEnd}: ${_time(end)}'),
                      ),
                      TextFormField(
                        initialValue: title,
                        maxLength: 80,
                        decoration: InputDecoration(
                          labelText: l10n.activityName,
                        ),
                        onChanged: (value) => update(() => title = value),
                      ),
                      TextFormField(
                        initialValue: instruction,
                        maxLength: 160,
                        decoration: InputDecoration(labelText: l10n.rotaWhere),
                        onChanged: (value) => instruction = value,
                      ),
                      Text(l10n.rotaSupporting),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final pupil in pupils)
                            FilterChip(
                              label: Text(pupil.name),
                              selected: selected.contains(pupil.id),
                              onSelected:
                                  (on) => update(() {
                                    if (on) {
                                      selected.add(pupil.id);
                                    } else {
                                      selected.remove(pupil.id);
                                    }
                                  }),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l10n.cancel),
                  ),
                  FilledButton(
                    onPressed:
                        end <= start || title.trim().isEmpty
                            ? null
                            : () => Navigator.pop(context, <String, dynamic>{
                              'staff': staff.id,
                              'title': title.trim(),
                              'start': start,
                              'end': end,
                              'instruction': instruction.trim(),
                              'pupils': selected.toList(),
                            }),
                    child: Text(l10n.save),
                  ),
                ],
              );
            },
          ),
    );
    if (result != null && mounted) {
      await _change(day, 'slots', id ?? day.collection('ids').doc().id, result);
    }
  }

  String _time(int minutes) =>
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60).format(context);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.rota)),
    body: StreamBuilder(
      stream: _staff,
      builder:
          (context, staffSnapshot) => StreamBuilder(
            stream: _children,
            builder:
                (context, pupilSnapshot) => StreamBuilder(
                  stream: _dayStream,
                  builder:
                      (context, daySnapshot) => StreamBuilder(
                        stream: _settingsStream,
                        builder: (context, settingsSnapshot) {
                          if (staffSnapshot.hasError ||
                              pupilSnapshot.hasError ||
                              daySnapshot.hasError ||
                              settingsSnapshot.hasError) {
                            return Center(child: Text(context.l10n.error));
                          }
                          if (daySnapshot.connectionState ==
                                  ConnectionState.waiting ||
                              !staffSnapshot.hasData ||
                              !pupilSnapshot.hasData ||
                              !daySnapshot.hasData ||
                              !settingsSnapshot.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          final staff = staffSnapshot.data!;
                          final snas =
                              staff
                                  .where((p) => p.staffRole == StaffRole.sna)
                                  .toList();
                          final choices =
                              widget.staff?.staffRole == StaffRole.sna
                                  ? snas
                                      .where((p) => p.id == widget.staff!.id)
                                      .toList()
                                  : snas;
                          final day = _day;
                          final data = daySnapshot.data!.data() ?? {};
                          final covers = _map(data['covers']);
                          final targetStaffId = widget.targetStaffId;
                          if (targetStaffId != null) {
                            choices.removeWhere((p) => p.id != targetStaffId);
                          }
                          if (!widget.admin &&
                              widget.staff?.staffRole != StaffRole.sna) {
                            choices.removeWhere(
                              (p) =>
                                  covers[p.id] != widget.staff?.id ||
                                  widget.staff == null,
                            );
                          }
                          final selected =
                              choices
                                  .where((p) => p.id == _staffId)
                                  .firstOrNull ??
                              choices.firstOrNull;
                          return _body(
                            day,
                            data,
                            settingsSnapshot.data!.data(),
                            staff,
                            choices,
                            selected,
                            pupilSnapshot.data!,
                          );
                        },
                      ),
                ),
          ),
    ),
  );

  Widget _body(
    DocumentReference<Map<String, dynamic>> day,
    Map<String, dynamic> data,
    Map<String, dynamic>? settings,
    List<StaffProfile> staff,
    List<StaffProfile> choices,
    StaffProfile? selected,
    List<ChildProfile> pupils,
  ) {
    final l10n = context.l10n;
    final absent = _map(data['absent']);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final material = MaterialLocalizations.of(context);
    final monday = DateTime(
      _date.year,
      _date.month,
      _date.day - _date.weekday + 1,
    );
    final checks = _map(data['checks']);
    final covers = _map(data['covers']);
    final slots =
        _map(data['slots']).entries
            .where(
              (entry) =>
                  selected != null && _map(entry.value)['staff'] == selected.id,
            )
            .toList()
          ..sort(
            (a, b) => (_map(a.value)['start'] as int).compareTo(
              _map(b.value)['start'] as int,
            ),
          );
    final canEdit =
        widget.admin ||
        (widget.editable &&
            selected != null &&
            widget.staff?.id == selected.id);
    final timeline =
        <({int start, int end, MapEntry<String, dynamic>? entry})>[];
    var cursor = 510;
    void addGaps(int until) {
      while (cursor < until) {
        final end = (cursor + 30).clamp(cursor, until);
        timeline.add((start: cursor, end: end, entry: null));
        cursor = end;
      }
    }

    for (final entry in slots) {
      final slot = _map(entry.value);
      final start = slot['start'] as int;
      final end = slot['end'] as int;
      addGaps(start);
      timeline.add((start: start, end: end, entry: entry));
      if (end > cursor) cursor = end;
    }
    addGaps(900);
    final template = List<String>.from(
      settings?['items'] as List? ?? [l10n.rotaAttend, l10n.rotaTomorrow],
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: const Icon(Icons.view_timeline_rounded),
                ),
                title: Text(
                  material.formatFullDate(_date),
                  style: theme.textTheme.titleLarge,
                ),
                subtitle: Text(l10n.scheduleActivityCount(slots.length)),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 9),
                      child: ChoiceChip(
                        label: Text(
                          material.formatMediumDate(
                            DateTime(monday.year, monday.month, monday.day + i),
                          ),
                        ),
                        selected: _date.weekday == i + 1,
                        onSelected:
                            (_) => setState(() {
                              _date = DateTime(
                                monday.year,
                                monday.month,
                                monday.day + i,
                              );
                              _dayStream = _day.snapshots();
                            }),
                      ),
                    ),
                ],
              ),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today),
              label: Text(
                MaterialLocalizations.of(context).formatFullDate(_date),
              ),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (picked != null && mounted) {
                  setState(() {
                    _date = picked;
                    _dayStream = _day.snapshots();
                  });
                }
              },
            ),
            if (selected == null)
              ListTile(
                title: Text(
                  widget.staff?.staffRole == StaffRole.substitute
                      ? l10n.noRotaCoverForDate
                      : l10n.rotaNoStaff,
                ),
              ),
            for (final pupil in pupils.where((p) {
              final notice = _map(absent[p.id]);
              if (widget.admin) return notice['source'] == 'staff';
              return notice['source'] == 'admin' &&
                  selected != null &&
                  (checks[p.id] is Map &&
                          _map(checks[p.id])['staff'] == selected.id ||
                      slots.any(
                        (entry) =>
                            (_map(entry.value)['pupils'] as List?)?.contains(
                              p.id,
                            ) ==
                            true,
                      ));
            }))
              Card(
                child: ListTile(
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: Text(pupil.name),
                  subtitle: Text(l10n.rotaReview),
                ),
              ),
            if (selected != null) ...[
              DropdownButtonFormField<String>(
                key: ValueKey(selected.id),
                initialValue: selected.id,
                isExpanded: true,
                items: [
                  for (final p in choices)
                    DropdownMenuItem(value: p.id, child: Text(p.name)),
                ],
                onChanged: (value) => setState(() => _staffId = value),
              ),
              if (widget.admin)
                DropdownButtonFormField<String>(
                  key: ValueKey(
                    '${selected.id}-${day.id}-${covers[selected.id]}',
                  ),
                  initialValue:
                      staff.any(
                            (p) =>
                                p.id == covers[selected.id] &&
                                p.staffRole == StaffRole.substitute,
                          )
                          ? covers[selected.id] as String
                          : '',
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.rotaCover),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('—')),
                    for (final p in staff.where(
                      (p) => p.staffRole == StaffRole.substitute,
                    ))
                      DropdownMenuItem(value: p.id, child: Text(p.name)),
                  ],
                  onChanged:
                      (value) => _change(
                        day,
                        'covers',
                        selected.id,
                        value == '' ? null : value,
                      ),
                ),
              if (canEdit)
                TextButton.icon(
                  onPressed: () => _editSlot(selected, pupils),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.rotaSlot),
                ),
              _RotaTimeline(
                key: ValueKey('${day.id}-${selected.id}'),
                children: [
                  for (final item in timeline)
                    Builder(
                      builder: (context) {
                        final entry = item.entry;
                        if (entry == null) {
                          return Row(
                            children: [
                              SizedBox(
                                width: 76,
                                child: Text(
                                  _time(item.start),
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                              Expanded(
                                child: Card(
                                  child: ListTile(
                                    leading: Icon(
                                      canEdit
                                          ? Icons.add_circle_outline
                                          : Icons.schedule,
                                    ),
                                    title: Text(
                                      canEdit ? l10n.tapToAddActivity : '—',
                                    ),
                                    subtitle: Text(
                                      '${_time(item.start)} – ${_time(item.end)}',
                                    ),
                                    onTap:
                                        canEdit
                                            ? () => _editSlot(
                                              selected,
                                              pupils,
                                              initialStart: item.start,
                                              initialEnd: item.end,
                                            )
                                            : null,
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                        final slot = _map(entry.value);
                        final ids = List<String>.from(
                          slot['pupils'] as List? ?? [],
                        );
                        final warning = ids.any(absent.containsKey);
                        final accent = warning ? colors.error : colors.primary;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 76,
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    top: 18,
                                    end: 10,
                                  ),
                                  child: Text(
                                    _time(slot['start'] as int),
                                    textAlign: TextAlign.end,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Card(
                                  margin: EdgeInsets.zero,
                                  clipBehavior: Clip.antiAlias,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.12),
                                      border: BorderDirectional(
                                        start: BorderSide(
                                          color: accent,
                                          width: 7,
                                        ),
                                      ),
                                    ),
                                    child: ListTile(
                                      leading: Icon(
                                        warning
                                            ? Icons.warning_amber_rounded
                                            : Icons.event_note_rounded,
                                        color: accent,
                                      ),
                                      title: Text(
                                        slot['title'] as String,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      subtitle: Text(
                                        [
                                          '${_time(slot['start'] as int)} – ${_time(slot['end'] as int)}',
                                          for (final p in pupils.where(
                                            (p) => ids.contains(p.id),
                                          ))
                                            p.name,
                                          if ((slot['instruction'] as String? ??
                                                  '')
                                              .isNotEmpty)
                                            slot['instruction'] as String,
                                          if (warning) l10n.rotaReview,
                                        ].join('\n'),
                                      ),
                                      onTap:
                                          canEdit
                                              ? () => _editSlot(
                                                selected,
                                                pupils,
                                                id: entry.key,
                                                slot: slot,
                                              )
                                              : null,
                                      trailing:
                                          canEdit
                                              ? IconButton(
                                                tooltip: l10n.delete,
                                                icon: const Icon(
                                                  Icons.delete_outline,
                                                ),
                                                onPressed:
                                                    () => _change(
                                                      day,
                                                      'slots',
                                                      entry.key,
                                                      null,
                                                    ),
                                              )
                                              : null,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
              ExpansionTile(
                title: Text(l10n.rotaCheck),
                initiallyExpanded: true,
                children: [
                  if (widget.admin)
                    TextButton(
                      onPressed: () => _editTemplate(template),
                      child: Text(l10n.rotaTemplate),
                    ),
                  for (final pupil in pupils)
                    Builder(
                      builder: (context) {
                        final check = _map(checks[pupil.id]);
                        final assigned = check['staff'] == selected.id;
                        if (!assigned && (!canEdit || check.isNotEmpty)) {
                          return const SizedBox.shrink();
                        }
                        final items = List<String>.from(
                          check['items'] as List? ?? [],
                        );
                        final done = List<int>.from(
                          check['done'] as List? ?? [],
                        );
                        return ExpansionTile(
                          title: Text(pupil.name),
                          subtitle: Text(
                            absent.containsKey(pupil.id)
                                ? l10n.rotaAbsent
                                : '${done.length}/${items.length}',
                          ),
                          trailing:
                              canEdit
                                  ? Checkbox(
                                    value: assigned,
                                    onChanged:
                                        (on) => _change(
                                          day,
                                          'checks',
                                          pupil.id,
                                          on == true
                                              ? {
                                                'staff': selected.id,
                                                'items': template,
                                                'done': <int>[],
                                              }
                                              : null,
                                        ),
                                  )
                                  : null,
                          children: [
                            if (assigned)
                              for (var i = 0; i < items.length; i++)
                                CheckboxListTile(
                                  title: Text(items[i]),
                                  value: done.contains(i),
                                  onChanged:
                                      absent.containsKey(pupil.id)
                                          ? null
                                          : (on) {
                                            final next = {...done};
                                            if (on == true) {
                                              next.add(i);
                                            } else {
                                              next.remove(i);
                                            }
                                            _change(day, 'checks', pupil.id, {
                                              ...check,
                                              'done': next.toList(),
                                              'completedAt':
                                                  next.length == items.length
                                                      ? FieldValue.serverTimestamp()
                                                      : null,
                                              'completedByProfile':
                                                  next.length == items.length
                                                      ? widget.staff?.id
                                                      : null,
                                            });
                                          },
                                ),
                          ],
                        );
                      },
                    ),
                ],
              ),
            ],
            ExpansionTile(
              title: Text('${l10n.rotaAbsent} (${absent.length})'),
              children: [
                for (final pupil in pupils)
                  SwitchListTile(
                    title: Text(pupil.name),
                    value: absent.containsKey(pupil.id),
                    onChanged:
                        widget.admin || widget.staff != null
                            ? (on) => _change(
                              day,
                              'absent',
                              pupil.id,
                              on
                                  ? {
                                    'at': FieldValue.serverTimestamp(),
                                    'source': widget.admin ? 'admin' : 'staff',
                                  }
                                  : null,
                            )
                            : null,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editTemplate(List<String> items) async {
    var draft = items.join('\n');
    final saved = await showDialog<List<String>>(
      context: context,
      builder:
          (context) => AlertDialog(
            scrollable: true,
            title: Text(context.l10n.rotaTemplate),
            content: TextFormField(
              initialValue: draft,
              maxLines: 5,
              maxLength: 1000,
              decoration: InputDecoration(labelText: context.l10n.rotaLines),
              onChanged: (value) => draft = value,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.l10n.cancel),
              ),
              FilledButton(
                onPressed:
                    () => Navigator.pop(
                      context,
                      draft
                          .split('\n')
                          .map((line) => line.trim())
                          .where((line) => line.isNotEmpty)
                          .toList(),
                    ),
                child: Text(context.l10n.save),
              ),
            ],
          ),
    );
    if (saved != null && saved.isNotEmpty && mounted) {
      await _save(() => _settings.set({'items': saved}));
    }
  }
}

class _RotaTimeline extends StatefulWidget {
  const _RotaTimeline({super.key, required this.children});

  final List<Widget> children;

  @override
  State<_RotaTimeline> createState() => _RotaTimelineState();
}

class _RotaTimelineState extends State<_RotaTimeline> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
    child: SizedBox(
      height: 6 * 104,
      child: Scrollbar(
        controller: _controller,
        thumbVisibility: true,
        child: ListView.builder(
          primary: false,
          controller: _controller,
          padding: const EdgeInsetsDirectional.only(end: 12),
          itemBuilder:
              (context, index) => ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 104),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: widget.children[index],
                ),
              ),
          itemCount: widget.children.length,
        ),
      ),
    ),
  );
}
