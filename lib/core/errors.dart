/// A business rule was broken. The screen turns [code] + [params] into a sentence in
/// the current language (English or Burmese), so no English text lives in the core.
class RuleException implements Exception {
  final RuleCode code;
  final Map<String, Object> params;
  const RuleException(this.code, [this.params = const {}]);

  @override
  String toString() => 'RuleException($code, $params)';
}

enum RuleCode {
  invalidQuantity, // quantity must be a whole number >= 1
  invalidPrice, // price / cost must be >= 0
  noItems, // nothing to save
  productNotFound,
  notEnoughStock, // params: product, have, wanted, location
  dayClosed, // params: product, countDate  (a later or same-day count exists)
  wouldGoNegative, // params: product, have, location  (undoing a record would make stock < 0)
  recordNotFound,
  alreadyVoided,
  reasonRequired, // correction / other needs a note
  duplicateName,
  wrongPin,
  pinTooShort,
  nameRequired,
  stillInStock, // params: product, have
  inUse, // params: name  (still used by active products)
  hasHistory, // params: name  (product has stock / sales / purchase history: hide it instead)
  unitRequired, // kitchen item needs both units
  inRecipe, // params: name  (a kitchen item is used by a recipe)
  salaryExists, // that employee's month was already paid
  badBackup, // the chosen file is not a usable backup
  notVoided, // only a voided record can be deleted
  hasProducts, // params: name  (category or size still has products)
}