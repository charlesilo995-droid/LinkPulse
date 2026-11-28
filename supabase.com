-- 1. LINK HUBS (e.g., a user's Linktree page, YouTube bio list, or custom group)
create table public.link_hubs (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users(id) on delete cascade not null,
  name text not null,
  source_url text, -- Optional: the Linktree or bio URL it was extracted from
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 2. MONITORED LINKS (individual outbound URLs inside a hub)
create table public.monitored_links (
  id uuid default gen_random_uuid() primary key,
  hub_id uuid references public.link_hubs(id) on delete cascade not null,
  user_id uuid references auth.users(id) on delete cascade not null,
  label text, -- Anchor text or title (e.g., "Stream My New Single", "Shop Merch")
  url text not null,
  final_url text, -- Captures where redirects actually land
  status_code integer, -- e.g., 200, 404, 500
  health_status text default 'pending' check (health_status in ('healthy', 'warning', 'broken', 'pending')),
  issue_reason text, -- e.g., "404 Not Found", "Out of Stock detected", "Redirected to homepage"
  response_time_ms integer,
  last_checked_at timestamp with time zone,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 3. SCAN LOGS (history of checks to power alerts & uptime charts)
create table public.scan_logs (
  id uuid default gen_random_uuid() primary key,
  link_id uuid references public.monitored_links(id) on delete cascade not null,
  status_code integer,
  health_status text not null,
  issue_reason text,
  response_time_ms integer,
  checked_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- ENABLE ROW LEVEL SECURITY (RLS)
alter table public.link_hubs enable row level security;
alter table public.monitored_links enable row level security;
alter table public.scan_logs enable row level security;

-- RLS POLICIES: Users can only access their own data
create policy "Users manage own hubs" on public.link_hubs
  for all using (auth.uid() = user_id);

create policy "Users manage own links" on public.monitored_links
  for all using (auth.uid() = user_id);

create policy "Users view own scan logs" on public.scan_logs
  for select using (
    exists (
      select 1 from public.monitored_links
      where monitored_links.id = scan_logs.link_id
      and monitored_links.user_id = auth.uid()
    )
  );

-- INDEXES FOR FAST DASHBOARD & CRON QUERIES
create index idx_monitored_links_hub_id on public.monitored_links(hub_id);
create index idx_monitored_links_user_id on public.monitored_links(user_id);
create index idx_scan_logs_link_id on public.scan_logs(link_id);
