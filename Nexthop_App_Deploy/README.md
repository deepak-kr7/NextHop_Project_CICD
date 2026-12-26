# NextOps Application CI/CD (`Nexthop_App_Deploy`)

Automated Docker + DevSecOps deployment pipeline for NextOps applications on private Azure VMs.

## Stages
1. **BuildAndScan:** Clones `nextops-database`, `nextops-query-service`, `nextops-dashboard`; runs Gitleaks, Bandit, Docker build, and Trivy scans.
2. **Approval:** Manual approval gate.
3. **DeployBackend:** Applies SQL schema to Azure PostgreSQL and runs `nextops-query-service` Docker container on `vm-backend-<env>` (port 8000).
4. **DeployFrontend:** Links Backend LB Public IP into `.env` and runs `nextops-dashboard` Docker container on `vm-frontend-<env>` (port 80).

Triggers automatically after `Nexthop_Project` (Infra pipeline) succeeds on `master`, or manually per environment (`dev` / `qa` / `prod`).
