import { beforeEach, describe, expect, it, vi } from 'vitest';
import { get } from 'svelte/store';

const { load, execute, close } = vi.hoisted(() => ({
  load: vi.fn(),
  execute: vi.fn(),
  close: vi.fn(),
}));
vi.mock('$lib/tauri/runtime', () => ({ isTauriRuntime: () => true }));
vi.mock('@tauri-apps/plugin-sql', () => ({
  default: { load },
}));

const handle = { path: 'sqlite:tonetrainer.db', execute, close };
const record = {
  id: 'retry-session',
  date: '2026-12-10',
  exerciseType: 'long_tones',
  durationSeconds: 20,
  accuracy: 1,
  tones: '[]',
};

beforeEach(() => {
  vi.resetModules();
  load.mockReset().mockResolvedValue(handle);
  execute.mockReset().mockResolvedValue(undefined);
  close.mockReset().mockResolvedValue(true);
});

describe('database initialization failure', () => {
  it('reports initialization failure without aborting application startup', async () => {
    load.mockRejectedValueOnce(new Error('schema unavailable'));
    const { initDb, persistenceStatus } = await import('./db');
    await expect(initDb()).resolves.toBeUndefined();
    expect(get(persistenceStatus).failures).toContainEqual(
      expect.objectContaining({ identity: 'db-initialization', operation: 'read' }),
    );
  });

  it('retries a failed load through the normal pending session write', async () => {
    load.mockRejectedValueOnce(new Error('database temporarily unavailable'));
    const { insertSession, retryLastPersistence, persistenceStatus } = await import('./db');

    expect(await insertSession(record)).toMatchObject({ ok: false, retryable: true });
    expect(await retryLastPersistence()).toEqual({ ok: true });
    expect(load).toHaveBeenCalledTimes(2);
    expect(execute).toHaveBeenCalledWith(expect.stringContaining('INSERT OR IGNORE'), [
      'retry-session',
      '2026-12-10',
      'long_tones',
      20,
      1,
      '[]',
    ]);
    expect(get(persistenceStatus)).toMatchObject({ degraded: false, retryAvailable: false });
    expect(close).not.toHaveBeenCalled();
  });

  it('shares one in-flight initialization between startup and a pending write', async () => {
    let release!: (db: typeof handle) => void;
    load.mockImplementationOnce(() => new Promise((resolve) => (release = resolve)));
    const { initDb, insertSession } = await import('./db');
    const startup = initDb();
    const write = insertSession(record);
    await vi.waitFor(() => expect(load).toHaveBeenCalledTimes(1));
    release(handle);

    await startup;
    expect(await write).toEqual({ ok: true });
    expect(load).toHaveBeenCalledTimes(1);
    expect(execute).toHaveBeenCalledTimes(3); // Two schema statements, then the write.
  });

  it('closes only the failed schema handle before a successful retry', async () => {
    execute.mockRejectedValueOnce(new Error('schema temporarily unavailable'));
    const { insertSession, retryLastPersistence } = await import('./db');

    expect(await insertSession(record)).toMatchObject({
      ok: false,
      message: 'schema temporarily unavailable',
    });
    expect(close).toHaveBeenCalledExactlyOnceWith('sqlite:tonetrainer.db');
    expect(await retryLastPersistence()).toEqual({ ok: true });
    expect(load).toHaveBeenCalledTimes(2);
  });
});
