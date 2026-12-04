// Integration tests: real PostgreSQL and Redis (see .env.test). Files: test/**/*.int-spec.ts
module.exports = {
  moduleFileExtensions: ['js', 'json', 'ts'],
  rootDir: '.',
  testRegex: 'test/.*\\.int-spec\\.ts$',
  transform: { '^.+\\.(t|j)s$': ['ts-jest', { isolatedModules: true }] },
  testEnvironment: 'node',
  testTimeout: 30000,
  globalSetup: '<rootDir>/test/global-setup.ts',
  coverageDirectory: 'coverage/integration',
  collectCoverageFrom: ['src/**/*.ts', '!src/main.ts', '!src/**/*.spec.ts'],
};
