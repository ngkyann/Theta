import 'dart:convert';

import '../config/api_config.dart';
import '../models/chat_message.dart';
import '../models/learning_goal.dart';
import '../models/reward_ledger.dart';
import '../services/http_json_response.dart';
import '../services/proxy_client.dart';
import 'analytics_engine.dart';
import 'date_utils.dart';
import 'goal_planner.dart';

typedef HttpJsonPoster = Future<HttpJsonResponse?> Function({
  required String url,
  required Map<String, dynamic> payload,
  Map<String, String>? headers,
});

/// Generates MindFlow AI / Focus Coach replies via:
/// 1. Optional Theta Backend Proxy URL, or
/// 2. Direct BYOK Google AI Studio (`gemini-3.5-flash-lite`), or
/// 3. Local on-device fallback when offline or unconfigured.
class FocusCoachEngine {
  const FocusCoachEngine({
    HttpJsonPoster? httpPoster,
    String? runtimeEnvApiKey,
  })  : _httpPoster = httpPoster ?? postJsonResponse,
        _runtimeEnvApiKey = runtimeEnvApiKey ??
            const String.fromEnvironment('THETA_GEMINI_API_KEY');

  static const _planner = GoalPlanner();
  static const String modelId = 'gemini-3.5-flash-lite';

  static const String _systemInstruction =
      'Bạn là MindFlow AI — trợ lý học tập và tập trung của ứng dụng Theta.\n'
      'Vai trò của bạn gồm 2 phần:\n'
      '1. Hỗ trợ học tập & hỏi đáp kiến thức (Toán, Tiếng Anh, Vật lý, Hóa học, Ngữ văn, Lập trình, phương pháp học) rõ ràng, dễ hiểu, súc tích bằng tiếng Việt.\n'
      '2. Tư vấn thói quen & lập kế hoạch học tập chia nhỏ theo chặng 5 phút dựa trên ngữ cảnh tóm tắt người dùng gửi (nếu có). Không phán xét, không tự ý khẳng định đã thay đổi điểm hay streak.\n\n'
      'Luôn trả về duy nhất một JSON object hợp lệ đúng cấu trúc:\n'
      '{\n'
      '  "reply": "Câu trả lời tiếng Việt tự nhiên, hữu ích",\n'
      '  "suggestedPlan": null hoặc {\n'
      '    "subject": "Tên môn học",\n'
      '    "topic": "Chủ đề cụ thể",\n'
      '    "totalMinutes": số nguyên từ 15 đến 180,\n'
      '    "startHour": số nguyên 0..23,\n'
      '    "startMinute": số nguyên 0..59\n'
      '  }\n'
      '}\n'
      'Chỉ tạo suggestedPlan khi người dùng yêu cầu lập kế hoạch, chia nhỏ mục tiêu, hoặc sắp xếp lịch học; với câu hỏi kiến thức thông thường hãy để suggestedPlan = null.';

  static const Map<String, dynamic> _responseSchema = {
    'type': 'OBJECT',
    'properties': {
      'reply': {'type': 'STRING'},
      'suggestedPlan': {
        'type': 'OBJECT',
        'nullable': true,
        'properties': {
          'subject': {'type': 'STRING'},
          'topic': {'type': 'STRING'},
          'totalMinutes': {'type': 'INTEGER'},
          'startHour': {'type': 'INTEGER'},
          'startMinute': {'type': 'INTEGER'},
        },
        'required': [
          'subject',
          'topic',
          'totalMinutes',
          'startHour',
          'startMinute',
        ],
      },
    },
    'required': ['reply'],
  };

  final HttpJsonPoster _httpPoster;
  final String _runtimeEnvApiKey;

  String resolveByokKey(UserSettings settings) {
    final userKey = settings.byokApiKey.trim();
    if (userKey.isNotEmpty) return userKey;
    final envKey = _runtimeEnvApiKey.trim();
    if (envKey.isNotEmpty) return envKey;
    return ApiConfig.geminiApiKey.trim();
  }

