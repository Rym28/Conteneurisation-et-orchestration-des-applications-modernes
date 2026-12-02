# Lab 02 – Secure Code Quality Analysis with SonarQube

In Lab 01, you used Semgrep to detect clearly insecure code patterns by scanning source code statically.

Now we go one level deeper.

Security does not fail only because of vulnerabilities.
Security also fails when code becomes:

* hard to maintain
* hard to understand
* risky to modify
* full of hidden technical debt

SonarQube helps answer this question:

> Is this codebase healthy and secure enough to evolve safely over time?

---

## Goals

By the end of this lab, you will be able to:

* Explain what SonarQube analyzes compared to Semgrep
* Use a SonarQube instance running on AWS
* Scan the OWASP Juice Shop source code
* Understand:

    * Bugs
    * Security vulnerabilities
    * Security hotspots
    * Code smells
    * Maintainability issues
* Interpret Quality Gate results
* Explain how code quality affects long term security
* Optionally integrate SonarQube into CI

---

## Part A – What SonarQube Is and Is Not

### What SonarQube Does

SonarQube analyzes source code for:

* Bugs
* Security vulnerabilities
* Security hotspots
* Code smells
* Duplications
* Maintainability problems

It focuses on the long term health of the codebase.

---

### What SonarQube Is Not

SonarQube does not:

* execute the application
* perform penetration testing
* detect runtime misconfigurations
* replace DAST tools like OWASP ZAP
* replace Semgrep

SonarQube complements other tools.
It does not replace them.

---

## Part B – Access Your AWS SonarQube Server

### Step 1 – Open SonarQube

You will receive the public SonarQube URL for your AWS VM.
For example:

```
http://<your-aws-public-ip>:9000
```

Open it in your browser.

---

### Step 2 – Log In

Default login (unless changed):

```
Username: admin
Password: admin
```

You will be asked to set a new password.
Save it securely.

This server is your team SonarQube environment.

---

## Part C – Synchronize the OWASP Juice Shop Source Code

## **Step 3 – Start From the Existing Repository & code**

We continue from the code cloned and repository created in **Lab 01**.

Make sure your local repository is up to date:

```bash
git pull
```

Do not run the application.
We will only analyze the source code.

---

## Part D – Create a Project in SonarQube

### Step 4 – Create the Project

In the SonarQube UI:

1. Click Projects
2. Click Create Project
3. Select Manually
4. Enter:

```
Display name: OWASP Juice Shop
Project key: juice-shop
```

Click Set Up.

---

### Step 5 – Generate a Token

You will now create an authentication token that the scanner will use.

1. Choose Locally
2. Enter a token name: `juice-shop-token`
3. Click Generate
4. Copy the token immediately

You cannot view it later.

Store it temporarily somewhere safe.

---


## Part E – Configure the Sonar Scan

### Step 6 – Create the Configuration File

In the root folder of Juice Shop, create this file:

```
sonar-project.properties
```

Add the following:

```properties
sonar.projectKey=juice-shop
sonar.projectName=OWASP Juice Shop
sonar.sourceEncoding=UTF-8
sonar.sources=.
sonar.host.url=http://<your-aws-public-ip>:9000
sonar.login=YOUR_TOKEN_HERE
```

Replace:

* `<your-aws-public-ip>` with the AWS VM IP
* `YOUR_TOKEN_HERE` with the generated token

This file tells SonarScanner:

* which project it belongs to
* where to send results
* how to authenticate

---

## Part F – Run the Scan

### Step 7 – Execute SonarScanner

From inside the Juice Shop folder:

```bash
sonar-scanner
```

Wait until you see:

```
EXECUTION SUCCESS
```

The results are uploaded to SonarQube on AWS.

---

## Part G – Review the SonarQube Dashboard

Open:

```
http://<your-aws-public-ip>:9000/projects
```

Click:

**OWASP Juice Shop**

You will now see:

* Reliability rating
* Security rating
* Maintainability rating
* Bugs
* Vulnerabilities
* Security hotspots
* Code smells

You will also see whether the **Quality Gate** passed or failed.
If it failed, that is expected for a vulnerable training application.

---

## Part H – Security Hotspots vs Vulnerabilities

This distinction is critical.

### Vulnerabilities

* Confirmed insecure code
* Exploitable risk
* Must be fixed
* Block the Quality Gate

### Security Hotspots

* Potentially dangerous usage
* Not automatically a vulnerability
* Require human review
* Developer decides whether it is safe

Examples of hotspots include:

* Crypto usage
* File system access
* SQL queries
* Sensitive API usage

For each hotspot:

1. Open it
2. Read the description
3. View the affected code
4. Decide whether it is safe or unsafe

This builds human security judgment.

Tools assist.
Humans decide.

---

## Part I – Compare SonarQube and Semgrep

Reflect on these questions:

### What did Semgrep detect that SonarQube did not?

Often:

* pattern based code security issues
* explicit unsafe function usage

### What did SonarQube detect that Semgrep did not?

Often:

* code smells
* maintainability issues
* duplicated logic
* hotspots
* technical debt

### Key Lesson

> Semgrep focuses on patterns and vulnerabilities.
> SonarQube focuses on structure, maintainability, and risk areas requiring review.

Both are important.
Neither replaces the other.

---

## Part J – Running SonarQube Scans in CI

### Step 8 – Create GitHub Actions Workflow

Create:

```
.github/workflows/sonarqube.yml
```

Add:

```yaml
name: SonarQube Scan

on:
  push:
    branches:
      - sonarqube

jobs:
  scan:
    runs-on: ubuntu-latest

    steps:
      - uses: actions/checkout@v4

      - name: SonarQube Scan
        uses: SonarSource/sonarqube-scan-action@v7.0.0
        env:
          SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}
          SONAR_HOST_URL: http://<your-aws-public-ip>:9000
          SONAR_PROJECT_KEY: juice-shop
```

Add the token in GitHub as:

```
SONAR_TOKEN
```

Push the code to GitHub:
```bash
git branch -m sonarqube
git add .
git commit -m "Add SonarQube workflow"
git push -u origin sonarqube
```

---

## Part H – Review the SonarQube Dashboard Again

Open:

```
http://<your-aws-public-ip>:9000/projects
```

And click:

**OWASP Juice Shop**

> Observe results like before

## Security Perspective – Why This Matters

Poor code quality leads to:

* fragile systems
* unpredictable behavior
* harder patching
* higher risk during change
* increased breach impact

Security is not only about stopping attackers.

Security is also about:

* writing code that is simple to reason about
* removing confusion
* enforcing consistency
* reducing risky patterns over time

SonarQube supports secure engineering discipline.

---

## Key Takeaways

* SonarQube focuses on long term code health
* It detects:

    * bugs
    * maintainability issues
    * code smells
    * vulnerabilities
    * security hotspots
* Security hotspots require human review
* Quality Gates enforce standards automatically
* AWS hosted SonarQube enables team wide code governance
* SonarQube and Semgrep complement one another