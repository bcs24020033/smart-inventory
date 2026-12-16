/// User-friendly error message formatting for ViewModels (AUD-LOW-02).
library;

import '../core/domain/sync_queue_scheduler.dart';
import '../data/repositories/in_memory_inventory_repository.dart';
import '../services/api_exceptions.dart';

String formatUserError(Object error) {
  if (error is DomainRuleException) return error.message;
  if (error is LedgerInvariantException) return error.message;
  if (error is ApiException) return error.message;
  if (error is FormatException) return error.message;
  final raw = error.toString();
  for (final prefix in const [
    'DomainRuleException: ',
    'LedgerInvariantException: ',
    'QuantityFormatException: ',
    'DimensionMismatchException: ',
    'FractionalPolicyException: ',
    'QuantityOverflowException: ',
    'InexactConversionException: ',
    'FormatException: ',
    'Bad state: ',
    'Invalid argument(s): ',
    'Exception: ',
  ]) {
    if (raw.startsWith(prefix)) {
      return raw.substring(prefix.length).trim();
    }
  }
  return raw;
}
