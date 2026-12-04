// Unit tests: fast, no database. Files: src/**/*.spec.ts
module.exports = {
  moduleFileExtensions: ['js', 'json', 'ts'],
  rootDir: 'src',
  testRegex: '.*\\.spec\\.ts$',
  transform: { '^.+\\.(t|j)s$': ['ts-jest', { isolatedModules: true }] },
  testEnvironment: 'node',
  coverageDirectory: '../coverage/unit',
  collectCoverageFrom: [
    '**/*.ts',
    '!main.ts',
    '!**/*.module.ts',
    '!**/*.spec.ts',
    '!**/*.int-spec.ts',
  ],
  coverageThreshold: {
    global: { lines: 80, statements: 80, functions: 75, branches: 70 },
    './billing/billing.rules.ts': { lines: 95, statements: 95, functions: 95, branches: 95 },
    './payouts/earnings.rules.ts': { lines: 95, statements: 95, functions: 95, branches: 90 },
  },
};
