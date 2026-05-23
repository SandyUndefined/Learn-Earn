export type ChildProgressOverview = {
  childId: string;
  displayName: string;
  levelTitle: string;
  totalXp: number;
  coins: number;
  streakDays: number;
  lessonsCompleted: number;
  quizAccuracy: number;
  weeklyMinutes: number;
  strengths: string[];
  weaknesses: string[];
};

export type WeeklyReport = {
  weekLabel: string;
  lessonsCompleted: number;
  quizAccuracy: number;
  minutesLearned: number;
  streakDays: number;
  parentSummary: string;
};

export type ParentControls = {
  dailySessionLimitMinutes: number;
  notificationsEnabled: boolean;
  weeklyGoalLessons: number;
  quizAccuracyGoal: number;
};

export type ParentDashboardSnapshot = {
  children: ChildProgressOverview[];
  selectedChild: ChildProgressOverview;
  weeklyReports: WeeklyReport[];
  controls: ParentControls;
  source: "sample" | "supabase";
};
