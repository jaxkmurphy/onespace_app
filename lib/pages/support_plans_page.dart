import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/firestore_service.dart';

class SupportPlansPage extends StatefulWidget {
  const SupportPlansPage({
    super.key,
    required this.schoolId,
    required this.classroomId,
  });
  final String schoolId, classroomId;

  @override
  State<SupportPlansPage> createState() => _SupportPlansPageState();
}

class _SupportPlansPageState extends State<SupportPlansPage> {
  late final _pupils = FirestoreService().getClassroomChildProfiles(
    schoolId: widget.schoolId,
    classroomId: widget.classroomId,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.supportPlansTitle)),
    body: StreamBuilder(
      stream: _pupils,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text(context.l10n.error));
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final pupils = [
          ...snapshot.data!,
        ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return _PlanList(
          children: [
            _PlanBanner(
              title: context.l10n.supportPlansTitle,
              subtitle: context.l10n.supportPlansIntro,
            ),
            const SizedBox(height: 16),
            if (pupils.isEmpty)
              _EmptyPlan(
                icon: Icons.people_outline,
                label: context.l10n.aboutMeEmpty,
              ),
            for (final pupil in pupils)
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 8,
                  ),
                  leading: const _PlanBadge(icon: Icons.person_outline),
                  title: Text(
                    pupil.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap:
                      () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder:
                              (_) => _PupilPlan(
                                name: pupil.name,
                                goals: FirebaseFirestore.instance
                                    .collection('schools')
                                    .doc(widget.schoolId)
                                    .collection('classrooms')
                                    .doc(widget.classroomId)
                                    .collection('pupil_support_plans')
                                    .doc(pupil.id)
                                    .collection('goals'),
                              ),
                        ),
                      ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _GoalReviews extends StatefulWidget {
  const _GoalReviews({super.key, required this.goal, required this.onEdit});
  final DocumentReference<Map<String, dynamic>> goal;
  final VoidCallback? onEdit;

  @override
  State<_GoalReviews> createState() => _GoalReviewsState();
}

class _GoalReviewsState extends State<_GoalReviews> {
  late final _reviews = widget.goal.collection('reviews');
  late final _stream =
      _reviews.orderBy('createdAt', descending: true).snapshots();
  bool _saving = false;

  Map<String, String> _outcomes(BuildContext context) => {
    'continue': context.l10n.goalReviewContinue,
    'adjust': context.l10n.goalReviewAdjust,
    'close': context.l10n.goalReviewClose,
  };

  Future<void> _add() async {
    setState(() => _saving = true);
    var notes = '';
    var outcome = 'continue';
    try {
      final result = await showDialog<bool>(
        context: context,
        builder:
            (context) => StatefulBuilder(
              builder: (context, update) {
                final l10n = context.l10n;
                return AlertDialog(
                  title: Text(l10n.goalReviewAdd),
                  scrollable: true,
                  content: SizedBox(
                    width: 520,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: outcome,
                          isExpanded: true,
                          items: [
                            for (final entry in _outcomes(context).entries)
                              DropdownMenuItem(
                                value: entry.key,
                                child: Text(entry.value),
                              ),
                          ],
                          onChanged: (value) => outcome = value ?? 'continue',
                        ),
                        TextField(
                          maxLength: 800,
                          minLines: 3,
                          maxLines: 6,
                          decoration: InputDecoration(
                            labelText: l10n.goalReviewNotes,
                          ),
                          onChanged: (value) => update(() => notes = value),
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
                          notes.trim().isEmpty
                              ? null
                              : () => Navigator.pop(context, true),
                      child: Text(l10n.save),
                    ),
                  ],
                );
              },
            ),
      );
      if (result != true || !mounted) return;
      await _reviews.add({
        'notes': notes.trim(),
        'outcome': outcome,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.error)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _stream,
    builder: (context, snapshot) {
      final l10n = context.l10n;
      if (snapshot.hasError) return ListTile(title: Text(l10n.error));
      if (!snapshot.hasData) return const LinearProgressIndicator();
      final reviews = snapshot.data!.docs;
      final closed =
          reviews.isNotEmpty && reviews.first.data()['outcome'] == 'close';
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.goalReviewHistory,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (closed)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Chip(
                  avatar: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(l10n.goalReviewClosed),
                ),
              ),
            if (!closed)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: _saving ? null : widget.onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(l10n.edit),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _saving ? null : _add,
                    icon: const Icon(Icons.add),
                    label: Text(l10n.goalReviewAdd),
                  ),
                ],
              ),
            if (reviews.isEmpty)
              _EmptyPlan(icon: Icons.history, label: l10n.goalReviewEmpty),
            for (final review in reviews)
              Card.filled(
                child: ListTile(
                  leading: _PlanBadge(
                    icon: switch (review.data()['outcome']) {
                      'adjust' => Icons.tune_rounded,
                      'close' => Icons.check_circle_outline,
                      _ => Icons.arrow_forward_rounded,
                    },
                    color: switch (review.data()['outcome']) {
                      'adjust' => const Color(0xFF99510D),
                      'close' => const Color(0xFF227247),
                      _ => const Color(0xFF375FAD),
                    },
                  ),
                  title: Text(
                    _outcomes(context)[review.data()['outcome']] ?? '',
                  ),
                  subtitle: Text(
                    [
                      if (review.data()['createdAt'] case final Timestamp stamp)
                        MaterialLocalizations.of(
                          context,
                        ).formatFullDate(stamp.toDate()),
                      review.data()['notes'] as String,
                    ].join('\n'),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

const _planAccent = Color(0xFF6741A5);

class _PlanBadge extends StatelessWidget {
  const _PlanBadge({required this.icon, this.color = _planAccent});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    backgroundColor: color.withValues(alpha: .13),
    foregroundColor: color,
    child: Icon(icon, size: 21),
  );
}

class _PlanBanner extends StatelessWidget {
  const _PlanBanner({required this.title, required this.subtitle});
  final String title, subtitle;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFF4F327E), _planAccent]),
      borderRadius: BorderRadius.circular(26),
    ),
    child: Row(
      children: [
        const CircleAvatar(
          radius: 26,
          backgroundColor: Colors.white24,
          foregroundColor: Colors.white,
          child: Icon(Icons.flag_outlined),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(color: Colors.white)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _EmptyPlan extends StatelessWidget {
  const _EmptyPlan({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Card.filled(
    child: ListTile(leading: _PlanBadge(icon: icon), title: Text(label)),
  );
}

class _GoalStatusBadge extends StatefulWidget {
  const _GoalStatusBadge({super.key, required this.goal});
  final DocumentReference<Map<String, dynamic>> goal;

  @override
  State<_GoalStatusBadge> createState() => _GoalStatusBadgeState();
}

class _GoalStatusBadgeState extends State<_GoalStatusBadge> {
  late final _latest =
      widget.goal
          .collection('reviews')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .snapshots();

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _latest,
    builder: (context, snapshot) {
      if (snapshot.hasError || !snapshot.hasData) {
        return const SizedBox.shrink();
      }
      final reviews = snapshot.data!.docs;
      final closed =
          reviews.isNotEmpty && reviews.first.data()['outcome'] == 'close';
      final colors = Theme.of(context).colorScheme;
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: Chip(
          backgroundColor:
              closed ? colors.surfaceContainerHighest : colors.primaryContainer,
          avatar: Icon(
            closed ? Icons.check_circle_outline : Icons.flag_outlined,
            size: 18,
          ),
          label: Text(
            closed ? context.l10n.goalReviewClosed : context.l10n.goalActive,
          ),
        ),
      );
    },
  );
}

class _PlanList extends StatelessWidget {
  const _PlanList({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 936),
      child: ListView(padding: const EdgeInsets.all(18), children: children),
    ),
  );
}

class _PupilPlan extends StatefulWidget {
  const _PupilPlan({required this.name, required this.goals});
  final String name;
  final CollectionReference<Map<String, dynamic>> goals;

  @override
  State<_PupilPlan> createState() => _PupilPlanState();
}

class _PupilPlanState extends State<_PupilPlan> {
  late final _stream = widget.goals.orderBy('review').snapshots();
  bool _editing = false;

  Future<void> _edit([
    QueryDocumentSnapshot<Map<String, dynamic>>? existing,
  ]) async {
    if (_editing) return;
    setState(() => _editing = true);
    final data = existing?.data() ?? {};
    var goal = data['goal'] as String? ?? '';
    var strategy = data['strategy'] as String? ?? '';
    var review = (data['review'] as Timestamp?)?.toDate();
    final form = GlobalKey<FormState>();
    try {
      final saved = await showDialog<bool>(
        context: context,
        builder:
            (context) => StatefulBuilder(
              builder: (context, update) {
                final l10n = context.l10n;
                return AlertDialog(
                  title: Text(
                    existing == null ? l10n.supportPlansAdd : l10n.edit,
                  ),
                  scrollable: true,
                  content: SizedBox(
                    width: 520,
                    child: Form(
                      key: form,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            initialValue: goal,
                            maxLength: 400,
                            maxLines: 3,
                            decoration: InputDecoration(
                              labelText: l10n.supportPlansGoal,
                            ),
                            onChanged: (value) => goal = value,
                            validator:
                                (value) =>
                                    value!.trim().isEmpty
                                        ? l10n.supportPlansGoal
                                        : null,
                          ),
                          TextFormField(
                            initialValue: strategy,
                            maxLength: 800,
                            maxLines: 4,
                            decoration: InputDecoration(
                              labelText: l10n.supportPlansStrategy,
                            ),
                            onChanged: (value) => strategy = value,
                            validator:
                                (value) =>
                                    value!.trim().isEmpty
                                        ? l10n.supportPlansStrategy
                                        : null,
                          ),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: Text(
                              review == null
                                  ? l10n.supportPlansPickDate
                                  : MaterialLocalizations.of(
                                    context,
                                  ).formatFullDate(review!),
                            ),
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: review ?? DateTime.now(),
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2100),
                              );
                              if (date != null && context.mounted) {
                                update(() => review = date);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(l10n.cancel),
                    ),
                    FilledButton(
                      onPressed:
                          review == null
                              ? null
                              : () {
                                if (form.currentState!.validate()) {
                                  Navigator.pop(context, true);
                                }
                              },
                      child: Text(l10n.save),
                    ),
                  ],
                );
              },
            ),
      );
      if (saved != true || !mounted) return;
      await (existing?.reference ?? widget.goals.doc()).set({
        'goal': goal.trim(),
        'strategy': strategy.trim(),
        'review': Timestamp.fromDate(
          DateTime.utc(review!.year, review!.month, review!.day),
        ),
      });
    } on FirebaseException {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.error)));
      }
    } finally {
      if (mounted) setState(() => _editing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.name)),
    body: StreamBuilder(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text(context.l10n.error));
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final goals = snapshot.data!.docs;
        final l10n = context.l10n;
        return _PlanList(
          children: [
            _PlanBanner(title: widget.name, subtitle: l10n.supportPlansTitle),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.icon(
                onPressed: _editing ? null : () => _edit(),
                icon: const Icon(Icons.add),
                label: Text(l10n.supportPlansAdd),
              ),
            ),
            if (goals.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: _EmptyPlan(
                  icon: Icons.flag_outlined,
                  label: l10n.supportPlansEmpty,
                ),
              ),
            for (final goal in goals)
              Card(
                margin: const EdgeInsets.only(top: 12),
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  key: PageStorageKey(goal.reference.path),
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  leading: const _PlanBadge(icon: Icons.flag_outlined),
                  title: Text(
                    goal.data()['goal'] as String,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _GoalStatusBadge(
                          key: ValueKey(goal.reference.path),
                          goal: goal.reference,
                        ),
                        Text(
                          l10n.supportPlansStrategy,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(goal.data()['strategy'] as String),
                        const SizedBox(height: 8),
                        Text(
                          '${l10n.supportPlansReview}: ${MaterialLocalizations.of(context).formatFullDate((goal.data()['review'] as Timestamp).toDate().toUtc())}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  children: [
                    _GoalReviews(
                      key: ValueKey(goal.id),
                      goal: goal.reference,
                      onEdit: _editing ? null : () => _edit(goal),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}
