import 'package:flutter/material.dart';

/// Complete eye-friendly dark-mode & light-mode color palette for Mafqood.
class AppColors {
  const AppColors._();

  // Core Background & Surface Colors (Dark Mode)
  static const Color outerViewportDarkest = Color(0xFF0A0F1A);
  static const Color outerViewportMid = Color(0xFF0D131F);
  static const Color bgTop = Color(0xFF111827);
  static const Color elevatedContainer = Color(0xFF172030);
  static const Color outerAmbientGlow = Color(0xFF172338);
  static const Color bgBottom = Color(0xFF182234);
  static const Color cardSurface = Color(0xFF1E293B);
  static const Color unreadCardSurface = Color(0xFF233046);
  static const Color phoneBezel = Color(0xFF263348);

  // Backward-compatible Dark Navy aliases
  static const Color navyDeep = bgTop;
  static const Color navyPrimary = elevatedContainer;
  static const Color navySurface = cardSurface;
  static const Color navyCard = unreadCardSurface;

  // Primary Brand & Accent Colors (Sage-Teal & Cyan)
  static const Color brandTeal = Color(0xFF2A9D8F);
  static const Color brandCyanTeal = Color(0xFF38A3A5);
  static const Color mintHighlight = Color(0xFF5EEAD4);
  static const Color skyHighlight = Color(0xFF7DD3FC);
  static const Color tealTextIcon = Color(0xFF2DD4BF);

  // Backward-compatible Turquoise aliases
  static const Color turquoise = brandTeal;
  static const Color turquoiseDark = brandTeal;
  static const Color turquoiseLight = tealTextIcon;

  // Typography & Border Colors (Dark Mode)
  static const Color textLightHeading = Color(0xFFF1F5F9);
  static const Color textLightBody = Color(0xFFE2E8F0);
  static const Color textLightLabel = Color(0xFFCBD5E1);
  static const Color textLightMuted = Color(0xFF94A3B8);
  static const Color textLightSubtle = Color(0xFF64748B);
  static const Color darkBorder = Color(0xFF334155);
  static const Color darkContrast = Color(0xFF0F172A);

  // Backward-compatible text aliases
  static const Color textLightPrimary = textLightHeading;
  static const Color textLightSecondary = textLightMuted;

  // Light Mode Surfaces & Text
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF1F5F9);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color textDarkPrimary = Color(0xFF0F172A);
  static const Color textDarkSecondary = Color(0xFF475569);

  // Semantic Status & Badge Colors
  static const Color lostAmberText = Color(0xFFFCD34D);
  static const Color lostAmberTint = Color(0xFFF59E0B);
  static const Color foundEmeraldText = Color(0xFF6EE7B7);
  static const Color foundEmeraldTint = Color(0xFF10B981);
  static const Color approvedStart = Color(0xFF34D399);
  static const Color approvedEnd = Color(0xFF6EE7B7);
  static const Color matchBadgeText = Color(0xFFBAE6FD);
  static const Color matchBadgeTint = Color(0xFF38BDF8);
  static const Color deleteRoseText = Color(0xFFFDA4AF);
  static const Color deleteRoseTint = Color(0xFFFB7185);

  // Backward-compatible semantic aliases
  static const Color lostRed = deleteRoseTint;
  static const Color foundGreen = foundEmeraldTint;
  static const Color warningAmber = lostAmberTint;
  static const Color infoBlue = matchBadgeTint;

  // Chat Bubble Gradients
  static const Color outgoingChatStart = Color(0xFF236B6B);
  static const Color outgoingChatEnd = Color(0xFF285E7A);
}
