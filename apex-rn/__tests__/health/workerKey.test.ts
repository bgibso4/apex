// The health Worker's API key never lives in source: config.ts reads it from
// EXPO_PUBLIC_HEALTH_WORKER_KEY (inlined at bundle time), and the device build
// takes that value from the Mac login Keychain via scripts/with-worker-key.sh.
import { execFileSync, spawnSync } from 'child_process';
import { mkdtempSync, readFileSync, writeFileSync, chmodSync } from 'fs';
import { tmpdir } from 'os';
import { join } from 'path';

const root = join(__dirname, '..', '..');
const script = join(root, 'scripts', 'with-worker-key.sh');

describe('health/config.ts', () => {
  const source = readFileSync(join(root, 'src', 'health', 'config.ts'), 'utf8');

  it('holds no literal key', () => {
    expect(source).not.toMatch(/WHOOP_WORKER_API_KEY\s*(:\s*string\s*)?=\s*['"`]/);
  });

  it('reads the key from the build-time environment', () => {
    expect(source).toContain('process.env.EXPO_PUBLIC_HEALTH_WORKER_KEY');
  });
});

describe('scripts/with-worker-key.sh', () => {
  // A stand-in for macOS `security` so the test never touches the real Keychain.
  function stubSecurity(body: string): string {
    const dir = mkdtempSync(join(tmpdir(), 'apex-security-'));
    const stub = join(dir, 'security');
    writeFileSync(stub, `#!/bin/sh\n${body}\n`);
    chmodSync(stub, 0o755);
    return dir;
  }

  const printKey = ['node', '-e', 'process.stdout.write(process.env.EXPO_PUBLIC_HEALTH_WORKER_KEY || "")'];

  it('runs the command with the Keychain value in the environment', () => {
    const dir = stubSecurity(
      '[ "$*" = "find-generic-password -s apex-health-worker-key -a apex -w" ] || exit 9\necho stub-value',
    );
    const out = execFileSync(script, printKey, {
      env: { ...process.env, PATH: `${dir}:${process.env.PATH}` },
    }).toString();
    expect(out).toBe('stub-value');
  });

  it('fails with a clear message, without running the command, when the Keychain has no key', () => {
    const dir = stubSecurity('exit 44');
    const result = spawnSync(script, ['sh', '-c', 'echo ran'], {
      env: { ...process.env, PATH: `${dir}:${process.env.PATH}` },
    });
    expect(result.status).not.toBe(0);
    expect(result.stdout.toString()).not.toContain('ran');
    expect(result.stderr.toString()).toContain('apex-health-worker-key');
  });
});
