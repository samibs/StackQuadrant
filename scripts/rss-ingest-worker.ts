/**
 * RSS Ingest Worker
 * Fetches RSS feeds, filters/labels AI news, scores items, and inserts into Postgres.
 * Usage: npx tsx scripts/rss-ingest-worker.ts
 */

import "dotenv/config";
import Parser from "rss-parser";
import postgres from "postgres";
import { drizzle } from "drizzle-orm/postgres-js";
import { and, eq } from "drizzle-orm";
import { pgTable, uuid, varchar, text, jsonb, timestamp, integer, boolean } from "drizzle-orm/pg-core";
import crypto from "crypto";

const rssFeeds = pgTable("rss_feeds", {
  id: uuid("id").primaryKey().defaultRandom(),
  name: varchar("name", { length: 200 }).notNull(),
  url: text("url").notNull(),
  site: varchar("site", { length: 50 }).notNull().default("stackquadrant"),
  category: varchar("category", { length: 120 }),
  tags: jsonb("tags").$type<string[]>().default([]),
  includeKeywords: jsonb("include_keywords").$type<string[]>().default([]),
  excludeKeywords: jsonb("exclude_keywords").$type<string[]>().default([]),
  minScore: integer("min_score").notNull().default(30),
  weight: integer("weight").notNull().default(1),
  enabled: boolean("enabled").notNull().default(true),
  lastFetchedAt: timestamp("last_fetched_at", { withTimezone: true }),
  lastEtag: varchar("last_etag", { length: 200 }),
  lastModified: varchar("last_modified", { length: 200 }),
  createdAt: timestamp("created_at", { withTimezone: true }).notNull().defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true }).notNull().defaultNow(),
});

const rssItems = pgTable("rss_items", {
  id: uuid("id").primaryKey().defaultRandom(),
  feedId: uuid("feed_id").notNull(),
  guid: text("guid").notNull(),
  title: text("title").notNull(),
  url: text("url").notNull(),
  author: varchar("author", { length: 200 }),
  summary: text("summary"),
  content: text("content"),
  imageUrl: varchar("image_url", { length: 500 }),
  publishedAt: timestamp("published_at", { withTimezone: true }).notNull(),
  score: integer("score").notNull().default(0),
  scoreBreakdown: jsonb("score_breakdown").$type<Record<string, number>>().default({}),
  tags: jsonb("tags").$type<string[]>().default([]),
  status: varchar("status", { length: 20 }).notNull().default("published"),
  fingerprint: varchar("fingerprint", { length: 64 }).notNull(),
  raw: jsonb("raw").$type<Record<string, unknown>>().default({}),
  createdAt: timestamp("created_at", { withTimezone: true }).notNull().defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true }).notNull().defaultNow(),
});

const rssIngestRuns = pgTable("rss_ingest_runs", {
  id: uuid("id").primaryKey().defaultRandom(),
  feedId: uuid("feed_id").notNull(),
  status: varchar("status", { length: 20 }).notNull(),
  fetchedAt: timestamp("fetched_at", { withTimezone: true }).notNull().defaultNow(),
  itemsSeen: integer("items_seen").notNull().default(0),
  itemsInserted: integer("items_inserted").notNull().default(0),
  itemsSkipped: integer("items_skipped").notNull().default(0),
  durationMs: integer("duration_ms"),
  errorMessage: text("error_message"),
});

const connectionString = process.env.DATABASE_URL;
if (!connectionString) {
  throw new Error("DATABASE_URL is required");
}

const client = postgres(connectionString, { max: 5 });
const db = drizzle(client, { schema: { rssFeeds, rssItems, rssIngestRuns } });
const parser = new Parser({
  requestOptions: {
    headers: {
      "User-Agent": "StackQuadrant-RSS/1.0",
    },
  },
});

const DEFAULT_INCLUDE_KEYWORDS = [
  "ai", "artificial intelligence", "llm", "large language model", "gpt",
  "claude", "gemini", "mistral", "llama", "agent", "agents", "rag",
  "vector", "embedding", "fine-tuning", "inference", "prompt",
  "copilot", "code assistant", "developer tools", "model", "open source",
];

