# Lab 04 – Dynamic Application Security Testing (DAST) with OWASP ZAP

This lab combines **manual DAST** and **automated DAST in CI** into **one complete lab**, split into two parts.

---

## Goal

By the end of this lab, you will be able to:

* Explain what DAST is and why it is needed
* Build the OWASP Juice Shop Docker image from source
* Run the application locally as a container
* Perform a **ZAP Baseline Scan**
* Automate the same scan in GitHub Actions
* Enforce a basic runtime security gate

---

## Part A – DAST Fundamentals

Dynamic Application Security Testing:

* tests a running application
* sends real HTTP requests
* observes runtime behavior
* finds vulnerabilities visible to attackers

DAST does not inspect source code.

It answers:

> What can be exploited when the app is live?

---

# Part B – Start Juice Shop

Verify the app is running in your EC2 VM.

Open:

```
http://<your-ec2-public-ip>:3000
```

If the UI loads, you are ready.

Do not log in or use the app.
We only test it.

---

# Part C – Run OWASP ZAP Baseline Scan (Docker)

Now you will run a **baseline scan** against the live application.

This is a **passive scan** and safer than a full scan.
It checks for real runtime security issues without attacking the app.

Run this command from your VM in the folder where you want the report saved:

```bash
docker run -t -v $(pwd):/zap/wrk ghcr.io/zaproxy/zaproxy:stable \
  zap-baseline.py -t http://<your-ec2-public-ip>:3000/ -r baseline.html
```

Replace `<your-ec2-public-ip>` with your real IP.

This command:

* starts ZAP inside Docker
* scans the running Juice Shop
* stores the results in your current folder
* creates `baseline.html`

The scan usually takes **1 to 3 minutes**.

---

# Part D – Serve The Report Over HTTP

Start a temporary local web server so you can open the HTML report from your browser.

Run:

```bash
python3 -m http.server 8000
```

Your VM is now serving this folder at:

```
http://<your-ec2-public-ip>:8000
```

---

# Part E – Open Port 8000 In AWS Security Group

In AWS Console:

AWS Console → EC2 → Instances → Select your VM → Security → Security groups → Edit inbound rules

Add:

| Type       | Port | Source    |
| ---------- | ---- | --------- |
| Custom TCP | 8000 | 0.0.0.0/0 |

Save.

Now open in your browser:

```
http://<your-ec2-public-ip>:8000
```

Click:

```
baseline.html
```

Your **ZAP Baseline Report** opens.

---

# Part F – Review The Report

Look for these sections:

* High
* Medium
* Low
* Informational

Common findings include:

* Missing security headers
* Insecure cookie flags
* Information exposure
* CSP weaknesses

Key lesson:

> If ZAP can see it, an attacker can see it.

This is real runtime risk.

---

# Part G – Stop The Python Server

Press:

```
CTRL + C
```

The scan is complete.

---

# Part H – Automate DAST in GitHub Actions (Baseline Only)

Now we automate the **same baseline scan** in CI.

We will not run a full scan in CI.
Only baseline.
This is safer and faster.

---

## Step 1 – Create The Workflow

Create:

```
.github/workflows/zap-dast.yml
```

Paste:

```yaml
name: DAST with OWASP ZAP Baseline Scan

on:
  push:
    branches:
      - zap
  workflow_dispatch:

jobs:
  dast:
    runs-on: ubuntu-latest

    steps:
      # this step only added to add access to some files in OWASP ZAP
      - name: Fix permissions for ZAP
        run: sudo chown -R 1000:1000 .

      - name: Run OWASP ZAP Baseline Scan
        # OWASP ZAP baseline scan
        run: |
          docker run -t -v $(pwd):/zap/wrk ghcr.io/zaproxy/zaproxy:stable \
          zap-baseline.py -t http://<your-ec2-public-ip>:3000/ -r zap-baseline.html -I

      - name: Upload ZAP Report
        uses: actions/upload-artifact@v4
        with:
          name: zap-dast-baseline-report
          path: zap-baseline.html
```

---

# Part I – Run and Observe

Commit and push:

```bash
git branch -m zap
git add .
git commit -m "Add OWASP ZAP baseline DAST pipeline"
git push -u origin zap
```

Then go to:

```
GitHub → Actions
```
1. Open `Upload ZAP Report` step
2. Download Artifact from the url provided
3. unzip it and open the `baseline.html` file in your browser
4. Watch the Report:
   * scan execution
   * report upload
   * security gate decision

---

# Part J – Security Gate Behavior

This flag controls pipeline failure:

```yaml
-l WARN
```

This means:

| Severity | Pipeline Result |
| -------- | --------------- |
| High     | Fail            |
| Medium   | Fail            |
| Low      | Pass            |
| Info     | Pass            |

So your build fails only if risk is meaningful.

This is realistic.

---

# Key Takeaways

* DAST tests the application while running
* Baseline scans are safe for CI pipelines
* ZAP reports show real runtime risk
* Security gates enforce quality before release
* Manual + automated DAST gives full coverage
* DAST complements SAST and SCA, it does not replace them