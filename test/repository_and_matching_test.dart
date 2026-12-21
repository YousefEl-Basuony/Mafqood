import 'package:flutter_test/flutter_test.dart';

import 'package:mafqood/core/localization/app_strings.dart';
import 'package:mafqood/core/models/chat_message.dart';
import 'package:mafqood/core/models/match_result.dart';
import 'package:mafqood/core/models/report_item.dart';
import 'package:mafqood/data/repositories/auth_repository.dart';
import 'package:mafqood/data/repositories/mafqood_repository.dart';

void main() {
  group('Smart Matching & Report Lifecycle', () {
    test('Bidirectional matching works when Found is posted before Lost', () async {
      final repo = FakeMafqoodRepository();
      final initialMatches = await repo.watchMatches().first;

      await repo.createReport(
        ReportItem(
          id: 'found_101',
          userId: 'user_finder',
          userName: 'أحمد',
          type: ReportType.found,
          category: ItemCategory.phone,
          title: 'موبايل سامسونج أزرق في مبنى C',
          description: 'موجود في الدور الثاني',
          color: 'أزرق',
          location: 'مبنى C',
          date: DateTime(2026, 12, 14),
          createdAt: DateTime(2026, 12, 14),
        ),
      );

      await repo.createReport(
        ReportItem(
          id: 'lost_101',
          userId: 'user_owner',
          userName: 'سارة',
          type: ReportType.lost,
          category: ItemCategory.phone,
          title: 'موبايل سامسونج أزرق ضاع في مبنى C',
          description: 'ضاع مني بعد المحاضرة',
          color: 'أزرق',
          location: 'مبنى C',
          date: DateTime(2026, 12, 14),
          createdAt: DateTime(2026, 12, 14),
        ),
      );

      final matches = await repo.watchMatches().first;
      expect(matches.length, greaterThan(initialMatches.length));
      expect(
        matches.any((m) => m.lostReportId == 'lost_101' && m.foundReportId == 'found_101'),
        isTrue,
      );

      final ownerNotifs = await repo.watchNotifications('user_owner').first;
      final finderNotifs = await repo.watchNotifications('user_finder').first;
      expect(ownerNotifs, isNotEmpty);
      expect(finderNotifs, isNotEmpty);
    });

    test('Deleting a report removes its matches and linked chat messages', () async {
      final repo = FakeMafqoodRepository();
      await repo.createReport(
        ReportItem(
          id: 'lost_del',
          userId: 'u1',
          userName: 'U1',
          type: ReportType.lost,
          category: ItemCategory.keys,
          title: 'ميدالية مفاتيح فضي',
          description: 'مفاتيح عربية',
          color: 'فضي',
          location: 'البوابة الرئيسية',
          date: DateTime(2026, 12, 14),
          createdAt: DateTime(2026, 12, 14),
        ),
      );
      await repo.createReport(
        ReportItem(
          id: 'found_del',
          userId: 'u2',
          userName: 'U2',
          type: ReportType.found,
          category: ItemCategory.keys,
          title: 'ميدالية مفاتيح فضي عند البوابة الرئيسية',
          description: 'مفاتيح',
          color: 'فضي',
          location: 'البوابة الرئيسية',
          date: DateTime(2026, 12, 14),
          createdAt: DateTime(2026, 12, 14),
        ),
      );

      const chatId = 'lost_del_found_del';
      await repo.sendMessage(
        ChatMessage(
          id: 'msg_del_1',
          chatId: chatId,
          senderId: 'u1',
          senderName: 'U1',
          text: 'ده بتاعي',
          timestamp: DateTime(2026, 12, 14, 15, 0),
        ),
        receiverUserId: 'u2',
        receiverName: 'U2',
        reportId: 'lost_del',
      );

      await repo.deleteReport('lost_del');

      final matches = await repo.watchMatches().first;
      final chats = await repo.watchChats('u1').first;
      final messages = await repo.watchMessages(chatId).first;
      expect(matches.any((m) => m.lostReportId == 'lost_del'), isFalse);
      expect(chats.any((c) => c.id == chatId), isFalse);
      expect(messages, isEmpty);
    });
  });

  group('Safe Chat, Notifications & Formatting', () {
    test('Safe chat unread counter, read receipts, and message deletion work', () async {
      final repo = FakeMafqoodRepository();
      const chatId = 'chat_unit_1';
      await repo.sendMessage(
        ChatMessage(
          id: 'm1',
          chatId: chatId,
          senderId: 'u_sender',
          senderName: 'أحمد',
          text: 'لقيت الشنطة؟',
          timestamp: DateTime(2026, 12, 14, 14, 5),
        ),
        receiverUserId: 'u_receiver',
        receiverName: 'محمود',
        itemTitle: 'شنطة ظهر',
      );

      var chats = await repo.watchChats('u_receiver').first;
      expect(chats.firstWhere((c) => c.id == chatId).unreadCountFor('u_receiver'), 1);

      await repo.markChatAsRead(chatId, 'u_receiver');
      chats = await repo.watchChats('u_receiver').first;
      final messages = await repo.watchMessages(chatId).first;
      expect(chats.firstWhere((c) => c.id == chatId).unreadCountFor('u_receiver'), 0);
      expect(messages.firstWhere((m) => m.id == 'm1').isRead, isTrue);

      await repo.deleteMessage(chatId, 'm1');
      final afterDelete = await repo.watchMessages(chatId).first;
      expect(afterDelete.any((m) => m.id == 'm1'), isFalse);
    });

    test('Admin broadcast and notification deletion work per user', () async {
      final repo = FakeMafqoodRepository();
      await repo.sendAdminNotification(
        targetUserId: 'all',
        title: 'تنبيه هام',
        body: 'تم فتح مكتب الاستعلامات',
      );

      final beforeClear = await repo.watchNotifications('user_mahmoud').first;
      expect(beforeClear.any((n) => n.title == 'تنبيه هام'), isTrue);

      await repo.clearNotifications('user_mahmoud');
      final afterClear = await repo.watchNotifications('user_mahmoud').first;
      expect(afterClear, isEmpty);
    });

    test('formatTime12h uses 12-hour format with AM/PM and Arabic periods', () {
      expect(AppStrings.formatTime12h(DateTime(2026, 1, 1, 0, 5), false), '12:05 AM');
      expect(AppStrings.formatTime12h(DateTime(2026, 1, 1, 15, 30), true), '3:30 م');
      expect(AppStrings.formatTime12h(DateTime(2026, 1, 1, 9, 12), true), '9:12 ص');
    });
  });

  group('Auth Repository Lifecycle', () {
    test('Register, profile update, presence, and signOut update user state', () async {
      final auth = FakeAuthRepository();
      final user = await auth.registerWithEmail(
        name: 'كريم علي',
        phone: '01099887766',
        email: 'kareem@student.edu',
        password: 'password123',
        department: 'CS',
      );
      expect(auth.currentUser?.uid, user.uid);

      final updated = await auth.updateProfileData(
        name: 'كريم محمد',
        phone: '01099887700',
        department: 'MIS',
      );
      expect(updated.name, 'كريم محمد');
      expect(updated.department, 'MIS');

      await auth.signOut();
      expect(auth.currentUser, isNull);
    });

    test('Claim request and finder accept/reject flow works safely', () async {
      final repo = FakeMafqoodRepository();
      final matches = await repo.watchMatches().first;
      final match = matches.first;
      expect(match.status, MatchStatus.pending);

      // Lost owner requests claim -> stays pending approval, reports remain open
      await repo.requestMatchClaim(match.id);
      var updatedMatches = await repo.watchMatches().first;
      expect(
        updatedMatches.firstWhere((m) => m.id == match.id).status,
        MatchStatus.claimRequested,
      );
      var reports = await repo.watchReports().first;
      expect(
        reports.firstWhere((r) => r.id == match.lostReportId).status,
        isNot(ReportStatus.found),
      );
      final finderNotifs =
          await repo.watchNotifications(match.foundUserId).first;
      expect(finderNotifs.any((n) => n.title == 'طلب استلام جديد'), isTrue);

      // Finder rejects -> resets to pending without closing reports
      await repo.rejectMatchClaim(match.id);
      updatedMatches = await repo.watchMatches().first;
      expect(
        updatedMatches.firstWhere((m) => m.id == match.id).status,
        MatchStatus.pending,
      );

      // Lost owner requests again, Finder accepts -> both reports close & match clears
      await repo.requestMatchClaim(match.id);
      await repo.confirmMatch(match.id);
      updatedMatches = await repo.watchMatches().first;
      expect(updatedMatches.any((m) => m.id == match.id), isFalse);
      reports = await repo.watchReports().first;
      expect(
        reports.firstWhere((r) => r.id == match.lostReportId).status,
        ReportStatus.found,
      );
      expect(
        reports.firstWhere((r) => r.id == match.foundReportId).status,
        ReportStatus.found,
      );
    });
  });
}
