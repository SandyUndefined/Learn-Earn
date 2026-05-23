"use client";

import { useEffect, useState, useTransition, type ReactNode } from "react";
import {
  AlertTriangle,
  BarChart3,
  BookOpen,
  CheckCircle2,
  Download,
  Loader2,
  ShieldCheck,
  Users,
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
import { Separator } from "@/components/ui/separator";
import { Skeleton } from "@/components/ui/skeleton";
import {
  loadAdminDashboard,
  updateModerationStatus,
} from "@/features/admin/admin-repository";
import { sampleAdminDashboard } from "@/lib/sample-data";
import { isSupabaseConfigured, supabase } from "@/lib/supabase";
import type {
  AdminDashboardSnapshot,
  AdminLesson,
  AdminModerationCase,
  AdminUser,
} from "@/lib/types";
import { cn } from "@/lib/utils";

const navigation = [
  { id: "overview", label: "Overview", icon: BarChart3 },
  { id: "users", label: "Users", icon: Users },
  { id: "lessons", label: "Lessons", icon: BookOpen },
  { id: "moderation", label: "Moderation", icon: ShieldCheck },
] as const;

export function AdminPanel() {
  const [snapshot, setSnapshot] =
    useState<AdminDashboardSnapshot>(sampleAdminDashboard);
  const [activeView, setActiveView] =
    useState<(typeof navigation)[number]["id"]>("overview");
  const [isLoading, setIsLoading] = useState(true);
  const [email, setEmail] = useState("");
  const [authMessage, setAuthMessage] = useState("");
  const [isSignedIn, setIsSignedIn] = useState(false);
  const [authVersion, setAuthVersion] = useState(0);
  const [actionMessage, setActionMessage] = useState("");
  const [isPending, startTransition] = useTransition();

  useEffect(() => {
    let isActive = true;

    loadAdminDashboard()
      .then((nextSnapshot) => {
        if (isActive) {
          setSnapshot(nextSnapshot);
        }
      })
      .finally(() => {
        if (isActive) {
          setIsLoading(false);
        }
      });

    return () => {
      isActive = false;
    };
  }, [authVersion]);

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

  function sendMagicLink() {
    const client = supabase;
    if (!client || !email.trim()) {
      return;
    }

    setAuthMessage("");
    startTransition(async () => {
      const { error } = await client.auth.signInWithOtp({
        email: email.trim(),
        options: { emailRedirectTo: window.location.origin },
      });
      setAuthMessage(error?.message ?? "Check your email for the login link.");
    });
  }

  function signOut() {
    const client = supabase;
    if (!client) {
      return;
    }

    startTransition(async () => {
      await client.auth.signOut();
      setAuthMessage("Signed out.");
    });
  }

  function changeModerationStatus(
    caseId: string,
    status: AdminModerationCase["status"],
  ) {
    setActionMessage("");
    startTransition(async () => {
      const result = await updateModerationStatus(caseId, status);
      setActionMessage(result.reason);
      if (result.ok) {
        setAuthVersion((version) => version + 1);
      }
    });
  }

  const ActiveIcon =
    navigation.find((item) => item.id === activeView)?.icon ?? BarChart3;

  return (
    <main className="min-h-screen bg-background text-foreground">
      <div className="mx-auto grid min-h-screen max-w-[1560px] grid-cols-1 lg:grid-cols-[280px_1fr]">
        <aside className="border-b bg-card px-5 py-5 lg:border-b-0 lg:border-r">
          <div className="flex items-center justify-between gap-3 lg:block">
            <div>
              <p className="text-sm font-medium text-muted-foreground">
                Learn&Earn
              </p>
              <h1 className="text-2xl font-semibold tracking-normal">
                Admin Panel
              </h1>
            </div>
            <Badge variant={snapshot.source === "supabase" ? "default" : "accent"}>
              {snapshot.source === "supabase" ? "Live" : "Sample data"}
            </Badge>
          </div>

          <Separator className="my-5 hidden lg:block" />

          <nav className="mt-5 grid gap-2 lg:mt-0">
            {navigation.map((item) => {
              const Icon = item.icon;
              return (
                <button
                  className={cn(
                    "flex items-center gap-3 rounded-md px-3 py-2 text-left text-sm font-medium transition-colors hover:bg-muted",
                    activeView === item.id && "bg-blue-50 text-primary",
                  )}
                  key={item.id}
                  onClick={() => setActiveView(item.id)}
                  type="button"
                >
                  <Icon className="h-4 w-4" />
                  {item.label}
                </button>
              );
            })}
          </nav>

          <AdminAuthPanel
            email={email}
            isBusy={isPending}
            isSignedIn={isSignedIn}
            message={authMessage}
            onEmailChange={setEmail}
            onSendMagicLink={sendMagicLink}
            onSignOut={signOut}
          />
        </aside>

        <section className="min-w-0 px-4 py-5 sm:px-6 lg:px-8">
          <header className="flex flex-col gap-4 sm:flex-row sm:items-start sm:justify-between">
            <div>
              <div className="flex flex-wrap items-center gap-2">
                <ActiveIcon className="h-6 w-6 text-primary" />
                <h2 className="text-2xl font-semibold tracking-normal sm:text-3xl">
                  Operational control
                </h2>
              </div>
              <p className="mt-1 max-w-2xl text-sm text-muted-foreground">
                Internal workspace for users, lessons, analytics, and moderation.
              </p>
            </div>
            <Button variant="outline" className="w-full sm:w-auto">
              <Download className="h-4 w-4" />
              Export CSV
            </Button>
          </header>

          {isLoading ? (
            <LoadingAdmin />
          ) : (
            <div className="mt-6">
              {activeView === "overview" ? (
                <Overview snapshot={snapshot} />
              ) : null}
              {activeView === "users" ? (
                <UsersTable users={snapshot.users} />
              ) : null}
              {activeView === "lessons" ? (
                <LessonsTable lessons={snapshot.lessons} />
              ) : null}
              {activeView === "moderation" ? (
                <ModerationPanel
                  actionMessage={actionMessage}
                  cases={snapshot.moderationCases}
                  isBusy={isPending}
                  onChangeStatus={changeModerationStatus}
                />
              ) : null}
            </div>
          )}
        </section>
      </div>
    </main>
  );
}

function AdminAuthPanel({
  email,
  isBusy,
  isSignedIn,
  message,
  onEmailChange,
  onSendMagicLink,
  onSignOut,
}: {
  email: string;
  isBusy: boolean;
  isSignedIn: boolean;
  message: string;
  onEmailChange: (email: string) => void;
  onSendMagicLink: () => void;
  onSignOut: () => void;
}) {
  if (!isSupabaseConfigured) {
    return (
      <div className="mt-5 rounded-lg border bg-background p-4 text-sm text-muted-foreground">
        Add Supabase public env vars to enable admin login and live data.
      </div>
    );
  }

  if (isSignedIn) {
    return (
      <div className="mt-5 rounded-lg border bg-background p-4">
        <p className="text-sm font-medium">Admin session active</p>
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
      <Label htmlFor="admin-email">Admin login</Label>
      <input
        className="mt-3 h-10 w-full rounded-md border bg-card px-3 text-sm outline-none focus:ring-2 focus:ring-ring"
        id="admin-email"
        onChange={(event) => onEmailChange(event.target.value)}
        placeholder="admin@example.com"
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

function Overview({ snapshot }: { snapshot: AdminDashboardSnapshot }) {
  return (
    <div className="grid gap-5">
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {snapshot.metrics.map((metric) => (
          <Card key={metric.label}>
            <CardContent className="p-5">
              <div className="flex items-start justify-between gap-3">
                <div>
                  <p className="text-sm text-muted-foreground">{metric.label}</p>
                  <p className="mt-1 text-2xl font-semibold tracking-normal">
                    {metric.value}
                  </p>
                  <p className="mt-1 text-xs text-muted-foreground">
                    {metric.detail}
                  </p>
                </div>
                <Badge variant="secondary">{metric.trend}</Badge>
              </div>
            </CardContent>
          </Card>
        ))}
      </div>

      <div className="grid gap-5 xl:grid-cols-[1fr_420px]">
        <Card>
          <CardHeader>
            <CardTitle>Core metrics</CardTitle>
            <CardDescription>Retention and engagement health.</CardDescription>
          </CardHeader>
          <CardContent className="grid gap-5">
            <AnalyticsRow
              label="Lesson completion"
              value={snapshot.analytics.lessonCompletionRate}
            />
            <AnalyticsRow
              label="Game engagement"
              value={snapshot.analytics.gameEngagementRate}
            />
            <AnalyticsRow
              label="7-day retention"
              value={snapshot.analytics.retentionRate}
            />
          </CardContent>
        </Card>

        <Card>
          <CardHeader>
            <CardTitle>Attention queue</CardTitle>
            <CardDescription>Open moderation and consent items.</CardDescription>
          </CardHeader>
          <CardContent className="grid gap-3">
            {snapshot.moderationCases.slice(0, 3).map((item) => (
              <div className="rounded-lg border p-3" key={item.id}>
                <div className="flex items-center justify-between gap-3">
                  <Badge variant={severityVariant(item.severity)}>
                    {item.severity}
                  </Badge>
                  <span className="text-xs text-muted-foreground">
                    {item.createdAt}
                  </span>
                </div>
                <p className="mt-2 text-sm">{item.reason}</p>
              </div>
            ))}
          </CardContent>
        </Card>
      </div>
    </div>
  );
}

function AnalyticsRow({ label, value }: { label: string; value: number }) {
  return (
    <div>
      <div className="flex items-center justify-between gap-3 text-sm">
        <span className="font-medium">{label}</span>
        <span>{Math.round(value * 100)}%</span>
      </div>
      <Progress className="mt-3" value={Math.round(value * 100)} />
    </div>
  );
}

function UsersTable({ users }: { users: AdminUser[] }) {
  return (
    <Card>
      <CardHeader>
        <CardTitle>User management</CardTitle>
        <CardDescription>Accounts, roles, consent state, and status.</CardDescription>
      </CardHeader>
      <CardContent>
        <ResponsiveTable
          columns={["User", "Role", "Status", "Consent", "Created"]}
          rows={users.map((user) => [
            user.displayName,
            <Badge key="role" variant="outline">
              {user.role}
            </Badge>,
            user.status,
            user.consentStatus,
            user.createdAt,
          ])}
        />
      </CardContent>
    </Card>
  );
}

function LessonsTable({ lessons }: { lessons: AdminLesson[] }) {
  return (
    <Card>
      <CardHeader>
        <CardTitle>Lesson management</CardTitle>
        <CardDescription>Published state, difficulty, and content timing.</CardDescription>
      </CardHeader>
      <CardContent>
        <ResponsiveTable
          columns={["Lesson", "Module", "Difficulty", "Status", "Minutes", "Updated"]}
          rows={lessons.map((lesson) => [
            lesson.title,
            lesson.moduleId,
            lesson.difficulty,
            <Badge
              key="status"
              variant={lesson.isPublished ? "secondary" : "accent"}
            >
              {lesson.isPublished ? "Published" : "Draft"}
            </Badge>,
            lesson.estimatedMinutes,
            lesson.updatedAt,
          ])}
        />
      </CardContent>
    </Card>
  );
}

function ModerationPanel({
  actionMessage,
  cases,
  isBusy,
  onChangeStatus,
}: {
  actionMessage: string;
  cases: AdminModerationCase[];
  isBusy: boolean;
  onChangeStatus: (
    caseId: string,
    status: AdminModerationCase["status"],
  ) => void;
}) {
  return (
    <Card>
      <CardHeader>
        <CardTitle>Moderation</CardTitle>
        <CardDescription>Review safety, consent, and AI tutor events.</CardDescription>
      </CardHeader>
      <CardContent className="grid gap-4">
        {actionMessage ? (
          <p className="rounded-md bg-muted px-3 py-2 text-sm text-muted-foreground">
            {actionMessage}
          </p>
        ) : null}
        {cases.map((item) => (
          <div className="rounded-lg border p-4" key={item.id}>
            <div className="flex flex-col gap-3 md:flex-row md:items-start md:justify-between">
              <div>
                <div className="flex flex-wrap items-center gap-2">
                  <Badge variant={severityVariant(item.severity)}>
                    {item.severity}
                  </Badge>
                  <Badge variant="outline">{item.status}</Badge>
                  <span className="text-xs text-muted-foreground">
                    {item.subjectType} · {item.createdAt}
                  </span>
                </div>
                <p className="mt-3 text-sm">{item.reason}</p>
                <p className="mt-1 text-xs text-muted-foreground">
                  Subject ID: {item.subjectId}
                </p>
              </div>
              <div className="flex shrink-0 gap-2">
                <Button
                  disabled={isBusy}
                  onClick={() => onChangeStatus(item.id, "reviewing")}
                  size="sm"
                  variant="outline"
                >
                  <AlertTriangle className="h-4 w-4" />
                  Review
                </Button>
                <Button
                  disabled={isBusy}
                  onClick={() => onChangeStatus(item.id, "resolved")}
                  size="sm"
                >
                  {isBusy ? (
                    <Loader2 className="h-4 w-4 animate-spin" />
                  ) : (
                    <CheckCircle2 className="h-4 w-4" />
                  )}
                  Resolve
                </Button>
              </div>
            </div>
          </div>
        ))}
      </CardContent>
    </Card>
  );
}

function ResponsiveTable({
  columns,
  rows,
}: {
  columns: string[];
  rows: ReactNode[][];
}) {
  return (
    <div className="overflow-x-auto">
      <table className="w-full min-w-[760px] border-separate border-spacing-0 text-sm">
        <thead>
          <tr>
            {columns.map((column) => (
              <th
                className="border-b px-3 py-3 text-left font-medium text-muted-foreground"
                key={column}
              >
                {column}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row, rowIndex) => (
            <tr key={rowIndex}>
              {row.map((cell, cellIndex) => (
                <td className="border-b px-3 py-3" key={cellIndex}>
                  {cell}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

function LoadingAdmin() {
  return (
    <div className="mt-6 grid gap-5">
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {Array.from({ length: 4 }).map((_, index) => (
          <Skeleton className="h-28" key={index} />
        ))}
      </div>
      <div className="grid gap-5 xl:grid-cols-[1fr_420px]">
        <Skeleton className="h-[420px]" />
        <Skeleton className="h-[420px]" />
      </div>
    </div>
  );
}

function severityVariant(severity: AdminModerationCase["severity"]) {
  if (severity === "high") {
    return "destructive";
  }
  if (severity === "medium") {
    return "accent";
  }
  return "secondary";
}
