import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../data/models/member.dart';
import '../state/finance_store.dart';

/// Returns true when at least one non-deleted member is an adult.
bool hasActiveAdultInMembers(Iterable<Member> members) {
  return members.any((m) => m.deletedAt == null && !m.isChild);
}

bool hasActiveAdultMembers(Iterable<Member> members) =>
    hasActiveAdultInMembers(members);

/// Store-level helper available for screens/widgets.
bool hasActiveAdultStore(FinanceStore store) => store.hasActiveAdult;

/// Context-level helper available for screens.
bool hasActiveAdult(BuildContext context) {
  try {
    return context.read<FinanceStore>().hasActiveAdult;
  } catch (_) {
    return true;
  }
}

/// Compatibility alias used by some call sites.
bool hasActiveAdultContext(BuildContext context) => hasActiveAdult(context);

/// Family context is restricted when there are active members but no active adult.
bool isChildRestrictedMembers(Iterable<Member> members) {
  final active = members.where((m) => m.deletedAt == null).toList();
  if (active.isEmpty) return false;
  return !hasActiveAdultMembers(active);
}

bool isChildRestrictedStore(FinanceStore store) =>
    store.isChildRestrictedContext;

bool isChildRestricted(BuildContext context) {
  try {
    final store = context.read<FinanceStore>();
    return store.isChildRestrictedContext;
  } catch (_) {
    return false;
  }
}

/// Compatibility alias used to avoid extension getter recursion.
bool isChildRestrictedContext(BuildContext context) =>
    isChildRestricted(context);

/// Class-style helper for screens that prefer static members.
class FamilyRoleHelper {
  static bool hasActiveAdult(FinanceStore store) => store.hasActiveAdult;

  static bool hasActiveAdultMembers(Iterable<Member> members) =>
      hasActiveAdultInMembers(members);

  static bool isChildRestricted(FinanceStore store) =>
      store.isChildRestrictedContext;

  static bool isChildRestrictedContext(BuildContext context) {
    try {
      return context.read<FinanceStore>().isChildRestrictedContext;
    } catch (_) {
      return false;
    }
  }
}

extension FamilyRoleContext on BuildContext {
  bool get hasActiveAdult => hasActiveAdultContext(this);

  bool get isChildRestricted => isChildRestrictedContext(this);
}
