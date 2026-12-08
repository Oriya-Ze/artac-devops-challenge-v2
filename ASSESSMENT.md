# Assessment

---

## Dependencies issue

**What I found:** I ran the app on venv, checked the endpoints by sending HTTP requests via Postman, found out that `/predict` endpoint was returning `500` server error, checked the logs through the app, found out `AttributeError: 'LogisticRegression' object has no attribute 'multi_class'`, figured its a package version mismatch considering the instructions that the app is working and I can't change the content, found it's the scikit-learn package in the upper logs' lines.

**Classification:** Bug

**Contractor's reasoning:** Mentioned in `DECISIONS.md`, Contractor decided to use the `1.6.1` version because it's a "well known stable version with support", the model doesn't support this version so it's unrelevant.

**What I did:** Fixed it, used Claude to find for me which version my app requires, changed the `requirements.txt` file to contain the right value which is `1.8.0`.

---

## CI Pipeline issue

**What I found:** The previous pipeline pushed the docker image before the tests ran, which means that if any of those tests fails, the broken image is already uploaded.

**Classification:** Needs Improvement

**Contractor's reasoning:** Only talked about the jobs seperation, which is wrong considering that the image is getting build twice which make it run longer, and the tests runs after the image is already pushed.

**What I did:** Fixed it, changed the workflow to:
1. First, run the app tests.
2. Then, build the image, scan for vulnerabilities.
3. Only after in case none of the tests fails, the image is pushed.

---

## CI/CD repository name issue

**What I found:** My GitHub user has higher case laters, when I use the `github.repository` value I get the error:

```
Error: buildx failed with: ERROR: failed to build: invalid tag "ghcr.io/Oriya-Ze/artac-devops-challenge-v2:latest": repository name must be lowercase
```

**Classification:** Bug

**Contractor's reasoning:** Not mentioned

**What I did:** Fixed it, hard coded the repository value as a workflow env.

---

## CI/CD push permissions issue

**What I found:** The `GITHUB_TOKEN` doesn't have permissions to write by default, received the error:

```
error from registry: installation not allowed to Create organization package
Error: Process completed with exit code 1.
```

**Classification:** Bug

**Contractor's reasoning:** Not mentioned

**What I did:** Changed to allow in the repo **Settings > Actions > Workflow permissions**.

---

## CI/CD workflow triggered over unrelated changes

**What I found:** There were no rules to prevent the workflow from being triggered by unrelated changes.

**Classification:** Needs Improvement

**Contractor's reasoning:** Not mentioned

**What I did:** Modified it, used `paths` on the push and pull request triggers so the workflow runs only when a file that affects the image, the tests or the deploy changes: `app/**`, `models/**`, `tests/**`, `scripts/**`, `requirements.txt`, `Dockerfile`, `.dockerignore`, `.trivyignore` and the workflow file itself. Changes to Terraform, docs or local dev files (`Makefile`, `compose.yaml`, pre-commit config) don't trigger it. The weekly scheduled rebuild and manual runs are not affected by the path filter.

---

## Improving Dockerfile, reducing image size

**What I found:** The slim version DOES fit to our app usage unlike what being told, by that reducing the image size by 76% from 1.67GB to 399MB. Also, added `.dockerignore` file.

**Classification:** Needs Improvement

**Contractor's reasoning:** Mentioned, tried and didn't succeed, probably multi-stage issues while building in the full python image and transfering to the slim version.

**What I did:** Modified to use the slim version.

---

## Improving Dockerfile Healthcheck

**What I found:** The healthcheck in the docker image is checking the `/health` api, which means that if the the process is healthy and the app isn't it will return `200`.

**Classification:** Needs Improvement

**Contractor's reasoning:** Mentioned, said "it's the same" while it clearly isn't, the `/health` checks if the process is healthy while the `/ready` checks if the app is ready for connections.

**What I did:** Modified it to use `/ready`

---

## Modified to use Remote State

**What I found:** The previous developer didn't use remote state

**Classification:** Needs Improvement

**Contractor's reasoning:** Mentioned, said he was only one developer therefor he didn't need it. We do need it, we just changed roles and I don't have his state file, it always better to keep it on the cloud, it's production... we can't trust his local file, it's better for team work and there can always be case like new developer / getting fired and so on, like what happened now.

**What I did:** Created S3 bucket with state locking and modified the backend to use it.

---

## Instance AMI

**What I found:** The AMI that the last developer chose is 3 years old, the support for the AMI ends in a few months and it's missing a lot of security updates, which isn't recommended for production env at all.

**Classification:** Needs Improvement

**Contractor's reasoning:** Mentioned, decided to go with it because of dynamic AMI issues with the containerd.

**What I did:** Pinned a newer AMI that works well with the user-data and is more secured.

---

## CI/CD Security changes

**What I found:** Trivy was set to fail the pipeline only on CRITICAL CVEs, so HIGH CVEs reached production unnoticed.

**Classification:** Needs Improvement

**Contractor's reasoning:** Mentioned - set severity to CRITICAL "to get the scan to pass" without researching the findings. I agree with keeping `ignore-unfixed` (a CVE with no available fix can't be acted on), but not with ignoring HIGH.

