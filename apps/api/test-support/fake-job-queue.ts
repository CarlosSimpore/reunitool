export interface CorrelatedJob<T> {
  id: string;
  correlationId: string;
  data: T;
}

export class FakeJobQueue<T> {
  readonly #jobs: CorrelatedJob<T>[] = [];

  add(job: CorrelatedJob<T>): void {
    if (!job.id.trim() || !job.correlationId.trim()) {
      throw new Error('Fake jobs require an ID and correlation ID.');
    }
    if (this.#jobs.some((queued) => queued.id === job.id)) {
      throw new Error('Duplicate fake job ID.');
    }
    this.#jobs.push(structuredClone(job));
  }

  async processNext<Result>(handler: (job: CorrelatedJob<T>) => Promise<Result>): Promise<Result | undefined> {
    const job = this.#jobs.shift();
    return job ? handler(structuredClone(job)) : undefined;
  }

  get size(): number {
    return this.#jobs.length;
  }
}
