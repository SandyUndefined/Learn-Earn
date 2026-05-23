"use client";

import { useEffect, useMemo, useState, useTransition } from "react";
import {
  Bell,
  CalendarDays,
  Coins,
  Download,
  Flame,
  Gauge,
  GraduationCap,
  Loader2,
  Target,
  Trophy,
} from "lucide-react";

import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { Label } from "@/components/ui/label";
import { Progress } from "@/components/ui/progress";
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from "@/components/ui/select";
import { Separator } from "@/components/ui/separator";
import { Skeleton } from "@/components/ui/skeleton";
import { Slider } from "@/components/ui/slider";
import { Switch } from "@/components/ui/switch";
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs";
import {
  loadDashboardSnapshot,
  saveParentControls,
} from "@/features/dashboard/dashboard-repository";
import { sampleDashboard } from "@/lib/sample-data";
import { isSupabaseConfigured, supabase } from "@/lib/supabase";
import type {
  ChildProgressOverview,
  ParentControls,
  ParentDashboardSnapshot,
  WeeklyReport,
} from "@/lib/types";
import { cn } from "@/lib/utils";

const metricCards = [
  {
    key: "xp",
    label: "Total XP",
    icon: Trophy,
    tone: "text-teal-700 bg-teal-50",
  },
  {
    key: "coins",
    label: "Coins",
    icon: Coins,
    tone: "text-amber-700 bg-amber-50",
  },
  {
    key: "streak",
    label: "Streak",
    icon: Flame,
    tone: "text-orange-700 bg-orange-50",
  },
  {
    key: "lessons",
    label: "Lessons",
    icon: GraduationCap,
    tone: "text-indigo-700 bg-indigo-50",
  },
] as const;

