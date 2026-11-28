export type HealthStatus = 'healthy' | 'warning' | 'broken' | 'pending';

export interface LinkHub {
  id: string;
  user_id: string;
  name: string;
  source_url: string | null;
  created_at: string;
}

export interface MonitoredLink {
  id: string;
  hub_id: string;
  user_id: string;
  label: string | null;
  url: string;
  final_url: string | null;
  status_code: number | null;
  health_status: HealthStatus;
  issue_reason: string | null;
  response_time_ms: number | null;
  last_checked_at: string | null;
  created_at: string;
}

export interface ScanLog {
  id: string;
  link_id: string;
  status_code: number | null;
  health_status: HealthStatus;
  issue_reason: string | null;
  response_time_ms: number | null;
  checked_at: string;
}
