import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import { z } from "zod";
import { runDiskForecast } from "./cli.js";
import { registerFeedbackTool } from "./feedback.js";

const VERSION = "0.1.1";

const server = new McpServer(
  { name: "diskforecast", version: VERSION },
  {
    instructions:
      "Disk Forecast answers disk space questions about this Mac: what's eating the disk, what can be cleaned up, " +
      "and how fast it's filling. Sizes are in bytes. These tools only read; moving anything to the Trash is done " +
      "by the person in the Disk Forecast app. For CPU and memory (what's slowing the Mac down), use Spare instead.",
  },
);

const readOnly = {
  readOnlyHint: true,
  destructiveHint: false,
  idempotentHint: true,
  openWorldHint: false,
} as const;

async function respond(args: string[]) {
  const result = await runDiskForecast(args);
  return {
    content: [{ type: "text" as const, text: result.text }],
    ...(result.ok ? {} : { isError: true }),
  };
}

server.registerTool(
  "disk_status",
  {
    title: "Disk space and forecast",
    description:
      "Free space and capacity, how fast the disk is filling (bytesPerDay, daysUntilFull, a one-line forecast like " +
      "'Full in ~3 days'), whether it's low on space, purgeable space, and how much is safe to clear. " +
      "Start here for 'how much space do I have?' or 'how fast is my disk filling?'. " +
      "Covers disk space only; for CPU and memory, use Spare.",
    inputSchema: {},
    annotations: { ...readOnly, title: "Disk space and forecast" },
  },
  async () => respond(["status"]),
);

server.registerTool(
  "disk_changes",
  {
    title: "What's been filling the disk",
    description:
      "Which folders grew or shrank over the last N days, as a tree of home-relative paths with oldBytes and newBytes " +
      "(oldBytes 0 means new; firstMeasured means the earlier scan couldn't read it, so it isn't growth, and " +
      "firstMeasuredBytes inside a folder isn't growth either), plus outsideHomeBytes for System Data, other accounts, and apps. " +
      "When free space is swinging, keepsChanging lists the folders that grew and shrank most between consecutive scans " +
      "over the last two weeks (movedBytes adds up every change either way, netBytes is where it ended; " +
      "inside, when present, lists the folders within one that moved most, with the same fields). " +
      "Use for 'what's eating my disk?' or 'what filled it up this month?'.",
    inputSchema: {
      days: z
        .number()
        .int()
        .min(1)
        .max(120)
        .default(7)
        .describe("How many days back to compare, 1-120. Default 7."),
    },
    annotations: { ...readOnly, title: "What's been filling the disk" },
  },
  async ({ days }) => respond(["changes", "--days", String(days)]),
);

