CREATE TABLE "alert_configs" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"team_id" uuid NOT NULL,
	"user_id" uuid NOT NULL,
	"alert_type" varchar(60) NOT NULL,
	"topic_filter" jsonb NOT NULL,
	"threshold" integer NOT NULL,
	"channel" varchar(20) NOT NULL,
	"is_active" boolean DEFAULT true NOT NULL,
	"last_triggered_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "alert_configs_channel_check" CHECK ("alert_configs"."channel" IN ('email', 'dashboard', 'both'))
);
--> statement-breakpoint
CREATE TABLE "api_key_audit_log" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"api_key_id" uuid NOT NULL,
	"action" varchar(30) NOT NULL,
	"ip_address" varchar(45),
	"endpoint" varchar(200),
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "api_keys" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"team_id" uuid NOT NULL,
	"created_by" uuid NOT NULL,
	"name" varchar(120) NOT NULL,
	"key_hash" varchar(128) NOT NULL,
	"key_prefix" varchar(12) NOT NULL,
	"scopes" jsonb DEFAULT '["read"]'::jsonb NOT NULL,
	"rate_limit_per_day" integer DEFAULT 1000 NOT NULL,
	"requests_today" integer DEFAULT 0 NOT NULL,
	"last_used_at" timestamp with time zone,
	"expires_at" timestamp with time zone,
	"revoked" boolean DEFAULT false NOT NULL,
	"revoked_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "api_keys_key_hash_unique" UNIQUE("key_hash")
);
--> statement-breakpoint
CREATE TABLE "evidence_items" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"pain_point_id" uuid NOT NULL,
	"source_type" varchar(60) NOT NULL,
	"quote_text" text NOT NULL,
	"source_url" text NOT NULL,
	"source_name" varchar(120) NOT NULL,
	"author" varchar(240),
	"original_timestamp" timestamp with time zone NOT NULL
);
--> statement-breakpoint
CREATE TABLE "pain_points" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"scan_id" uuid NOT NULL,
	"scored_entity_id" uuid,
	"title" varchar(240) NOT NULL,
	"summary" text NOT NULL,
	"severity_score" integer NOT NULL,
	"frequency_score" integer NOT NULL,
	"intensity_score" integer NOT NULL,
	"market_size_score" integer NOT NULL,
	"competition_score" integer NOT NULL,
	"wtp_score" integer NOT NULL,
	"trend_direction" varchar(20) NOT NULL,
	"source_count" integer DEFAULT 1 NOT NULL,
	"audience_summary" text,
	"competitor_names" jsonb,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "pain_points_scored_entity_id_unique" UNIQUE("scored_entity_id"),
	CONSTRAINT "pain_points_severity_range" CHECK ("pain_points"."severity_score" >= 0 AND "pain_points"."severity_score" <= 100),
	CONSTRAINT "pain_points_frequency_range" CHECK ("pain_points"."frequency_score" >= 0 AND "pain_points"."frequency_score" <= 100),
	CONSTRAINT "pain_points_intensity_range" CHECK ("pain_points"."intensity_score" >= 0 AND "pain_points"."intensity_score" <= 100)
);
--> statement-breakpoint
CREATE TABLE "refresh_tokens" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"user_id" uuid NOT NULL,
	"token_hash" varchar(128) NOT NULL,
	"expires_at" timestamp with time zone NOT NULL,
	"revoked" boolean DEFAULT false NOT NULL,
	"revoked_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "refresh_tokens_token_hash_unique" UNIQUE("token_hash")
);
--> statement-breakpoint
CREATE TABLE "regulations" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"name" varchar(240) NOT NULL,
	"short_code" varchar(30) NOT NULL,
	"issuing_body" varchar(120) NOT NULL,
	"jurisdictions" jsonb NOT NULL,
	"effective_date" date,
	"implementation_deadline" date,
	"status" varchar(30) NOT NULL,
	"summary" text NOT NULL,
	"source_url" text NOT NULL,
	"impact_map" jsonb,
	"pain_score" integer,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "regulations_short_code_unique" UNIQUE("short_code"),
	CONSTRAINT "regulations_pain_range" CHECK ("regulations"."pain_score" IS NULL OR ("regulations"."pain_score" >= 0 AND "regulations"."pain_score" <= 100)),
	CONSTRAINT "regulations_status_check" CHECK ("regulations"."status" IN ('proposed', 'consultation', 'adopted', 'effective', 'superseded'))
);
--> statement-breakpoint
CREATE TABLE "rss_feeds" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"name" varchar(200) NOT NULL,
	"url" text NOT NULL,
	"site" varchar(50) DEFAULT 'stackquadrant' NOT NULL,
	"category" varchar(120),
	"tags" jsonb DEFAULT '[]'::jsonb,
	"include_keywords" jsonb DEFAULT '[]'::jsonb,
	"exclude_keywords" jsonb DEFAULT '[]'::jsonb,
	"min_score" integer DEFAULT 30 NOT NULL,
	"weight" integer DEFAULT 1 NOT NULL,
	"enabled" boolean DEFAULT true NOT NULL,
	"last_fetched_at" timestamp with time zone,
	"last_etag" varchar(200),
	"last_modified" varchar(200),
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "rss_feeds_url_unique" UNIQUE("url")
);
--> statement-breakpoint
CREATE TABLE "rss_ingest_runs" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"feed_id" uuid NOT NULL,
	"status" varchar(20) NOT NULL,
	"fetched_at" timestamp with time zone DEFAULT now() NOT NULL,
	"items_seen" integer DEFAULT 0 NOT NULL,
	"items_inserted" integer DEFAULT 0 NOT NULL,
	"items_skipped" integer DEFAULT 0 NOT NULL,
	"duration_ms" integer,
	"error_message" text
);
--> statement-breakpoint
CREATE TABLE "rss_items" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"feed_id" uuid NOT NULL,
	"guid" text NOT NULL,
	"title" text NOT NULL,
	"url" text NOT NULL,
	"author" varchar(200),
	"summary" text,
	"content" text,
	"image_url" varchar(500),
	"published_at" timestamp with time zone NOT NULL,
	"score" integer DEFAULT 0 NOT NULL,
	"score_breakdown" jsonb DEFAULT '{}'::jsonb,
	"tags" jsonb DEFAULT '[]'::jsonb,
	"status" varchar(20) DEFAULT 'published' NOT NULL,
	"fingerprint" varchar(64) NOT NULL,
	"raw" jsonb DEFAULT '{}'::jsonb,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "rss_items_feed_guid_unique" UNIQUE("feed_id","guid"),
	CONSTRAINT "rss_items_fingerprint_unique" UNIQUE("fingerprint")
);
--> statement-breakpoint
CREATE TABLE "scans" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"user_id" uuid NOT NULL,
	"target_keywords" jsonb NOT NULL,
	"target_subreddits" jsonb,
	"target_app_categories" jsonb,
	"enabled_sources" jsonb NOT NULL,
	"timeframe_days" integer NOT NULL,
	"status" varchar(20) DEFAULT 'queued' NOT NULL,
	"started_at" timestamp with time zone,
	"completed_at" timestamp with time zone,
	"error_code" varchar(60),
	"idempotency_key" varchar(64),
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "scans_idempotency_key_unique" UNIQUE("idempotency_key"),
	CONSTRAINT "scans_timeframe_check" CHECK ("scans"."timeframe_days" IN (7, 30, 90))
);
--> statement-breakpoint
CREATE TABLE "solution_ideas" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"pain_point_id" uuid NOT NULL,
	"title" varchar(240) NOT NULL,
	"description" text NOT NULL,
	"confidence_score" integer NOT NULL,
	"target_audience" text,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "solution_ideas_confidence_range" CHECK ("solution_ideas"."confidence_score" >= 0 AND "solution_ideas"."confidence_score" <= 100)
);
--> statement-breakpoint
CREATE TABLE "subscriptions" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"user_id" uuid NOT NULL,
	"plan_code" varchar(30) NOT NULL,
	"status" varchar(30) NOT NULL,
	"stripe_customer_id" varchar(60),
	"stripe_subscription_id" varchar(60),
	"trial_ends_at" timestamp with time zone,
	"current_period_end" timestamp with time zone,
	"version" integer DEFAULT 1 NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "subscriptions_user_id_unique" UNIQUE("user_id"),
	CONSTRAINT "subscriptions_stripe_customer_id_unique" UNIQUE("stripe_customer_id"),
	CONSTRAINT "subscriptions_stripe_subscription_id_unique" UNIQUE("stripe_subscription_id"),
	CONSTRAINT "subscriptions_plan_check" CHECK ("subscriptions"."plan_code" IN ('free', 'starter', 'pro'))
);
--> statement-breakpoint
CREATE TABLE "team_members" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"team_id" uuid NOT NULL,
	"user_id" uuid NOT NULL,
	"role" varchar(20) NOT NULL,
	"sector_access" jsonb DEFAULT '["all"]'::jsonb NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "team_members_team_user_unique" UNIQUE("team_id","user_id"),
	CONSTRAINT "team_members_role_check" CHECK ("team_members"."role" IN ('team_admin', 'team_member'))
);
--> statement-breakpoint
CREATE TABLE "teams" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"name" varchar(120) NOT NULL,
	"plan_code" varchar(30) NOT NULL,
	"stripe_customer_id" varchar(60),
	"settings" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "teams_stripe_customer_id_unique" UNIQUE("stripe_customer_id"),
	CONSTRAINT "teams_plan_check" CHECK ("teams"."plan_code" IN ('analyst', 'team', 'business', 'enterprise'))
);
--> statement-breakpoint
CREATE TABLE "tracked_vendors" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"team_id" uuid NOT NULL,
	"vendor_name" varchar(240) NOT NULL,
	"vendor_aliases" jsonb DEFAULT '[]'::jsonb NOT NULL,
	"sector" varchar(60) NOT NULL,
	"is_active" boolean DEFAULT true NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "tracked_vendors_sector_check" CHECK ("tracked_vendors"."sector" IN ('fund', 'banking', 'audit', 'wealth', 'fiduciary', 'accounting', 'cross-sector'))
);
--> statement-breakpoint
CREATE TABLE "users" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"email" varchar(320) NOT NULL,
	"password_hash" text NOT NULL,
	"full_name" varchar(120) NOT NULL,
	"role" varchar(20) DEFAULT 'member' NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "users_email_unique" UNIQUE("email")
);
--> statement-breakpoint
CREATE TABLE "vendor_pains" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"tracked_vendor_id" uuid NOT NULL,
	"scored_entity_id" uuid,
	"title" varchar(240) NOT NULL,
	"summary" text NOT NULL,
	"intensity_score" integer NOT NULL,
	"frequency_score" integer NOT NULL,
	"trend_direction" varchar(20) NOT NULL,
	"fix_detected" boolean DEFAULT false NOT NULL,
	"fix_detected_at" timestamp with time zone,
	"first_seen_at" timestamp with time zone NOT NULL,
	"evidence_count" integer DEFAULT 0 NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "vendor_pains_intensity_range" CHECK ("vendor_pains"."intensity_score" >= 0 AND "vendor_pains"."intensity_score" <= 100),
	CONSTRAINT "vendor_pains_frequency_range" CHECK ("vendor_pains"."frequency_score" >= 0 AND "vendor_pains"."frequency_score" <= 100),
	CONSTRAINT "vendor_pains_trend_check" CHECK ("vendor_pains"."trend_direction" IN ('growing', 'stable', 'declining'))
);
--> statement-breakpoint
ALTER TABLE "alert_configs" ADD CONSTRAINT "alert_configs_team_id_teams_id_fk" FOREIGN KEY ("team_id") REFERENCES "public"."teams"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "alert_configs" ADD CONSTRAINT "alert_configs_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "api_key_audit_log" ADD CONSTRAINT "api_key_audit_log_api_key_id_api_keys_id_fk" FOREIGN KEY ("api_key_id") REFERENCES "public"."api_keys"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "api_keys" ADD CONSTRAINT "api_keys_team_id_teams_id_fk" FOREIGN KEY ("team_id") REFERENCES "public"."teams"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "api_keys" ADD CONSTRAINT "api_keys_created_by_users_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."users"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "evidence_items" ADD CONSTRAINT "evidence_items_pain_point_id_pain_points_id_fk" FOREIGN KEY ("pain_point_id") REFERENCES "public"."pain_points"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pain_points" ADD CONSTRAINT "pain_points_scan_id_scans_id_fk" FOREIGN KEY ("scan_id") REFERENCES "public"."scans"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pain_points" ADD CONSTRAINT "pain_points_scored_entity_id_scored_entities_id_fk" FOREIGN KEY ("scored_entity_id") REFERENCES "public"."scored_entities"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "refresh_tokens" ADD CONSTRAINT "refresh_tokens_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "rss_ingest_runs" ADD CONSTRAINT "rss_ingest_runs_feed_id_rss_feeds_id_fk" FOREIGN KEY ("feed_id") REFERENCES "public"."rss_feeds"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "rss_items" ADD CONSTRAINT "rss_items_feed_id_rss_feeds_id_fk" FOREIGN KEY ("feed_id") REFERENCES "public"."rss_feeds"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "scans" ADD CONSTRAINT "scans_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "solution_ideas" ADD CONSTRAINT "solution_ideas_pain_point_id_pain_points_id_fk" FOREIGN KEY ("pain_point_id") REFERENCES "public"."pain_points"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "subscriptions" ADD CONSTRAINT "subscriptions_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "team_members" ADD CONSTRAINT "team_members_team_id_teams_id_fk" FOREIGN KEY ("team_id") REFERENCES "public"."teams"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "team_members" ADD CONSTRAINT "team_members_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "tracked_vendors" ADD CONSTRAINT "tracked_vendors_team_id_teams_id_fk" FOREIGN KEY ("team_id") REFERENCES "public"."teams"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "vendor_pains" ADD CONSTRAINT "vendor_pains_tracked_vendor_id_tracked_vendors_id_fk" FOREIGN KEY ("tracked_vendor_id") REFERENCES "public"."tracked_vendors"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "vendor_pains" ADD CONSTRAINT "vendor_pains_scored_entity_id_scored_entities_id_fk" FOREIGN KEY ("scored_entity_id") REFERENCES "public"."scored_entities"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "alert_configs_team_idx" ON "alert_configs" USING btree ("team_id");--> statement-breakpoint
CREATE INDEX "alert_configs_user_idx" ON "alert_configs" USING btree ("user_id");--> statement-breakpoint
CREATE INDEX "api_key_audit_log_key_idx" ON "api_key_audit_log" USING btree ("api_key_id");--> statement-breakpoint
CREATE INDEX "api_key_audit_log_created_at_idx" ON "api_key_audit_log" USING btree ("created_at");--> statement-breakpoint
CREATE INDEX "api_keys_team_idx" ON "api_keys" USING btree ("team_id");--> statement-breakpoint
CREATE INDEX "api_keys_hash_idx" ON "api_keys" USING btree ("key_hash");--> statement-breakpoint
CREATE INDEX "evidence_items_pain_point_idx" ON "evidence_items" USING btree ("pain_point_id");--> statement-breakpoint
CREATE INDEX "evidence_items_source_type_idx" ON "evidence_items" USING btree ("source_type");--> statement-breakpoint
CREATE INDEX "pain_points_scan_idx" ON "pain_points" USING btree ("scan_id");--> statement-breakpoint
CREATE INDEX "pain_points_severity_idx" ON "pain_points" USING btree ("severity_score");--> statement-breakpoint
CREATE INDEX "refresh_tokens_user_idx" ON "refresh_tokens" USING btree ("user_id");--> statement-breakpoint
CREATE INDEX "refresh_tokens_hash_idx" ON "refresh_tokens" USING btree ("token_hash");--> statement-breakpoint
CREATE INDEX "regulations_issuing_body_idx" ON "regulations" USING btree ("issuing_body");--> statement-breakpoint
CREATE INDEX "regulations_status_idx" ON "regulations" USING btree ("status");--> statement-breakpoint
CREATE INDEX "regulations_effective_date_idx" ON "regulations" USING btree ("effective_date");--> statement-breakpoint
CREATE INDEX "rss_feeds_enabled_idx" ON "rss_feeds" USING btree ("enabled");--> statement-breakpoint
CREATE INDEX "rss_feeds_site_idx" ON "rss_feeds" USING btree ("site");--> statement-breakpoint
CREATE INDEX "rss_ingest_runs_feed_idx" ON "rss_ingest_runs" USING btree ("feed_id");--> statement-breakpoint
CREATE INDEX "rss_ingest_runs_status_idx" ON "rss_ingest_runs" USING btree ("status");--> statement-breakpoint
CREATE INDEX "rss_ingest_runs_fetched_at_idx" ON "rss_ingest_runs" USING btree ("fetched_at");--> statement-breakpoint
CREATE INDEX "rss_items_feed_idx" ON "rss_items" USING btree ("feed_id");--> statement-breakpoint
CREATE INDEX "rss_items_status_published_idx" ON "rss_items" USING btree ("status","published_at");--> statement-breakpoint
CREATE INDEX "rss_items_score_idx" ON "rss_items" USING btree ("score");--> statement-breakpoint
CREATE INDEX "scans_user_idx" ON "scans" USING btree ("user_id");--> statement-breakpoint
CREATE INDEX "scans_status_idx" ON "scans" USING btree ("status");--> statement-breakpoint
CREATE INDEX "scans_created_at_idx" ON "scans" USING btree ("created_at");--> statement-breakpoint
CREATE INDEX "solution_ideas_pain_point_idx" ON "solution_ideas" USING btree ("pain_point_id");--> statement-breakpoint
CREATE INDEX "subscriptions_user_idx" ON "subscriptions" USING btree ("user_id");--> statement-breakpoint
CREATE INDEX "subscriptions_status_idx" ON "subscriptions" USING btree ("status");--> statement-breakpoint
CREATE INDEX "team_members_team_idx" ON "team_members" USING btree ("team_id");--> statement-breakpoint
CREATE INDEX "team_members_user_idx" ON "team_members" USING btree ("user_id");--> statement-breakpoint
CREATE INDEX "teams_plan_code_idx" ON "teams" USING btree ("plan_code");--> statement-breakpoint
CREATE INDEX "tracked_vendors_team_idx" ON "tracked_vendors" USING btree ("team_id");--> statement-breakpoint
CREATE INDEX "tracked_vendors_sector_idx" ON "tracked_vendors" USING btree ("sector");--> statement-breakpoint
CREATE INDEX "users_email_idx" ON "users" USING btree ("email");--> statement-breakpoint
CREATE INDEX "vendor_pains_vendor_idx" ON "vendor_pains" USING btree ("tracked_vendor_id");--> statement-breakpoint
CREATE INDEX "vendor_pains_intensity_idx" ON "vendor_pains" USING btree ("intensity_score");