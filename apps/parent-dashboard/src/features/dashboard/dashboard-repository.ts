import { sampleDashboard } from "@/lib/sample-data";
import { supabase } from "@/lib/supabase";
import type {
  ChildProgressOverview,
  ParentControls,
  ParentDashboardSnapshot,
  WeeklyReport,
} from "@/lib/types";

type ParentChildRelationRow = {
  child_id: string;
  users?: { display_name?: string | null } | { display_name?: string | null }[];
};

type WalletRow = {
  user_id: string;
  xp_balance?: number | null;
  coin_balance?: number | null;
};

type StreakRow = {
  user_id: string;
  current_count?: number | null;
};

type LessonProgressRow = {
  user_id: string;
  quiz_score?: number | null;
  completed_at?: string | null;
  updated_at?: string | null;
};

type GameSessionRow = {
  user_id: string;
  duration_seconds?: number | null;
  started_at?: string | null;
};

type WeeklyReportRow = {
  child_id: string;
  week_start: string;
  lessons_completed?: number | null;
  quiz_accuracy?: number | null;
  minutes_learned?: number | null;
  streak_days?: number | null;
  strengths?: string[] | null;
  weaknesses?: string[] | null;
  parent_summary?: string | null;
};

type ParentControlsRow = {
  parent_id?: string | null;
  child_id: string;
  daily_session_limit_minutes?: number | null;
  notifications_enabled?: boolean | null;
  weekly_goal_lessons?: number | null;
  quiz_accuracy_goal?: number | null;
};

export async function loadDashboardSnapshot(
  selectedChildId?: string,
): Promise<ParentDashboardSnapshot> {
  if (!supabase) {
    return selectedSnapshot(sampleDashboard, selectedChildId);
  }

  try {
    const {
      data: { user },
    } = await supabase.auth.getUser();

    if (!user) {
      return selectedSnapshot(sampleDashboard, selectedChildId);
    }

    const relations = await loadRelations(user.id);
    if (relations.length === 0) {
      return selectedSnapshot(sampleDashboard, selectedChildId);
    }

    const childIds = relations.map((relation) => relation.child_id);
    const [
      walletsResult,
      streaksResult,
      progressResult,
      sessionsResult,
      reportsResult,
      controlsResult,
    ] = await Promise.all([
      supabase
        .from("wallets")
        .select("user_id,xp_balance,coin_balance")
        .in("user_id", childIds),
      supabase
        .from("streaks")
        .select("user_id,current_count")
        .in("user_id", childIds),
      supabase
        .from("lesson_progress")
        .select("user_id,quiz_score,completed_at,updated_at")
        .in("user_id", childIds),
      supabase
        .from("game_sessions")
        .select("user_id,duration_seconds,started_at")
        .in("user_id", childIds),
      supabase
        .from("weekly_reports")
        .select(
          "child_id,week_start,lessons_completed,quiz_accuracy,minutes_learned,streak_days,strengths,weaknesses,parent_summary",
        )
        .in("child_id", childIds)
        .order("week_start", { ascending: false }),
      supabase
        .from("parent_controls")
        .select(
          "parent_id,child_id,daily_session_limit_minutes,notifications_enabled,weekly_goal_lessons,quiz_accuracy_goal",
        )
        .in("child_id", childIds),
    ]);

    const wallets = (walletsResult.data ?? []) as WalletRow[];
    const streaks = (streaksResult.data ?? []) as StreakRow[];
    const progress = (progressResult.data ?? []) as LessonProgressRow[];
    const sessions = (sessionsResult.data ?? []) as GameSessionRow[];
    const reports = (reportsResult.data ?? []) as WeeklyReportRow[];
    const controlsRows = (controlsResult.data ?? []) as ParentControlsRow[];

    const children = relations.map((relation) => {
      const wallet = wallets.find((row) => row.user_id === relation.child_id);
      const streak = streaks.find((row) => row.user_id === relation.child_id);
      const childProgress = progress.filter(
        (row) => row.user_id === relation.child_id,
      );
      const childSessions = sessions.filter(
        (row) => row.user_id === relation.child_id,
      );
      const latestReport = reports.find((row) => row.child_id === relation.child_id);

      return buildChildOverview({
        relation,
        wallet,
        streak,
        progress: childProgress,
        sessions: childSessions,
        report: latestReport,
      });
    });

    const selectedChild =
      children.find((child) => child.childId === selectedChildId) ?? children[0];
    const selectedReports = reports
      .filter((report) => report.child_id === selectedChild.childId)
      .slice(0, 4)
      .map(mapWeeklyReport);
    const selectedControls =
      controlsRows.find((row) => row.child_id === selectedChild.childId) ??
      controlsRows[0];

    return {
      source: "supabase",
      children,
      selectedChild,
      weeklyReports:
        selectedReports.length > 0
          ? selectedReports
          : sampleDashboard.weeklyReports,
      controls: mapControls(selectedControls),
    };
  } catch {
    return selectedSnapshot(sampleDashboard, selectedChildId);
  }
}