  /// Verifies a Google AI Studio key directly against `gemini-3.5-flash-lite`.
  Future<({bool ok, String? modelUsed, String message})> testApiKey(
    String rawKey,
  ) async {
    final key = rawKey.trim();
    if (key.isEmpty) {
      return (
        ok: false,
        modelUsed: null,
        message: 'Vui lòng nhập API Key trước khi xác thực.',
      );
    }

    try {
      const endpoint =
          'https://generativelanguage.googleapis.com/v1beta/models/$modelId:generateContent';
      final res = await _httpPoster(
        url: endpoint,
        payload: {
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': 'Trả lời ngắn gọn: OK'},
              ],
            },
          ],
          'generationConfig': {
            'maxOutputTokens': 16,
            'temperature': 0.1,
          },
        },
        headers: {'x-goog-api-key': key},
      );
      if (res != null && res.isOk) {
        return (
          ok: true,
          modelUsed: modelId,
          message: 'Kết nối thành công với $modelId.',
        );
      }
      final statusNote =
          res != null ? 'mã ${res.statusCode}' : 'không có phản hồi';
      return (
        ok: false,
        modelUsed: null,
        message:
            'Không thể xác thực API Key ($statusNote). Vui lòng kiểm tra lại key từ Google AI Studio.',
      );
    } catch (_) {
      return (
        ok: false,
        modelUsed: null,
        message: 'Không thể kết nối mạng để xác thực API Key. Vui lòng thử lại.',
      );
    }
  }

  Future<ChatMessage> reply({
    required String userPrompt,
    required AnalyticsReport analytics,
    required StreakSummary streak,
    required List<LearningGoal> activeGoals,
    required UserSettings settings,
    required DateTime now,
    List<ChatMessage> history = const [],
  }) async {
    final contextSummary = _buildMinimalContext(
      analytics: analytics,
      streak: streak,
      activeGoals: activeGoals,
    );

    final recentHistory = history
        .where((m) => m.text.trim().isNotEmpty)
        .toList()
        .reversed
        .take(4)
        .toList()
        .reversed
        .map((m) => {'role': m.isUser ? 'user' : 'model', 'text': m.text})
        .toList();

    final proxyUrl = settings.backendProxyUrl.trim();
    final byokKey = resolveByokKey(settings);

    // 1. Backend Proxy mode (if consented and URL provided)
    if (settings.aiConsentGranted && proxyUrl.isNotEmpty) {
      try {
        final response = await _httpPoster(
          url: proxyUrl,
          payload: {
            'prompt': userPrompt,
            'context': contextSummary,
            'history': recentHistory,
          },
        );
        if (response != null && response.isOk) {
          final parsed = parseStructuredJsonResponse(
            response.body,
            now: now,
            defaultModelLabel: modelId,
          );
          if (parsed != null) return parsed;
        }
      } catch (_) {}

      final fallback = _buildLocalReply(
        userPrompt: userPrompt,
        analytics: analytics,
        streak: streak,
        activeGoals: activeGoals,
        now: now,
      );
      return ChatMessage(
        id: fallback.id,
        isUser: false,
        text:
            'Không thể kết nối máy chủ trợ lý lúc này — chuyển sang gợi ý ngoại tuyến.\n\n${fallback.text}',
        createdAt: fallback.createdAt,
        suggestedGoal: fallback.suggestedGoal,
        modelUsed: 'Ngoại tuyến',
      );
    }

    // 2. Direct BYOK mode using `gemini-3.5-flash-lite`
    if (byokKey.isNotEmpty) {
      String? errorNote;
      try {
        const endpoint =
            'https://generativelanguage.googleapis.com/v1beta/models/$modelId:generateContent';
        final requestBody = _buildDirectGeminiPayload(
          prompt: userPrompt,
          contextSummary: contextSummary,
          history: recentHistory,
        );
        final response = await _httpPoster(
          url: endpoint,
          payload: requestBody,
          headers: {'x-goog-api-key': byokKey},
        );
        if (response != null && response.isOk) {
          final parsed = parseDirectGeminiResponse(
            response.body,
            modelUsed: modelId,
            now: now,
          );
          if (parsed != null) return parsed;
        } else if (response != null) {
          errorNote = 'HTTP ${response.statusCode}';
        }
      } catch (e) {
        errorNote = '$e';
      }

      final fallback = _buildLocalReply(
        userPrompt: userPrompt,
        analytics: analytics,
        streak: streak,
        activeGoals: activeGoals,
        now: now,
      );
      return ChatMessage(
        id: fallback.id,
        isUser: false,
        text:
            'Không thể kết nối Gemini AI lúc này (${errorNote ?? 'kiểm tra mạng hoặc API Key'}) — sử dụng gợi ý ngoại tuyến:\n\n${fallback.text}',
        createdAt: fallback.createdAt,
        suggestedGoal: fallback.suggestedGoal,
        modelUsed: 'Ngoại tuyến',
      );
    }

    return _buildLocalReply(
      userPrompt: userPrompt,
      analytics: analytics,
      streak: streak,
      activeGoals: activeGoals,
      now: now,
    );
  }

  Map<String, dynamic> _buildDirectGeminiPayload({
    required String prompt,
    required Map<String, dynamic> contextSummary,
    required List<Map<String, String>> history,
  }) {
    final contents = <Map<String, dynamic>>[];

    for (final turn in history) {
      contents.add({
        'role': turn['role'] == 'model' ? 'model' : 'user',
        'parts': [
          {'text': turn['text'] ?? ''},
        ],
      });
    }

    final userText =
        '[Ngữ cảnh tóm tắt hôm nay: học ${contextSummary['todayStudyMinutes']}p, giải trí ${contextSummary['todayEntertainmentMinutes']}p, baseline 7 ngày ${contextSummary['sevenDayBaselineMinutes']}p/ngày, giờ cao điểm ${contextSummary['peakHour'] ?? 'chưa rõ'}h, chuỗi ${contextSummary['currentStreak']} ngày, ${contextSummary['activeGoalCount']} mục tiêu]\n\nCâu hỏi: $prompt';

    contents.add({
      'role': 'user',
      'parts': [
        {'text': userText},
      ],
    });

    return {
      'systemInstruction': {
        'parts': [
          {'text': _systemInstruction},
        ],
      },
      'contents': contents,
      'generationConfig': {
        'temperature': 0.6,
        'maxOutputTokens': 1024,
        'responseMimeType': 'application/json',
        'responseSchema': _responseSchema,
      },
    };
  }

  /// Parses raw Google AI Studio `generateContent` response JSON.
  static ChatMessage? parseDirectGeminiResponse(
    String rawBody, {
    required String modelUsed,
    required DateTime now,
  }) {
    final decoded = jsonDecode(rawBody);
    if (decoded is! Map<String, dynamic>) return null;
    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) return null;
    final first = candidates.first;
    if (first is! Map<String, dynamic>) return null;
    final content = first['content'];
    if (content is! Map<String, dynamic>) return null;
    final parts = content['parts'];
    if (parts is! List || parts.isEmpty) return null;
    final firstPart = parts.first;
    if (firstPart is! Map<String, dynamic>) return null;
    final rawText = (firstPart['text'] as String?)?.trim() ?? '';
    if (rawText.isEmpty) return null;

    return _parseModelTextOutput(rawText, modelUsed: modelUsed, now: now);
  }

  /// Parses structured `{ reply, suggestedPlan, modelUsed }` JSON from backend proxy.
  static ChatMessage? parseStructuredJsonResponse(
    String responseBody, {
    required DateTime now,
    String defaultModelLabel = modelId,
  }) {
    final decoded = jsonDecode(responseBody);
    if (decoded is! Map<String, dynamic>) return null;
    final replyText = (decoded['reply'] as String?)?.trim() ?? '';
    if (replyText.isEmpty) return null;
    final modelUsed =
        (decoded['modelUsed'] as String?)?.trim() ?? defaultModelLabel;
    return _buildChatMessageFromParsed(
      replyText: replyText,
      rawPlan: decoded['suggestedPlan'],
      modelUsed: modelUsed,
      now: now,
    );
  }

  static ChatMessage _parseModelTextOutput(
    String rawText, {
    required String modelUsed,
    required DateTime now,
  }) {
    var cleaned = rawText.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```json\s*', caseSensitive: false), '')
          .replaceFirst(RegExp(r'^```\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }

    try {
      final decoded = jsonDecode(cleaned);
      if (decoded is Map<String, dynamic>) {
        final replyText = (decoded['reply'] as String?)?.trim();
        if (replyText != null && replyText.isNotEmpty) {
          return _buildChatMessageFromParsed(
            replyText: replyText,
            rawPlan: decoded['suggestedPlan'],
            modelUsed: modelUsed,
            now: now,
          );
        }
      }
    } catch (_) {
      // Fallback gracefully if response is plain text.
    }

    return ChatMessage(
      id: 'coach_${now.microsecondsSinceEpoch}',
      isUser: false,
      text: cleaned,
      createdAt: now,
      modelUsed: modelUsed,
    );
  }

  static ChatMessage _buildChatMessageFromParsed({
    required String replyText,
    required dynamic rawPlan,
    required String modelUsed,
    required DateTime now,
  }) {
    SuggestedGoalAction? suggestedGoal;
    if (rawPlan is Map<String, dynamic>) {
      final subject = (rawPlan['subject'] as String?)?.trim();
      final topic = (rawPlan['topic'] as String?)?.trim();
      final totalMinutes =
          ((rawPlan['totalMinutes'] as num?)?.toInt() ?? 45).clamp(15, 180);
      final startHour =
          ((rawPlan['startHour'] as num?)?.toInt() ?? 19).clamp(0, 23);
      final startMinute =
          ((rawPlan['startMinute'] as num?)?.toInt() ?? 0).clamp(0, 59);

      final safeSubject =
          (subject != null && subject.isNotEmpty) ? subject : 'Tự học';
      final safeTopic =
          (topic != null && topic.isNotEmpty) ? topic : safeSubject;
      final steps = _planner.generateMicroPlan(
        topic: safeTopic,
        subject: safeSubject,
        totalMinutes: totalMinutes,
        startHour: startHour,
        startMinute: startMinute,
        idPrefix: 'ai_${now.millisecondsSinceEpoch}',
      );
      suggestedGoal = SuggestedGoalAction(
        title: safeTopic,
        subject: safeSubject,
        targetMinutes: totalMinutes,
        preferredTime:
            '${startHour.toString().padLeft(2, '0')}:${startMinute.toString().padLeft(2, '0')}',
        steps: steps,
      );
    }

    return ChatMessage(
      id: 'coach_${now.microsecondsSinceEpoch}',
      isUser: false,
      text: replyText,
      createdAt: now,
      suggestedGoal: suggestedGoal,
      modelUsed: modelUsed,
    );
  }

  Map<String, dynamic> _buildMinimalContext({
    required AnalyticsReport analytics,
    required StreakSummary streak,
    required List<LearningGoal> activeGoals,
  }) =>
      {
        'todayStudyMinutes': analytics.todayStudyMinutes,
        'todayEntertainmentMinutes': analytics.todayEntertainmentMinutes,
        'sevenDayBaselineMinutes': analytics.sevenDayBaselineMinutes,
        'peakHour': analytics.peakHour,
        'currentStreak': streak.currentStreak,
        'activeGoalCount': activeGoals.length,
      };

  ChatMessage _buildLocalReply({
    required String userPrompt,
    required AnalyticsReport analytics,
    required StreakSummary streak,
    required List<LearningGoal> activeGoals,
    required DateTime now,
  }) {
    final q = userPrompt.toLowerCase();
    final baseline = analytics.sevenDayBaselineMinutes;
    final studyToday = analytics.todayStudyMinutes;
    final entToday = analytics.todayEntertainmentMinutes;
    final peakHour = analytics.peakHour ?? 19;
    final peakText = analytics.peakHour != null
        ? '${peakHour.toString().padLeft(2, '0')}h đến ${((peakHour + 1) % 24).toString().padLeft(2, '0')}h'
        : '19h đến 20h';

    final wantsPlan = q.contains('học') ||
        q.contains('mục tiêu') ||
        q.contains('chia nhỏ') ||
        q.contains('kế hoạch') ||
        q.contains('gợi ý') ||
        q.contains('phút');

    if (wantsPlan) {
      final minsMatch = RegExp(r'(\d+)\s*(?:phút|p|min)').firstMatch(q);
      final parsedMinutes =
          minsMatch != null ? int.tryParse(minsMatch.group(1)!) : null;
      final minutes = (parsedMinutes ??
              (baseline > 0 ? ((baseline * 0.25).round()).clamp(25, 60) : 60))
          .clamp(15, 180);

      final subject = _extractSubject(userPrompt);
      final topic = _extractTopic(userPrompt, subject);
      final steps = _planner.generateMicroPlan(
        topic: topic,
        subject: subject,
        totalMinutes: minutes,
        startHour: peakHour,
        startMinute: 0,
        idPrefix: 'coach_${now.millisecondsSinceEpoch}',
      );
      final studyTasks = steps.where((s) => !s.isBreak).length;

      return ChatMessage(
        id: 'coach_${now.microsecondsSinceEpoch}',
        isUser: false,
        text:
            'Được rồi! Mình sẽ chia nội dung $topic ($subject) thành $studyTasks nhiệm vụ nhỏ khoảng 5 phút (mỗi nhiệm vụ +10 điểm) để bạn dễ dàng hoàn thành trong $minutes phút.',
        createdAt: now,
        modelUsed: 'Ngoại tuyến',
        suggestedGoal: SuggestedGoalAction(
          title: topic,
          subject: subject,
          targetMinutes: minutes,
          preferredTime: '${peakHour.toString().padLeft(2, '0')}:00',
          steps: steps,
        ),
      );
    }

    if (q.contains('thống kê') ||
        q.contains('phân tích') ||
        q.contains('cao điểm') ||
        q.contains('hôm nay')) {
      final topApp = analytics.topApps7Days.isNotEmpty
          ? '${analytics.topApps7Days.first.displayName} (${ThetaDateUtils.formatMinutes(analytics.topApps7Days.first.totalMinutes)}/7 ngày)'
          : 'chưa có dữ liệu ứng dụng nổi bật';
      return ChatMessage(
        id: 'coach_${now.microsecondsSinceEpoch}',
        isUser: false,
        text:
            'Mình nhận thấy bạn thường dành nhiều thời gian giải trí từ $peakText.\n'
            '• Học hôm nay: ${ThetaDateUtils.formatMinutes(studyToday)}\n'
            '• Giải trí hôm nay: ${ThetaDateUtils.formatMinutes(entToday)} (baseline 7 ngày: ${ThetaDateUtils.formatMinutes(baseline)}/ngày)\n'
            '• Ứng dụng chiếm nhiều thời gian: $topApp\n\n'
            'Bạn có muốn tận dụng khoảng thời gian này để hoàn thành một mục tiêu học tập chia nhỏ 5 phút/chặng không?',
        createdAt: now,
        modelUsed: 'Ngoại tuyến',
      );
    }

    if (q.contains('streak') ||
        q.contains('chuỗi') ||
        q.contains('động lực') ||
        q.contains('nản')) {
      final streakNote = streak.currentStreak > 0
          ? 'Bạn đang giữ chuỗi ${streak.currentStreak} ngày rồi!'
          : streak.canRecover
              ? 'Chuỗi ${streak.recoverableStreak} ngày trước đó đang chờ bạn (có thể khôi phục bằng ${streak.recoveryCost} điểm hoặc bắt đầu chuỗi mới bất cứ lúc nào).'
              : 'Mỗi ngày chỉ cần hoàn thành tối thiểu 1 chặng ngắn là đã đủ khởi động lại nhịp độ.';
      return ChatMessage(
        id: 'coach_${now.microsecondsSinceEpoch}',
        isUser: false,
        text:
            '$streakNote Hiện tại bạn có ${activeGoals.length} mục tiêu đang hoạt động. Chia mục tiêu lớn thành các nhiệm vụ 5 phút sẽ giúp bạn duy trì động lực dễ hơn nhiều.',
        createdAt: now,
        modelUsed: 'Ngoại tuyến',
      );
    }

    return ChatMessage(
      id: 'coach_${now.microsecondsSinceEpoch}',
      isUser: false,
      text:
          'Chào bạn! Mình là MindFlow AI (đang chạy ngoại tuyến). Chạm biểu tượng chìa khóa ở góc phải để nhập Gemini API Key miễn phí (`$modelId`) khi cần hỏi đáp kiến thức. Hôm nay bạn đã học ${ThetaDateUtils.formatMinutes(studyToday)}.',
      createdAt: now,
      modelUsed: 'Ngoại tuyến',
    );
  }

  String _extractSubject(String prompt) {
    final lower = prompt.toLowerCase();
    if (lower.contains('toán')) return 'Toán';
    if (lower.contains('anh') ||
        lower.contains('ielts') ||
        lower.contains('toeic')) {
      return 'Tiếng Anh';
    }
    if (lower.contains('lý') || lower.contains('vật lý')) return 'Vật lý';
    if (lower.contains('hóa')) return 'Hóa học';
    if (lower.contains('văn') || lower.contains('ngữ văn')) return 'Ngữ văn';
    if (lower.contains('lập trình') ||
        lower.contains('code') ||
        lower.contains('flutter')) {
      return 'Lập trình';
    }
    return 'Tự học';
  }

  String _extractTopic(String prompt, String subject) {
    final partMatch = RegExp(
      r'(?:phần|chủ đề|bài|về)\s+([^.,\n]+)',
      caseSensitive: false,
    ).firstMatch(prompt);
    if (partMatch != null) {
      final raw = partMatch.group(1)!.trim();
      if (raw.isNotEmpty) {
        return raw[0].toUpperCase() + raw.substring(1);
      }
    }
    if (prompt.toLowerCase().contains('nguyên hàm')) return 'Nguyên hàm';
    return '$subject trọng tâm';
  }
}
