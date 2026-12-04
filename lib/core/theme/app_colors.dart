import 'package:flutter/material.dart';

/// Eye-friendly Deep Charcoal Dark & Clean Light UI palette for Mafqood.
class AppColors {
  const AppColors._();

  // Core Dark Mode Surfaces (Deep Charcoal Dark UI)
  static const Color bgTop = Color(0xFF0B1117);
  static const Color bgBottom = Color(0xFF0A0F14);
  static const Color cardSurface = Color(0xFF131B22);
  static const Color elevatedContainer = Color(0xFF18222B);
  static const Color unreadCardSurface = Color(0xFF18222B);
  static const Color chipSurface = Color(0xFF18222B);
  static const Color navBarSurface = Color(0xFF141D26);
  static const Color navBarActivePill = Color(0xFF24313E);
  static const Color navBarBorder = Color(0x1AFFFFFF); // white 10%
  static const Color darkBorder = Color(0x12FFFFFF); // white 7%
  static const Color darkButtonBorder = Color(0x14FFFFFF); // white 8%

  // Backward-compatible Dark surface aliases
  static const Color outerViewportDarkest = bgBottom;
  static const Color outerViewportMid = bgTop;
  static const Color outerAmbientGlow = brandTeal;
  static const Color phoneBezel = darkBorder;
  static const Color navyDeep = bgBottom;
  static const Color navyPrimary = cardSurface;
  static const Color navySurface = cardSurface;
  static const Color navyCard = elevatedContainer;

  // Primary Brand & Accent Colors (Calm Muted Teal + Bright Teal Accent)
  static const Color brandTeal = Color(0xFF14B8A6);
  static const Color brandCyanTeal = Color(0xFF0D9488);
  static const Color tealTextIcon = Color(0xFF2DD4BF);
  static const Color mintHighlight = Color(0xFF5EEAD4);
  static const Color skyHighlight = Color(0xFF7DD3FC);

  // Backward-compatible Turquoise aliases
  static const Color turquoise = brandTeal;
  static const Color turquoiseDark = brandCyanTeal;
  static const Color turquoiseLight = tealTextIcon;

  // Typography Colors (Dark Mode)
  static const Color textLightHeading = Color(0xFFF1F5F9);
  static const Color textLightBody = Color(0xFFF1F5F9);
  static const Color textLightLabel = Color(0xFFCBD5E1);
  static const Color textLightMuted = Color(0xFF8B9BB4);
  static const Color textLightSubtle = Color(0xFF64748B);
  static const Color darkContrast = Color(0xFF0A0F14);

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
  static const Color approvedStart = Color(0xFF14B8A6);
  static const Color approvedEnd = Color(0xFF2DD4BF);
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
  static const Color outgoingChatStart = Color(0xFF14B8A6);
  static const Color outgoingChatEnd = Color(0xFF0D9488);
}
