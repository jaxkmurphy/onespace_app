enum ClassroomFeature {
  todayOverview('todayOverview'),
  schedules('schedules'),
  zones('zones'),
  points('points'),
  whenThen('whenThen'),
  visualTimer('visualTimer'),
  bodyCheck('bodyCheck'),
  childNotes('childNotes'),
  circleTime('circleTime'),
  quizzes('quizzes'),
  associationPairs('associationPairs'),
  numberSequence('numberSequence'),
  oddOneOut('oddOneOut'),
  emotionDetective('emotionDetective'),
  wordLearning('wordLearning'),
  incidentLog('incidentLog'),
  handover('handover'),
  iconReset('iconReset'),
  calmingSounds('calmingSounds'),
  calmPlan('calmPlan'),
  classroomHelper('classroomHelper'),
  voiceLines('voiceLines'),
  backgroundPicker('backgroundPicker'),
  staffRota('staffRota'),
  childAccess('childAccess'),
  guidelines('guidelines'),
  mediaLibrary('mediaLibrary'),
  aboutMe('aboutMe'),
  supportPlans('supportPlans');

  final String key;

  const ClassroomFeature(this.key);

  static ClassroomFeature? fromKey(String key) {
    for (final feature in ClassroomFeature.values) {
      if (feature.key == key) return feature;
    }

    return null;
  }

  static Set<ClassroomFeature> allEnabled() {
    return ClassroomFeature.values.toSet();
  }

  static Set<ClassroomFeature> fromFirestoreValue(dynamic value) {
    if (value == null) {
      return allEnabled();
    }

    if (value is! List) {
      return allEnabled();
    }

    final features = <ClassroomFeature>{};

    for (final item in value) {
      final feature = ClassroomFeature.fromKey(item.toString());
      if (feature != null) {
        features.add(feature);
      }
    }

    if (!value.contains(_expandedControlsMarker)) {
      features.addAll([staffRota, childAccess, guidelines, mediaLibrary]);
    }
    if (!value.contains(_aboutMeMarker)) features.add(aboutMe);
    if (!value.contains('_supportPlansControlsV1')) features.add(supportPlans);
    return features;
  }

  static List<String> toFirestoreValue(Set<ClassroomFeature> features) {
    return [
      for (final feature in features) feature.key,
      _expandedControlsMarker,
      _aboutMeMarker,
      '_supportPlansControlsV1',
    ]..sort();
  }

  static const _expandedControlsMarker = '_expandedControlsV1';
  static const _aboutMeMarker = '_aboutMeControlsV1';
}

extension ClassroomFeatureLabels on ClassroomFeature {
  String get adminLabel {
    switch (this) {
      case ClassroomFeature.todayOverview:
        return 'Today Overview';
      case ClassroomFeature.schedules:
        return 'Schedules';
      case ClassroomFeature.zones:
        return 'Zones';
      case ClassroomFeature.points:
        return 'Points';
      case ClassroomFeature.whenThen:
        return 'Now/Next';
      case ClassroomFeature.visualTimer:
        return 'Visual Timer';
      case ClassroomFeature.bodyCheck:
        return 'Body Check';
      case ClassroomFeature.childNotes:
        return 'Child Notes';
      case ClassroomFeature.circleTime:
        return 'Circle Time';
      case ClassroomFeature.quizzes:
        return 'Quizzes';
      case ClassroomFeature.associationPairs:
        return 'Association Pairs';
      case ClassroomFeature.numberSequence:
        return 'Number Sequence';
      case ClassroomFeature.oddOneOut:
        return 'Odd One Out';
      case ClassroomFeature.emotionDetective:
        return 'Emotion Detective';
      case ClassroomFeature.wordLearning:
        return 'Word Learning';
      case ClassroomFeature.incidentLog:
        return 'Incident Log';
      case ClassroomFeature.handover:
        return 'Handover';
      case ClassroomFeature.iconReset:
        return 'Icon Reset';
      case ClassroomFeature.calmingSounds:
        return 'Calming Sounds';
      case ClassroomFeature.calmPlan:
        return 'Calm Plan';
      case ClassroomFeature.classroomHelper:
        return 'Classroom Helper';
      case ClassroomFeature.voiceLines:
        return 'Voice Lines';
      case ClassroomFeature.backgroundPicker:
        return 'Background Picker';
      case ClassroomFeature.staffRota:
        return 'Staff Rota';
      case ClassroomFeature.childAccess:
        return 'Child Access';
      case ClassroomFeature.guidelines:
        return 'Guidelines';
      case ClassroomFeature.mediaLibrary:
        return 'Media Library';
      case ClassroomFeature.aboutMe:
        return 'About Me';
      case ClassroomFeature.supportPlans:
        return 'Student Support Plans';
    }
  }

  String get adminDescription {
    switch (this) {
      case ClassroomFeature.todayOverview:
        return 'Staff daily overview of classroom activity.';
      case ClassroomFeature.schedules:
        return 'Staff and child schedule tools.';
      case ClassroomFeature.zones:
        return 'Zones of regulation tools.';
      case ClassroomFeature.points:
        return 'Classroom and child points/rewards.';
      case ClassroomFeature.whenThen:
        return 'Now/Next visual boards for children.';
      case ClassroomFeature.visualTimer:
        return 'Shared visual timer.';
      case ClassroomFeature.bodyCheck:
        return 'Child body check and staff reports.';
      case ClassroomFeature.childNotes:
        return 'Shared and private staff notes for each child.';
      case ClassroomFeature.circleTime:
        return 'Circle Time classroom view.';
      case ClassroomFeature.quizzes:
        return 'Quiz creation and child quiz access.';
      case ClassroomFeature.associationPairs:
        return 'Child association matching game.';
      case ClassroomFeature.numberSequence:
        return 'Child number ordering and hand-eye coordination game.';
      case ClassroomFeature.oddOneOut:
        return 'Child odd-one-out reasoning game.';
      case ClassroomFeature.emotionDetective:
        return 'Child emotional reasoning and feelings game.';
      case ClassroomFeature.wordLearning:
        return 'Word learning and practice.';
      case ClassroomFeature.incidentLog:
        return 'Staff incident logging.';
      case ClassroomFeature.handover:
        return 'Staff handover tools.';
      case ClassroomFeature.iconReset:
        return 'Staff icon sequence reset tool.';
      case ClassroomFeature.calmingSounds:
        return 'Child calming sounds.';
      case ClassroomFeature.calmPlan:
        return 'Child calm tools and staff calm support requests.';
      case ClassroomFeature.classroomHelper:
        return 'Child classroom jobs and staff helper job management.';
      case ClassroomFeature.voiceLines:
        return 'Child voice lines.';
      case ClassroomFeature.backgroundPicker:
        return 'Child background colour picker.';
      case ClassroomFeature.staffRota:
        return 'Staff rotas, absences and daily check-ins.';
      case ClassroomFeature.childAccess:
        return 'Staff controls for locking child profiles.';
      case ClassroomFeature.guidelines:
        return 'Staff access to guidance documents.';
      case ClassroomFeature.mediaLibrary:
        return 'Staff media library and upload tools.';
      case ClassroomFeature.aboutMe:
        return 'Pupil strengths, preferences and practical support.';
      case ClassroomFeature.supportPlans:
        return 'Pupil goals, support strategies and review dates.';
    }
  }
}
