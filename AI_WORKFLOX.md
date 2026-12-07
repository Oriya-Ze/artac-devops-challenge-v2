Used Claude and Claude Code.

Used Claude for thinking, ensure things and creating better prompts for Claude Code when I need.

Used Claude Code for coding when needed to save some time.

==========================================
Prompts that worked well:
----------------------------
1. I have an application running on an AWS EC2 instance, my CI/CD pipeline updates its image over SSH every time a new one is released. I want to stop allowing SSH from 0.0.0.0/0. How can I do this efficiently with SSM? 
Used this for Claude and then asked him to create a great prompt for Claude Code.

The prompt:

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
----------------------------
2. 
==========================================
Example for wrong coding by AI:
-------------------------------
Claude Code created the GitHub OIDC Role and configured the role to use the old format, GitHub released a new format that includes the ID's of the author and the repo.
I noticed it when the CI/CD action failed, checked the logs and saw "Could not assume role with OIDC: Not authorized to perform sts:AssumeRoleWithWebIdentity", used Claude to identify the issue and fixed it.
==========================================