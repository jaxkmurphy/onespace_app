import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/child_profile.dart';
import '../services/firestore_service.dart';

class AboutMePage extends StatefulWidget {
  const AboutMePage({
    super.key,
    required this.schoolId,
    required this.classroomId,
    this.embedded = false,
    this.editable = true,
  });

  final String schoolId;
  final String classroomId;
  final bool embedded;
  final bool editable;

  @override
  State<AboutMePage> createState() => _AboutMePageState();
}

class _AboutMePageState extends State<AboutMePage> {
  late final _pupils = FirestoreService().getClassroomChildProfiles(
    schoolId: widget.schoolId,
    classroomId: widget.classroomId,
  );

  @override
  Widget build(BuildContext context) {
    final list = StreamBuilder<List<ChildProfile>>(
      stream: _pupils,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text(context.l10n.error));
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final pupils = [
          ...snapshot.data!,
        ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 936),
            child: ListView(
              padding: EdgeInsets.all(widget.embedded ? 18 : 16),
              children: [
                _AboutMeHeader(
                  title: context.l10n.aboutMeTitle,
                  description:
                      widget.embedded
                          ? context.l10n.aboutMeHandoverIntro
                          : context.l10n.aboutMeIntro,
                ),
                const SizedBox(height: 16),
                if (pupils.isEmpty) Text(context.l10n.aboutMeEmpty),
                for (final pupil in pupils)
                  if (widget.embedded)
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: ExpansionTile(
                        key: PageStorageKey('about-me-${pupil.id}'),
                        leading: const _PupilBadge(),
                        title: Text(
                          pupil.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        children: [
                          _InlineAboutMe(
                            schoolId: widget.schoolId,
                            classroomId: widget.classroomId,
                            pupilId: pupil.id,
                          ),
                        ],
                      ),
                    )
                  else
                    Card(
                      child: ListTile(
                        leading: const _PupilBadge(),
                        title: Text(
                          pupil.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap:
                            () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder:
                                    (_) => PupilAboutMePage(
                                      schoolId: widget.schoolId,
                                      classroomId: widget.classroomId,
                                      pupil: pupil,
                                      editable: widget.editable,
                                    ),
                              ),
                            ),
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
    if (widget.embedded) return list;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.aboutMeTitle)),
      body: list,
    );
  }
}

DocumentReference<Map<String, dynamic>> _aboutMeRef(
  String schoolId,
  String classroomId,
  String pupilId,
) => FirebaseFirestore.instance
    .collection('schools')
    .doc(schoolId)
    .collection('classrooms')
    .doc(classroomId)
    .collection('pupil_about_me')
    .doc(pupilId);

Map<String, String> _labels(BuildContext context) => {
  'strengths': context.l10n.aboutMeStrengths,
  'preferences': context.l10n.aboutMePreferences,
  'communication': context.l10n.aboutMeCommunication,
  'stressors': context.l10n.aboutMeStressors,
  'support': context.l10n.aboutMeSupport,
};

class _InlineAboutMe extends StatefulWidget {
  const _InlineAboutMe({
    required this.schoolId,
    required this.classroomId,
    required this.pupilId,
  });
  final String schoolId, classroomId, pupilId;

  @override
  State<_InlineAboutMe> createState() => _InlineAboutMeState();
}

class _InlineAboutMeState extends State<_InlineAboutMe> {
  late final _stream =
      _aboutMeRef(
        widget.schoolId,
        widget.classroomId,
        widget.pupilId,
      ).snapshots();

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _stream,
    builder: (context, snapshot) {
      if (snapshot.hasError) return ListTile(title: Text(context.l10n.error));
      if (!snapshot.hasData) {
        return const Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(),
        );
      }
      final data = snapshot.data!.data() ?? {};
      final fields = _labels(context).entries.where(
        (entry) => (data[entry.key] as String? ?? '').trim().isNotEmpty,
      );
      return Column(
        children: [
          if (fields.isEmpty) ListTile(title: Text(context.l10n.aboutMeEmpty)),
          for (final field in fields)
            _AboutMeSection(
              field: field.key,
              title: field.value,
              text: data[field.key] as String,
            ),
        ],
      );
    },
  );
}

