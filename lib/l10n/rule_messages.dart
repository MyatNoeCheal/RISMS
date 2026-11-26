import '../core/errors.dart';
import 'app_localizations.dart';

/// Turns a broken business rule into a sentence in the current language.
String ruleMessage(AppLocalizations l, RuleException e) {
  String loc(Object? v) => switch (v) {
        'wh' => l.locWh,
        'kitchen' => l.locKitchen,
        'bbq' => l.locBbq,
        'staff' => l.locStaff,
        'juice' => l.locJuice,
        'pounded' => l.locPounded,
        _ => l.locSale,
      };
  final p = e.params;
  switch (e.code) {
    case RuleCode.invalidQuantity:
      return l.ruleInvalidQuantity;
    case RuleCode.invalidPrice:
      return l.ruleInvalidPrice;
    case RuleCode.noItems:
      return l.ruleNoItems;
    case RuleCode.productNotFound:
      return l.ruleProductNotFound;
    case RuleCode.notEnoughStock:
      return l.ruleNotEnoughStock(
          p['product'].toString(), p['have'].toString(), loc(p['location']), p['wanted'].toString());
    case RuleCode.dayClosed:
      return l.ruleDayClosed(p['product'].toString(), p['countDate'].toString());
    case RuleCode.wouldGoNegative:
      return l.ruleWouldGoNegative(p['product'].toString(), p['have'].toString(), loc(p['location']));
    case RuleCode.recordNotFound:
      return l.ruleRecordNotFound;
    case RuleCode.alreadyVoided:
      return l.ruleAlreadyVoided;
    case RuleCode.reasonRequired:
      return l.ruleReasonRequired;
    case RuleCode.duplicateName:
      return l.ruleDuplicateName;
    case RuleCode.wrongPin:
      return l.ruleWrongPin;
    case RuleCode.pinTooShort:
      return l.rulePinTooShort;
    case RuleCode.nameRequired:
      return l.ruleNameRequired;
    case RuleCode.stillInStock:
      return l.ruleStillInStock(p['product'].toString(), p['have'].toString());
    case RuleCode.inUse:
      return l.ruleInUse(p['name'].toString());
    case RuleCode.hasHistory:
      return l.ruleHasHistory(p['name'].toString());
    case RuleCode.unitRequired:
      return l.ruleUnitRequired;
    case RuleCode.salaryExists:
      return l.ruleSalaryExists;
    case RuleCode.inRecipe:
      return l.ruleInRecipe(p['name'].toString());
    case RuleCode.badBackup:
      return l.ruleBadBackup;
    case RuleCode.notVoided:
      return l.ruleNotVoided;
    case RuleCode.hasProducts:
      return l.ruleHasProducts(p['name'].toString());
  }
}