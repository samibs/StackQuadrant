const rateLimitMap = new Map<string, { count: number; resetAt: number }>();

// Clean up expired entries every 5 minutes
setInterval(() => {
  const now = Date.now();
  for (const [key, entry] of rateLimitMap) {
    if (now > entry.resetAt) {
      rateLimitMap.delete(key);
    }
  }
}, 5 * 60 * 1000);

export function rateLimit(
  key: string,
  limit: number,
  windowMs: number
): { success: boolean; remaining: number; resetAt: number } {
  const now = Date.now();
  const entry = rateLimitMap.get(key);

  if (!entry || now > entry.resetAt) {
    const resetAt = now + windowMs;
    rateLimitMap.set(key, { count: 1, resetAt });
    return { success: true, remaining: limit - 1, resetAt };
  }

  if (entry.count >= limit) {
    return { success: false, remaining: 0, resetAt: entry.resetAt };
  }

  entry.count++;
  return { success: true, remaining: limit - entry.count, resetAt: entry.resetAt };
}

// Cloudflare's published edge ranges: https://www.cloudflare.com/ips/
const CLOUDFLARE_RANGES = [
  "173.245.48.0/20",
  "103.21.244.0/22",
  "103.22.200.0/22",
  "103.31.4.0/22",
  "141.101.64.0/18",
  "108.162.192.0/18",
  "190.93.240.0/20",
  "188.114.96.0/20",
  "197.234.240.0/22",
  "198.41.128.0/17",
  "162.158.0.0/15",
  "104.16.0.0/13",
  "104.24.0.0/14",
  "172.64.0.0/13",
  "131.0.72.0/22",
  "2400:cb00::/32",
  "2606:4700::/32",
  "2803:f800::/32",
  "2405:b500::/32",
  "2405:8100::/32",
  "2a06:98c0::/29",
  "2c0f:f248::/32",
];

// First 32 bits of an address. Enough here: no Cloudflare range is narrower than that.
function leadingBits(ip: string): number | null {
  const isV6 = ip.includes(":");
  const parts = isV6 ? ip.split(":").slice(0, 2) : ip.split(".");
  if (parts.length !== (isV6 ? 2 : 4)) return null;
  const value = parts.reduce(
    (acc, part) => acc * (isV6 ? 65536 : 256) + Number.parseInt(part || "0", isV6 ? 16 : 10),
    0
  );
  return Number.isNaN(value) ? null : value;
}

function isCloudflare(ip: string): boolean {
  const address = leadingBits(ip);
  if (address === null) return false;
  return CLOUDFLARE_RANGES.some((range) => {
    const [base, bits] = range.split("/");
    if (base.includes(":") !== ip.includes(":")) return false;
    const blockSize = 2 ** (32 - Number(bits));
    return Math.floor(address / blockSize) === Math.floor(leadingBits(base)! / blockSize);
  });
}

// Visitors reach the app through Cloudflare and then nginx. nginx sets X-Real-IP to whoever
// connected to it, so CF-Connecting-IP is only believed when that was Cloudflare. Anything
// else in these headers can be faked by the caller, including early X-Forwarded-For entries.
export function getClientIp(request: Request): string {
  const peer =
    request.headers.get("x-real-ip")?.trim() ||
    request.headers.get("x-forwarded-for")?.split(",").pop()?.trim() ||
    "unknown";
  const visitor = request.headers.get("cf-connecting-ip")?.trim();
  return visitor && isCloudflare(peer) ? visitor : peer;
}
