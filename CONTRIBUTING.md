# Contributing to Mindaam

## Branches

- `main` is always deployable. It auto-deploys to **staging**.
- Production releases are git tags: `api-v1.2.0`, `mobile-v1.2.0+45`, `admin-v1.2.0`.
- Work on short-lived branches named `<type>/<module>-<short-description>`, for example `feat/billing-minute-tick` or `fix/auth-otp-resend`.

## Commit messages

We use [Conventional Commits](https://www.conventionalcommits.org/):

```
<type>(<scope>): <summary>
```

- **type**: `feat`, `fix`, `test`, `refactor`, `docs`, `ci`, `chore`, `perf`, `build`
- **scope**: `api`, `mobile`, `admin`, `e2e`, `infra`, `docs`
- Example: `feat(api): deduct coins every minute while call is live`

Changelogs and version numbers are generated from these messages, so keep them accurate.

## Pull requests

- Every change goes through a pull request into `main`.
- CI must be green: lint, format, unit tests, integration tests and coverage gates.
- Coverage gates: API 80%, billing module 95%, mobile 70%, admin 70%.
- At least one approving review from a code owner.

## Secrets

Never commit keys, tokens, certificates or `.env` files. Copy the `.env.example` in each app and fill it locally.
Shared secrets live in the team password manager and in GitHub Actions secrets.
