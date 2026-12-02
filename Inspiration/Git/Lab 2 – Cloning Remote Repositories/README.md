# **Lab 2 – Cloning Remote Repositories**

Learn how to copy an existing project from a remote server (like GitHub) to your local machine using **Git clone**.
This is the most common way developers start contributing to projects.

---

## Objectives

* Understand what cloning means in Git
* Learn to clone existing project.
* Verify remote connections
* Explore the repository right after cloning

---

## Step 1 – What Does “Cloning” Mean?

Cloning creates a **full local copy** of a remote Git repository, including:

* All branches and commits
* All tags and configuration
* The `.git` folder with complete history

It allows you to work locally, make commits, and push updates back to the remote origin.

---
## Step 2 – Clone a Remote Repository
Make sure SSH is configured (from **Lab 0 – Git Basics & Configuration**) so GitHub can authenticate you.

We can clone the remote repository on our local machines.

To clone remote repo with ssh link:
![ssh.png](images/ssh.png)

```bash
git clone git@github.com:your-username/git-basics.git
```

Git downloads the full history and working directory into a folder named after the repository.

---

### Example Output

```
Cloning into 'git-basics'...
remote: Enumerating objects: 10, done.
remote: Counting objects: 100% (10/10), done.
Receiving objects: 100% (10/10), done.
```

---

## Step 3 – Explore the Cloned Repository

Move inside your cloned project:

```bash
cd git-basics
```

Then check your Git configuration:

```bash
git remote -v
```

Expected output:

```
origin  git@github.com:your-username/git-basics.git (fetch)
origin  git@github.com:your-username/git-basics.git (push)
```

> → The remote named **origin** points to the GitHub repository you cloned.

---

## Step 4 – View Commit History

You can now inspect the repository’s history to explore past work:

```bash
git log --oneline
```

Example output:

```
* e91f2b3 (HEAD -> master, origin/master) Update README
* a3d55bc Add initial project files
```

> This shows that your local `master` branch is currently synced with `origin/master`.


## Step 5 – Common Issues When Cloning

| Issue                           | Cause                                  | Fix                                    |
| ------------------------------- | -------------------------------------- | -------------------------------------- |
| `Permission denied (publickey)` | SSH key missing or not added to GitHub | Revisit **Lab 0**, add your public key |
| `fatal: repository not found`   | Typo in URL or missing permissions     | Double-check the repo URL and access   |

---

## Key Takeaways

* `git clone` creates a **complete copy** of the remote repository.
* Always verify your SSH setup before cloning.
* The cloned folder includes `.git` and full history — not just files.
* After cloning, your local branch automatically tracks the remote one.
* Use `git pull` and `git push` to sync changes with the origin.

---
