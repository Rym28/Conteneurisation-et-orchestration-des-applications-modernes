# Lab 01 – Static Application Security Testing (SAST) Fundamentals with Semgrep  
**Target Application: OWASP Juice Shop**

---

## Lab Context

This is the **first lab** in the **Secure Code & Quality Foundations** section.

Before testing running applications or dependencies, we start with **static code analysis**.

Static Application Security Testing (SAST) answers one fundamental question:

> Is the code itself unsafe before it ever runs?

This lab uses **Semgrep** to scan the **OWASP Juice Shop** source code and detect insecure patterns directly in the codebase.

---

## Goals

By the end of this lab, you will be able to:

- Explain what SAST is and where it fits in the SDLC
- Understand what Semgrep scans and what it does not
- Run Semgrep locally against a real application
- Read and interpret Semgrep findings
- Write basic custom Semgrep rules
- Fix insecure code and validate the fix
- Integrate Semgrep into a GitHub Actions pipeline

---

## Prerequisites

You need the connect to your GitHub account from the ec2: [Connecting to GitHub](../../_instructions/connect-github.md) 

---

## Target Application

We will scan the **OWASP Juice Shop** source code.

Repository:

[https://github.com/ghaithsaidani/juice-shop](https://github.com/ghaithsaidani/juice-shop)


This application is intentionally vulnerable and widely used for security training.

---

## Part A – Understanding SAST

### What Is SAST?

Static Application Security Testing analyzes **source code without executing it**.

Key characteristics:

- No running server required
- No authentication or credentials needed
- Works directly on source files
- Runs early in development
- Integrates easily into CI pipelines

SAST is a **shift-left security technique**.

---

### What SAST Can Detect

Examples of issues SAST tools detect:

- Injection patterns (SQL, command injection)
- Hardcoded secrets
- Insecure cryptographic usage
- Dangerous language functions
- Insecure authentication logic
- Weak input validation

SAST does **not** detect runtime-only issues such as:

- Broken access control in deployed apps
- Server misconfigurations
- Runtime authorization flaws

Those are covered later with DAST.

---

## Part B – Download the OWASP Juice Shop Source Code

### Step 1 – Clone the Repository

Open cmd and run:

```bash
git clone https://github.com/ghaithsaidani/juice-shop.git
cd juice-shop
````

You now have a full Node.js application locally.

Do not run the application yet.
We are scanning code only.

---

## Part C – Install Semgrep

### Step 2 – Verify Semgrep Installation

Verify installation:

```bash
semgrep --version
```

You should see a version number printed.

---

## Part D – First Semgrep Scan (Built-in Rules)

### Step 3 – Run Semgrep with Auto Rules

From inside the `juice-shop` folder:

```bash
semgrep --config=auto .
```

Explanation:

* `--config=auto` downloads a curated ruleset maintained by Semgrep
* `.` tells Semgrep to scan the current directory

---

### Step 4 – Review the Results

Semgrep outputs findings that include:

* Rule ID
* Severity
* File path
* Line number
* Code snippet
* Explanation

Document at least **three findings**, noting:

* Why the pattern is risky?
* Whether it looks exploitable?
* Whether it is developer-controlled code?

---

## Part E – Why Some Secrets Are Not Detected

OWASP Juice Shop contains **training secrets** that may not be flagged.

Reason:

* Semgrep detects secrets based on known formats (Like AWS keys or GitHub tokens)
* Fake or custom tokens may not match known patterns

This is expected behavior and highlights a key lesson:

> Detection quality depends on rules that you run.

---

## Part F – Writing Custom Semgrep Rules

Create a folder for custom rules:

```
semgrep-rules
```

---

### Rule 1 – Detect eval Usage

Create:

```
semgrep-rules/no-eval.yaml
```

Add:

```yaml
rules:
  - id: no-eval
    languages: [javascript]
    severity: ERROR
    message: "Avoid eval(); it can lead to remote code execution."
    pattern: eval(...)
```

This rule flags any use of `eval()` because in our code the keys are leaked in `eval()` code examples.

---

### Rule 2 – Detect Token-like Hardcoded Strings

Create:

```
semgrep-rules/detect-custom-tokens.yaml
```

Add:

```yaml
rules:
  - id: detect-custom-tokens
    languages: [javascript, typescript]
    severity: ERROR
    message: "Possible hardcoded token detected"
    patterns:
      - pattern: const $VAR = "$VAL";
      - metavariable-regex:
          metavariable: "$VAL"
          regex: "^[A-Za-z0-9_-]{20,}$"
```

This detects long, token-like strings even if they are not cloud provider keys.

---

## Part G – Run Semgrep with Custom Rules

### Step 5 – Run Semgrep with our new Rules

```bash
cd ..
semgrep --config=semgrep-rules .
```

Confirm that:

* New findings from custom rules are visible

> Compare the time between 1st command and 2nd command, and you can clearly 
> notice that the 2nd takes less time because it only runs 2 rules comparing to the 1st
> command that runs multiple rules fetched from the database of semgrep

---

## Part H – Push to Your Own GitHub Repository

### Step 6 – Create Your Repository

1. Go to GitHub
2. Create a new repository named:

```
juice-shop-lab
```

Do not initialize with README.

---

### Step 7 – Push the Code

From the Juice Shop folder:

```bash
git remote remove origin
git remote add origin https://github.com/<your-username>/juice-shop-lab.git
git push -u origin main
```

---

## Part I – Semgrep in GitHub Actions

### Step 8 – Create the Workflow

Create:

```
.github/workflows/semgrep.yml
```

Add:

```yaml
name: Semgrep SAST

on:
  push:
    branches: [ "semgrep" ]

jobs:
  semgrep:
    runs-on: ubuntu-latest

    steps:
      - uses: actions/checkout@v4

      - name: Setup Python
        uses: actions/setup-python@v6.1.0

      - name: Install Semgrep
        run: |
          pip install pipx
          pipx install semgrep
          pipx ensurepath
          source ~/.bashrc

      - name: Run Semgrep
        run: semgrep --config=auto --config=semgrep-rules --error .
```

### Important Note

The flag:`--error`

forces the pipeline to **fail whenever Semgrep finds high-severity issues**.

This is intentional.

It transforms Semgrep from a **report-only scanner** into a **security gate**.
If insecure code is introduced, the build will fail until the issue is fixed.

---

## Part J – Commit and Observe

```bash
git branch -m semgrep
git add .
git commit -m "Add Semgrep SAST workflow"
git push -u origin semgrep
```

> We created a new branch because we'll use many tools on the same lab so we'll make a new branch for each.

Then open:

```
GitHub → Repository → Actions
```

You will see the **Semgrep SAST workflow running**.

### Expected Result

In most cases:

> **The pipeline will fail.**

This is **not an error in the lab**.
It happens because Semgrep detected real security findings, and the `--error` flag instructs GitHub Actions to mark the run as failed.

This is exactly what a secure CI pipeline should do.

---

### Why Failing Is Good

A failing pipeline means:

* insecure code was detected
* the issue must be reviewed
* the code should not proceed to deployment

This is how **DevSecOps shifts security left**.

Your goal is now to:

* interpret findings
* fix the insecure code
* re-run the pipeline
* verify it passes once issues are resolved

---

## Key Takeaways

* SAST analyzes code without execution
* Semgrep detects insecure patterns early
* Built-in rules are helpful but incomplete
* Custom rules are essential for real organizations
* Fixing issues locally is faster than fixing them in CI
* CI integration enforces secure coding practices