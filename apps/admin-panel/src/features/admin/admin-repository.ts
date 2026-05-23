import { sampleAdminDashboard } from "@/lib/sample-data";
import { supabase } from "@/lib/supabase";
import type {
  AdminAnalytics,
  AdminDashboardSnapshot,
  AdminLesson,
  AdminModerationCase,
  AdminUser,
} from "@/lib/types";

type UserRow = {
  id: string;
  display_name?: string | null;
  role?: "child" | "parent" | "admin" | null;
  parental_consent_status?: string | null;
  last_seen_at?: string | null;
  created_at?: string | null;
};

type LessonRow = {
  id: string;
  title?: string | null;
  module?: string | null;
  difficulty?: string | null;
  is_published?: boolean | null;
  estimated_minutes?: number | null;
  updated_at?: string | null;
};

type ModerationRow = {
  id: string;
  subject_type?: string | null;
  subject_id?: string | null;
  reason?: string | null;
  status?: "open" | "reviewing" | "resolved" | "dismissed" | null;
  severity?: "low" | "medium" | "high" | null;
  created_at?: string | null;
};

type MetricsRow = {
  retention_rate?: number | null;
  dau?: number | null;
  mau?: number | null;
  lesson_completion_rate?: number | null;
  game_engagement_rate?: number | null;
};

export async function loadAdminDashboard(): Promise<AdminDashboardSnapshot> {
  if (!supabase) {
    return sampleAdminDashboard;
  }

  try {
    const {
      data: { user },
    } = await supabase.auth.getUser();

    if (!user) {
      return sampleAdminDashboard;
    }

    const { data: profile } = await supabase
      .from("users")
      .select("role")
      .eq("id", user.id)
      .single();

    if (profile?.role !== "admin") {
      return sampleAdminDashboard;
    }

    const [usersResult, lessonsResult, moderationResult, metricsResult] =
      await Promise.all([
        supabase
          .from("users")
          .select(
            "id,display_name,role,parental_consent_status,last_seen_at,created_at",
          )
          .order("created_at", { ascending: false })
          .limit(50),
        supabase
          .from("lessons")
          .select(
            "id,title,module,difficulty,is_published,estimated_minutes,updated_at",
          )
          .order("updated_at", { ascending: false })
          .limit(50),
        supabase
          .from("moderation_cases")
          .select("id,subject_type,subject_id,reason,status,severity,created_at")
          .order("created_at", { ascending: false })
          .limit(25),
        supabase
          .from("app_metrics_daily")
          .select(
            "retention_rate,dau,mau,lesson_completion_rate,game_engagement_rate",
          )
          .order("metric_date", { ascending: false })
          .limit(1),
      ]);

    const users = ((usersResult.data ?? []) as UserRow[]).map(mapUser);
    const lessons = ((lessonsResult.data ?? []) as LessonRow[]).map(mapLesson);
    const moderationCases = (
      (moderationResult.data ?? []) as ModerationRow[]
    ).map(mapModerationCase);
    const analytics = mapAnalytics(
      (metricsResult.data?.[0] ?? null) as MetricsRow | null,
    );

    return {
      source: "supabase",
      metrics: [
        {
          label: "DAU",
          value: analytics.dau.toLocaleString(),
          detail: "Active users today",
          trend: "Live",
        },
        {
          label: "MAU",
          value: analytics.mau.toLocaleString(),
          detail: "Active users this month",
          trend: "Live",
        },
        {
          label: "Retention",
          value: `${Math.round(analytics.retentionRate * 100)}%`,
          detail: "7-day returning learners",
          trend: "Live",
        },
        {
          label: "Game engagement",
          value: `${Math.round(analytics.gameEngagementRate * 100)}%`,
          detail: "Weekly game participation",
          trend: "Live",
        },
      ],
      users: users.length > 0 ? users : sampleAdminDashboard.users,
      lessons: lessons.length > 0 ? lessons : sampleAdminDashboard.lessons,
      moderationCases:
        moderationCases.length > 0
          ? moderationCases
          : sampleAdminDashboard.moderationCases,
      analytics,
    };
  } catch {
    return sampleAdminDashboard;
  }
}

export async function updateModerationStatus(
  caseId: string,
  status: AdminModerationCase["status"],
) {
  if (!supabase) {
    return { ok: false, reason: "Supabase is not configured." };
  }

  const { error } = await supabase
    .from("moderation_cases")
    .update({ status, reviewed_at: new Date().toISOString() })
    .eq("id", caseId);

  if (!error) {
    const {
      data: { user },
    } = await supabase.auth.getUser();

    await supabase.from("admin_audit_events").insert({
      admin_id: user?.id,
      action: "moderation_status_updated",
      entity_type: "moderation_case",
      entity_id: caseId,
      metadata: { status },
    });
  }

  return {
    ok: !error,
    reason: error?.message ?? "Moderation case updated.",
  };
}

function mapUser(row: UserRow): AdminUser {
  return {
    id: row.id,
    displayName: row.display_name ?? "Unnamed user",
    role: row.role ?? "child",
    status: userStatus(row.last_seen_at),
    consentStatus: row.parental_consent_status ?? "pending",
    createdAt: formatDate(row.created_at),
  };
}

function mapLesson(row: LessonRow): AdminLesson {
  return {
    id: row.id,
    title: row.title ?? "Untitled lesson",
    moduleId: row.module ?? "unassigned",
    difficulty: row.difficulty ?? "beginner",
    isPublished: row.is_published ?? false,
    estimatedMinutes: row.estimated_minutes ?? 0,
    updatedAt: formatDate(row.updated_at),
  };
}

function mapModerationCase(row: ModerationRow): AdminModerationCase {
  return {
    id: row.id,
    subjectType: row.subject_type ?? "unknown",
    subjectId: row.subject_id ?? "unknown",
    reason: row.reason ?? "Review required.",
    status: row.status ?? "open",
    severity: row.severity ?? "medium",
    createdAt: formatDate(row.created_at),
  };
}

function mapAnalytics(row: MetricsRow | null): AdminAnalytics {
  return {
    retentionRate: row?.retention_rate ?? sampleAdminDashboard.analytics.retentionRate,
    dau: row?.dau ?? sampleAdminDashboard.analytics.dau,
    mau: row?.mau ?? sampleAdminDashboard.analytics.mau,
    lessonCompletionRate:
      row?.lesson_completion_rate ??
      sampleAdminDashboard.analytics.lessonCompletionRate,
    gameEngagementRate:
      row?.game_engagement_rate ??
      sampleAdminDashboard.analytics.gameEngagementRate,
  };
}

function formatDate(value?: string | null) {
  if (!value) {
    return "Unknown";
  }
  return new Date(value).toLocaleDateString("en", {
    month: "short",
    day: "numeric",
    year: "numeric",
  });
}

function userStatus(lastSeenAt?: string | null) {
  if (!lastSeenAt) {
    return "inactive";
  }

  const ageMs = Date.now() - new Date(lastSeenAt).getTime();
  const sevenDaysMs = 7 * 24 * 60 * 60 * 1000;
  return ageMs <= sevenDaysMs ? "active" : "inactive";
}
