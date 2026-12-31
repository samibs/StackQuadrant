import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  async redirects() {
    return [
      // Windsurf was discontinued and rebranded to Devin Desktop by Cognition (Jun 2, 2026).
      { source: "/tools/windsurf", destination: "/tools/devin-desktop", permanent: true },
      { source: "/tools/windsurf/changelog", destination: "/tools/devin-desktop/changelog", permanent: true },
      // Copilot Workspace was folded into GitHub Copilot Coding Agent / Agent HQ.
      { source: "/tools/copilot-workspace", destination: "/tools/github-copilot-coding-agent", permanent: true },
      { source: "/tools/copilot-workspace/changelog", destination: "/tools/github-copilot-coding-agent/changelog", permanent: true },
    ];
  },
  async headers() {
    return [
      {
        source: "/(.*)",
        headers: [
          { key: "X-Frame-Options", value: "DENY" },
          { key: "X-Content-Type-Options", value: "nosniff" },
          { key: "X-XSS-Protection", value: "1; mode=block" },
          { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
          {
            key: "Strict-Transport-Security",
            value: "max-age=31536000; includeSubDomains",
          },
          {
            key: "Permissions-Policy",
            value:
              "camera=(), microphone=(), geolocation=(), interest-cohort=()",
          },
          {
            key: "Content-Security-Policy",
            value: [
              "default-src 'self'",
              "script-src 'self' 'unsafe-inline' 'unsafe-eval' https://observer.hexalab.dev",
              "style-src 'self' 'unsafe-inline'",
              "img-src 'self' data: https:",
              "font-src 'self' data:",
              "connect-src 'self' https://observer.hexalab.dev",
              "frame-ancestors 'none'",
              "base-uri 'self'",
              "form-action 'self'",
            ].join("; "),
          },
        ],
      },
    ];
  },
};

export default nextConfig;