const TAG_RULES: Array<{ tag: string; keywords: string[] }> = [
  { tag: "LLM", keywords: ["llm", "large language model", "foundation model"] },
  { tag: "Agents", keywords: ["agent", "agents", "autonomous"] },
  { tag: "RAG", keywords: ["rag", "retrieval", "vector", "embedding"] },
  { tag: "FineTuning", keywords: ["fine-tuning", "finetuning", "lora"] },
  { tag: "Inference", keywords: ["inference", "latency", "throughput"] },
  { tag: "OpenSource", keywords: ["open source", "apache", "mit license"] },
  { tag: "DevTools", keywords: ["sdk", "framework", "tooling", "developer tools", "cli"] },
  { tag: "Vendors", keywords: ["openai", "anthropic", "google", "microsoft", "meta"] },
  { tag: "CodeGen", keywords: ["code generation", "copilot", "autocomplete"] },
];

const KEYWORD_SCORES: Array<{ keyword: string; score: number }> = [
  { keyword: "llm", score: 18 },
  { keyword: "large language model", score: 18 },
  { keyword: "gpt", score: 14 },
  { keyword: "claude", score: 14 },
  { keyword: "gemini", score: 12 },
  { keyword: "mistral", score: 10 },
  { keyword: "llama", score: 10 },
  { keyword: "agent", score: 12 },
  { keyword: "rag", score: 12 },
  { keyword: "vector", score: 8 },
  { keyword: "embedding", score: 8 },
  { keyword: "fine-tuning", score: 10 },
  { keyword: "inference", score: 8 },
  { keyword: "copilot", score: 10 },
  { keyword: "developer tools", score: 10 },
  { keyword: "open source", score: 6 },
  { keyword: "model", score: 6 },
];

function normalizeText(value: string) {
  return value.toLowerCase();
}

function stripHtml(value: string) {
  return value.replace(/<[^>]*>/g, " ").replace(/\s+/g, " ").trim();
}

function sanitizeXml(value: string) {
  return value.replace(/[\x00-\x08\x0B\x0C\x0E-\x1F]/g, "");
}

function matchesAny(text: string, keywords: string[]) {
  const haystack = normalizeText(text);
  return keywords.some((keyword) => haystack.includes(keyword.toLowerCase()));
}

function canonicalizeUrl(url: string | null | undefined) {
  if (!url) return null;
  try {
    const parsed = new URL(url);
    const dropParams = ["utm_source", "utm_medium", "utm_campaign", "utm_term", "utm_content", "ref"];
    dropParams.forEach((param) => parsed.searchParams.delete(param));
    parsed.hash = "";
    return parsed.toString();
  } catch {
    return url;
  }
}

function fingerprintFor(url: string | null, guid: string, title: string, publishedAt: Date) {
  const basis = url || guid || `${title}-${publishedAt.toISOString().slice(0, 10)}`;
  return crypto.createHash("sha256").update(basis).digest("hex");
}

function buildTags(text: string) {
  const tags = new Set<string>();
  for (const rule of TAG_RULES) {
    if (matchesAny(text, rule.keywords)) {
      tags.add(rule.tag);
    }
  }
  return Array.from(tags);
}

function scoreItem(text: string, feedWeight: number) {
  let score = 0;
  const breakdown: Record<string, number> = {};
  for (const entry of KEYWORD_SCORES) {
    if (text.includes(entry.keyword)) {
      score += entry.score;
      breakdown[entry.keyword] = entry.score;
    }
  }
  score = Math.round(score * Math.max(1, feedWeight));
  return { score, breakdown };
}

