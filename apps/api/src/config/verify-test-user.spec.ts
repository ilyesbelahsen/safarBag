import { spawnSync } from 'node:child_process';

describe('verify-test-user development command', () => {
  it('refuses to run when NODE_ENV is production', () => {
    const result = spawnSync(
      process.execPath,
      ['scripts/verify-test-user.mjs', 'test@example.com'],
      {
        cwd: process.cwd(),
        encoding: 'utf8',
        env: { ...process.env, NODE_ENV: 'production' },
      },
    );

    expect(result.status).toBe(1);
    expect(result.stderr).toContain(
      'This command is available only when NODE_ENV=development.',
    );
  });
});
