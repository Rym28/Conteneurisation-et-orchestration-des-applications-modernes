# Lab 03 – Software Composition Analysis (SCA) with Snyk using OWASP Juice Shop

Understand **Software Composition Analysis (SCA)** by using **Snyk** to identify and remediate vulnerabilities in the open-source dependencies of the **OWASP Juice Shop** application.

## Objective
By the end of this lab, you will be able to:
* **Distinguish** between SAST (Semgrep/SonarQube) and SCA (Snyk).
* **Install and configure** the Snyk CLI for local dependency scanning.
* **Identify and prioritize** vulnerabilities within a project's `package.json` and lockfiles.
* **Automate remediation** by applying suggested dependency upgrades.
* **Integrate SCA** into a GitHub Actions CI pipeline.

## Prerequisites
* **Node.js LTS** and **Git** installed.
* A **GitHub account**.
* A **Snyk account** (Free tier) — *Note: This is not mentioned in the sources; you will need to register at snyk.io.*
* The **OWASP Juice Shop** source code.

---

## Part A – Understanding SCA vs. SAST
In the previous labs, you used **Semgrep** to detect issues like SQL injection and hardcoded secrets directly in your code. You also used **SonarQube** to audit code quality and security hotspots.

*   **SAST (Semgrep/SonarQube):** Scans the code "written" by developers.
*   **SCA (Snyk):** Scans the "imported" code (libraries like Express, Sequelize, or Lodash). Modern applications often consist of 80-90% third-party code. — *Note: This distinction is added to provide context beyond the source material.*

---

## Step 1 – Verify Sync Installation

Verify the installation:
```bash
snyk --version
```

### Step 2 – Authenticate Snyk
1. Create an account in [snyk.io](https://snyk.io/)
2. Click on your name at the bottom left of the page & select settings
3. Click to show the Auth Token, then copy it and paste it on a secure place

Run the following command to connect the CLI to your Snyk account:
```bash
snyk auth <your-api-token>
```

---

## Part B – Prepare the OWASP Juice Shop Source Code

## **Step 3 – Start From the Existing Repository & code**

We continue from the code cloned and repository created in **Lab 01**.

Make sure your local repository is up to date:

```bash
git pull
```

Do not run the application.
We will only need the `package-lock.json` & `package.json` files.

## Part C – Running a Local SCA Scan

### Step 4 – Scan Juice Shop Dependencies
From the root of the `juice-shop` folder, execute:
```bash
snyk test .
```

And after that
```bash
snyk monitor .
```

### Step 5 – Analyze the Results
1. Go to your account in [snyk.io](https://snyk.io/)
2. Select Project on left list
3. select juice-shop project & visualize

Snyk will analyze the `package-lock.json` file to build a dependency tree. For each finding, note:
*   **Severity:** Critical, High, Medium, or Low.
*   **Vulnerable Path:** Which library is vulnerable and which top-level dependency introduced it.
*   **CVE ID:** The common vulnerability identifier.
*   **Remediation Advice:** The version you need to upgrade to in order to fix the issue.

*Similar to the Semgrep results, you should document the rule name, file, and severity.*

---

## Part E – Integrating Snyk into GitHub Actions
To ensure **continuous scanning**, you can automate Snyk in your CI pipeline.

### Step 7 – Create the Workflow File
Create the folder `.github/workflows` if it doesn't exist, and create a file named `snyk.yml`.

```yaml
name: Snyk SCA Scan

on:
  push:
    branches: [ "snyk" ]

jobs:
  snyk:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Run Snyk to check for vulnerabilities
        uses: snyk/actions@v1.0.0
        env:
          SNYK_TOKEN: ${{ secrets.SNYK_TOKEN }}
        with:
          # this sends the results to the dashboard
          command: monitor
          # This tells Snyk to look at the dependencies you just installed 
          # and fail pipeline if severity high 
          args: --all-projects --severity-threshold=high
```

### Step 8 – Configure GitHub Secrets
1.  In your GitHub repository, go to **Settings > Secrets and variables > Actions**.
2.  Add a **New repository secret**.
3.  **Name:** `SNYK_TOKEN`.
4.  **Value:** (Your Snyk API Token from the Snyk Dashboard). *This follows the same pattern as adding a `SONAR_TOKEN`.*


Push the code to GitHub:
```bash
git branch -m snyk
git add .
git commit -m "Add SNYK workflow"
git push -u origin snyk
```

> Our pipeline will fail, and that's a normal behavior because we already put this in our workflow
> `--all-projects --severity-threshold=high` which makes the pipeline exit if we have at least one
> package used in our project has a vulnerability with severity high or more, and that's we will notice
> in the next step in our dashboard

### Step 9 – Analyze the Results in Snyc Again
1. Go to your account in [snyk.io](https://snyk.io/)
2. Select Project on left list
3. select juice-shop-lab project & visualize

> If you filter severity in The overview on the left to high or critical for example, you'll see many errors that's why our workflow failed.
---
### 💡 Optional step: remove Severity option

You can remove this line `args: --all-projects --severity-threshold=high` from our pipeline
and commit and push again, and you will see that our pipeline will end with a success status.

---

## Key Takeaways
*   **SAST and SCA are complementary:** While Semgrep finds bugs in your logic, Snyk finds bugs in your supply chain.
*   **Shift-Left:** Running `snyk test` locally allows developers to fix vulnerabilities before pushing code.
*   **Remediation-focused:** Unlike some tools that only report issues, Snyk provides direct paths to fixing them through version upgrades.

***

**Analogy to solidify understanding:**
Think of your application as a **restaurant**. **SAST (Semgrep/SonarQube)** is the health inspector checking that your chefs are washing their hands and following safe cooking procedures. **SCA (Snyk)** is the quality inspector checking the ingredients delivered by outside suppliers to ensure the flour isn't contaminated and the milk hasn't been recalled. Even the best chef (your code) cannot make a safe meal with spoiled ingredients (your dependencies).