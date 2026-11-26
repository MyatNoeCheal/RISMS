import '../../app_settings.dart';
import '../../core/kitchen/kitchen_models.dart';
import '../../l10n/app_localizations.dart';

/// The departments that sell dishes from their own menu.
const List<KLoc> kDepartments = [KLoc.kitchen, KLoc.bbq, KLoc.juice, KLoc.pounded];

/// Where the Main WH can move items, in the order the chips are shown.
const List<KLoc> kTransferTargets = [KLoc.kitchen, KLoc.bbq, KLoc.juice, KLoc.pounded, KLoc.staff];

String locName(AppLocalizations l, KLoc loc) => switch (loc) {
      KLoc.wh => l.locWh,
      KLoc.kitchen => l.locKitchen,
      KLoc.bbq => l.locBbq,
      KLoc.staff => l.locStaff,
      KLoc.juice => l.locJuice,
      KLoc.pounded => l.locPounded,
    };

/// Item group label: Wet, Dry, Juice, Vegetable.
String groupName(AppLocalizations l, String group) => switch (group) {
      'dry' => l.itemKindDry,
      'juice' => l.itemGroupJuice,
      'vegetable' => l.itemGroupVegetable,
      _ => l.itemKindWet,
    };

const List<String> kItemGroups = ['wet', 'dry', 'juice', 'vegetable'];

extension AppModeDept on AppMode {
  /// The department a mode shows (Kitchen, BBQ, Juice, Pounded); null for Bar, Main WH, Staff.
  KLoc? get dept => switch (this) {
        AppMode.kitchen => KLoc.kitchen,
        AppMode.bbq => KLoc.bbq,
        AppMode.juice => KLoc.juice,
        AppMode.pounded => KLoc.pounded,
        _ => null,
      };
}