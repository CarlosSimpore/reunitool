interface MetricTotals {
  count: number;
  durationMs: number;
}

function labelValue(value: string): string {
  return value.replaceAll('\\', '\\\\').replaceAll('"', '\\"').replaceAll('\n', '\\n');
}

export function createRequestMetrics() {
  const totals = new Map<string, MetricTotals>();
  const readiness = new Map<string, boolean>();

  return {
    record(method: string, statusCode: number, durationMs: number) {
      const key = `${method.toUpperCase()}\u0000${statusCode}`;
      const current = totals.get(key) ?? { count: 0, durationMs: 0 };
      current.count += 1;
      current.durationMs += Math.max(0, durationMs);
      totals.set(key, current);
    },
    recordReadiness(dependencies: Record<string, boolean>) {
      for (const [dependency, ready] of Object.entries(dependencies)) {
        readiness.set(dependency, ready);
      }
    },
    render() {
      const lines = [
        '# HELP http_server_requests_total Total HTTP requests grouped by method and status code.',
        '# TYPE http_server_requests_total counter',
        '# HELP http_server_request_duration_ms_sum Total observed HTTP request duration in milliseconds.',
        '# TYPE http_server_request_duration_ms_sum counter',
        '# HELP http_server_request_duration_ms_count Number of observed HTTP request durations.',
        '# TYPE http_server_request_duration_ms_count counter',
        '# HELP reunitool_dependency_ready Last observed readiness for each required dependency.',
        '# TYPE reunitool_dependency_ready gauge',
      ];
      for (const [key, value] of [...totals].sort(([left], [right]) => left.localeCompare(right))) {
        const [method, statusCode] = key.split('\u0000');
        const labels = `method="${labelValue(method ?? 'UNKNOWN')}",status_code="${labelValue(statusCode ?? '0')}"`;
        lines.push(`http_server_requests_total{${labels}} ${value.count}`);
        lines.push(`http_server_request_duration_ms_sum{${labels}} ${value.durationMs.toFixed(3)}`);
        lines.push(`http_server_request_duration_ms_count{${labels}} ${value.count}`);
      }
      for (const [dependency, ready] of [...readiness].sort(([left], [right]) => left.localeCompare(right))) {
        lines.push(`reunitool_dependency_ready{dependency="${labelValue(dependency)}"} ${ready ? 1 : 0}`);
      }
      return `${lines.join('\n')}\n`;
    },
  };
}
