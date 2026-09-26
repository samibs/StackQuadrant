import type { Metadata } from "next";
import Link from "next/link";
import { getRecentNewsItems } from "@/lib/db/queries";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "News",
  description: "Latest AI research, LLM engineering, and developer tool news curated from official feeds.",
};

function formatDate(value: Date | string | null) {
  if (!value) return "";
  const date = typeof value === "string" ? new Date(value) : value;
  if (Number.isNaN(date.getTime())) return "";
  return date.toLocaleDateString("en-US", { month: "short", day: "numeric" });
}

export default async function NewsPage() {
  const items = await getRecentNewsItems(60);
  const sortedByScore = [...items].sort((a, b) => (b.score || 0) - (a.score || 0));
  const featured = sortedByScore.slice(0, 6);
  const featuredIds = new Set(featured.map((item) => item.id));
  const rest = items.filter((item) => !featuredIds.has(item.id));
  const latestDate = items.find((item) => item.publishedAt)?.publishedAt || null;

  return (
    <div className="news-page">
      <section className="news-hero">
        <div className="hero-glow" />
        <div className="hero-grid" />
        <div className="hero-inner">
          <div className="hero-kicker">Signal Desk</div>
          <h1 className="hero-title">AI News Stream</h1>
          <p className="hero-subtitle">
            Official research and engineering updates, ranked by relevance. Auto-scored from RSS feeds and refreshed continuously.
          </p>
          <div className="hero-meta">
            <div className="hero-stat">
              <span>Active feeds</span>
              <strong>{items.length > 0 ? "50" : "0"}</strong>
            </div>
            <div className="hero-stat">
              <span>Last update</span>
              <strong>{formatDate(latestDate) || "--"}</strong>
            </div>
            <div className="hero-stat">
              <span>Powered by</span>
              <strong>RSS ingest</strong>
            </div>
          </div>
        </div>
      </section>

      <section className="news-section">
        <div className="section-header">
          <div>
            <h2>Featured signals</h2>
            <p>Highest scoring items from the last sync.</p>
          </div>
          <Link href="/blog" className="section-link">Editorial analysis</Link>
        </div>
        <div className="featured-grid">
          {featured.map((item) => (
            <a
              key={item.id}
              href={item.url}
              target="_blank"
              rel="noreferrer"
              className="featured-card"
            >
              <div className="featured-meta">
                <span className="feed-badge">{item.feedName}</span>
                <span className="date-badge">{formatDate(item.publishedAt)}</span>
                <span className="score-badge">{item.score || 0}</span>
              </div>
              <div className="featured-title">{item.title}</div>
              <div className="featured-summary">{item.summary || "No summary available."}</div>
              <div className="tag-row">
                {(item.tags || []).slice(0, 3).map((tag) => (
                  <span key={`${item.id}-${tag}`} className="tag-chip">{tag}</span>
                ))}
              </div>
            </a>
          ))}
        </div>
      </section>

      <section className="news-section">
        <div className="section-header">
          <div>
            <h2>Latest drops</h2>
            <p>All recent items in reverse chronological order.</p>
          </div>
        </div>
        <div className="list-grid">
          {rest.map((item) => (
            <a key={item.id} href={item.url} target="_blank" rel="noreferrer" className="list-card">
              <div className="list-header">
                <span className="feed-badge">{item.feedName}</span>
                <span className="date-badge">{formatDate(item.publishedAt)}</span>
              </div>
              <div className="list-title">{item.title}</div>
              <div className="list-summary">{item.summary || "No summary available."}</div>
              <div className="list-footer">
                <div className="tag-row">
                  {(item.tags || []).slice(0, 4).map((tag) => (
                    <span key={`${item.id}-${tag}`} className="tag-chip">{tag}</span>
                  ))}
                </div>
                <span className="score-badge">{item.score || 0}</span>
              </div>
            </a>
          ))}
        </div>
        {items.length === 0 && (
          <div className="empty-state">
            <div className="empty-title">No news ingested yet</div>
            <p>Run the RSS worker to populate the feed, then refresh this page.</p>
          </div>
        )}
      </section>

    </div>
  );
}
