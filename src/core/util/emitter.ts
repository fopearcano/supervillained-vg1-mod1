/** Minimal typed event emitter used to decouple gameplay from FX, HUD and audio. */
export class Emitter<E extends Record<string, unknown>> {
  private readonly handlers = new Map<keyof E, Array<(p: never) => void>>();

  on<K extends keyof E>(type: K, fn: (payload: E[K]) => void): () => void {
    const list = this.handlers.get(type) ?? [];
    list.push(fn as (p: never) => void);
    this.handlers.set(type, list);
    return () => {
      const l = this.handlers.get(type);
      if (l) this.handlers.set(type, l.filter((h) => h !== fn));
    };
  }

  emit<K extends keyof E>(type: K, payload: E[K]): void {
    const list = this.handlers.get(type);
    if (!list) return;
    for (const h of list) (h as (p: E[K]) => void)(payload);
  }

  clear(): void {
    this.handlers.clear();
  }
}
