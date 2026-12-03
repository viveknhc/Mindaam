# Mindaam

Mindaam (മിണ്ടാം, "let's talk") is a pay-per-minute video and audio calling app built with Flutter for iPhone and Android.
Men buy coins and call women who are online; coins are deducted per minute. Women use the app free and earn for their time.

## Repository layout

| Path | What it is | Stack |
|---|---|---|
| [`apps/mobile`](apps/mobile) | iPhone and Android app | Flutter, Riverpod, go_router, Agora |
| [`apps/admin`](apps/admin) | Admin panel for the ops team | React, Vite, TypeScript |
| [`services/api`](services/api) | Backend API, billing engine, presence | NestJS, PostgreSQL (Prisma), Redis, Socket.IO |
| [`e2e`](e2e) | End-to-end tests for admin panel and API | Playwright |
| [`docs`](docs) | Project document and build checklist | HTML |

## Environments

See [docs/environments.md](docs/environments.md) for dev, staging and production.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for branch names, commit messages and the pull request checklist.
