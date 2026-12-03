# Environments

| | Dev | Staging | Production |
|---|---|---|---|
| Purpose | Each developer's machine | Shared testing, TestFlight / Play internal builds, Playwright E2E | Real users |
| API URL | `http://localhost:3000` | `https://api-staging.mindaam.app` | `https://api.mindaam.app` |
| Admin URL | `http://localhost:5173` | `https://admin-staging.mindaam.app` | `https://admin.mindaam.app` |
| Mobile flavor | `dev` | `staging` | `prod` |
| iOS bundle id | `com.mindaam.app.dev` | `com.mindaam.app.stg` | `com.mindaam.app` |
| Android application id | `com.mindaam.app.dev` | `com.mindaam.app.stg` | `com.mindaam.app` |
| Database | Local Postgres (Docker Compose) | AWS RDS (small) | AWS RDS (Multi-AZ) |
| Redis | Local (Docker Compose) | ElastiCache (small) | ElastiCache (cluster) |
| Calling SDK project | Agora test project | Agora test project | Agora production project |
| In-app purchases | — | Apple sandbox / Play license testers | Live |
| Payouts | Disabled | RazorpayX test mode | RazorpayX live |
| Deploys | — | Automatic on merge to `main` | Manual approval on release tag |

Domains above are placeholders until `mindaam.app` (or `.in`) is bought.

## Secrets per environment

Each app has a `.env.example` listing every variable it needs. Real values:

- **Dev**: your local `.env`, values from the team password manager.
- **Staging / Production**: AWS Secrets Manager, injected at deploy time. CI uses GitHub Actions environment secrets (`staging`, `production`).
