# **Lab 2 – Automate React Tests with GitHub Actions**

In the first lab, you learned how to create a simple **manual workflow** that prints text in the GitHub Actions runner.
Now, let’s move to something more realistic — running **automated tests** on a real project whenever new code is pushed.

You’ll use a small React app as an example, but you **don’t need to know React or frontend development**.
The goal is to learn **how GitHub Actions automates testing pipelines**.

---

## **Objectives**

* Clone and explore a small Node.js / React project
* Initialize Git locally and connect it to a new GitHub repository
* Create a workflow that automatically runs on every `push`
* Execute `npm install` and `npm test` commands in a GitHub runner
* Understand the meaning of each YAML instruction
* Inspect and analyze workflow logs for each executed step

---

## **Step 1 – Get the Demo Project**

We’ll work with a simple React application that already includes **automated tests**.

Start by cloning the demo repository:

```bash
git clone git@github.com:h4mdi/gt-action-react-demo.git
cd gt-action-react-demo
```

This repository contains all the starter code you need.
However, we don’t want to keep its original GitHub connection — we’ll push it later to **our own repository**.

To detach it from the original remote (so your pushes won’t go to the original repo):

```bash
git remote remove origin
```

At this point, the project is still a full Git repository (it keeps the commit history),
but it’s now **disconnected** from the remote.
You can safely link it to your own GitHub repository later in Step 4.

---

**Directory structure:**

```
gt-action-react-demo/
├── src/
│   ├── App.jsx
│   └── App.test.js
├── package.json
└── .gitignore
```

### 💡 Hint

The `.gitignore` file already excludes the `node_modules/` directory.
That means dependencies are **not tracked in Git** (good practice), since they can always be reinstalled later with `npm install`.

---

## **Step 2 – Run the App Locally (Optional)**

If you have **Node.js ≥ 18** installed, open your terminal inside the project folder and run:

```bash
npm install
```

This installs all dependencies listed in `package.json`.

Then launch the app:

```bash
npm run dev
```