async function ingestFeed(feed: typeof rssFeeds.$inferSelect) {
  const startedAt = Date.now();
  let itemsSeen = 0;
  let itemsInserted = 0;
  let itemsSkipped = 0;

  try {
    const headers: Record<string, string> = {
      "User-Agent": "StackQuadrant-RSS/1.0",
      "Accept": "application/rss+xml, application/atom+xml, application/xml, text/xml;q=0.9, */*;q=0.1",
    };
    if (feed.lastEtag) headers["If-None-Match"] = feed.lastEtag;
    if (feed.lastModified) headers["If-Modified-Since"] = feed.lastModified;

    const response = await fetch(feed.url, { headers });
    if (response.status === 304) {
      await db.update(rssFeeds)
        .set({ lastFetchedAt: new Date(), updatedAt: new Date() })
        .where(eq(rssFeeds.id, feed.id));

      await db.insert(rssIngestRuns).values({
        feedId: feed.id,
        status: "not_modified",
        itemsSeen: 0,
        itemsInserted: 0,
        itemsSkipped: 0,
        durationMs: Date.now() - startedAt,
      });
      console.log(`[rss-ingest] ${feed.name}: not modified`);
      return;
    }

    if (!response.ok) {
      throw new Error(`HTTP ${response.status}`);
    }

    const xml = await response.text();
    let parsed: Parser.Output<Record<string, unknown>>;
    try {
      parsed = await parser.parseString(xml);
    } catch (error) {
      try {
        const cleaned = sanitizeXml(xml);
        parsed = await parser.parseString(cleaned);
      } catch (fallbackError) {
        parsed = await parser.parseURL(feed.url);
      }
    }

    const includeKeywords = (feed.includeKeywords || []) as string[];
    const excludeKeywords = (feed.excludeKeywords || []) as string[];
    const includeList = includeKeywords.length > 0 ? includeKeywords : DEFAULT_INCLUDE_KEYWORDS;

    for (const item of parsed.items) {
      itemsSeen += 1;
      try {
        const title = item.title?.trim() || "";
        const link = canonicalizeUrl(item.link || item.guid || "") || "";
        const guid = String(item.guid || item.id || link || title);
        if (!title || !guid || !link) {
          itemsSkipped += 1;
          continue;
        }

        const summaryRaw = item.contentSnippet || item.summary || item.content || "";
        const summary = stripHtml(String(summaryRaw)).slice(0, 700);
        const content = stripHtml(String(item.content || "")).slice(0, 4000);
        const publishedAt = item.isoDate ? new Date(item.isoDate) : item.pubDate ? new Date(item.pubDate) : new Date();

        const combined = normalizeText([title, summary].join(" "));
        if (!matchesAny(combined, includeList)) {
          itemsSkipped += 1;
          continue;
        }
        if (excludeKeywords.length > 0 && matchesAny(combined, excludeKeywords)) {
          itemsSkipped += 1;
          continue;
        }

        const tags = buildTags(combined);
        const { score, breakdown } = scoreItem(combined, feed.weight || 1);
        if (score < (feed.minScore || 0)) {
          itemsSkipped += 1;
          continue;
        }

        const fingerprint = fingerprintFor(link, guid, title, publishedAt);
        const author = typeof item.creator === "string"
          ? item.creator
          : typeof item.author === "string"
            ? item.author
            : null;
        const enclosureUrl = (item.enclosure as { url?: unknown } | undefined)?.url;
        const imageUrl = typeof enclosureUrl === "string" ? enclosureUrl : null;

        const inserted = await db.insert(rssItems)
          .values({
            feedId: feed.id as string,
            guid,
            title,
            url: link,
            author,
            summary,
            content,
            imageUrl,
            publishedAt,
            score,
            scoreBreakdown: breakdown,
            tags: Array.from(new Set([...(feed.tags || []), ...tags])),
            status: "published",
            fingerprint,
            raw: JSON.parse(JSON.stringify(item)),
            createdAt: new Date(),
            updatedAt: new Date(),
          })
          .onConflictDoNothing()
          .returning({ id: rssItems.id });

        if (inserted.length === 0) {
          itemsSkipped += 1;
        } else {
          itemsInserted += 1;
        }
      } catch (itemError) {
        itemsSkipped += 1;
      }
    }

    await db.update(rssFeeds)
      .set({
        lastFetchedAt: new Date(),
        lastEtag: response.headers.get("etag") || feed.lastEtag,
        lastModified: response.headers.get("last-modified") || feed.lastModified,
        updatedAt: new Date(),
      })
      .where(eq(rssFeeds.id, feed.id));

    await db.insert(rssIngestRuns).values({
      feedId: feed.id,
      status: "success",
      itemsSeen,
      itemsInserted,
      itemsSkipped,
      durationMs: Date.now() - startedAt,
    });

    console.log(`[rss-ingest] ${feed.name}: ${itemsInserted} inserted, ${itemsSkipped} skipped`);
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    await db.insert(rssIngestRuns).values({
      feedId: feed.id,
      status: "failed",
      itemsSeen,
      itemsInserted,
      itemsSkipped,
      durationMs: Date.now() - startedAt,
      errorMessage: message,
    });

    console.warn(`[rss-ingest] ${feed.name}: failed (${message})`);
  }
}

async function run() {
  const feeds = await db.select().from(rssFeeds).where(eq(rssFeeds.enabled, true));
  if (feeds.length === 0) {
    console.log("[rss-ingest] No enabled feeds found.");
    await client.end();
    return;
  }

  for (const feed of feeds) {
    await ingestFeed(feed);
  }

  await client.end();
}

run().catch((error) => {
  console.error("[rss-ingest] Fatal error:", error);
  client.end();
});