server.registerTool(
  "cleanup_list",
  {
    title: "What can be cleaned up",
    description:
      "What can be reclaimed, grouped as safeToClear (caches, logs, old build folders that rebuild themselves) and " +
      "worthALook (needs the person's judgment, like git worktrees, big downloads, or AI models). Each item has an id, " +
      "bytes, an explanation of why it's safe or worth a look, and its entries (paths with sizes). Items with a tool " +
      "are reclaimed with that tool's own command, not the Trash. Use for 'what can I clean up?'. " +
      "Read-only: to clear something, the person uses Cleanup in the Disk Forecast app. " +
      "The full list can be long. Pass any option below to get a bounded cleanupReport instead: total and matched " +
      "counts and bytes, per-group and per-item totals, and one page of candidates (largest first, each with a " +
      "stable id), with omitted and nextCursor saying what's left. stale and nextAction say when to rescan. " +
      "Start with summary: true, then narrow by path, group, id, or minBytes. " +
      "For 'how do I get to 100 GB free?', pass targetBytes (and reserveBytes): the cleanupReport then carries a " +
      "plan, an exact selection of candidate ids expected to reach it, cheapest to get back first, with what each " +
      "costs, what running programs hold, what overlaps or shares storage, and the decisions only the person can " +
      "make. It never chooses their own files and changes nothing.",
    inputSchema: {
      summary: z.boolean().optional().describe("Only totals per group and item, no paths."),
      groups: z.array(z.enum(["safeToClear", "worthALook"])).optional().describe("Only these groups."),
      ids: z.array(z.string().min(1)).optional().describe("Only these item ids, like stale-builds."),
      path: z.string().min(1).optional().describe("Only entries at or under this folder, like ~/code/app."),
      minBytes: z.number().int().min(1).optional().describe("Only entries at least this big, in bytes."),
      eligible: z.boolean().optional().describe("Only what could be moved to the Trash now."),
      limit: z.number().int().min(1).max(1000).optional().describe("Candidates per page, 1-1000. Default 50."),
      cursor: z.string().min(1).optional().describe("nextCursor from the previous page."),
      candidates: z.array(z.string().min(1)).max(100).optional().describe("Fetch these candidate ids only."),
      targetBytes: z.number().int().min(1).optional().describe("Plan a selection that reaches this free space."),
      reserveBytes: z.number().int().min(1).optional().describe("With targetBytes: extra room on top of it."),
      include: z.array(z.enum(["models", "builds"])).optional()
        .describe("With targetBytes: also let the plan choose downloadable models or recent build folders."),
    },
    annotations: { ...readOnly, title: "What can be cleaned up" },
  },
  async (input) => respond(cleanupArgs(input)),
);

server.registerTool(
  "disk_usage",
  {
    title: "What the whole disk's used space is made of",
    description:
      "Used space reconciled from the startup disk's APFS container down, for 'what's taking the rest of my disk?'. " +
      "categories add up to usedBytes exactly: measured folders (home, Applications, with measuredAt), the other APFS " +
      "volumes (System, Preboot, Recovery, VM) as APFS counts them, container overhead, a negative overlap when " +
      "measured folders share storage, and unexplainedBytes, the rest of the Data volume (not a sign of junk). " +
      "notCounted lists what isn't measured, with no bytes added: folders excluded on purpose (like " +
      "~/Library/CloudStorage), folders that couldn't be read (deniedFolders), places outside home not measured, " +
      "and mounted file systems such as simulator runtimes, counted where their backing files are. Each has scope, " +
      "source, permission, and uncertainty; permissions explains app versus shell Full Disk Access. Read-only.",
    inputSchema: {},
    annotations: { ...readOnly, title: "What the whole disk's used space is made of" },
  },
  async () => respond(["usage"]),
);

type CleanupInput = {
  summary?: boolean;
  groups?: string[];
  ids?: string[];
  path?: string;
  minBytes?: number;
  eligible?: boolean;
  limit?: number;
  cursor?: string;
  candidates?: string[];
  targetBytes?: number;
  reserveBytes?: number;
  include?: string[];
};

// Turns the tool's options into diskforecast cleanup flags. With none, it asks for the full list as before.
export function cleanupArgs(input: CleanupInput): string[] {
  const args = ["cleanup"];
  if (input.summary) args.push("--summary");
  if (input.eligible) args.push("--eligible");
  if (input.groups?.length) args.push("--group", input.groups.join(","));
  if (input.ids?.length) args.push("--id", input.ids.join(","));
  if (input.path) args.push("--path", input.path);
  if (input.minBytes) args.push("--min-size", `${input.minBytes}B`);
  if (input.limit) args.push("--limit", String(input.limit));
  if (input.cursor) args.push("--cursor", input.cursor);
  if (input.candidates?.length) args.push("--candidate", input.candidates.join(","));
  if (input.targetBytes) {
    args.push("--target", `${input.targetBytes}B`);
    if (input.reserveBytes) args.push("--reserve", `${input.reserveBytes}B`);
    if (input.include?.length) args.push("--include", input.include.join(","));
  }
  return args;
}

registerFeedbackTool(server, VERSION);

await server.connect(new StdioServerTransport());
