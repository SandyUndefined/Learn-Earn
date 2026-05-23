import type { ParentDashboardSnapshot } from "@/lib/types";

export const sampleDashboard: ParentDashboardSnapshot = {
  source: "sample",
  children: [
    {
      childId: "child-aarav",
      displayName: "Aarav",
      levelTitle: "Budget Builder",
      totalXp: 760,
      coins: 240,
      streakDays: 6,
      lessonsCompleted: 11,
      quizAccuracy: 0.82,
      weeklyMinutes: 96,
      strengths: ["Saving goals", "Needs vs wants", "Daily consistency"],
      weaknesses: ["UPI safety", "Investment risk"],
    },
    {
      childId: "child-mira",
      displayName: "Mira",
      levelTitle: "Smart Saver",
      totalXp: 420,
      coins: 180,
      streakDays: 4,
      lessonsCompleted: 7,
      quizAccuracy: 0.74,
      weeklyMinutes: 68,
      strengths: ["Budget choices", "Flashcards"],
      weaknesses: ["Scam awareness", "Quiz confidence"],
    },
  ],
  selectedChild: {
    childId: "child-aarav",
    displayName: "Aarav",
    levelTitle: "Budget Builder",
    totalXp: 760,
    coins: 240,
    streakDays: 6,
    lessonsCompleted: 11,
    quizAccuracy: 0.82,
    weeklyMinutes: 96,
    strengths: ["Saving goals", "Needs vs wants", "Daily consistency"],
    weaknesses: ["UPI safety", "Investment risk"],
  },
  weeklyReports: [
    {
      weekLabel: "This week",
      lessonsCompleted: 5,
      quizAccuracy: 0.82,
      minutesLearned: 96,
      streakDays: 6,
      parentSummary:
        "Aarav is consistent and strongest at saving goals. Review UPI safety together this weekend.",
    },
    {
      weekLabel: "Last week",
      lessonsCompleted: 3,
      quizAccuracy: 0.76,
      minutesLearned: 72,
      streakDays: 4,
      parentSummary:
        "Progress improved after daily quests. Mini-games helped budgeting confidence.",
    },
  ],
  controls: {
    dailySessionLimitMinutes: 30,
    notificationsEnabled: true,
    weeklyGoalLessons: 5,
    quizAccuracyGoal: 0.8,
  },
};
