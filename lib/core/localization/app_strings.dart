import 'package:flutter/material.dart';

import '../models/report_item.dart';

/// Bilingual (Egyptian Arabic / English) UI string helper for Mafqood.
class AppStrings {
  const AppStrings._();

  static String tr(bool isArabic, String ar, String en) => isArabic ? ar : en;

  /// Formats [dt] into 12-hour clock (`h:mm ص/م` or `h:mm AM/PM`).
  static String formatTime12h(DateTime dt, bool isArabic) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minStr = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12
        ? (isArabic ? 'م' : 'PM')
        : (isArabic ? 'ص' : 'AM');
    return '$hour12:$minStr $period';
  }

  /// Formats peer presence status cleanly using 12-hour timestamps.
  static String formatLastSeen(DateTime? lastSeen, bool isOnline, bool isArabic) {
    final recentlyActive = isOnline &&
        (lastSeen == null ||
            DateTime.now().difference(lastSeen).inMinutes.abs() <= 10);
    if (recentlyActive) {
      return isArabic ? 'متصل الآن' : 'Online';
    }
    if (lastSeen == null) {
      return isArabic ? 'غير متصل' : 'Offline';
    }
    final now = DateTime.now();
    final isToday = now.year == lastSeen.year &&
        now.month == lastSeen.month &&
        now.day == lastSeen.day;
    final time12 = formatTime12h(lastSeen, isArabic);
    if (isToday) {
      return isArabic ? 'آخر ظهور $time12' : 'Last seen $time12';
    }
    final dateStr = '${lastSeen.day}/${lastSeen.month}';
    return isArabic ? 'آخر ظهور $dateStr $time12' : 'Last seen $dateStr $time12';
  }

  static String categoryLabel(ItemCategory category, bool isArabic) {
    switch (category) {
      case ItemCategory.wallet:
        return isArabic ? 'محفظة' : 'Wallet';
      case ItemCategory.phone:
        return isArabic ? 'موبايل' : 'Phone';
      case ItemCategory.keys:
        return isArabic ? 'مفاتيح' : 'Keys';
      case ItemCategory.bag:
        return isArabic ? 'شنطة' : 'Bag';
      case ItemCategory.cards:
        return isArabic ? 'بطاقات' : 'Cards';
      case ItemCategory.other:
        return isArabic ? 'أخرى' : 'Other';
    }
  }

  static IconData categoryIcon(ItemCategory category) {
    switch (category) {
      case ItemCategory.wallet:
        return Icons.account_balance_wallet_outlined;
      case ItemCategory.phone:
        return Icons.smartphone_outlined;
      case ItemCategory.keys:
        return Icons.vpn_key_outlined;
      case ItemCategory.bag:
        return Icons.backpack_outlined;
      case ItemCategory.cards:
        return Icons.credit_card_outlined;
      case ItemCategory.other:
        return Icons.inventory_2_outlined;
    }
  }

  static String reportTypeLabel(ReportType type, bool isArabic) {
    switch (type) {
      case ReportType.lost:
        return isArabic ? 'مفقود' : 'Lost';
      case ReportType.found:
        return isArabic ? 'معثور عليه' : 'Found';
    }
  }

  static String statusLabel(ReportStatus status, bool isArabic) {
    switch (status) {
      case ReportStatus.searching:
        return isArabic ? 'قيد البحث' : 'Searching';
      case ReportStatus.matched:
        return isArabic ? 'تم التطابق' : 'Matched';
      case ReportStatus.found:
        return isArabic ? 'تم العثور' : 'Resolved';
      case ReportStatus.pendingApproval:
        return isArabic ? 'قيد المراجعة' : 'Pending Review';
      case ReportStatus.rejected:
        return isArabic ? 'مرفوض' : 'Rejected';
    }
  }
}
