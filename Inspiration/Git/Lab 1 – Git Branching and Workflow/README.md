# **Lab 1 – Git Branching and Workflow**

Learn how to create, switch, and manage Git branches — the foundation of collaborative and isolated development.

---

## Objectives

* Understand what a branch is in Git
* Create, list, switch, and delete branches
* Make commits in different branches
* Visualize how branches diverge and merge
* Understand how `HEAD` tracks your current branch

---

## Step 1 – What Is a Branch?

A **branch** is a pointer to a specific commit.
It allows you to develop new features **without affecting the main codebase**.

Each branch moves forward as new commits are added.

```
main → A --- B --- C
             \
              D --- E  → feature/login
```

Here:

* `main` points to commit `C`
* `feature/login` points to commit `E`

---

## Step 2 – Check Existing Branches

Move into your project:

```bash
cd git-basics
```

Then list branches:

```bash
git branch
```

Expected output:

```
* master
```

> The `*` indicates your **current branch**.
> By default, you start on `master` (or `main` depending on Git version).

---

## Step 3 – Create a New Branch

Create a new branch for a feature called `feature/readme-update`:

```bash
git branch feature/readme-update
```

This command **creates** the branch but does **not switch** to it.
You are still working on the current branch (most likely `master` or `main`).

List existing branches:

```bash
git branch
```

Output:

```
  feature/readme-update
* master
```

The `*` symbol indicates the **active branch** — here, you’re still on `master`.

To both **create and switch** in one step, you can use:

```bash
git checkout -b feature/readme-update
```

This creates the branch and immediately moves you onto it.

---

## Step 4 – Switch to the New Branch

Switch using:

```bash
git checkout feature/readme-update
```

or in modern Git:

```bash
git switch feature/readme-update
```

Output:

```
Switched to branch 'feature/readme-update'
```

Now verify:

```bash
git branch
```

You’ll see:

```
* feature/readme-update
  master
```

> You’re now on your **feature branch**, isolated from master.

---

## Step 5 – Make a Change and Commit

Edit the `README.md` file:

```bash
echo "This line was added from the feature branch." >> README.md
```

Check status and commit:

```bash
git status
git add README.md
git commit -m "Add note from feature branch"
```

---

## Step 6 – Switch Back to Master and Compare

Go back to `master`:

```bash
git checkout master
```

Inspect the README file — you’ll see that the new line is **not there**.
That’s because your change exists only in the `feature/readme-update` branch.

---

## Step 7 – View Branch Differences

To compare branches:

```bash
git diff master feature/readme-update
```
![img.png](images/img.png)

Git shows the changes that exist in `feature/readme-update` but not in `master`.


---

## Step 8 – Merge a Branch

Once the feature is ready, merge it back into `master`.

1. Make sure you are on master:

   ```bash
   git checkout master
   ```

2. Merge the feature branch:

   ```bash
   git merge feature/readme-update
   ```

Expected output:

```
Updating a1b2c3d..d4e5f6a
Fast-forward
 README.md | 1 +
 1 file changed, 1 insertion(+)
```

The merge succeeded — your `master` branch now includes the feature.

---

## Step 9 – Visualize the Branches

Use the log :

```bash
git log --oneline
```

→ Output:

```
* d4e5f6a (HEAD -> master, feature/readme-update) Add note from feature branch
* a1b2c3d Initial commit with README
```
---

## Step 10 – Delete a Branch (After Merge)

After merging, you can safely delete the feature branch:

```bash
git branch -d feature/readme-update
```

Output:

```
Deleted branch feature/readme-update (was d4e5f6a).
```

> `-d` deletes only if the branch has already been merged.
> To force deletion of an unmerged branch, use `-D`.

---

## Step 11 – Create and Work With Multiple Branches

Let’s simulate a small branching workflow.

```bash
git checkout -b feature/add-license
echo "MIT License" > LICENSE
git add LICENSE
git commit -m "Add license file"

git checkout master
git checkout -b feature/add-contributors
echo "Contributors: Ryma, Jane, Sarah" > CONTRIBUTORS
git add CONTRIBUTORS
git commit -m "Add contributors list"
```

You now have two separate feature branches with unique commits.

Visualize:

```bash
git log --oneline --graph --all
```
This command displays all branches in a clear, visual format — perfect for understanding how your project history has evolved.

![img2.png](images/img2.png)

---

## Step 12 – Merge and Resolve Conflicts (Detailed)

When two branches modify the **same line** or **same section** of a file, Git cannot decide which change to keep — it stops and asks you to resolve the conflict manually.

Let’s simulate this situation.

---

### 1. Create a Conflict Scenario

In the `master` branch, modify your README file:

```bash
git checkout master
echo "App version 1.0" > version.txt
git add version.txt
git commit -m "Add version 1.0"
```

Now switch to another branch and make a conflicting change in the same file:

```bash
git checkout -b feature/update-version
echo "App version 2.0" > version.txt
git add version.txt
git commit -m "Update version to 2.0"
```

---

### 2. Merge the Branch and Trigger the Conflict

Try merging `feature/update-version` into `master`:

```bash
git checkout master
git merge feature/update-version
```

Git outputs something like:

```
Auto-merging README.md
CONFLICT (content): Merge conflict in README.md
Automatic merge failed; fix conflicts and then commit the result.
```

This means Git **paused** the merge because it found conflicting changes in `README.md`.

---

### 3. Inspect the Conflict Markers

Open `README.md` in any text editor. You’ll see conflict markers added by Git:

```text
<<<<<<< HEAD
This line was added from master branch.
=======
This line was added from feature branch.
>>>>>>> feature/add-license
```

Explanation:

| Marker                        | Meaning                                                          |
| ----------------------------- | ---------------------------------------------------------------- |
| `<<<<<<< HEAD`                | Start of the conflicting section (your current branch, `master`) |
| `=======`                     | Divider between the two versions                                 |
| `>>>>>>> feature/add-license` | End of the conflict (incoming branch)                            |

---

###  4. Manually Resolve the Conflict

You must now **choose** what to keep or combine manually.
You have three common strategies:

#### Option A – Keep master version

```text
This line was added from master branch.
```

#### Option B – Keep feature branch version

```text
This line was added from feature branch.
```

#### Option C – Combine both versions

```text
This line was added from master branch.
This line was added from feature branch.
```

Once you’ve decided, **remove all conflict markers** (`<<<<<<<`, `=======`, `>>>>>>>`) and save the file.

---

### 5. Mark the Conflict as Resolved

After editing, tell Git the conflict has been resolved:

```bash
git add README.md
```

Then complete the merge with:

```bash
git commit -m "Resolve merge conflict in README"
```

Git creates a new **merge commit** representing the reconciliation of both branches.

---

###  6. Verify the Merge

Check your commit history:

```bash
git log --oneline --graph --decorate
```

Example output:

```
*   9c8b7a6 (HEAD -> master) Merge branch 'feature/add-license'
|\  
| * 45de123 (feature/add-license) Update README from feature branch
* | 23ab456 Update README from master
|/  
* a1b2c3d Initial commit with README
```

You can see both histories joined by a merge commit.

---

### 💡 Tips

* Use `git status` anytime during the merge to see which files are still conflicted.

* To abort the merge and return to the previous state:

  ```bash
  git merge --abort
  ```

* Graphical tools like **VS Code**, **Intellij**, or `git mergetool` can make this process easier.

<details>
<summary>Example – Resolve a Conflict in VS Code</summary>

You can use **Visual Studio Code** to resolve merge conflicts interactively.

1. Open your repository in VS Code:

   ```bash
   code .
   ```

2. When a merge conflict occurs, VS Code automatically highlights it in the **Source Control** panel and inside the file.
   You’ll see color-coded sections like this:

   ![vscode.png](images/vscode.png)

3. For each conflict, VS Code offers quick action buttons:

    * **Accept Current Change** → keep your branch’s version (`HEAD`, e.g. *master*)
    * **Accept Incoming Change** → keep the other branch’s version
    * **Compare Changes** → open a side-by-side diff view

4. After choosing and saving, mark the conflict as resolved:

   ```bash
   git add README.md
   git commit -m "Resolve merge conflict using VS Code"
   ```

> Using VS Code simplifies conflict resolution by showing both versions visually, reducing human errors and making merges easier to understand.

</details>

---

## Step 13 – Rename a Branch

You can rename a branch if needed:

```bash
git branch -m old-name new-name
```

Example:

```bash
git branch -m feature/add-contributors feature/team-info
```

---

## Step 14 – Delete All Local Merged Branches (Optional)

After long development cycles, clean up merged branches:

```bash
git branch --merged
git branch -d feature/add-license feature/team-info
```

---

## Step 15 – Push and Track Remote Branches

To push a new branch to a remote repository:

```bash
git push -u origin feature/add-license
```

> The `-u` flag sets an *upstream tracking branch* so you can later run `git push` without arguments.

---

## Summary

| Command                                     | Description                               |
| ------------------------------------------- | ----------------------------------------- |
| `git branch`                                | List local branches                       |
| `git branch <name>`                         | Create a new branch                       |
| `git checkout <name>` / `git switch <name>` | Switch to another branch                  |
| `git checkout -b <name>`                    | Create and switch to a branch             |
| `git merge <branch>`                        | Merge another branch into the current one |
| `git branch -d <name>`                      | Delete a branch                           |
| `git log --graph --decorate --all`          | Visualize branch structure                |

---

## Key Takeaways

* Branches are lightweight and fast in Git.
* Each branch isolates changes — ideal for feature or bugfix work.
* Merging integrates progress back into the main line.
* Visual logs help you understand history and relationships.
* Cleaning merged branches keeps your repo tidy.