**What I did:**
- Raised the severity to `CRITICAL,HIGH`.
- Added `apt-get upgrade` to the Dockerfile, which fixed the OS CVEs that have a Debian patch (openssl, zstd). The remaining OS CVEs have no fix yet and are filtered by `ignore-unfixed`.
- Added a weekly scheduled no-cache rebuild, so the upgrade layer isn't stuck in the build cache and new OS patches are picked up.
- The remaining HIGH CVEs (3) are in starlette. Fixing them requires upgrading FastAPI from `0.115.12` to `0.165.x` (starlette `0.46` -> `1.10`). I tested it: all tests passed and Trivy was clean, but it's a large jump for a production service, so I added the 3 CVEs to `.trivyignore` as an accepted risk and the upgrade should be planned separately.
- Installed Talisman locally as a pre-commit hook to prevent committing secrets.
- GitHub secrets protection and push protection are enabled.

---

## Local development and checks

**What I found:** There was no local dev setup - no way to run the app in a container, or to run the same checks as the CI (tests, linting, Trivy scan) before pushing. Every mistake was found only after a push, in the pipeline. Talisman was installed only on my machine, so other developers didn't get it.

**Classification:** Needs Improvement

**Contractor's reasoning:** Not mentioned

**What I did:**
- Added `compose.yaml` that builds the same Dockerfile as production and runs the API on port 8080. The build uses `network: host` because the Docker bridge network in my WSL environment can't reach the internet during the build (apt-get / pip hang); it affects only the build step, not the running container.
- Added a `Makefile` as a single entry point: `make up`, `make smoke` (starts the app, checks `/ready` and `POST /predict`, stops it), `make scan` (Trivy with the same settings as the CI: `CRITICAL,HIGH`, `--ignore-unfixed`, `.trivyignore`), `make tf-validate` (terraform validate for `cert/` and `prod/` without backend access) and `make ci` that runs all of them.
- Added `.pre-commit-config.yaml` that runs on every commit: YAML checks, actionlint, hadolint, shellcheck on `scripts/`, `terraform fmt -check` and Talisman. Talisman is now part of the repo config and not only on my machine.
- Added `.hadolint.yaml` with `failure-threshold: warning`, and fixed the hadolint warning DL3025 by switching the `HEALTHCHECK` command to exec (JSON) form.
- The pre-commit hooks found a formatting issue in `terraform/bootstrap.tf` (trailing whitespace), which I fixed.
- Documented the local setup in the README.

---

## AWS Architecture change

**What I found:** One of the requirements are to make the app production ready, which means, at least basic security (HTTPS, no 0.0.0.0 ssh login, hardened firewall rules and basic WAF), with basic stability (Stable instance, recovery plan and rollbacks). didn't use high availability because it might be overkill/unnecessary and Idk the company's budget.

**Classification:** Needs Improvement

**Contractor's reasoning:** Not mentioned.

**What I did:**

### Architecture

Created ASG that uses an ec2 launch template I've created with restricting SG, infront of that I've placed ALB with ACM certification for HTTPS termination, used Route 53 for DNS resolving (connected to a "play" dns I have), SSM parameter store for the image tag and SSM send-command for the rollouts. Used CloudWatch for metrics and logs (app logs get sent to aws by passing the docker configuration `--log-driver=awslogs`), used CloudWatch alarms connected to an SNS topic to send to my mail HTTP 5xx, CPU and HEALTH alarms.

### IAM and security

**SG** - allowing inbound traffic only from the ALB on port 8080, allowing egress for all (to send logs, update packages, pull from GHCR etc..)

**Role `sentiment-api-instance` (the EC2 role)** - used by the ASG instance through the instance profile of the same name:
- `AmazonSSMManagedInstanceCore` (AWS managed) - lets the SSM agent receive deploy commands from CI and enables Session Manager, instead of SSH.
- `ssm:GetParameter` on `/sentiment-api/image_tag` only - user-data and `deploy.sh` read which image tag to run.
- `logs:CreateLogStream` + `logs:PutLogEvents` on the `/sentiment-api/app` log group only - Docker's awslogs driver ships the container logs to CloudWatch.
- Restriction: IMDSv2 with hop limit 1, so the credentials are available to the host only (Docker, the scripts, the SSM agent) and not to the app container.

**Role `github-deploy` (the CI role)** - assumed by GitHub Actions through OIDC, no stored AWS keys. Trust is limited to the repo `Oriya-Ze/artac-devops-challenge-v2` (matched by its numeric owner/repo IDs) and to the main branch only:
- `ssm:GetParameter` + `ssm:PutParameter` on `/sentiment-api/image_tag` only - save the previous tag, write the new commit SHA, restore the previous tag if the deploy fails.
- `ssm:SendCommand` on instances tagged `App=sentiment-api` only - send `deploy.sh` to the app instance.
- `ssm:SendCommand` on the `AWS-RunShellScript` document only - the only command type allowed.
- `ssm:GetCommandInvocation` + `ssm:ListCommandInvocations` on `"*"` (these actions don't support resource-level restrictions) - track the deploy and print its output.
- CI has no access to EC2, the ALB, IAM or Terraform; it can only update the image tag and run a deploy on the app's instances.