class PupilAboutMePage extends StatefulWidget {
  const PupilAboutMePage({
    super.key,
    required this.schoolId,
    required this.classroomId,
    required this.pupil,
    this.editable = true,
  });

  final String schoolId;
  final String classroomId;
  final ChildProfile pupil;
  final bool editable;

  @override
  State<PupilAboutMePage> createState() => _PupilAboutMePageState();
}

class _PupilAboutMePageState extends State<PupilAboutMePage> {
  late final _profile = _aboutMeRef(
    widget.schoolId,
    widget.classroomId,
    widget.pupil.id,
  );
  late final _snapshots = _profile.snapshots();
  bool _saving = false;

  Future<void> _edit(Map<String, dynamic> data) async {
    final labels = _labels(context);
    final draft = {
      for (final key in labels.keys) key: data[key] as String? ?? '',
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(context.l10n.aboutMeTitle),
            scrollable: true,
            content: SizedBox(
              width: 520,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final entry in labels.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextFormField(
                        initialValue: draft[entry.key],
                        minLines: 2,
                        maxLines: 4,
                        maxLength: 400,
                        decoration: InputDecoration(labelText: entry.value),
                        onChanged: (value) => draft[entry.key] = value,
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(context.l10n.save),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await _profile.set(
        draft.map((key, value) => MapEntry(key, value.trim())),
      );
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.aboutMeTitle)),
    body: StreamBuilder(
      stream: _snapshots,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text(context.l10n.error));
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data!.data() ?? {};
        final fields =
            _labels(context).entries
                .where(
                  (entry) =>
                      (data[entry.key] as String? ?? '').trim().isNotEmpty,
                )
                .toList();
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 936),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _AboutMeHeader(
                  title: widget.pupil.name,
                  description: context.l10n.aboutMeTitle,
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  children: [
                    if (widget.editable)
                      OutlinedButton.icon(
                        onPressed: _saving ? null : () => _edit(data),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(context.l10n.edit),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (fields.isEmpty) Text(context.l10n.aboutMeEmpty),
                for (final entry in fields)
                  _AboutMeSection(
                    field: entry.key,
                    title: entry.value,
                    text: data[entry.key] as String,
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

const _aboutMeAccent = Color(0xFF087F71);

class _PupilBadge extends StatelessWidget {
  const _PupilBadge();

  @override
  Widget build(BuildContext context) => CircleAvatar(
    backgroundColor: _aboutMeAccent.withValues(alpha: .13),
    foregroundColor: _aboutMeAccent,
    child: const Icon(Icons.person_outline_rounded),
  );
}

class _AboutMeHeader extends StatelessWidget {
  const _AboutMeHeader({required this.title, required this.description});
  final String title, description;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF08675C), _aboutMeAccent],
      ),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 26,
            backgroundColor: Colors.white24,
            foregroundColor: Colors.white,
            child: Icon(Icons.person_search_rounded),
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
                Text(description, style: const TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _AboutMeSection extends StatelessWidget {
  const _AboutMeSection({
    required this.field,
    required this.title,
    required this.text,
  });
  final String field, title, text;

  @override
  Widget build(BuildContext context) {
    final (icon, accent) = switch (field) {
      'strengths' => (Icons.star_outline_rounded, const Color(0xFF2E733D)),
      'preferences' => (Icons.tune_rounded, const Color(0xFF68469D)),
      'communication' => (
        Icons.chat_bubble_outline_rounded,
        const Color(0xFF225E99),
      ),
      'stressors' => (Icons.lightbulb_outline_rounded, const Color(0xFF965414)),
      _ => (Icons.volunteer_activism_outlined, _aboutMeAccent),
    };
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: accent.withValues(alpha: .08),
          border: BorderDirectional(start: BorderSide(color: accent, width: 4)),
        ),
        child: ListTile(
          leading: Icon(icon, color: accent),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(text),
        ),
      ),
    );
  }
}
