import 'package:flutter/widgets.dart';

import 'app_localizations.dart';
import '../models/staff_profile.dart';

extension StaffRoleLabels on StaffRole {
  String label(AppLocalizations l10n) => switch (this) {
    StaffRole.teacher => l10n.staffRoleTeacher,
    StaffRole.sna => l10n.staffRoleSna,
    StaffRole.substitute => l10n.staffRoleSubstitute,
    StaffRole.other => l10n.other,
  };
}

extension BuildContextLocalizations on BuildContext {
  AppLocalizations get l10n {
    return AppLocalizations.of(this)!;
  }
}