export async function saveParentControls(
  childId: string,
  controls: ParentControls,
) {
  if (!supabase) {
    return { ok: false, reason: "Supabase is not configured." };
  }

  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) {
    return { ok: false, reason: "Sign in as a parent before saving controls." };
  }

  const { error } = await supabase.from("parent_controls").upsert({
    parent_id: user.id,
    child_id: childId,
    daily_session_limit_minutes: controls.dailySessionLimitMinutes,
    notifications_enabled: controls.notificationsEnabled,
    weekly_goal_lessons: controls.weeklyGoalLessons,
    quiz_accuracy_goal: controls.quizAccuracyGoal,
    updated_at: new Date().toISOString(),
  });

  if (error) {
    return { ok: false, reason: error.message };
  }

  return { ok: true, reason: "Controls saved." };
}

async function loadRelations(parentId: string): Promise<ParentChildRelationRow[]> {
  if (!supabase) {
    return [];
  }

  const relationQuery = await supabase
    .from("parent_child_relations")
    .select("child_id,users!parent_child_relations_child_id_fkey(display_name)")
    .eq("parent_id", parentId)
    .eq("status", "granted");

  if (!relationQuery.error) {
    return (relationQuery.data ?? []) as ParentChildRelationRow[];
  }

  const fallbackQuery = await supabase
    .from("parent_child_relations")
    .select("child_id")
    .eq("parent_id", parentId)
    .eq("status", "granted");

  return (fallbackQuery.data ?? []) as ParentChildRelationRow[];
}

function selectedSnapshot(
  snapshot: ParentDashboardSnapshot,
  selectedChildId?: string,
): ParentDashboardSnapshot {
  const selectedChild =
    snapshot.children.find((child) => child.childId === selectedChildId) ??
    snapshot.selectedChild;
  return { ...snapshot, selectedChild };
}

function buildChildOverview({
  relation,
  wallet,
  streak,
  progress,
  sessions,
  report,
}: {
  relation: ParentChildRelationRow;
  wallet?: WalletRow;
  streak?: StreakRow;
  progress: LessonProgressRow[];
  sessions: GameSessionRow[];
  report?: WeeklyReportRow;
}): ChildProgressOverview {
  const completedLessons = progress.filter((row) => row.completed_at);
  const quizScores = progress
    .map((row) => row.quiz_score)
    .filter((score): score is number => typeof score === "number");
  const weeklyMinutes = Math.round(
    sessions.reduce((sum, row) => sum + (row.duration_seconds ?? 0), 0) / 60,
  );

  return {
    childId: relation.child_id,
    displayName: displayNameFromRelation(relation),
    levelTitle: levelTitleFor(wallet?.xp_balance ?? 0),
    totalXp: wallet?.xp_balance ?? 0,
    coins: wallet?.coin_balance ?? 0,
    streakDays: streak?.current_count ?? 0,
    lessonsCompleted: completedLessons.length,
    quizAccuracy:
      report?.quiz_accuracy ??
      (quizScores.length > 0
        ? quizScores.reduce((sum, score) => sum + score, 0) / quizScores.length
        : 0),
    weeklyMinutes: report?.minutes_learned ?? weeklyMinutes,
    strengths: report?.strengths ?? ["Learning consistency"],
    weaknesses: report?.weaknesses ?? ["More quiz practice"],
  };
}

function displayNameFromRelation(relation: ParentChildRelationRow) {
  const users = relation.users;
  const profile = Array.isArray(users) ? users[0] : users;
  return profile?.display_name ?? "Child profile";
}

function mapWeeklyReport(report: WeeklyReportRow): WeeklyReport {
  const weekStart = new Date(report.week_start);
  return {
    weekLabel: weekStart.toLocaleDateString("en", {
      month: "short",
      day: "numeric",
    }),
    lessonsCompleted: report.lessons_completed ?? 0,
    quizAccuracy: report.quiz_accuracy ?? 0,
    minutesLearned: report.minutes_learned ?? 0,
    streakDays: report.streak_days ?? 0,
    parentSummary: report.parent_summary ?? "No summary has been generated yet.",
  };
}

function mapControls(row?: ParentControlsRow): ParentControls {
  return {
    dailySessionLimitMinutes: row?.daily_session_limit_minutes ?? 30,
    notificationsEnabled: row?.notifications_enabled ?? true,
    weeklyGoalLessons: row?.weekly_goal_lessons ?? 5,
    quizAccuracyGoal: row?.quiz_accuracy_goal ?? 0.8,
  };
}

function levelTitleFor(xp: number) {
  if (xp >= 1000) {
    return "Money Mentor";
  }
  if (xp >= 650) {
    return "Beginner Investor";
  }
  if (xp >= 350) {
    return "Budget Builder";
  }
  if (xp >= 150) {
    return "Smart Saver";
  }
  return "Money Rookie";
}
