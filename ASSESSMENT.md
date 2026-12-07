=============================================
Dependencies issue:
------------
What I found: I ran the app on venv, checked the endpoints by sending HTTP requests via Postman, found out that "/predict" endpoint was returning '500' server error, checked the logs through the app, found out "AttributeError: 'LogisticRegression' object has no attribute 'multi_class'", figured its a package version mismatch considering the instructions that the app is working and I can't change the content, found it's the scikit-learn package in the upper logs' lines.
Classification: Bug
Contractor's reasoning: Mentioned in DECISIONS.md, Contractor decided to use the "1.6.1" version because it's a "well known stable version with support", the model doesn't support this version so it's unrelevant.
What I did: Fixed it, used Claude to find for me which version my app requires, changed the requirements.txt file to contain the right value which is "1.8.0". 
=============================================
CI Pipeline issue:
--------------
What I found: The previous pipeline pushed the docker image before the tests ran, which means that if any of those tests fails, the broken image is already uploaded.
Classification: Needs Improvement
Contractor's reasoning: Only talked about the jobs seperation, which is wrong considering that the image is getting build twice which make it run longer, and the tests runs after the image is already pushed.
What I did: Fixed it, changed the workflow to - first, run the app tests. then, build the image, scan for vulnerabilities and only after in case none of the tests fails, the image is pushed.
=============================================
CI/CD repository name issue:
----------------------------
What I found: My GitHub user has higher case laters, when I use the github.repository value I get the error "Error: buildx failed with: ERROR: failed to build: invalid tag "ghcr.io/Oriya-Ze/artac-devops-challenge-v2:latest": repository name must be lowercase".
Classification: Bug
Contractor's reasoning: Not mentioned
What I did: Fixed it, hard coded the repository value as a workflow env.
=============================================
CI/CD push permissions issue:
----------------------------
What I found: The GITHUB_TOKEN doesn't have permissions to write by default, received the error "error from registry: installation not allowed to Create organization package
Error: Process completed with exit code 1.".
Classification: Bug
Contractor's reasoning: Not mentioned
What I did: Changed to allow in the repo settings > actions > workflow permissions.
=============================================
CI/CD workflow trigerred over changes in .md files:
-------------------------------
What I found: There were no rules to prevent the workflow from being triggered by unrelated changes.
Classification: Needs Improvement
Contractor's reasoning: Not mentioned
What I did: Modified it, used the "path-ignore" to prevent it.
=============================================
Improving Dockerfile, reducing image size:
-------------------------------
What I found: The slim version DOES fit to our app usage unlike what being told, by that reducing the image size by 76% from 1.67GB to 399MB. Also, added .dockerignore file.
Classification: Needs Improvement
Contractor's reasoning: Mentioned, tried and didn't succeed, probably multi-stage issues while building in the full python image and transfering to the slim version.
What I did: Modified to use the slim version.
=============================================
Improving Dockerfile Healthcheck:
--------------------------------
What I found: The healthcheck in the docker image is checking the "/health" api, which means that if the the process is healthy and the app isn't it will return "200".
Classification: Needs Improvement
Contractor's reasoning: Mentioned, said "it's the same" while it clearly isn't, the "/health" checks if the process is healthy while the "/ready" checks if the app is ready for connections.
What I did: Modified it to use "/ready"
=============================================
Modified to use Remote State:
------------------------------
What I found: The previous developer didn't use remote state
Classification: Needs Improvement
Contractor's reasoning: Mentioned, said he was only one developer therefor he didn't need it. We do need it, we just changed roles and I don't have his state file, it always better to keep it on the cloud, it's production... we can't trust his local file, it's better for team work and there can always be case like new developer / getting fired and so on, like what happened now.
What I did: Created S3 bucket with state locking and modified the backend to use it.
===================================================
Instance AMI:
----------------------------
What I found: The AMI that the last developer chose is 3 years old, the support for the AMI ends in a few months and it's missing a lot of security updates, which isn't recommended for production env at all.
Classification: Needs Improvement
Contractor's reasoning: Mentioned, decided to go with it because of dynamic AMI issues with the containerd. 
What I did: Pinned a newer AMI that works well with the user-data and is more secured.
====================================================