export function ParentDashboard() {
  const [snapshot, setSnapshot] =
    useState<ParentDashboardSnapshot>(sampleDashboard);
  const [controls, setControls] = useState<ParentControls>(
    sampleDashboard.controls,
  );
  const [selectedChildId, setSelectedChildId] = useState(
    sampleDashboard.selectedChild.childId,
  );
  const [isLoading, setIsLoading] = useState(true);
  const [saveMessage, setSaveMessage] = useState("");
  const [authVersion, setAuthVersion] = useState(0);
  const [isSignedIn, setIsSignedIn] = useState(false);
  const [parentEmail, setParentEmail] = useState("");
  const [authMessage, setAuthMessage] = useState("");
  const [isPending, startTransition] = useTransition();

  useEffect(() => {
    let isActive = true;

    loadDashboardSnapshot(selectedChildId)
      .then((nextSnapshot) => {
        if (!isActive) {
          return;
        }
        setSnapshot(nextSnapshot);
        setSelectedChildId(nextSnapshot.selectedChild.childId);
        setControls(nextSnapshot.controls);
      })
      .finally(() => {
        if (isActive) {
          setIsLoading(false);
        }
      });

    return () => {
      isActive = false;
    };
  }, [authVersion, selectedChildId]);

  useEffect(() => {
    if (!supabase) {
      return;
    }

    supabase.auth.getSession().then(({ data }) => {
      setIsSignedIn(Boolean(data.session));
    });

    const { data } = supabase.auth.onAuthStateChange((_event, session) => {
      setIsSignedIn(Boolean(session));
      setAuthVersion((version) => version + 1);
    });

    return () => {
      data.subscription.unsubscribe();
    };
  }, []);

  const child = snapshot.selectedChild;
  const weeklyGoalProgress = useMemo(() => {
    const latestReport = snapshot.weeklyReports[0];
    return latestReport
      ? Math.min((latestReport.lessonsCompleted / controls.weeklyGoalLessons) * 100, 100)
      : 0;
  }, [controls.weeklyGoalLessons, snapshot.weeklyReports]);

  function onChildChange(childId: string) {
    setIsLoading(true);
    setSelectedChildId(childId);
  }

  function onSaveControls() {
    setSaveMessage("");
    startTransition(async () => {
      const result = await saveParentControls(child.childId, controls);
      setSaveMessage(result.reason);
    });
  }

  function onSendMagicLink() {
    const client = supabase;
    if (!client || !parentEmail.trim()) {
      return;
    }

    setAuthMessage("");
    startTransition(async () => {
      const { error } = await client.auth.signInWithOtp({
        email: parentEmail.trim(),
        options: {
          emailRedirectTo: window.location.origin,
        },
      });
      setAuthMessage(error?.message ?? "Check your email for the login link.");
    });
  }

  function onSignOut() {
    const client = supabase;
    if (!client) {
      return;
    }

    startTransition(async () => {
      await client.auth.signOut();
      setAuthMessage("Signed out.");
    });
  }

  return (
    <main className="min-h-screen bg-background text-foreground">
      <div className="mx-auto grid min-h-screen max-w-[1500px] grid-cols-1 lg:grid-cols-[280px_1fr]">
        <aside className="border-b bg-card px-5 py-5 lg:border-b-0 lg:border-r">
          <div className="flex items-center justify-between gap-3 lg:block">
            <div>
              <p className="text-sm font-medium text-muted-foreground">Learn&Earn</p>
              <h1 className="text-2xl font-semibold tracking-normal">
                Parent Dashboard
              </h1>
            </div>
            <Badge variant={snapshot.source === "supabase" ? "default" : "accent"}>
              {snapshot.source === "supabase" ? "Live" : "Sample data"}
            </Badge>
          </div>

          <Separator className="my-5 hidden lg:block" />

          <div className="mt-5 grid gap-3 lg:mt-0">
            <Label htmlFor="child-select">Child profile</Label>
            <Select value={child.childId} onValueChange={onChildChange}>
              <SelectTrigger id="child-select">
                <SelectValue placeholder="Select child" />
              </SelectTrigger>
              <SelectContent>
                {snapshot.children.map((profile) => (
                  <SelectItem key={profile.childId} value={profile.childId}>
                    {profile.displayName}
                  </SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>

          <div className="mt-5 grid gap-2">
            {snapshot.children.map((profile) => (
              <ChildProfileButton
                key={profile.childId}
                profile={profile}
                isSelected={profile.childId === child.childId}
                onSelect={onChildChange}
              />
            ))}
          </div>

          <AuthPanel
            email={parentEmail}
            message={authMessage}
            isSignedIn={isSignedIn}
            isBusy={isPending}
            onEmailChange={setParentEmail}
            onSendMagicLink={onSendMagicLink}
            onSignOut={onSignOut}
          />
        </aside>

        <section className="min-w-0 px-4 py-5 sm:px-6 lg:px-8">
          <header className="flex flex-col gap-4 sm:flex-row sm:items-start sm:justify-between">
            <div>
              <div className="flex flex-wrap items-center gap-2">
                <h2 className="text-2xl font-semibold tracking-normal sm:text-3xl">
                  {child.displayName} progress
                </h2>
                <Badge variant="secondary">{child.levelTitle}</Badge>
              </div>
              <p className="mt-1 max-w-2xl text-sm text-muted-foreground">
                Current week performance and coaching signals.
              </p>
            </div>
            <Button variant="outline" className="w-full sm:w-auto">
              <Download className="h-4 w-4" />
              Export report
            </Button>
          </header>

          {isLoading ? (
            <LoadingDashboard />
          ) : (
            <div className="mt-6 grid gap-5">
              <MetricGrid child={child} />

              <div className="grid gap-5 xl:grid-cols-[1fr_380px]">
                <Tabs defaultValue="reports" className="min-w-0">
                  <TabsList>
                    <TabsTrigger value="reports">Weekly reports</TabsTrigger>
                    <TabsTrigger value="insights">Strengths</TabsTrigger>
                  </TabsList>
                  <TabsContent value="reports">
                    <WeeklyReports reports={snapshot.weeklyReports} />
                  </TabsContent>
                  <TabsContent value="insights">
                    <InsightPanel child={child} />
                  </TabsContent>
                </Tabs>

                <div className="grid gap-5">
                  <GoalCard
                    weeklyGoalProgress={weeklyGoalProgress}
                    controls={controls}
                    child={child}
                  />
                  <ControlsCard
                    controls={controls}
                    onChange={setControls}
                    onSave={onSaveControls}
                    isSaving={isPending}
                    saveMessage={saveMessage}
                  />
                </div>
              </div>
            </div>
          )}
        </section>
      </div>
    </main>
  );
}

function ChildProfileButton({
  profile,
  isSelected,
  onSelect,
}: {
  profile: ChildProgressOverview;
  isSelected: boolean;
  onSelect: (childId: string) => void;
}) {
  return (
    <button
      className={cn(
        "rounded-lg border bg-background p-3 text-left transition-colors hover:bg-muted",
        isSelected && "border-primary bg-teal-50",
      )}
      onClick={() => onSelect(profile.childId)}
      type="button"
    >
      <div className="flex items-center justify-between gap-3">
        <div>
          <p className="font-medium">{profile.displayName}</p>
          <p className="text-xs text-muted-foreground">{profile.levelTitle}</p>
        </div>
        <span className="text-sm font-semibold text-primary">{profile.totalXp}</span>
      </div>
      <Progress className="mt-3" value={Math.min((profile.totalXp / 1000) * 100, 100)} />
    </button>
  );
}

function AuthPanel({
  email,
  message,
  isSignedIn,
  isBusy,
  onEmailChange,
  onSendMagicLink,
  onSignOut,
}: {
  email: string;
  message: string;
  isSignedIn: boolean;
  isBusy: boolean;
  onEmailChange: (email: string) => void;
  onSendMagicLink: () => void;
  onSignOut: () => void;
}) {
  if (!isSupabaseConfigured) {
    return (
      <div className="mt-5 rounded-lg border bg-background p-4 text-sm text-muted-foreground">
        Add Supabase public env vars to enable parent login and live data.
      </div>
    );
  }

  if (isSignedIn) {
    return (
      <div className="mt-5 rounded-lg border bg-background p-4">
        <p className="text-sm font-medium">Parent session active</p>
        <Button
          className="mt-3 w-full"
          disabled={isBusy}
          onClick={onSignOut}
          variant="outline"
        >
          Sign out
        </Button>
        {message ? (
          <p className="mt-3 text-xs text-muted-foreground">{message}</p>
        ) : null}
      </div>
    );
  }

  return (
    <div className="mt-5 rounded-lg border bg-background p-4">
      <Label htmlFor="parent-email">Parent login</Label>
      <input
        id="parent-email"
        className="mt-3 h-10 w-full rounded-md border bg-card px-3 text-sm outline-none focus:ring-2 focus:ring-ring"
        onChange={(event) => onEmailChange(event.target.value)}
        placeholder="parent@example.com"
        type="email"
        value={email}
      />
      <Button
        className="mt-3 w-full"
        disabled={isBusy || !email.trim()}
        onClick={onSendMagicLink}
      >
        Send magic link
      </Button>
      {message ? (
        <p className="mt-3 text-xs text-muted-foreground">{message}</p>
      ) : null}
    </div>
  );
}

function MetricGrid({ child }: { child: ChildProgressOverview }) {
  const values = {
    xp: child.totalXp.toLocaleString(),
    coins: child.coins.toLocaleString(),
    streak: `${child.streakDays} days`,
    lessons: child.lessonsCompleted.toLocaleString(),
  };

  return (
    <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
      {metricCards.map((metric) => {
        const Icon = metric.icon;
        return (
          <Card key={metric.key}>
            <CardContent className="flex items-center justify-between gap-4 p-5">
              <div>
                <p className="text-sm text-muted-foreground">{metric.label}</p>
                <p className="mt-1 text-2xl font-semibold tracking-normal">
                  {values[metric.key]}
                </p>
              </div>
              <span className={cn("rounded-md p-3", metric.tone)}>
                <Icon className="h-5 w-5" />
              </span>
            </CardContent>
          </Card>
        );
      })}
    </div>
  );
}

function WeeklyReports({ reports }: { reports: WeeklyReport[] }) {
  return (
    <Card>
      <CardHeader>
        <CardTitle>Weekly reports</CardTitle>
        <CardDescription>Lessons, quiz accuracy, time, and streaks.</CardDescription>
      </CardHeader>
      <CardContent className="grid gap-4">
        {reports.map((report) => (
          <div key={report.weekLabel} className="rounded-lg border p-4">
            <div className="flex flex-col gap-3 md:flex-row md:items-start md:justify-between">
              <div>
                <div className="flex items-center gap-2">
                  <CalendarDays className="h-4 w-4 text-primary" />
                  <h3 className="font-semibold">{report.weekLabel}</h3>
                </div>
                <p className="mt-2 text-sm text-muted-foreground">
                  {report.parentSummary}
                </p>
              </div>
              <Badge variant="outline">
                {Math.round(report.quizAccuracy * 100)}% quiz accuracy
              </Badge>
            </div>
            <div className="mt-4 grid gap-3 text-sm sm:grid-cols-3">
              <ReportStat label="Lessons" value={report.lessonsCompleted} />
              <ReportStat label="Minutes" value={report.minutesLearned} />
              <ReportStat label="Streak days" value={report.streakDays} />
            </div>
          </div>
        ))}
      </CardContent>
    </Card>
  );
}

function ReportStat({ label, value }: { label: string; value: number }) {
  return (
    <div className="rounded-md bg-muted px-3 py-2">
      <p className="text-xs text-muted-foreground">{label}</p>
      <p className="font-semibold">{value}</p>
    </div>
  );
}

function InsightPanel({ child }: { child: ChildProgressOverview }) {
  return (
    <Card>
      <CardHeader>
        <CardTitle>Strengths and focus areas</CardTitle>
        <CardDescription>Topics to celebrate and review.</CardDescription>
      </CardHeader>
      <CardContent className="grid gap-5 md:grid-cols-2">
        <InsightList
          title="Strengths"
          items={child.strengths}
          className="border-teal-200 bg-teal-50"
        />
        <InsightList
          title="Focus next"
          items={child.weaknesses}
          className="border-orange-200 bg-orange-50"
        />
      </CardContent>
    </Card>
  );
}

function InsightList({
  title,
  items,
  className,
}: {
  title: string;
  items: string[];
  className?: string;
}) {
  return (
    <div className={cn("rounded-lg border p-4", className)}>
      <h3 className="font-semibold">{title}</h3>
      <ul className="mt-3 grid gap-2 text-sm">
        {items.map((item) => (
          <li key={item} className="rounded-md bg-white/70 px-3 py-2">
            {item}
          </li>
        ))}
      </ul>
    </div>
  );
}

function GoalCard({
  weeklyGoalProgress,
  controls,
  child,
}: {
  weeklyGoalProgress: number;
  controls: ParentControls;
  child: ChildProgressOverview;
}) {
  return (
    <Card>
      <CardHeader>
        <CardTitle>Learning goals</CardTitle>
        <CardDescription>Targets for the current week.</CardDescription>
      </CardHeader>
      <CardContent className="grid gap-5">
        <div>
          <div className="flex items-center justify-between gap-3 text-sm">
            <span className="flex items-center gap-2 font-medium">
              <Target className="h-4 w-4 text-primary" />
              Weekly lessons
            </span>
            <span>
              {child.lessonsCompleted}/{controls.weeklyGoalLessons}
            </span>
          </div>
          <Progress className="mt-3" value={weeklyGoalProgress} />
        </div>
        <div>
          <div className="flex items-center justify-between gap-3 text-sm">
            <span className="flex items-center gap-2 font-medium">
              <Gauge className="h-4 w-4 text-primary" />
              Quiz accuracy
            </span>
            <span>{Math.round(child.quizAccuracy * 100)}%</span>
          </div>
          <Progress
            className="mt-3"
            value={Math.min((child.quizAccuracy / controls.quizAccuracyGoal) * 100, 100)}
          />
        </div>
      </CardContent>
    </Card>
  );
}

function ControlsCard({
  controls,
  onChange,
  onSave,
  isSaving,
  saveMessage,
}: {
  controls: ParentControls;
  onChange: (controls: ParentControls) => void;
  onSave: () => void;
  isSaving: boolean;
  saveMessage: string;
}) {
  return (
    <Card>
      <CardHeader>
        <CardTitle>Controls</CardTitle>
        <CardDescription>Limits, notifications, and targets.</CardDescription>
      </CardHeader>
      <CardContent className="grid gap-6">
        <ControlSlider
          label="Session limit"
          value={controls.dailySessionLimitMinutes}
          suffix="min/day"
          min={10}
          max={90}
          step={5}
          onValueChange={(dailySessionLimitMinutes) =>
            onChange({ ...controls, dailySessionLimitMinutes })
          }
        />
        <ControlSlider
          label="Weekly lessons"
          value={controls.weeklyGoalLessons}
          suffix="lessons"
          min={1}
          max={10}
          step={1}
          onValueChange={(weeklyGoalLessons) =>
            onChange({ ...controls, weeklyGoalLessons })
          }
        />
        <ControlSlider
          label="Accuracy goal"
          value={Math.round(controls.quizAccuracyGoal * 100)}
          suffix="%"
          min={50}
          max={100}
          step={5}
          onValueChange={(quizAccuracyGoal) =>
            onChange({ ...controls, quizAccuracyGoal: quizAccuracyGoal / 100 })
          }
        />
        <div className="flex items-center justify-between gap-4 rounded-lg border p-4">
          <div>
            <Label htmlFor="notifications">Notifications</Label>
            <p className="mt-1 text-sm text-muted-foreground">
              Weekly report and streak alerts.
            </p>
          </div>
          <Switch
            id="notifications"
            checked={controls.notificationsEnabled}
            onCheckedChange={(notificationsEnabled) =>
              onChange({ ...controls, notificationsEnabled })
            }
          />
        </div>
        <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
          <Button onClick={onSave} disabled={isSaving}>
            {isSaving ? <Loader2 className="h-4 w-4 animate-spin" /> : <Bell className="h-4 w-4" />}
            Save controls
          </Button>
          {saveMessage ? (
            <p className="text-sm text-muted-foreground">{saveMessage}</p>
          ) : null}
        </div>
      </CardContent>
    </Card>
  );
}

function ControlSlider({
  label,
  value,
  suffix,
  min,
  max,
  step,
  onValueChange,
}: {
  label: string;
  value: number;
  suffix: string;
  min: number;
  max: number;
  step: number;
  onValueChange: (value: number) => void;
}) {
  return (
    <div className="grid gap-3">
      <div className="flex items-center justify-between gap-3">
        <Label>{label}</Label>
        <span className="text-sm font-medium">
          {value} {suffix}
        </span>
      </div>
      <Slider
        min={min}
        max={max}
        step={step}
        value={[value]}
        onValueChange={([nextValue]) => onValueChange(nextValue)}
      />
    </div>
  );
}

function LoadingDashboard() {
  return (
    <div className="mt-6 grid gap-5">
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {Array.from({ length: 4 }).map((_, index) => (
          <Skeleton key={index} className="h-28" />
        ))}
      </div>
      <div className="grid gap-5 xl:grid-cols-[1fr_380px]">
        <Skeleton className="h-[420px]" />
        <div className="grid gap-5">
          <Skeleton className="h-52" />
          <Skeleton className="h-72" />
        </div>
      </div>
    </div>
  );
}