Open [http://localhost:5173](http://localhost:5173) in your browser — you’ll see a minimal page saying something like:
![images/welcome.png](images/welcome.png)

Now run the unit tests manually:

```bash
npm test
```

Expected output:

![images/npm-test.png](images/npm-test.png)

That’s all the testing logic we need — it simply checks that the app works.

---

## **Step 3 – Initialize a Local Git Repository**

Initialize Git and make your first commit.

```bash
git init
git add .
git commit -m "Initial commit with React demo app"
```

You’ve just versioned your project locally.

---

## **Step 4 – Create a Remote Repository on GitHub**

1. Go to [GitHub.com](https://github.com).
2. Click **New repository (+)**.
3. Name it:

   ```
   second-action-react-demo
   ```
4. **Do not initialize** with README or other files (you already have them locally).
5. Click **Create repository**.
6. Copy the HTTPS URL (example: `git@github.com:<yourname>/second-action-react-demo.git`).
7. Connect your local repo to this remote:

```bash
git remote add origin git@github.com:<yourname>/second-action-react-demo.git
git branch -M main
git push -u origin main
```

You should now see your code on GitHub.

---

## **Step 5 – Add an Automated Test Workflow**

Now we’ll create a GitHub Actions workflow that automatically:

1. Checks out your code
2. Installs Node.js
3. Installs dependencies
4. Runs tests

---

### **From the UI**

1. On your repository page, click the **Actions** tab.
2. GitHub suggests templates for popular workflows. Ignore them for now.
3. Click **“set up a workflow yourself.”**

GitHub opens the YAML editor for a new file at:

```
.github/workflows/test.yml
```

---

## **Step 6 – Write the Workflow**

Delete the placeholder text and insert the following:

```yaml
name: React App – Run Automated Tests

on:
  push:
    branches:
      - main
  workflow_dispatch:

jobs:
  test:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: 20

      - name: Install dependencies
        run: npm ci

      - name: Run tests
        run: npm test
```

---

### **Understanding Each Section**

| Keyword   | Meaning                                                            |
| --------- | ------------------------------------------------------------------ |
| `name`    | Human-readable workflow name                                       |
| `on`      | Defines **triggers** (here: on push to `main` + manual run)        |
| `jobs`    | Container for all execution jobs                                   |
| `runs-on` | Chooses the operating system used for the runner (here: Ubuntu VM) |
| `steps`   | Commands or prebuilt actions executed in sequence                  |
| `uses:`   | Reuses prebuilt actions maintained by GitHub                       |
| `run:`    | Executes raw shell commands                                        |

💡 *Only the job ID (`test:`) is user-defined.
All other keys are **reserved** and must be spelled exactly as shown.*

---

## **Step 7 – Commit the Workflow File**

At the bottom of the editor:

1. Under **Commit new file**, enter:

   ```
   Add automated test workflow
   ```
2. Keep “Commit directly to main.”
3. Click **Commit new file**.

You’ve now added `.github/workflows/test.yml` to your repository — that means it’s versioned like any other code file.

---

## **Step 8 – Run and Observe**

1. Go to the **Actions** tab.
2. You’ll see the new workflow: **React App – Run Automated Tests.**
3. It should automatically start (triggered by the commit).
   If not, click **Run workflow → branch: main → Run workflow**.

GitHub creates a temporary Linux VM, installs Node.js, and executes your workflow.

You’ll see progress indicators:

| Symbol | Meaning |
| ------ | ------- |
| 🟡     | Running |
| ✅      | Success |
| 🔴     | Failed  |

---

## **Step 9 – Inspect the Results**

Click the most recent run to open it.
Then click the job name **test** to expand it.
![img.png](images/img.png)
You’ll see each step:

```
Checkout repository
Setup Node.js
Install dependencies
Run tests
```

Expand **Run tests** to view live output, like:

```
 ✓ src/components/MainContent.test.jsx  (2 tests) 95ms
Test Files  1 passed (1)
     Tests  2 passed (2)
  Start at  14:26:05
  Duration  1.68s (transform 571ms, setup 66ms, collect 285ms, tests 95ms)
```

💡 *The workflow executed the same test command you used locally, but inside an isolated GitHub-hosted environment.*

---

## **Step 10 – Trigger It Again**

Make a change locally, commit, and push to see GitHub rerun your workflow automatically:


💡 *Don’t forget to pull first — this will fetch the latest updates, including workflow file created directly from the GitHub UI.*


```yaml
- name: Install and test
  run: |
    npm ci
    npm test
```
This runs both commands inside the same shell session.

```bash
git add .
git commit -m "Trigger new workflow run"
git push
```

Back in **Actions**, you’ll see a new run appear.

![img_1.png](images/img_1.png)

Each push to `main` automatically triggers a full test run — this is continuous integration (CI) in action.

---

## **Step 11 – Review the Workflow Architecture**

Here’s how the workflow executes internally:

```
Trigger (push)
   ↓
Workflow (test.yml)
   ↓
Job (test)
   ↓
Runner (ubuntu-latest)
   ↓
Steps:
   1️⃣ Checkout code
   2️⃣ Setup Node.js
   3️⃣ Install dependencies
   4️⃣ Run tests
```

Each job runs in a clean, temporary VM, ensuring consistency and isolation.

---

## **Summary**

| Concept                      | Description                         |
| ---------------------------- | ----------------------------------- |
| `.github/workflows/test.yml` | Workflow file stored in your repo   |
| `on: push`                   | Runs workflow on every push         |
| `actions/checkout`           | Pulls your code into the runner     |
| `actions/setup-node`         | Installs Node.js in the VM          |
| `npm ci`                     | Cleanly installs dependencies       |
| `npm test`                   | Executes your project’s test script |
| `workflow_dispatch`          | Adds a “Run manually” button in UI  |

---

## **Key Takeaways**

* **GitHub Actions** = automation built directly into your repo.
* You can define CI/CD workflows using **simple YAML files**.
* The process is reproducible, isolated, and cloud-based.
* Triggers (`on:`) define when workflows run automatically.
* Runners provide a fresh OS environment each time.
* You can view and debug full console logs for every step.

---

**You’ve now created your first automated CI pipeline!**
Whenever you push code, GitHub automatically installs dependencies and runs your test suite — no manual steps required.
In the next lab, you’ll extend this workflow to include more stages.
