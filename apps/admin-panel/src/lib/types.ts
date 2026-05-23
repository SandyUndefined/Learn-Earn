export type AdminMetric = {
  label: string;
  value: string;
  detail: string;
  trend: string;
};

export type AdminUser = {
  id: string;
  displayName: string;
  role: "child" | "parent" | "admin";
  status: string;
  consentStatus: string;
  createdAt: string;
};

export type AdminLesson = {
  id: string;
  title: string;
  moduleId: string;
  difficulty: string;
  isPublished: boolean;
  estimatedMinutes: number;
  updatedAt: string;
};

export type AdminModerationCase = {
  id: string;
  subjectType: string;
  subjectId: string;
  reason: string;
  status: "open" | "reviewing" | "resolved" | "dismissed";
  severity: "low" | "medium" | "high";
  createdAt: string;
};

export type AdminAnalytics = {
  retentionRate: number;
  dau: number;
  mau: number;
  lessonCompletionRate: number;
  gameEngagementRate: number;
};

export type AdminDashboardSnapshot = {
  source: "sample" | "supabase";
  metrics: AdminMetric[];
  users: AdminUser[];
  lessons: AdminLesson[];
  moderationCases: AdminModerationCase[];
  analytics: AdminAnalytics;
};
