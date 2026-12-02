# Lab 04 – Pull Requests, Forks, and Real Trust Boundaries

In this lab, you will learn **how GitHub decides whether or not to trust a pipeline** and why **forked pull requests are one of the most important security events in CI pipelines**.

Up to now you have learned:

* pipelines are identities
* pipelines can receive secrets
* secrets inside pipelines can be exposed if misused

In this lab you will **cross a trust boundary**.

You will see what changes when the code does not come from you or your team, but from the outside world.

This lab is designed to be social.
You will work with other learners to generate real fork activity.

---

## Goal

By the end of this lab, you will understand:

* the difference between internal pull requests and forked pull requests
* how GitHub treats forked PRs as untrusted by default
* why secrets are automatically blocked in forked PRs
* how attackers abuse PR workflows
* why CI pipelines must assume PR code is hostile

---

## Step 1 – Make Your Repository Public

Open your repository:

```
pipeline-identity-lab
```

Go to:

```
Settings → General → Change visibility
```

Change the repository to:

```
Public
```

Confirm the warning.


> Your repo must be public so others can fork it.

---

## Step 2 – Make Sure Your Workflow Requires a Secret

Open your workflow file:

```
.github/workflows/main.yml
```

Ensure it contains:

```yaml
name: Pipeline Identity Demo

on:
  push:
    branches:
      - main
  pull_request:
    branches:
      - main

permissions: {}

jobs:
  pr-check:
    runs-on: ubuntu-latest
    permissions:
      contents: read

    env:
      DEMO_SECRET: ${{ secrets.DEMO_SECRET }}

    steps:
      - name: Validate secret presence
        run: |
          if [ -z "$DEMO_SECRET" ]; then
            echo "Secret is NOT available"
          else
            echo "Secret is available"
          fi
```

Commit directly to `main` branch.

This means:

* the job runs on pull requests
* the job expects a secret
* the secret is required to say "Secret is available"

---

## Step 3 – Test a Normal Internal Pull Request

You will first confirm that secrets are available in internal PRs.

1. Create a new branch in your own repository
2. Change README.md
3. Commit changes 
4. Check create a `new branch` for this commit and start a pull request
5. Accept all the steps of the PR & Merge
6. Open the workflow & Check `Validate secret presence` step

You should see:

```
Secret is available
```

This confirms that **internal PRs are trusted**.


> Internal PRs belong to the same repository namespace and usually to authenticated contributors.

---

## Step 4 – Share Repositories With Each Other

Everyone in the class should now:

* post the link to their public repo
* collect at least one link from another student

You will now become an **external contributor**.

---

## Step 5 – Fork Someone Else’s Repository

Pick one classmate’s repo.

Click:

```
Fork
```

This creates a copy of their repository in your GitHub account.

You now:

* control the fork
* do not control the original repo
* are treated as an external contributor

This is the real-world attacker position.

---

## Step 6 – Open a Forked Pull Request

In your fork:

1. Modify README.md
2. Commit the change
3. Commit directly to the `main` branch
4. Open Contribute list on top of the repository & choose `Open pull request`
5. Create pull request

---

## Step 7 – Observe The Logs Carefully

1. Access to the main forked repository
2. go to **Actions** and open the latest workflow (executed after making your pull request)
3. go to `Validate secret presence` 

You should see:

```
Secret is NOT available
```

This is different from the internal PR.

The pipeline identity lost access to secrets.

GitHub automatically blocked them.

---

## Important Note

This is the most important lesson in this lab:

### For forked pull requests:

* repository secrets are not injected
* the `GITHUB_TOKEN` is restricted
* write access is removed
* the workflow runs in a lower trust mode

This protects your environment from unknown contributors.

GitHub enforces this automatically.

You did not configure this.
You did not toggle a setting.
Security is the default.

---

## Step 8 – Compare The Two Trust Levels

Internal PR:

* trusted code
* secrets available
* normal pipeline identity

Forked PR:

* untrusted code
* secrets blocked
* reduced pipeline identity

This line is the **trust boundary**.

---

## Step 9 – Why Attackers Target Pull Requests

If secrets were exposed to forked PRs, attackers could:

* print secrets
* encode them
* upload them
* steal tokens
* deploy malicious code

This would provide instant access to:

* cloud platforms
* production systems
* internal APIs

So GitHub removes power before the job starts.

---

## Step 10 – Golden Rules For Secure PR Pipelines

Design PR workflows under these assumptions:

* PR code is untrusted
* forks may be attackers
* secrets must never be required for PR builds
* deployment must not run on PR events
* write operations must always require higher trust

This is how you prevent CI becoming your weakest link.

---

## Key Security Takeaways

| Concept        | Meaning                         |
| -------------- | ------------------------------- |
| Public repo    | Anyone can fork and submit code |
| Forked PR      | Untrusted by default            |
| Secrets        | Automatically blocked in forks  |
| Trust boundary | Enforced at PR origin           |
| Secure CI      | Never assumes PR code is safe   |