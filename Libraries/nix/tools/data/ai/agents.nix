{
  mkSource,
  mkAlias,
  mkAliasFamily,
  mergeDisjoint,
  ...
}: {
  codex = mkSource {
    categories = ["scripting" "ai"];
    description = "OpenAI Codex coding agent";
    aliases = let
      cmd = "codex";
      mk = alias: mkAlias cmd alias;

      variants = {
        Exec = {
          args = ["exec"];
          description = "run codex non-interactively, e.g. cxe 'fix the failing test'";
        };
        Review = {
          args = ["review"];
          description = "run a code review non-interactively";
        };
        Resume = {
          args = ["resume"];
          description = "resume a previous session (picker)";
        };
        ResumeLast = {
          args = ["resume" "--last"];
          description = "resume the most recent session";
        };
        Fork = {
          args = ["fork"];
          description = "fork a previous session (picker)";
        };
        ForkLast = {
          args = ["fork" "--last"];
          description = "fork the most recent session";
        };
        Apply = {
          args = ["apply"];
          description = "apply the latest codex diff to the working tree";
        };
        Agents = {
          args = ["agents"];
          description = "browse agent sessions on the local app-server daemon";
        };
        Cloud = {
          args = ["cloud"];
          description = "browse Codex Cloud tasks and apply changes locally";
        };
        Queue = {
          args = ["queue"];
          description = "queue a message for an existing session";
        };
        Archive = {
          args = ["archive"];
          description = "archive a saved session by id or name";
        };
        Unarchive = {
          args = ["unarchive"];
          description = "unarchive a saved session by id or name";
        };
        Delete = {
          args = ["delete"];
          description = "permanently delete a saved session";
        };
        Login = {
          args = ["login"];
          description = "manage codex login";
        };
        Logout = {
          args = ["logout"];
          description = "remove stored codex credentials";
        };
        Mcp = {
          args = ["mcp"];
          description = "manage external MCP servers";
        };
        Plugin = {
          args = ["plugin"];
          description = "manage codex plugins";
        };
        Features = {
          args = ["features"];
          description = "inspect feature flags";
        };
        Sandbox = {
          args = ["sandbox"];
          description = "run a command inside the codex sandbox";
        };
        Doctor = {
          args = ["doctor"];
          description = "diagnose install, config, auth and runtime health";
        };
        Update = {
          args = ["update"];
          description = "update codex to the latest version";
        };
        Completion = {
          args = ["completion"];
          description = "generate shell completion scripts";
        };
        Search = {
          args = ["--search"];
          description = "start codex with live web search enabled";
        };
        Worktree = {
          args = ["--worktree"];
          description = "start codex in a new managed git worktree";
        };
        Oss = {
          args = ["--oss"];
          description = "start codex with a local open-source provider";
        };
        ReadOnly = {
          args = ["--sandbox" "read-only"];
          description = "start codex with a read-only sandbox";
        };
        Yolo = {
          args = ["--dangerously-bypass-approvals-and-sandbox"];
          description = "DANGEROUS: no approvals, no sandbox";
        };
      };
    in
      mergeDisjoint [
        {
          cx = mk {description = "start the interactive codex agent";};
          cxe = mk variants.Exec;
          cxr = mk variants.Review;
          cxres = mk variants.Resume;
          cxlast = mk variants.ResumeLast;
          cxapply = mk variants.Apply;
          cxdoctor = mk variants.Doctor;
        }
        (mkAliasFamily cmd variants)
      ];
  };

  claude = mkSource {
    categories = ["scripting" "ai"];
    description = "Anthropic Claude Code agent";
    input = "llm-agents";
    target = "claude-code";
    exe = "claude";
    aliases = let
      cmd = "claude";
      mk = alias: mkAlias cmd alias;

      variants = {
        Continue = {
          args = ["--continue"];
          description = "continue the most recent conversation in this directory";
        };
        Resume = {
          args = ["--resume"];
          description = "resume a conversation (picker, or pass a session id or name)";
        };
        Print = {
          args = ["--print"];
          description = "non-interactive output for pipes, e.g. git diff | clp 'summarize'";
        };
        Plan = {
          args = ["--permission-mode" "plan"];
          description = "start in plan mode";
        };
        Background = {
          args = ["--bg"];
          description = "start a background session and return immediately";
        };
        Worktree = {
          args = ["--worktree"];
          description = "start in a new git worktree";
        };
        Safe = {
          args = ["--safe-mode"];
          description = "start with all customizations disabled, for troubleshooting";
        };
        Bare = {
          args = ["--bare"];
          description = "minimal mode: no hooks, plugins or CLAUDE.md discovery";
        };
        Agents = {
          args = ["agents"];
          description = "manage background agents";
        };
        Attach = {
          args = ["attach"];
          description = "open a background session in this terminal";
        };
        Logs = {
          args = ["logs"];
          description = "print a background session's recent output";
        };
        Stop = {
          args = ["stop"];
          description = "stop a background session";
        };
        Rm = {
          args = ["rm"];
          description = "delete a background session";
        };
        Respawn = {
          args = ["respawn"];
          description = "restart background sessions on the current version";
        };
        Ultrareview = {
          args = ["ultrareview"];
          description = "cloud multi-agent review of the current branch or a PR";
        };
        Auth = {
          args = ["auth"];
          description = "manage authentication";
        };
        SetupToken = {
          args = ["setup-token"];
          description = "set up a long-lived auth token";
        };
        Mcp = {
          args = ["mcp"];
          description = "configure and manage MCP servers";
        };
        Plugin = {
          args = ["plugin"];
          description = "manage plugins";
        };
        Doctor = {
          args = ["doctor"];
          description = "check installation health";
        };
        Update = {
          args = ["update"];
          description = "check for updates and install";
        };
        Yolo = {
          args = ["--dangerously-skip-permissions"];
          description = "DANGEROUS: bypass all permission checks";
        };
      };
    in
      mergeDisjoint [
        {
          clc = mk variants.Continue;
          clr = mk variants.Resume;
          clp = mk variants.Print;
          claude-plan = mk variants.Plan;
          claude-bg = mk variants.Background;
          claude-agents = mk variants.Agents;
          claude-attach = mk variants.Attach;
          claude-logs = mk variants.Logs;
          claude-review = mk variants.Ultrareview;
          claude-doctor = mk variants.Doctor;
          claude-update = mk variants.Update;
        }
        (mkAliasFamily cmd variants)
      ];
  };

}
