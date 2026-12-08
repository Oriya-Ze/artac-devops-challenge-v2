# AI Workflow

## AI tools

Used Claude and Claude Code.

- **Claude** - used for thinking, ensure things and creating better prompts for Claude Code when I need.
- **Claude Code** - used for coding and investigating the app and it's dependencies to save time.

---

## Prompts that worked well

### 1. Migrating the deployment from SSH to SSM

> I have an application running on an AWS EC2 instance, my CI/CD pipeline updates its image over SSH every time a new one is released. I want to stop allowing SSH from 0.0.0.0/0. How can I do this efficiently with SSM?

Used this for Claude and then asked him to create a great prompt for Claude Code.

The prompt:

```text
Migrate our EC2 deployment from SSH to AWS SSM, in Terraform and in the GitHub Actions workflow.

First, read the existing Terraform and the deploy workflow and tell me what you found before changing anything.

Terraform changes:
1. EC2 instance role + instance profile with AmazonSSMManagedInstanceCore (and AmazonEC2ContainerRegistryReadOnly if we pull from ECR). Attach it to the existing instance.
2. Remove the port 22 ingress rule from the security group. Keep the app port and all egress (SSM agent needs outbound 443).
3. GitHub OIDC provider for token.actions.githubusercontent.com (reuse it if it already exists or use a data source).
4. IAM role "github-deploy" assumable only via OIDC, trust condition sub = "repo:OWNER/REPO:ref:refs/heads/main", aud = "sts.amazonaws.com".
   Least-privilege policy: ssm:SendCommand on this instance ARN and on arn:aws:ssm:REGION::document/AWS-RunShellScript; ssm:GetCommandInvocation and ssm:ListCommandInvocations on "*". Add ECR push permissions only if the workflow pushes images.
5. Output the deploy role ARN and the instance ID.
6. Remove the key pair / SSH key variables only if nothing else uses them.

Workflow changes:
- Replace the SSH deploy step with aws-actions/configure-aws-credentials@v4 (role-to-assume = deploy role ARN, permissions id-token: write), then aws ssm send-command with AWS-RunShellScript running the same deploy commands we run today over SSH, followed by aws ssm wait command-executed and printing the command output, so the job fails if the deploy fails.
- Remove SSH secrets usage from the workflow.

Then run terraform fmt, terraform validate and terraform plan. Do NOT run terraform apply. Show me the plan summary and list anything I need to do by hand (e.g. GitHub secrets to delete).
```

### 2. Weekly no-cache rebuild

```text
Update the existing CI/CD workflow in .github/workflows/ to add a weekly scheduled no-cache rebuild. Do NOT create a new workflow file. Do NOT touch app/, models/, or requirements.txt.

Goal: regular pushes build fast with layer cache; a weekly scheduled run rebuilds from scratch so `apt-get upgrade` in the Dockerfile picks up the latest Debian security patches, then scans and deploys as usual.

Changes:
1. Triggers: keep the existing push trigger (main). Add:
   - schedule: cron '0 3 * * 0' (Sunday 03:00 UTC)
   - workflow_dispatch (if not already present)
2. In the docker/build-push-action step:
   - no-cache: ${{ github.event_name == 'schedule' }}
   - cache-from: type=gha
   - cache-to: type=gha,mode=max
   - Remove no-cache-filters if present.
3. In the Dockerfile, remove `AS app` from the FROM line if it was only used for no-cache-filters (single-stage build).
4. Make sure the scheduled run goes through the same Trivy scan (HIGH,CRITICAL, --ignore-unfixed, exit-code 1) and the same deploy path as a push to main. Check that any branch/ref conditions on the deploy job (e.g. github.ref == 'refs/heads/main') also pass for schedule events, since scheduled runs execute on the default branch.
5. Add a short section to the README explaining the caching strategy: cached builds on push, weekly no-cache rebuild to pull OS security patches.

Before editing, show me the planned diff and wait for my approval. After editing, run actionlint (or validate the YAML) and summarize what changed.
```

---

## Example for wrong coding by AI

Claude Code created the GitHub OIDC Role and configured the role to use the old format, GitHub released a new format that includes the ID's of the author and the repo.

I noticed it when the CI/CD action failed, checked the logs and saw:

```
Could not assume role with OIDC: Not authorized to perform sts:AssumeRoleWithWebIdentity
```

Used Claude to identify the issue and fixed it.

**ASG boot loop**

Claude Code chose `t3a.micro` in standard CPU credit mode. In this mode a new instance starts with no CPU credits, so it was throttled from the first second: the user-data took around 3 minutes and the ASG replaced the instance roughly every 6 minutes.

I noticed it when I got CPU credit alarm emails and saw that the instance kept falling. I asked Claude Code to investigate read-only, without changing anything, and then fixed it by switching to `unlimited` CPU credits, setting a 600s health check grace period and replacing the credit balance alarm with `CPUSurplusCreditsCharged`.

---

## Time

**My honest estimate of time saved using AI** - using AI I managed to do it in around 1/3-1/4 of the time it would have been take without.

**Total time spend on the assignment** - around 13 hours.
